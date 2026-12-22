import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../app_info.dart';
import 'aether.dart';
import 'connection.dart';
import 'decoy222.dart';
import 'license.dart';
import 'profile_editor.dart';
import 'secure_store.dart';
import 'server_country.dart';
import 'xray_android.dart';

/// Malformed saved/backup/shop data must degrade, never crash:
/// a wrong-typed field reads as absent (audit important 6).
String? _strOrNull(Object? v) => v is String ? v : null;
List<Object?> _listOrEmpty(Object? v) =>
    v is List ? v.cast<Object?>() : const [];

/// Which connection engine the home power button drives: Mozilla's
/// servers, BlueGate (Xray) with the selected profile, or Psiphon
/// (the Aether engine: WARP, Psiphon, or WARP+Psiphon).
enum EngineMode { mozilla, xray, aether }

/// How Xray routes traffic (package 6): everything through the
/// profile, LAN/private direct, or China/Iran destinations direct.
enum XrayRouting {
  global('global'),
  bypassLan('bypass-lan'),
  bypassCnIr('bypass-cn-ir');

  const XrayRouting(this.wire);
  final String wire;

  static XrayRouting fromWire(Object? value) => values.firstWhere(
    (r) => r.wire == value,
    orElse: () => XrayRouting.global,
  );
}

/// One user-defined Xray routing rule (Patt-feature package 2).
/// Rules run in order, before the preset routing mode's rules; the
/// first match picks the outbound. Mirrors xrayprofile.RoutingRule
/// in the Go core, which validates again before building a config.
class XrayRoutingRule {
  XrayRoutingRule({
    this.name = '',
    this.enabled = true,
    this.outbound = 'direct',
    List<String>? domain,
    List<String>? ip,
    this.port = '',
    this.network = '',
    List<String>? protocol,
    List<String>? process,
  }) : domain = domain ?? [],
       ip = ip ?? [],
       protocol = protocol ?? [],
       process = process ?? [];

  String name;
  bool enabled;

  /// proxy, direct, or block.
  String outbound;
  List<String> domain;
  List<String> ip;

  /// Xray port syntax: "443", "80,443", "1000-2000".
  String port;

  /// '', tcp, udp, or tcp,udp.
  String network;
  List<String> protocol;

  /// Process names (desktop); preserved on Android, where the
  /// embedded core cannot see the originating app.
  List<String> process;

  XrayRoutingRule copy() => XrayRoutingRule(
    name: name,
    enabled: enabled,
    outbound: outbound,
    domain: [...domain],
    ip: [...ip],
    port: port,
    network: network,
    protocol: [...protocol],
    process: [...process],
  );

  Map<String, Object?> toJson() => {
    if (name.isNotEmpty) 'name': name,
    if (!enabled) 'enabled': false,
    'outbound': outbound,
    if (domain.isNotEmpty) 'domain': domain,
    if (ip.isNotEmpty) 'ip': ip,
    if (port.isNotEmpty) 'port': port,
    if (network.isNotEmpty) 'network': network,
    if (protocol.isNotEmpty) 'protocol': protocol,
    if (process.isNotEmpty) 'process': process,
  };

  static XrayRoutingRule? fromJson(Object? value) {
    if (value is! Map) return null;
    List<String> strings(Object? v) => [
      for (final e in _listOrEmpty(v))
        if (e is String && e.trim().isNotEmpty) e.trim(),
    ];
    final outbound = value['outbound'];
    return XrayRoutingRule(
      name: _strOrNull(value['name']) ?? '',
      enabled: value['enabled'] != false,
      outbound: outbound is String ? outbound : 'direct',
      domain: strings(value['domain']),
      ip: strings(value['ip']),
      port: _strOrNull(value['port']) ?? '',
      network: _strOrNull(value['network']) ?? '',
      protocol: strings(value['protocol']),
      process: strings(value['process']),
    );
  }

  /// A short one-line summary for the rules list.
  String get summary {
    final parts = <String>[
      if (domain.isNotEmpty) domain.join(', '),
      if (ip.isNotEmpty) ip.join(', '),
      if (port.isNotEmpty) 'port $port',
      if (network.isNotEmpty) network,
      if (protocol.isNotEmpty) protocol.join(', '),
      if (process.isNotEmpty) process.join(', '),
    ];
    return parts.join(' · ');
  }
}

/// Why [rule] cannot be saved, or null when it is usable. Mirrors
/// the Go validation so bad rules never reach the engine.
String? validateRoutingRule(XrayRoutingRule rule) {
  if (!const {'proxy', 'direct', 'block'}.contains(rule.outbound)) {
    return 'Outbound must be proxy, direct, or block.';
  }
  if (rule.domain.isEmpty &&
      rule.ip.isEmpty &&
      rule.protocol.isEmpty &&
      rule.process.isEmpty &&
      rule.port.trim().isEmpty &&
      rule.network.trim().isEmpty) {
    return 'Set at least one matcher: domain, IP, port, network, '
        'protocol, or process.';
  }
  for (final d in rule.domain) {
    final lower = d.toLowerCase();
    if (lower.startsWith('geosite:') || lower.startsWith('geoip:')) {
      return '"$d" needs geo data files this app does not bundle; '
          'use domain:, full:, keyword:, or regexp:.';
    }
    if (lower.startsWith('regexp:')) {
      try {
        RegExp(d.substring(7));
      } on FormatException {
        return '"$d" is not a valid regexp.';
      }
    } else if (d.contains(':') &&
        !const [
          'domain:',
          'full:',
          'keyword:',
        ].any((p) => lower.startsWith(p) && d.length > p.length)) {
      return '"$d" has an unknown prefix; use domain:, full:, '
          'keyword:, or regexp:.';
    }
  }
  for (final ip in rule.ip) {
    if (ip.toLowerCase().startsWith('geoip:')) {
      return '"$ip" needs geo data files this app does not bundle; '
          'use an IP or CIDR range.';
    }
    final addr = ip.split('/').first;
    if (InternetAddress.tryParse(addr) == null) {
      return '"$ip" is not an IP address or CIDR range.';
    }
    if (ip.contains('/')) {
      final bits = int.tryParse(ip.split('/').last);
      final max = addr.contains(':') ? 128 : 32;
      if (bits == null || bits < 0 || bits > max) {
        return '"$ip" is not an IP address or CIDR range.';
      }
    }
  }
  for (final part in rule.port.split(',')) {
    final p = part.trim();
    if (p.isEmpty) continue;
    final range = p.split('-');
    final start = int.tryParse(range.first.trim());
    final end = range.length > 1 ? int.tryParse(range.last.trim()) : start;
    if (start == null ||
        end == null ||
        start < 1 ||
        end > 65535 ||
        end < start) {
      return 'Port "${rule.port}" is not usable.';
    }
  }
  if (!const {
    '',
    'tcp',
    'udp',
    'tcp,udp',
    'udp,tcp',
  }.contains(rule.network.trim().toLowerCase())) {
    return 'Network must be tcp, udp, or tcp,udp.';
  }
  for (final p in rule.protocol) {
    if (!const {
      'http',
      'tls',
      'bittorrent',
      'quic',
    }.contains(p.trim().toLowerCase())) {
      return 'Protocol "$p" must be http, tls, bittorrent, or quic.';
    }
  }
  return null;
}

/// The rules as shareable JSON (export), and back (import).
/// Import accepts this shape or a bare list of rules.
String exportRoutingRules(List<XrayRoutingRule> rules) =>
    const JsonEncoder.withIndent('  ').convert({
      'bluegate_routing_rules': 1,
      'rules': [for (final r in rules) r.toJson()],
    });

List<XrayRoutingRule>? importRoutingRules(String text) {
  try {
    final decoded = jsonDecode(text);
    final list = decoded is Map ? decoded['rules'] : decoded;
    if (list is! List) return null;
    final rules = [for (final e in list) ?XrayRoutingRule.fromJson(e)];
    if (rules.length != list.length || rules.length > 200) return null;
    for (final rule in rules) {
      if (validateRoutingRule(rule) != null) return null;
    }
    return rules;
  } on FormatException {
    return null;
  }
}

/// How profile lists are ordered.
enum ProfileSort { none, name, delay }

/// How a policy group picks its member (Patt-feature package 4):
/// Xray's balancer strategies, probed by its observatory so a dead
/// member fails over to a live one without reconnecting.
enum PolicyStrategy {
  leastPing('leastPing'),
  leastLoad('leastLoad'),
  random('random');

  const PolicyStrategy(this.wire);
  final String wire;

  static PolicyStrategy fromWire(Object? value) => values.firstWhere(
    (s) => s.wire == value,
    orElse: () => PolicyStrategy.leastPing,
  );
}

/// A user policy group: several personal profiles run as one
/// balancer outbound. Members are profile ids; the links are read
/// fresh at connect time, so edits and subscription updates apply.
class PolicyGroup {
  PolicyGroup({
    required this.id,
    required this.name,
    this.strategy = PolicyStrategy.leastPing,
    List<String>? profileIds,
  }) : profileIds = profileIds ?? [];

  final String id;
  String name;
  PolicyStrategy strategy;
  List<String> profileIds;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'strategy': strategy.wire,
    'profile_ids': profileIds,
  };

  static PolicyGroup? fromJson(Object? value) {
    if (value is! Map) return null;
    final id = value['id'], name = value['name'];
    if (id is! String || name is! String) return null;
    return PolicyGroup(
      id: id,
      name: name,
      strategy: PolicyStrategy.fromWire(value['strategy']),
      profileIds: [
        for (final e in _listOrEmpty(value['profile_ids']))
          if (e is String) e,
      ],
    );
  }
}

/// A user proxy chain: personal profiles in order; traffic enters
/// the first and exits the last, each hop dialing through the
/// previous one. Members are profile ids, read fresh at connect.
class ProxyChain {
  ProxyChain({required this.id, required this.name, List<String>? profileIds})
    : profileIds = profileIds ?? [];

  final String id;
  String name;
  List<String> profileIds;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'profile_ids': profileIds,
  };

  static ProxyChain? fromJson(Object? value) {
    if (value is! Map) return null;
    final id = value['id'], name = value['name'];
    if (id is! String || name is! String) return null;
    return ProxyChain(
      id: id,
      name: name,
      profileIds: [
        for (final e in _listOrEmpty(value['profile_ids']))
          if (e is String) e,
      ],
    );
  }
}

/// Whether [value] is a usable remote DNS entry: empty (the
/// defaults), an IP, a hostname, or an https:// DoH URL. Mirrors
/// xrayprofile.ValidateDNSServer in the Go core.

/// Fragment packets: `tlshello` or a packet range like `1-3`.
bool isValidFragmentPackets(String value) {
  final v = value.trim();
  if (v == 'tlshello') return true;
  final parts = v.split('-');
  if (parts.length != 2) return false;
  final lo = int.tryParse(parts[0].trim());
  final hi = int.tryParse(parts[1].trim());
  return lo != null && hi != null && lo >= 1 && hi >= lo && hi <= 100;
}

/// Fragment length/interval: `n` or `lo-hi` within [min]..[max].
bool isValidFragmentRange(String value, {required int min, required int max}) {
  final parts = value.trim().split('-');
  if (parts.length > 2) return false;
  final lo = int.tryParse(parts[0].trim());
  if (lo == null || lo < min || lo > max) return false;
  if (parts.length == 2) {
    final hi = int.tryParse(parts[1].trim());
    if (hi == null || hi < lo || hi > max) return false;
  }
  return true;
}

bool isValidRemoteDns(String value) {
  final v = value.trim();
  if (v.isEmpty) return true;
  if (v.length > 512 || v.contains(RegExp(r'\s'))) return false;
  if (v.contains('://')) {
    final uri = Uri.tryParse(v);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
  }
  if (InternetAddress.tryParse(v) != null) return true;
  return v
      .split('.')
      .every(
        (label) =>
            label.isNotEmpty &&
            label.length <= 63 &&
            !label.startsWith('-') &&
            !label.endsWith('-') &&
            RegExp(r'^[A-Za-z0-9-]+$').hasMatch(label),
      );
}

/// Masks a `host:port` server address for display: only the first
/// two and last two characters of the host stay visible
/// (`example.com:443` -> `ex***om:443`). Short hosts reveal nothing.
String maskServerAddress(String server) {
  var host = server.trim();
  var port = '';
  if (host.startsWith('[')) {
    final close = host.indexOf(']');
    if (close > 0) {
      port = host.substring(close + 1);
      host = host.substring(1, close);
    }
  } else {
    final colon = host.lastIndexOf(':');
    if (colon > 0 && int.tryParse(host.substring(colon + 1)) != null) {
      port = host.substring(colon);
      host = host.substring(0, colon);
    }
  }
  if (host.length <= 6) return '***$port';
  return '${host.substring(0, 2)}***${host.substring(host.length - 2)}$port';
}

/// One Xray profile: a share link the user added by hand or a
/// subscription brought in. The link is a secret; it is stored in the
/// app's private data folder and never shown in status surfaces.
@immutable
class XrayProfile {
  const XrayProfile({
    required this.id,
    required this.name,
    required this.link,
    required this.protocol,
    required this.server,
    this.subscriptionId,
  });

  final String id;
  final String name;
  final String link;

  /// vless, vmess, trojan, ss, socks, http, wireguard, or custom.
  final String protocol;

  /// host:port the profile connects to.
  final String server;

  /// The subscription it came from; null for a hand-added profile.
  final String? subscriptionId;

  /// The server as shown in the UI. License configs are masked
  /// (first two and last two characters of the host); the user's own
  /// profiles keep their full address.
  String get displayServer =>
      subscriptionId == XrayProfileStore.licenseSubscriptionId
      ? maskServerAddress(server)
      : server;

  XrayProfile copyWith({
    String? name,
    String? link,
    String? protocol,
    String? server,
  }) => XrayProfile(
    id: id,
    name: name ?? this.name,
    link: link ?? this.link,
    protocol: protocol ?? this.protocol,
    server: server ?? this.server,
    subscriptionId: subscriptionId,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'link': link,
    'protocol': protocol,
    'server': server,
    'subscription_id': subscriptionId,
  };

  static XrayProfile? fromJson(Object? j) {
    if (j is! Map<String, Object?>) return null;
    final id = j['id'], link = j['link'];
    if (id is! String || link is! String) return null;
    try {
      final parsed = parseProfileLink(link);
      return XrayProfile(
        id: id,
        name: j['name'] is String && (j['name'] as String).isNotEmpty
            ? j['name'] as String
            : parsed.name,
        link: link,
        protocol: parsed.protocol,
        server: parsed.server,
        subscriptionId: _strOrNull(j['subscription_id']),
      );
    } on FormatException {
      return null;
    }
  }
}

/// Usage and expiry a subscription provider reports in the
/// `subscription-userinfo` response header
/// (`upload=..; download=..; total=..; expire=..`, bytes and a Unix
/// expiry; total 0 or absent is unlimited, expire 0 is no expiry).
@immutable
class SubscriptionUserInfo {
  const SubscriptionUserInfo({
    this.upload = 0,
    this.download = 0,
    this.total = 0,
    this.expire = 0,
  });

  final int upload;
  final int download;
  final int total;

  /// Unix seconds; 0 means no expiry.
  final int expire;

  int get used => upload + download;

  /// Bytes left, or null when unlimited.
  int? get remaining => total > 0 ? (total - used).clamp(0, total) : null;

  DateTime? get expiry =>
      expire > 0 ? DateTime.fromMillisecondsSinceEpoch(expire * 1000) : null;

  bool expiredAt(DateTime now) =>
      expire > 0 && now.millisecondsSinceEpoch >= expire * 1000;

  Map<String, Object?> toJson() => {
    'upload': upload,
    'download': download,
    'total': total,
    'expire': expire,
  };

  static SubscriptionUserInfo? fromJson(Object? j) {
    if (j is! Map<String, Object?>) return null;
    int read(String key) =>
        j[key] is int && (j[key] as int) > 0 ? j[key] as int : 0;
    return SubscriptionUserInfo(
      upload: read('upload'),
      download: read('download'),
      total: read('total'),
      expire: read('expire'),
    );
  }

  /// Parses the header value; null when it carries nothing usable.
  static SubscriptionUserInfo? parseHeader(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final fields = <String, int>{};
    for (final part in value.split(';')) {
      final eq = part.indexOf('=');
      if (eq <= 0) continue;
      final n = int.tryParse(part.substring(eq + 1).trim());
      if (n != null && n >= 0) {
        fields[part.substring(0, eq).trim().toLowerCase()] = n;
      }
    }
    if (fields.isEmpty) return null;
    return SubscriptionUserInfo(
      upload: fields['upload'] ?? 0,
      download: fields['download'] ?? 0,
      total: fields['total'] ?? 0,
      expire: fields['expire'] ?? 0,
    );
  }
}

/// A subscription the user added: its profiles are replaced wholesale
/// on every update.
@immutable
class XraySubscription {
  const XraySubscription({
    required this.id,
    required this.name,
    required this.url,
    this.updatedAt,
    this.managed = false,
    this.enabled = true,
    this.autoUpdateHours,
    this.filterRegex = '',
    this.userAgent = '',
    this.headers = const {},
    this.autoTest = false,
    this.overrideAddress = '',
    this.overridePort = 0,
    this.userInfo,
  });

  final String id;
  final String name;
  final String url;
  final DateTime? updatedAt;

  /// The BlueGate license group: brought in by activation, refreshed
  /// from the shop, never edited or deleted by hand.
  final bool managed;

  /// Disabled subscriptions keep their profiles but never
  /// auto-update; a manual update still works.
  final bool enabled;

  /// This subscription's own auto-update interval in hours: null
  /// follows the global setting, 0 is off.
  final int? autoUpdateHours;

  /// Only profiles whose name matches stay after an update.
  final String filterRegex;

  /// Sent only to this subscription's URL; empty is the default.
  final String userAgent;

  /// Extra request headers, sent only to this subscription's URL
  /// (and dropped if it redirects to another origin).
  final Map<String, String> headers;

  /// Ping every profile right after a successful update.
  final bool autoTest;

  /// Rewrites every brought-in profile's server address/port.
  /// Empty/0 keeps what the provider sent.
  final String overrideAddress;
  final int overridePort;

  /// Last usage/expiry the provider reported, when it sends any.
  final SubscriptionUserInfo? userInfo;

  bool get hasOverride => overrideAddress.isNotEmpty || overridePort > 0;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'url': url,
    'updated_at': updatedAt?.toIso8601String(),
    'managed': managed,
    'enabled': enabled,
    'auto_update_hours': autoUpdateHours,
    'filter_regex': filterRegex,
    'user_agent': userAgent,
    'headers': headers,
    'auto_test': autoTest,
    'override_address': overrideAddress,
    'override_port': overridePort,
    'user_info': userInfo?.toJson(),
  };

  static XraySubscription? fromJson(Object? j) {
    if (j is! Map<String, Object?>) return null;
    final id = j['id'], url = j['url'];
    if (id is! String || url is! String) return null;
    final rawHeaders = j['headers'];
    final hours = j['auto_update_hours'];
    final port = j['override_port'];
    return XraySubscription(
      id: id,
      name: j['name'] is String && (j['name'] as String).isNotEmpty
          ? j['name'] as String
          : url,
      url: url,
      updatedAt: DateTime.tryParse('${j['updated_at']}'),
      managed: j['managed'] == true,
      enabled: j['enabled'] != false,
      autoUpdateHours: hours is int && hours >= 0 ? hours : null,
      filterRegex: _strOrNull(j['filter_regex']) ?? '',
      userAgent: _strOrNull(j['user_agent']) ?? '',
      headers: rawHeaders is Map<String, Object?>
          ? {
              for (final e in rawHeaders.entries)
                if (e.value is String) e.key: e.value as String,
            }
          : const {},
      autoTest: j['auto_test'] == true,
      overrideAddress: _strOrNull(j['override_address']) ?? '',
      overridePort: port is int && port > 0 && port <= 65535 ? port : 0,
      userInfo: SubscriptionUserInfo.fromJson(j['user_info']),
    );
  }

  XraySubscription copyWith({
    String? name,
    DateTime? updatedAt,
    bool? enabled,
    int? autoUpdateHours,
    bool clearAutoUpdateHours = false,
    String? filterRegex,
    String? userAgent,
    Map<String, String>? headers,
    bool? autoTest,
    String? overrideAddress,
    int? overridePort,
    SubscriptionUserInfo? userInfo,
    bool clearUserInfo = false,
  }) => XraySubscription(
    id: id,
    name: name ?? this.name,
    url: url,
    updatedAt: updatedAt ?? this.updatedAt,
    managed: managed,
    enabled: enabled ?? this.enabled,
    autoUpdateHours: clearAutoUpdateHours
        ? null
        : (autoUpdateHours ?? this.autoUpdateHours),
    filterRegex: filterRegex ?? this.filterRegex,
    userAgent: userAgent ?? this.userAgent,
    headers: headers ?? this.headers,
    autoTest: autoTest ?? this.autoTest,
    overrideAddress: overrideAddress ?? this.overrideAddress,
    overridePort: overridePort ?? this.overridePort,
    userInfo: clearUserInfo ? null : (userInfo ?? this.userInfo),
  );
}

/// Headers a subscription may not set: they belong to the HTTP
/// layer, and a spoofed Host would send the request elsewhere.
const _blockedSubscriptionHeaders = {
  'host',
  'content-length',
  'connection',
  'transfer-encoding',
};

/// Parses the settings dialog's header lines (`Name: value`, one
/// per line). Throws [FormatException] on a malformed or blocked
/// header; blank lines are skipped.
Map<String, String> parseSubscriptionHeaders(String text) {
  final headers = <String, String>{};
  for (final raw in text.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty) continue;
    final colon = line.indexOf(':');
    final name = colon > 0 ? line.substring(0, colon).trim() : '';
    final value = colon > 0 ? line.substring(colon + 1).trim() : '';
    if (name.isEmpty ||
        !RegExp(r"^[A-Za-z0-9!#$%&'*+.^_`|~-]+$").hasMatch(name) ||
        value.contains('\r') ||
        _blockedSubscriptionHeaders.contains(name.toLowerCase())) {
      throw FormatException('bad subscription header: $line');
    }
    headers[name] = value;
  }
  return headers;
}

/// Rewrites [link]'s server address and/or port (the subscription
/// override). Custom JSON profiles are left untouched; a link that
/// cannot be rewritten comes back as it was.
String applySubscriptionOverride(String link, String address, int port) {
  if (address.isEmpty && port <= 0) return link;
  final cut = link.indexOf('://');
  if (cut <= 0) return link;
  final scheme = link.substring(0, cut).toLowerCase();
  try {
    if (scheme == 'vmess') {
      final hash = link.indexOf('#');
      final body = link.substring(cut + 3, hash >= 0 ? hash : null);
      final decoded = jsonDecode(utf8.decode(_decodeBase64Loose(body)));
      if (decoded is! Map<String, Object?>) return link;
      if (address.isNotEmpty) decoded['add'] = address;
      if (port > 0) decoded['port'] = '$port';
      final encoded = base64.encode(utf8.encode(jsonEncode(decoded)));
      return 'vmess://$encoded${hash >= 0 ? link.substring(hash) : ''}';
    }
    if (scheme == 'custom') return link;
    if (scheme == 'ss' && !link.substring(cut + 3).contains('@')) {
      // Legacy ss://base64(method:password@host:port).
      final hash = link.indexOf('#');
      final body = link.substring(cut + 3, hash >= 0 ? hash : null);
      final decoded = utf8.decode(_decodeBase64Loose(body));
      final at = decoded.lastIndexOf('@');
      if (at <= 0) return link;
      final uri = Uri.tryParse('ss://${decoded.substring(at + 1)}');
      if (uri == null || uri.host.isEmpty) return link;
      final host = address.isEmpty ? uri.host : address;
      final newPort = port > 0 ? port : uri.port;
      final rebuilt =
          '${decoded.substring(0, at + 1)}${_hostPort(host, newPort)}';
      return 'ss://${base64.encode(utf8.encode(rebuilt))}'
          '${hash >= 0 ? link.substring(hash) : ''}';
    }
    final uri = Uri.tryParse(link);
    if (uri == null || uri.host.isEmpty) return link;
    return uri
        .replace(
          host: address.isEmpty ? uri.host : address,
          port: port > 0 ? port : (uri.hasPort ? uri.port : null),
        )
        .toString();
  } on FormatException {
    return link;
  }
}

String _hostPort(String host, int port) =>
    host.contains(':') && !host.startsWith('[')
    ? '[$host]:$port'
    : '$host:$port';

/// What [parseProfileLink] reads out of a share link.
typedef ParsedProfile = ({String name, String protocol, String server});

const profileSchemes = {
  'vless',
  'vmess',
  'trojan',
  'ss',
  'socks',
  'http',
  'wireguard',
  'custom',
};

/// Reads the name, protocol, and server out of a share link, rejecting
/// anything the Xray engine could not use (the Go parser in
/// core/internal/xrayprofile is the authority at connect time; this is
/// the same shape check for the list). Throws [FormatException].
ParsedProfile parseProfileLink(String raw) {
  final link = raw.trim();
  final cut = link.indexOf('://');
  if (cut <= 0) throw const FormatException('not a profile link');
  final scheme = link.substring(0, cut).toLowerCase();
  if (!profileSchemes.contains(scheme)) {
    throw FormatException('unsupported scheme $scheme');
  }
  return switch (scheme) {
    'vmess' => _parseVmess(link),
    'ss' => _parseShadowsocks(link),
    'custom' => _parseCustomLink(link),
    'socks' || 'http' => _parseProxyLink(link, scheme),
    _ => _parseUrlLink(link, scheme),
  };
}

ParsedProfile _parseUrlLink(String link, String scheme) {
  final uri = Uri.tryParse(link);
  if (uri == null || uri.host.isEmpty || uri.userInfo.isEmpty) {
    throw const FormatException('missing server or credentials');
  }
  final port = uri.hasPort ? uri.port : 443;
  _checkPort(port);
  final name = _fragmentName(uri);
  return (
    name: name.isEmpty ? uri.host : name,
    protocol: scheme,
    server: '${uri.host}:$port',
  );
}

ParsedProfile _parseProxyLink(String link, String scheme) {
  final uri = Uri.tryParse(link);
  if (uri == null || uri.host.isEmpty) {
    throw const FormatException('missing server');
  }
  final port = uri.hasPort ? uri.port : (scheme == 'socks' ? 1080 : 8080);
  _checkPort(port);
  final name = _fragmentName(uri);
  return (
    name: name.isEmpty ? uri.host : name,
    protocol: scheme,
    server: '${uri.host}:$port',
  );
}

ParsedProfile _parseCustomLink(String link) {
  final fields = parseProfileFields(link);
  return (
    name: fields.name.isEmpty ? 'Custom' : fields.name,
    protocol: 'custom',
    server: customServerLabel(fields.customJson),
  );
}

ParsedProfile _parseVmess(String link) {
  final body = link.substring('vmess://'.length).split('#').first;
  final Object? decoded;
  try {
    decoded = jsonDecode(utf8.decode(_decodeBase64Loose(body)));
  } on FormatException {
    throw const FormatException('vmess payload is not base64 JSON');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('vmess payload is not an object');
  }
  final host = '${decoded['add'] ?? ''}'.trim();
  final id = '${decoded['id'] ?? ''}'.trim();
  final port = int.tryParse('${decoded['port'] ?? ''}') ?? 0;
  if (host.isEmpty || id.isEmpty) {
    throw const FormatException('vmess missing server or id');
  }
  _checkPort(port);
  final ps = '${decoded['ps'] ?? ''}'.trim();
  return (
    name: ps.isEmpty ? host : ps,
    protocol: 'vmess',
    server: '$host:$port',
  );
}

ParsedProfile _parseShadowsocks(String link) {
  var rest = link.substring('ss://'.length);
  var name = '';
  final hash = rest.indexOf('#');
  if (hash >= 0) {
    name = Uri.decodeComponent(rest.substring(hash + 1)).trim();
    rest = rest.substring(0, hash);
  }
  rest = rest.split('?').first;
  String hostPort;
  if (rest.contains('@')) {
    // SIP002: ss://userinfo@host:port (userinfo may be base64).
    final at = rest.lastIndexOf('@');
    if (at == 0) throw const FormatException('ss missing credentials');
    hostPort = rest.substring(at + 1);
  } else {
    // Legacy: ss://base64(method:password@host:port).
    final String decoded;
    try {
      decoded = utf8.decode(_decodeBase64Loose(rest));
    } on FormatException {
      throw const FormatException('ss payload is not base64');
    }
    final at = decoded.lastIndexOf('@');
    if (at <= 0) throw const FormatException('ss missing server');
    hostPort = decoded.substring(at + 1);
  }
  final uri = Uri.tryParse('ss://$hostPort');
  if (uri == null || uri.host.isEmpty || !uri.hasPort) {
    throw const FormatException('ss missing server or port');
  }
  _checkPort(uri.port);
  return (
    name: name.isEmpty ? uri.host : name,
    protocol: 'ss',
    server: '${uri.host}:${uri.port}',
  );
}

void _checkPort(int port) {
  if (port < 1 || port > 65535) {
    throw const FormatException('bad port');
  }
}

String _fragmentName(Uri uri) {
  if (uri.fragment.isEmpty) return '';
  try {
    return Uri.decodeComponent(uri.fragment).trim();
  } on FormatException {
    return uri.fragment.trim();
  }
}

/// Base64 as subscriptions and links carry it: standard or URL-safe,
/// padded or not, possibly wrapped in whitespace.
List<int> _decodeBase64Loose(String text) {
  var s = text.replaceAll(RegExp(r'\s+'), '');
  s = s.replaceAll('-', '+').replaceAll('_', '/');
  while (s.length % 4 != 0) {
    s += '=';
  }
  return base64.decode(s);
}

/// Decodes a subscription body the way the Go parser does: base64
/// (when it holds no links) or plain share links, one per line; blank
/// lines and comments are skipped. Returns the valid links and how
/// many lines were not usable profiles.
({List<String> links, int bad}) decodeSubscriptionBody(String body) {
  var text = body.trim();
  if (text.isEmpty) return (links: const [], bad: 0);
  if (!text.contains('://')) {
    try {
      text = utf8.decode(_decodeBase64Loose(text));
    } on FormatException {
      return (links: const [], bad: 1);
    }
  }
  final links = <String>[];
  var bad = 0;
  for (final raw in text.split('\n')) {
    final line = raw.trim();
    if (line.isEmpty || line.startsWith('#') || line.startsWith('//')) {
      continue;
    }
    try {
      parseProfileLink(line);
      links.add(line);
    } on FormatException {
      bad++;
    }
  }
  return (links: links, bad: bad);
}

/// One subscription fetch: the URL plus that subscription's own
/// User-Agent and headers (never sent anywhere else).
typedef SubscriptionRequest = ({
  Uri url,
  String userAgent,
  Map<String, String> headers,
});

/// What a subscription fetch brought back: the body and the
/// response headers (lower-cased names), for `subscription-userinfo`.
typedef SubscriptionResponse = ({String body, Map<String, String> headers});

/// Fetches a subscription; injectable for tests.
typedef SubscriptionFetcher = Future<SubscriptionResponse> Function(
  SubscriptionRequest request,
);

void _checkSubscriptionUrl(Uri url) {
  if (url.scheme != 'https' && url.scheme != 'http') {
    throw const FormatException('subscription URL must be http or https');
  }
  final host = url.host.toLowerCase();
  if (host.isEmpty ||
      host == 'localhost' ||
      host.endsWith('.local') ||
      (InternetAddress.tryParse(host) != null &&
          !isPublicInternetAddress(host))) {
    throw const FormatException('subscription URL host is not public');
  }
}

Future<SubscriptionResponse> _fetchHttps(SubscriptionRequest request) async {
  var url = request.url;
  _checkSubscriptionUrl(url);
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..userAgent = request.userAgent.isEmpty
        ? 'BlueGate VPN'
        : request.userAgent;
  try {
    // Redirects are followed by hand so the subscription's custom
    // headers only ever go to its own origin: a redirect elsewhere
    // drops them.
    for (var hop = 0; hop <= 5; hop++) {
      final req = await client.getUrl(url);
      req.followRedirects = false;
      if (url.origin == request.url.origin) {
        request.headers.forEach(req.headers.set);
      }
      final response = await req.close().timeout(const Duration(seconds: 20));
      if (response.isRedirect) {
        final location = response.headers.value(HttpHeaders.locationHeader);
        await response.drain<void>();
        if (location == null || hop == 5) {
          throw HttpException('subscription redirect failed', uri: url);
        }
        final next = url.resolve(location);
        if (url.scheme == 'https' && next.scheme != 'https') {
          throw const FormatException('subscription redirect downgrades https');
        }
        url = next;
        _checkSubscriptionUrl(url);
        continue;
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        await response.drain<void>();
        throw HttpException('HTTP ${response.statusCode}', uri: url);
      }
      final bytes = <int>[];
      await for (final chunk in response) {
        bytes.addAll(chunk);
        if (bytes.length > 2 * 1024 * 1024) {
          throw const HttpException('subscription too large');
        }
      }
      final headers = <String, String>{};
      response.headers.forEach((name, values) {
        headers[name.toLowerCase()] = values.join(', ');
      });
      return (body: utf8.decode(bytes, allowMalformed: true), headers: headers);
    }
    throw HttpException('subscription redirect failed', uri: url);
  } finally {
    client.close(force: true);
  }
}

/// What a clipboard (or QR) text turned out to be, for the one
/// import action: a subscription URL to fetch, config links to add,
/// nothing, or something this app cannot use.
enum ClipboardImportKind { subscription, profiles, empty, incompatible }

/// The classified import: [url] for a subscription, [links] for
/// profiles (already shape-checked), [bad] lines that were not
/// usable profiles.
typedef ClipboardImport = ({
  ClipboardImportKind kind,
  String? url,
  List<String> links,
  int bad,
});

/// Sorts clipboard text into a subscription URL, config links
/// (plain, several at once, or one base64 blob), or neither. A lone
/// http(s) URL is a subscription; links mixed into other text are
/// still picked out.
ClipboardImport classifyClipboardImport(String? raw) {
  final text = (raw ?? '').trim();
  if (text.isEmpty) {
    return (
      kind: ClipboardImportKind.empty,
      url: null,
      links: const [],
      bad: 0,
    );
  }
  if (!text.contains(RegExp(r'\s'))) {
    final uri = Uri.tryParse(text);
    if (uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty &&
        uri.userInfo.isEmpty &&
        // An unauthenticated HTTP proxy profile (host:port, no
        // path/query; the fragment is its name) is a profile, not
        // a subscription (audit important 11).
        !(uri.hasPort &&
            (uri.path.isEmpty || uri.path == '/') &&
            !uri.hasQuery)) {
      return (
        kind: ClipboardImportKind.subscription,
        url: text,
        links: const [],
        bad: 0,
      );
    }
  }
  // Plain links, one per line or loose in the text.
  final links = <String>[];
  var bad = 0;
  for (final token in text.split(RegExp(r'\s+'))) {
    final line = token.trim();
    if (line.isEmpty || line.startsWith('#') || line.startsWith('//')) {
      continue;
    }
    try {
      parseProfileLink(line);
      links.add(line);
    } on FormatException {
      bad++;
    }
  }
  if (links.isNotEmpty) {
    return (
      kind: ClipboardImportKind.profiles,
      url: null,
      links: links,
      bad: bad,
    );
  }
  // One base64 blob holding the links, as subscriptions carry them.
  final decoded = decodeSubscriptionBody(text);
  if (decoded.links.isNotEmpty) {
    return (
      kind: ClipboardImportKind.profiles,
      url: null,
      links: decoded.links,
      bad: decoded.bad,
    );
  }
  return (
    kind: ClipboardImportKind.incompatible,
    url: null,
    links: const [],
    bad: bad,
  );
}

/// Parses DNS host lines, one `domain = ip` per line. Null when a
/// line is unusable, mirroring ValidateDNSHosts in the Go core.
Map<String, String>? parseDnsHosts(String text) {
  final hosts = <String, String>{};
  for (final line in text.split('\n')) {
    final t = line.trim();
    if (t.isEmpty) continue;
    final parts = t.split('=');
    if (parts.length != 2) return null;
    final domain = parts[0].trim();
    final ip = parts[1].trim();
    if (domain.contains('://') || !isValidRemoteDns(domain) || domain.isEmpty) {
      return null;
    }
    if (InternetAddress.tryParse(ip) == null) return null;
    hosts[domain] = ip;
  }
  return hosts.length > 200 ? null : hosts;
}

/// The profiles, subscriptions, selection, and engine mode, kept in
/// `xray-profiles.json` in the data folder beside the core's files
/// (owner-only where the platform has file modes: links are secrets).

/// A profile backup (package 9): the user's own profiles,
/// subscriptions, groups, chains and settings as one JSON document
/// they can keep or move to another device. The BlueGate license
/// (code, token, configs) is never part of it: export filters it
/// out and import refuses it, so a backup file can never carry or
/// restore someone else's license. The links inside are still
/// secrets, like the saved profiles file itself.
class ProfileBackup {
  const ProfileBackup({
    required this.profiles,
    required this.subscriptions,
    required this.settings,
    required this.invalid,
  });

  final List<XrayProfile> profiles;
  final List<XraySubscription> subscriptions;

  /// Routing/DNS/core settings plus policy groups and proxy chains
  /// (their member ids refer to [profiles] by the backup's ids).
  final Map<String, Object?> settings;

  /// Entries dropped while parsing (broken links, license entries,
  /// non-http subscription URLs).
  final int invalid;

  int get groupCount => _listOrEmpty(settings['policy_groups']).length;
  int get chainCount => _listOrEmpty(settings['proxy_chains']).length;

  static const kind = 'bluegate-profile-backup';
  static const maxBytes = 10 * 1024 * 1024;

  /// Parses and validates a backup document. Throws
  /// [FormatException] when it is not one at all; broken entries
  /// inside are dropped and counted in [invalid].
  static ProfileBackup parse(String text) {
    if (text.length > maxBytes) {
      throw const FormatException('backup too large');
    }
    final j = jsonDecode(text);
    if (j is! Map<String, Object?> || j['kind'] != kind) {
      throw const FormatException('not a BlueGate profile backup');
    }
    final version = j['version'];
    if (version is! int || version < 1 || version > 1) {
      throw const FormatException('unsupported backup version');
    }
    var invalid = 0;
    final rawProfiles = j['profiles'];
    final rawSubs = j['subscriptions'];
    if (rawProfiles is! List || rawSubs is! List) {
      throw const FormatException('backup is missing its lists');
    }
    if (rawProfiles.length > 5000 || rawSubs.length > 500) {
      throw const FormatException('backup has too many entries');
    }
    final profiles = <XrayProfile>[];
    for (final e in rawProfiles) {
      final profile = XrayProfile.fromJson(e);
      if (profile == null ||
          profile.subscriptionId == XrayProfileStore.licenseSubscriptionId) {
        invalid++;
      } else {
        profiles.add(profile);
      }
    }
    final subscriptions = <XraySubscription>[];
    for (final e in rawSubs) {
      final sub = XraySubscription.fromJson(e);
      final uri = sub == null ? null : Uri.tryParse(sub.url);
      if (sub == null ||
          sub.id == XrayProfileStore.licenseSubscriptionId ||
          uri == null ||
          (uri.scheme != 'http' && uri.scheme != 'https') ||
          uri.host.isEmpty) {
        invalid++;
      } else {
        subscriptions.add(sub);
      }
    }
    final settings = j['settings'];
    return ProfileBackup(
      profiles: profiles,
      subscriptions: subscriptions,
      settings: settings is Map<String, Object?> ? settings : const {},
      invalid: invalid,
    );
  }
}

class XrayProfileStore extends ChangeNotifier {
  XrayProfileStore({
    this.file,
    SubscriptionFetcher? fetcher,
    LicenseKeyWrapper? keyWrapper,
  }) : _fetcher = fetcher ?? _fetchHttps,
       _sealer = LicenseSealer(
         keyWrapper ?? platformLicenseKeyWrapper(file?.parent.path ?? '.'),
       );

  final File? file;
  final SubscriptionFetcher _fetcher;
  final LicenseSealer _sealer;

  /// A sealed license section that could not be opened (key gone or
  /// tampered): kept verbatim on save so a later fix can still open
  /// it, never silently dropped or rewritten as plaintext.
  Map<String, Object?>? _lockedLicenseBlob;
  bool get licenseLocked => _lockedLicenseBlob != null;

  /// The last sealed license section known on disk. A save whose
  /// sealing fails (platform key channel not ready yet) keeps this
  /// verbatim instead of dropping the license from the file, which
  /// used to log the user out on the next start.
  Map<String, Object?>? _lastSealedLicense;

  /// The last save failure, reported by [flushSaves]. Keeping it
  /// here lets the save chain itself stay alive after an Error
  /// (the key wrapper throws StateError, not Exception).
  Object? _lastSaveError;

  /// License refresh backoff (package 7): transient failures push
  /// the next automatic refresh out; manual refresh ignores it.
  int licenseRefreshFailures = 0;
  DateTime? licenseRefreshNotBefore;

  List<XrayProfile> profiles = [];
  List<XraySubscription> subscriptions = [];
  String? selectedId;

  /// User policy groups (personal profiles) and the selected one;
  /// [licensePolicyGroupId] selects the virtual BlueGate group over
  /// all license configs. Selecting a single profile clears it.
  List<PolicyGroup> policyGroups = [];
  String? selectedGroupId;

  /// User proxy chains (personal profiles, ordered); selecting one
  /// clears the policy-group selection and vice versa.
  List<ProxyChain> proxyChains = [];
  String? selectedChainId;
  static const licensePolicyGroupId = 'license-policy';
  bool licensePolicyEnabled = false;
  PolicyStrategy licensePolicyStrategy = PolicyStrategy.leastPing;

  /// License profile ids with SNI Spoofing (Decoy222) switched on.
  /// Persisted only inside the sealed license section; the derived
  /// variant link itself is never stored anywhere.
  Set<String> decoy222EnabledIds = {};

  bool decoy222EligibleProfile(XrayProfile profile) =>
      profile.subscriptionId == licenseSubscriptionId &&
      decoy222Eligible(profile.link);

  bool decoy222Enabled(XrayProfile profile) =>
      canDecoy &&
      decoy222EnabledIds.contains(profile.id) &&
      decoy222EligibleProfile(profile);

  void setDecoy222(XrayProfile profile, bool enabled) {
    if (!decoy222EligibleProfile(profile)) return;
    // Package 3: a plan without Decoy access cannot switch it on;
    // switching off always works.
    if (enabled && !canDecoy) return;
    final changed = enabled
        ? decoy222EnabledIds.add(profile.id)
        : decoy222EnabledIds.remove(profile.id);
    if (changed) _changed();
  }

  /// The internal Decoy222 variant for [profile] when switched on,
  /// else null. Never shown or copied.
  String? decoy222VariantFor(XrayProfile profile) =>
      decoy222Enabled(profile) ? decoy222Variant(profile.link) : null;

  /// Transient Decoy222 connection state for status surfaces:
  /// whether the running connection is the decoy variant, whether
  /// it fell back to the normal config, and a notice code
  /// ('unsupported', 'windows-admin', 'fallback') for the UI.
  bool decoy222Active = false;
  bool decoy222FellBack = false;
  String decoy222Notice = '';

  void noteDecoy222State({bool? active, bool? fellBack, String? notice}) {
    if (active != null) decoy222Active = active;
    if (fellBack != null) decoy222FellBack = fellBack;
    if (notice != null) decoy222Notice = notice;
    notifyListeners();
  }

  void _pruneDecoy222() {
    decoy222EnabledIds.removeWhere(
      (id) => !profiles.any((p) => p.id == id && decoy222EligibleProfile(p)),
    );
  }

  /// The active policy group's member profiles and strategy, or
  /// null when a single profile is selected / the group has fewer
  /// than two live members.
  ({List<XrayProfile> members, PolicyStrategy strategy})?
  get activePolicyGroup {
    if (selectedGroupId == licensePolicyGroupId) {
      if (!licensePolicyEnabled) return null;
      final members = profiles
          .where((p) => p.subscriptionId == licenseSubscriptionId)
          .toList();
      return members.length >= 2
          ? (members: members, strategy: licensePolicyStrategy)
          : null;
    }
    final group = policyGroups
        .where((g) => g.id == selectedGroupId)
        .firstOrNull;
    if (group == null) return null;
    final byId = {for (final p in profiles) p.id: p};
    final members = [
      for (final id in group.profileIds)
        if (byId[id] != null &&
            byId[id]!.subscriptionId != licenseSubscriptionId &&
            !isSubscriptionDisabled(byId[id]!.subscriptionId))
          byId[id]!,
    ];
    return members.length >= 2
        ? (members: members, strategy: group.strategy)
        : null;
  }

  /// The active chain's members in order, or null when no chain is
  /// selected / fewer than two members are still alive.
  List<XrayProfile>? get activeChain {
    final chain = proxyChains.where((c) => c.id == selectedChainId).firstOrNull;
    if (chain == null) return null;
    final byId = {for (final p in profiles) p.id: p};
    final members = [
      for (final id in chain.profileIds)
        if (byId[id] != null &&
            byId[id]!.subscriptionId != licenseSubscriptionId &&
            !isSubscriptionDisabled(byId[id]!.subscriptionId))
          byId[id]!,
    ];
    return members.length >= 2 ? members : null;
  }

  List<String> _personalIds(List<String> profileIds) {
    final personal = profiles
        .where((p) => p.subscriptionId != licenseSubscriptionId)
        .map((p) => p.id)
        .toSet();
    return profileIds.where(personal.contains).toList();
  }

  /// Creates a proxy chain over personal profiles, in the given
  /// order; needs 2+. The same profile may appear twice.
  ProxyChain addProxyChain(String name, List<String> profileIds) {
    final members = _personalIds(profileIds);
    if (members.length < 2) {
      throw const FormatException('proxy chain needs 2 profiles');
    }
    final chain = ProxyChain(
      id: _newId(),
      name: name.trim().isEmpty ? 'Proxy chain' : name.trim(),
      profileIds: members,
    );
    proxyChains.add(chain);
    _changed();
    return chain;
  }

  /// Edits a chain's name and ordered members; needs 2+.
  void updateProxyChain(String id, String name, List<String> profileIds) {
    final members = _personalIds(profileIds);
    if (members.length < 2) {
      throw const FormatException('proxy chain needs 2 profiles');
    }
    for (final chain in proxyChains) {
      if (chain.id == id) {
        chain.name = name.trim().isEmpty ? chain.name : name.trim();
        chain.profileIds = members;
      }
    }
    _changed();
  }

  void deleteProxyChain(String id) {
    proxyChains.removeWhere((c) => c.id == id);
    if (selectedChainId == id) selectedChainId = null;
    _changed();
  }

  /// Selects a proxy chain for connecting; the last member (the
  /// exit) becomes the status/fallback profile.
  void selectProxyChain(String id) {
    selectedChainId = id;
    selectedGroupId = null;
    final active = activeChain;
    if (active != null) selectedId = active.last.id;
    _changed();
  }

  /// Creates a policy group over personal profiles; needs 2+.
  PolicyGroup addPolicyGroup(
    String name,
    PolicyStrategy strategy,
    List<String> profileIds,
  ) {
    final personal = profiles
        .where((p) => p.subscriptionId != licenseSubscriptionId)
        .map((p) => p.id)
        .toSet();
    final members = profileIds.where(personal.contains).toSet().toList();
    if (members.length < 2) {
      throw const FormatException('policy group needs 2 profiles');
    }
    final group = PolicyGroup(
      id: _newId(),
      name: name.trim().isEmpty ? 'Policy group' : name.trim(),
      strategy: strategy,
      profileIds: members,
    );
    policyGroups.add(group);
    _changed();
    return group;
  }

  void deletePolicyGroup(String id) {
    policyGroups.removeWhere((g) => g.id == id);
    if (selectedGroupId == id) selectedGroupId = null;
    _changed();
  }

  /// Selects a policy group (or the license group) for connecting;
  /// the first member becomes the status/fallback profile.
  void selectPolicyGroup(String id) {
    selectedGroupId = id;
    selectedChainId = null;
    final active = activePolicyGroup;
    if (active != null) selectedId = active.members.first.id;
    _changed();
  }

  void setLicensePolicy({bool? enabled, PolicyStrategy? strategy}) {
    if (enabled != null) licensePolicyEnabled = enabled;
    if (strategy != null) licensePolicyStrategy = strategy;
    if (licensePolicyEnabled) {
      selectedGroupId = licensePolicyGroupId;
      selectedChainId = null;
      final active = activePolicyGroup;
      if (active != null) selectedId = active.members.first.id;
    } else if (selectedGroupId == licensePolicyGroupId) {
      selectedGroupId = null;
    }
    _changed();
  }

  /// Whether [subscriptionId] is a personal subscription the user
  /// disabled: its profiles stay listed but cannot connect, alone
  /// or as group/chain members (audit minor 5).
  bool isSubscriptionDisabled(String? subscriptionId) =>
      subscriptionId != null &&
      subscriptionId != licenseSubscriptionId &&
      subscriptions.any((s) => s.id == subscriptionId && !s.enabled);

  void _prunePolicyGroups() {
    final alive = profiles.map((p) => p.id).toSet();
    for (final group in policyGroups) {
      group.profileIds.removeWhere((id) => !alive.contains(id));
    }
    for (final chain in proxyChains) {
      chain.profileIds.removeWhere((id) => !alive.contains(id));
    }
  }

  EngineMode mode = EngineMode.xray;

  /// The Xray settings (package 6), persisted with the profiles.
  XrayRouting routing = XrayRouting.global;

  /// User routing rules, tried in order before the preset mode.
  List<XrayRoutingRule> routingRules = [];
  String remoteDns = '';
  String directDns = '';
  String bootstrapDns = '';
  Map<String, String> dnsHosts = {};
  String dnsQueryStrategy = '';
  bool dnsParallel = false;
  bool dnsServeStale = false;
  bool sniffing = true;
  bool mux = false;

  /// Core settings (package 8). Defaults keep the previous
  /// behaviour: fragment off, mux core defaults, sniffing
  /// http/tls/quic, warning log, AsIs domain strategy.
  bool fragment = false;
  String fragmentPackets = 'tlshello';
  String fragmentLength = '100-200';
  String fragmentInterval = '10-20';
  int fragmentMaxSplit = 0;
  int muxConcurrency = 0;
  int muxXudpConcurrency = 0;
  String muxXudpProxyUdp443 = '';
  List<String> sniffDestOverride = ['http', 'tls', 'quic'];
  bool sniffRouteOnly = false;
  String coreLogLevel = '';
  String domainStrategy = '';
  ProfileSort sort = ProfileSort.none;

  static const defaultSubAutoUpdateHours = 6;
  static const defaultLicenseAutoRefreshHours = 6;

  /// Subscription auto-update interval in hours; 0 is off. A
  /// subscription's own interval overrides this default.
  int subAutoUpdateHours = defaultSubAutoUpdateHours;

  /// BlueGate license auto-refresh interval in hours; -1 is off,
  /// 0 refreshes on every app start / profiles open.
  int licenseAutoRefreshHours = defaultLicenseAutoRefreshHours;

  /// Ping the license configs right after a successful refresh.
  bool licenseAutoTest = false;

  /// The settings as the engines take them (desktop API fields and
  /// the Android options JSON share these names).
  Map<String, Object?> get engineOptions => {
    'routing': routing.wire,
    'routing_rules': [for (final r in routingRules) r.toJson()],
    'remote_dns': remoteDns,
    'direct_dns': directDns,
    'bootstrap_dns': bootstrapDns,
    'dns_hosts': dnsHosts,
    'dns_query_strategy': dnsQueryStrategy,
    'dns_parallel': dnsParallel,
    'dns_serve_stale': dnsServeStale,
    'sniffing': sniffing,
    'mux': mux,
    'fragment': fragment,
    'fragment_packets': fragmentPackets,
    'fragment_length': fragmentLength,
    'fragment_interval': fragmentInterval,
    'fragment_max_split': fragmentMaxSplit,
    'mux_concurrency': muxConcurrency,
    'mux_xudp_concurrency': muxXudpConcurrency,
    'mux_xudp_proxy_udp443': muxXudpProxyUdp443,
    'sniff_dest_override': sniffDestOverride,
    'sniff_route_only': sniffRouteOnly,
    'log_level': coreLogLevel,
    'domain_strategy': domainStrategy,
    // Policy group members travel as links; the engines run them
    // as a balancer. Empty list clears a stored group on desktop.
    'policy_links': [
      if (activeChain == null && activePolicyGroup != null)
        for (final p in activePolicyGroup!.members) p.link,
    ],
    'policy_strategy': activePolicyGroup?.strategy.wire ?? '',
    // Chain members in order (first in, last out); empty clears a
    // stored chain on desktop.
    'chain_links': [
      if (activeChain != null)
        for (final p in activeChain!) p.link,
    ],
  };

  String get engineOptionsJson => jsonEncode(engineOptions);

  /// Engine options for one connect attempt. A Decoy222 attempt is
  /// a single config with the global fragment off (fragmenting
  /// would split the ClientHello the decoy rides on); policy-group
  /// and chain links are cleared so they cannot take over.
  Map<String, Object?> engineOptionsFor({required bool decoy}) => decoy
      ? {
          ...engineOptions,
          'fragment': false,
          'policy_links': const <String>[],
          'policy_strategy': '',
          'chain_links': const <String>[],
        }
      : engineOptions;

  /// Every persisted setting as one map: the saved file and a
  /// profile backup share this shape.
  Map<String, Object?> get settingsJson => {
    'routing': routing.wire,
    'routing_rules': [for (final r in routingRules) r.toJson()],
    'remote_dns': remoteDns,
    'direct_dns': directDns,
    'bootstrap_dns': bootstrapDns,
    'dns_hosts': dnsHosts,
    'dns_query_strategy': dnsQueryStrategy,
    'dns_parallel': dnsParallel,
    'dns_serve_stale': dnsServeStale,
    'sniffing': sniffing,
    'mux': mux,
    'fragment': fragment,
    'fragment_packets': fragmentPackets,
    'fragment_length': fragmentLength,
    'fragment_interval': fragmentInterval,
    'fragment_max_split': fragmentMaxSplit,
    'mux_concurrency': muxConcurrency,
    'mux_xudp_concurrency': muxXudpConcurrency,
    'mux_xudp_proxy_udp443': muxXudpProxyUdp443,
    'sniff_dest_override': sniffDestOverride,
    'sniff_route_only': sniffRouteOnly,
    'log_level': coreLogLevel,
    'domain_strategy': domainStrategy,
    'sort': sort.name,
    'sub_auto_update_hours': subAutoUpdateHours,
    'license_auto_refresh_hours': licenseAutoRefreshHours,
    // Marks settings written after the 6-hour defaults landed, so
    // an explicit off/every-open choice is not migrated again.
    'auto_update_defaults_v2': true,
    'license_auto_test': licenseAutoTest,
    'policy_groups': [for (final g in policyGroups) g.toJson()],
    'selected_group_id': selectedGroupId,
    'proxy_chains': [for (final c in proxyChains) c.toJson()],
    'selected_chain_id': selectedChainId,
    'license_policy_enabled': licensePolicyEnabled,
    'license_policy_strategy': licensePolicyStrategy.wire,
    'server_countries': serverCountries,
  };

  void setRouting(XrayRouting value) {
    if (routing == value) return;
    routing = value;
    _changed();
  }

  void setRoutingRules(List<XrayRoutingRule> rules) {
    routingRules = rules;
    _changed();
  }

  void setRemoteDns(String value) {
    final v = value.trim();
    if (remoteDns == v) return;
    remoteDns = v;
    _changed();
  }

  void setDirectDns(String value) {
    final v = value.trim();
    if (directDns == v) return;
    directDns = v;
    _changed();
  }

  void setBootstrapDns(String value) {
    final v = value.trim();
    if (bootstrapDns == v) return;
    bootstrapDns = v;
    _changed();
  }

  void setDnsHosts(Map<String, String> value) {
    dnsHosts = value;
    _changed();
  }

  void setDnsQueryStrategy(String value) {
    if (dnsQueryStrategy == value) return;
    dnsQueryStrategy = value;
    _changed();
  }

  void setDnsParallel(bool value) {
    if (dnsParallel == value) return;
    dnsParallel = value;
    _changed();
  }

  void setDnsServeStale(bool value) {
    if (dnsServeStale == value) return;
    dnsServeStale = value;
    _changed();
  }

  void setSniffing(bool value) {
    if (sniffing == value) return;
    sniffing = value;
    _changed();
  }

  void setMux(bool value) {
    if (mux == value) return;
    mux = value;
    _changed();
  }

  /// Applies the whole core-settings page at once (validated by
  /// the page), so a live connection restarts only once.
  void applyCoreSettings({
    required bool fragment,
    required String fragmentPackets,
    required String fragmentLength,
    required String fragmentInterval,
    required int fragmentMaxSplit,
    required bool mux,
    required int muxConcurrency,
    required int muxXudpConcurrency,
    required String muxXudpProxyUdp443,
    required bool sniffing,
    required List<String> sniffDestOverride,
    required bool sniffRouteOnly,
    required String coreLogLevel,
    required String domainStrategy,
  }) {
    this.fragment = fragment;
    this.fragmentPackets = fragmentPackets;
    this.fragmentLength = fragmentLength;
    this.fragmentInterval = fragmentInterval;
    this.fragmentMaxSplit = fragmentMaxSplit;
    this.mux = mux;
    this.muxConcurrency = muxConcurrency;
    this.muxXudpConcurrency = muxXudpConcurrency;
    this.muxXudpProxyUdp443 = muxXudpProxyUdp443;
    this.sniffing = sniffing;
    this.sniffDestOverride = sniffDestOverride;
    this.sniffRouteOnly = sniffRouteOnly;
    this.coreLogLevel = coreLogLevel;
    this.domainStrategy = domainStrategy;
    _changed();
  }

  void setSort(ProfileSort value) {
    if (sort == value) return;
    sort = value;
    _changed();
  }

  void setSubAutoUpdateHours(int value) {
    value = value < 0 ? 0 : value;
    if (subAutoUpdateHours == value) return;
    subAutoUpdateHours = value;
    _changed();
  }

  void setLicenseAutoRefreshHours(int value) {
    value = value < -1 ? -1 : value;
    if (licenseAutoRefreshHours == value) return;
    licenseAutoRefreshHours = value;
    _changed();
  }

  void setLicenseAutoTest(bool value) {
    if (licenseAutoTest == value) return;
    licenseAutoTest = value;
    _changed();
  }

  /// When the license configs/usage last refreshed successfully.
  DateTime? get licenseLastRefreshAt => subscriptions
      .where((s) => s.id == licenseSubscriptionId)
      .firstOrNull
      ?.updatedAt;

  /// Whether an automatic license refresh is due at [now] under
  /// [licenseAutoRefreshHours] (-1 = off, 0 = every check).
  bool licenseRefreshDue(DateTime now) {
    if (licenseAutoRefreshHours < 0) return false;
    if (licenseAutoRefreshHours == 0) return true;
    final last = licenseLastRefreshAt;
    return last == null ||
        now.difference(last) >= Duration(hours: licenseAutoRefreshHours);
  }

  /// Entitlement-only refresh cadence (audit finding 8): admin
  /// changes land within this window regardless of the user's
  /// config auto-refresh interval. Checked on app start/resume and
  /// when account/profile pages open — no background polling.
  static const entitlementRefreshInterval = Duration(minutes: 15);

  bool entitlementRefreshDue(DateTime now) {
    if (!hasLicense) return false;
    final state = entitlementState;
    if (state == null || !state.signatureValid) return true;
    final received = state.receivedAt;
    if (received <= 0) return true;
    return now.millisecondsSinceEpoch - received >=
        entitlementRefreshInterval.inMilliseconds;
  }

  /// [profiles] in the chosen order: by name, or by measured delay
  /// (fastest first; untested and failed last, by name among
  /// themselves). The stored order is never touched.
  List<XrayProfile> sorted(Iterable<XrayProfile> profiles) {
    final list = [...profiles];
    int byName(XrayProfile a, XrayProfile b) =>
        a.name.toLowerCase().compareTo(b.name.toLowerCase());
    switch (sort) {
      case ProfileSort.none:
        break;
      case ProfileSort.name:
        list.sort(byName);
      case ProfileSort.delay:
        int rank(XrayProfile p) {
          final ms = delays[p.id];
          return ms == null || ms < 0 ? 1 << 30 : ms;
        }

        list.sort((a, b) {
          final d = rank(a).compareTo(rank(b));
          return d != 0 ? d : byName(a, b);
        });
    }
    return list;
  }

  /// Subscriptions whose auto-update is due at [now]: enabled,
  /// not managed, and past their own interval (or the global one).
  List<XraySubscription> dueSubscriptions(DateTime now) {
    return [
      for (final sub in subscriptions)
        if (!sub.managed && sub.enabled && _subDue(sub, now)) sub,
    ];
  }

  bool _subDue(XraySubscription sub, DateTime now) {
    final hours = sub.autoUpdateHours ?? subAutoUpdateHours;
    if (hours <= 0) return false;
    return sub.updatedAt == null ||
        now.difference(sub.updatedAt!) >= Duration(hours: hours);
  }

  /// Updates every due subscription, best effort: one failing
  /// subscription does not stop the others. Returns the ones that
  /// updated (fresh copies, for auto-test). Checked on app start
  /// and when profiles open.
  Future<List<XraySubscription>> autoUpdateSubscriptions({
    DateTime? now,
  }) async {
    // Security package 5: background auto-update is personal
    // subscription use, gated like the manual update/import.
    // Locked means silently nothing (no fetch, data preserved);
    // a later unlock resumes on the next due check.
    if (!can(Entitlement.personalProfiles) ||
        !can(Entitlement.personalSubscriptions)) {
      return const [];
    }
    final updated = <XraySubscription>[];
    for (final sub in dueSubscriptions(now ?? DateTime.now())) {
      try {
        await updateSubscription(sub.id);
        updated.add(subscriptions.firstWhere((s) => s.id == sub.id));
      } on Exception {
        // Offline or the provider is down: try again next check.
      }
    }
    return updated;
  }

  /// Saves one personal subscription's professional settings.
  /// Throws [FormatException] on a bad filter/headers/port; nothing
  /// changes then. The license group refuses: the shop controls it.
  void updateSubscriptionSettings(
    String id, {
    String? name,
    bool? enabled,
    int? autoUpdateHours,
    bool clearAutoUpdateHours = false,
    String? filterRegex,
    String? userAgent,
    Map<String, String>? headers,
    bool? autoTest,
    String? overrideAddress,
    int? overridePort,
  }) {
    final index = subscriptions.indexWhere((s) => s.id == id);
    if (index < 0 || subscriptions[index].managed) {
      throw const FormatException('managed subscription');
    }
    if (filterRegex != null && filterRegex.isNotEmpty) {
      try {
        RegExp(filterRegex);
      } on FormatException {
        throw const FormatException('invalid subscription filter');
      }
    }
    if (headers != null) {
      // Re-validate through the same gate the dialog uses.
      parseSubscriptionHeaders(
        headers.entries.map((e) => '${e.key}: ${e.value}').join('\n'),
      );
    }
    if (overridePort != null && (overridePort < 0 || overridePort > 65535)) {
      throw const FormatException('bad override port');
    }
    if (autoUpdateHours != null && autoUpdateHours < 0) {
      throw const FormatException('bad auto-update interval');
    }
    subscriptions[index] = subscriptions[index].copyWith(
      name: name?.trim().isEmpty == true ? null : name?.trim(),
      enabled: enabled,
      autoUpdateHours: autoUpdateHours,
      clearAutoUpdateHours: clearAutoUpdateHours,
      filterRegex: filterRegex?.trim(),
      userAgent: userAgent?.trim(),
      headers: headers,
      autoTest: autoTest,
      overrideAddress: overrideAddress?.trim(),
      overridePort: overridePort,
    );
    // Disabling the subscription the selection sits in moves the
    // selection to the first still-connectable profile, so the
    // next connect (or a live re-apply) never lands on a disabled
    // config (audit minor 5).
    if (enabled == false && selected?.subscriptionId == id) {
      final next = profiles
          .where((p) => !isSubscriptionDisabled(p.subscriptionId))
          .firstOrNull;
      if (next != null) {
        selectedId = next.id;
        selectedGroupId = null;
        selectedChainId = null;
      }
    }
    _changed();
  }

  /// The BlueGate license, when activated: its configs live in the
  /// managed subscription [licenseSubscriptionId]. Token and device
  /// id are secrets, sealed with AES-256-GCM (secure_store.dart).
  static const licenseSubscriptionId = 'license';
  String? deviceId;
  String? licenseToken;
  LicenseInfo? licenseInfo;
  bool licenseActive = false;
  LicenseErrorKind? licenseError;

  /// Security package 3: the shop demanded a newer app. The
  /// minimum it named (when it named one) and the build that was
  /// rejected, sealed with the license so the lock and its
  /// message survive a restart of the old build, while a build
  /// that meets the minimum stops claiming to be too old (the
  /// gates stay closed until a refresh succeeds either way).
  /// The token, license info and personal data are untouched.
  String? licenseUpgradeMinVersion;
  String? licenseUpgradeForVersion;

  /// This build is too old for the shop, as last told by it.
  bool get upgradeRequired {
    if (licenseError != LicenseErrorKind.upgradeRequired) return false;
    final min = licenseUpgradeMinVersion;
    if (min != null) return compareAppVersions(appVersion, min) < 0;
    final rejected = licenseUpgradeForVersion;
    return rejected == null || rejected == appVersion;
  }

  /// Resolved app access from the shop (package 2). Null with a
  /// token means a pre-entitlement (legacy) install.
  EntitlementState? entitlementState;

  /// Every active license on the account, for switching.
  List<LicenseSummary> licenses = const [];

  /// Active devices on the current license (package 3), sealed
  /// with the license. Empty until the shop sends the list.
  List<LicenseDevice> licenseDevices = const [];

  /// The signed admin Aether catalog cache, sealed with the
  /// license (never in settings, backups or exports: the configs
  /// and their endpoints are the provider's, only remarks show).
  AetherCatalogState? aetherCatalog;

  /// The catalog config the user picked; resolved against the
  /// trusted catalog with default/first fallback.
  String? aetherCatalogSelectedId;

  /// Per-config pencil overrides by catalog id: diffs against the
  /// admin base (see aetherSettingsDiff), sealed with the license.
  Map<String, Map<String, Object?>> aetherCatalogOverrides = {};

  /// Whether the first trusted catalog has been reconciled with
  /// the core's settings (applied, or the user's existing custom
  /// settings captured as the default item's override).
  bool aetherCatalogInitialized = false;

  bool get hasLicense => licenseToken != null;

  /// Advances the catalog's persisted high-water mark (throttled,
  /// like the entitlement's in [can]) so a rolled-back clock
  /// cannot extend its signed window.
  void _observeCatalog() {
    final catalog = aetherCatalog;
    if (catalog == null || catalog.items.isEmpty) return;
    final now = DateTime.now();
    if (now.millisecondsSinceEpoch - catalog.lastSeenAt > 60000) {
      aetherCatalog = catalog.observedAt(now);
      _queueSave();
    }
  }

  /// Catalog items safe to show and apply right now.
  List<AetherCatalogItem> get aetherCatalogItems {
    _observeCatalog();
    if (!canCatalog) return const [];
    return (aetherCatalog?.trusted() ?? false)
        ? aetherCatalog!.items
        : const [];
  }

  /// The selected catalog config: the picked id when it is still
  /// delivered, else the admin default, else the first item.
  /// Null when no trusted catalog is held.
  AetherCatalogItem? get selectedAetherCatalogItem {
    _observeCatalog();
    if (!canCatalog) return null;
    final catalog = aetherCatalog;
    if (catalog == null || !catalog.trusted()) return null;
    return catalog.itemById(aetherCatalogSelectedId) ?? catalog.defaultItem;
  }

  /// The override diff saved for [id], or null.
  Map<String, Object?>? aetherCatalogOverride(String id) =>
      aetherCatalogOverrides[id];

  /// [item]'s admin base with the user's saved override merged:
  /// what selecting it (or reconciling a catalog update) saves
  /// through the core.
  AetherSettings aetherCatalogEffectiveSettings(AetherCatalogItem item) {
    final override = aetherCatalogOverrides[item.id];
    if (override == null || override.isEmpty) return item.baseSettings;
    return aetherCompleteSettings(
      AetherSettings(aetherApplyOverride(item.config, override)),
    );
  }

  /// Takes in a catalog delivery. A trusted catalog replaces the
  /// cache and repairs the selection (first delivery auto-selects
  /// the admin default; a deleted/disabled pick falls back to
  /// the default, then the first item). An empty or untrusted
  /// delivery clears the cache so nothing stale can apply, but
  /// keeps the pick and overrides for when a trusted catalog
  /// returns. Null (older shop sent none) keeps the cache unless
  /// [clearWhenAbsent] — a license switch must not carry the old
  /// license's catalog over.
  void applyAetherCatalog(
    AetherCatalogState? state, {
    bool clearWhenAbsent = false,
  }) {
    // Package 3: no catalog access on this plan — nothing stale
    // may show or apply, whatever was delivered or cached.
    if (!accessAllowed('catalog')) {
      if (aetherCatalog != null && aetherCatalog!.items.isNotEmpty) {
        aetherCatalog = aetherCatalog!.cleared();
        _changed();
      }
      return;
    }
    if (state == null) {
      if (clearWhenAbsent) {
        aetherCatalog = aetherCatalog?.cleared();
        _changed();
      }
      return;
    }
    state = state.withPreviousPins(aetherCatalog?.signingKeys ?? const {});
    if (!state.trusted()) {
      aetherCatalog = state.cleared();
      _changed();
      return;
    }
    aetherCatalog = state;
    if (state.itemById(aetherCatalogSelectedId) == null) {
      aetherCatalogSelectedId = state.defaultItem?.id;
    }
    _changed();
  }

  /// Records the user's catalog pick. The caller applies its
  /// effective settings through the core and reverts the pick on
  /// a rollback.
  void selectAetherCatalogItem(String? id) {
    if (!canCatalog) return;
    if (aetherCatalogSelectedId == id) return;
    aetherCatalogSelectedId = id;
    _changed();
  }

  /// Saves [edited] as [item]'s override (the diff against its
  /// admin base; an edit equal to the base clears the override,
  /// which is what a pencil reset produces).
  void saveAetherCatalogOverride(
    AetherCatalogItem item,
    AetherSettings edited,
  ) {
    final diff = aetherSettingsDiff(
      item.baseSettings.json,
      aetherCompleteSettings(edited).json,
    );
    if (diff.isEmpty) {
      if (aetherCatalogOverrides.remove(item.id) != null) _changed();
      return;
    }
    aetherCatalogOverrides[item.id] = diff;
    _changed();
  }

  /// Drops [id]'s override, back to the admin base.
  void clearAetherCatalogOverride(String id) {
    if (aetherCatalogOverrides.remove(id) != null) _changed();
  }

  void markAetherCatalogInitialized() {
    if (aetherCatalogInitialized) return;
    aetherCatalogInitialized = true;
    _changed();
  }

  /// The catalog settings in the core were reset to the hidden
  /// preset after revoke/switch/expiry; a later trusted catalog
  /// reconciles from that clean state.
  void clearAetherCatalogInitialized() {
    if (!aetherCatalogInitialized) return;
    aetherCatalogInitialized = false;
    _changed();
  }

  /// Re-notifies after an external rollback restored fields directly.
  void noteRestored() => _changed();

  /// Whether [e] is open right now. No license at all locks every
  /// gated area; a signed state locks past its offline window
  /// until refreshed; a token without signed entitlements
  /// stays locked until a refresh supplies them. Data is never deleted by a lock.
  /// Package 3 per-plan access: the signed snapshot when the
  /// shop signed one, else the subscription meta accesses.
  /// Unstated (legacy volume/bundled/trial) means open; the
  /// entitlement gates still apply on top.
  bool accessAllowed(String key) {
    if (licenseError == LicenseErrorKind.upgradeRequired) return false;
    final signed = entitlementState?.accesses ?? const {};
    if (signed.isNotEmpty) return signed[key] == true;
    final info = licenseInfo?.accesses ?? const {};
    if (info.isNotEmpty) return info[key] == true;
    // Legacy signed entitlements may omit accesses; no signed
    // state at all is closed, never legacy-open.
    return entitlementState != null;
  }

  /// The plan's accesses as shown in the license card (empty =
  /// legacy, everything the entitlements open).
  Map<String, bool> get planAccesses {
    final signed = entitlementState?.accesses ?? const {};
    return signed.isNotEmpty ? signed : (licenseInfo?.accesses ?? const {});
  }

  bool get canMozilla =>
      accessAllowed('mozilla') &&
      can(Entitlement.addAccount) &&
      can(Entitlement.connectMozilla);
  bool get canDecoy =>
      accessAllowed('decoy') &&
      accessAllowed('blueGate') &&
      can(Entitlement.connectBlueGate) &&
      can(Entitlement.connectDecoy);
  bool get canCatalog =>
      accessAllowed('catalog') &&
      accessAllowed('psiphon') &&
      can(Entitlement.connectPsiphon) &&
      can(Entitlement.connectCatalog);

  bool can(Entitlement e, [DateTime? now]) {
    // Security package 3: a shop upgrade demand locks every gate
    // fail-closed until a refresh from a new enough build clears
    // it, whatever a retained signed state still says.
    if (licenseError == LicenseErrorKind.upgradeRequired) return false;
    // Real cutoff: a locally-known expiry or exhausted finite
    // volume closes every gate even inside the offline window
    // (the enforcer then disconnects the live connection).
    final info = licenseInfo;
    if (info != null && info.expired(now)) return false;
    if (info != null && info.depleted) {
      // Volume cutoff closes BlueGate (and Decoy via canDecoy);
      // other accesses run to expiry. Legacy/volume-only plans
      // with no other access close everything.
      if (e == Entitlement.connectBlueGate) return false;
      final others = planAccesses.entries
          .where((en) => en.key != 'blueGate' && en.key != 'decoy')
          .any((en) => en.value);
      if (!others) return false;
    }
    final accessKey = switch (e) {
      Entitlement.connectBlueGate => 'blueGate',
      Entitlement.connectPsiphon => 'psiphon',
      Entitlement.personalProfiles ||
      Entitlement.connectPersonal ||
      Entitlement.personalSubscriptions => 'personal',
      Entitlement.addAccount || Entitlement.connectMozilla => 'mozilla',
      Entitlement.connectDecoy => 'decoy',
      Entitlement.connectCatalog => 'catalog',
      _ => null,
    };
    if (accessKey != null && !accessAllowed(accessKey)) return false;
    final state = entitlementState;
    if (state != null) {
      // Advance the persisted high-water mark (throttled) so a
      // rolled-back clock cannot extend the offline window.
      final at = now ?? DateTime.now();
      if (at.millisecondsSinceEpoch - state.lastSeenAt > 60000) {
        entitlementState = state.observedAt(at);
        // Persist without notifying: can() runs during build.
        _queueSave();
      }
      return state.allows(e, now);
    }
    return false;
  }

  bool get isTrial => entitlementState?.isTrial ?? false;

  /// What the web dashboard may open right now, for the core's
  /// entitlement gate (v1.57.0): every area's resolved state and
  /// when it stops being trusted. No license reports all closed.
  ({Map<String, bool> open, int validUntil}) get webEntitlements => (
    open: {for (final e in Entitlement.values) e.name: can(e)},
    validUntil: entitlementState?.validUntil ?? 0,
  );

  /// Set by the home page when it sends the user to the BlueGate
  /// storefront/license tab; consumed by the profiles page on open.
  /// Transient: never persisted.
  bool openBlueGateTabOnce = false;

  bool get _hasLicenseState =>
      deviceId != null ||
      licenseToken != null ||
      profiles.any((p) => p.subscriptionId == licenseSubscriptionId);

  void _readLicense(Map<String, Object?> license) {
    // The top-level device_id (outside the sealed license) wins:
    // it survives logout and a locked/unreadable license blob, so
    // signing in again reuses the same device slot at the shop
    // instead of creating a duplicate session.
    deviceId ??= _strOrNull(license['device_id']);
    licenseToken = _strOrNull(license['token']);
    licenseInfo = LicenseInfo.fromJson(license['info']);
    licenseActive = license['active'] == true;
    licenseError = LicenseErrorKind.values.asNameMap()[license['error']];
    licenseUpgradeMinVersion = cleanAppVersion(license['upgrade_min_version']);
    licenseUpgradeForVersion = cleanAppVersion(license['upgrade_for_version']);
    entitlementState = EntitlementState.fromJson(
      license['entitlements'],
      deviceToken: licenseToken,
      deviceId: deviceId,
    );
    licenses = LicenseSummary.listFrom(license['licenses']);
    licenseDevices = LicenseDevice.listFrom(license['devices']);
    aetherCatalog = AetherCatalogState.fromJson(
      license['aether_catalog'],
      deviceToken: licenseToken,
      deviceId: deviceId,
    );
    aetherCatalogSelectedId = _strOrNull(license['aether_catalog_selected_id']);
    final overrides = license['aether_catalog_overrides'];
    aetherCatalogOverrides = {
      if (overrides is Map)
        for (final e in overrides.entries)
          if (e.key is String &&
              (e.key as String).length <= 64 &&
              e.value is Map<String, Object?>)
            e.key as String: aetherDeepCopyMap(e.value as Map<String, Object?>),
    };
    if (aetherCatalogOverrides.length > 50) {
      aetherCatalogOverrides = Map.fromEntries(
        aetherCatalogOverrides.entries.take(50),
      );
    }
    aetherCatalogInitialized = license['aether_catalog_initialized'] == true;
    final sealedProfiles = license['profiles'];
    if (sealedProfiles is List<Object?>) {
      profiles.addAll([
        for (final p in sealedProfiles) ?XrayProfile.fromJson(p),
      ]);
    }
    final decoyIds = license['decoy222_enabled_ids'];
    decoy222EnabledIds = {
      if (decoyIds is List)
        for (final id in decoyIds.take(100))
          if (id is String && id.length <= 64) id,
    };
    _pruneDecoy222();
    final sealedSub = XraySubscription.fromJson(license['subscription']);
    if (sealedSub != null &&
        !subscriptions.any((s) => s.id == licenseSubscriptionId)) {
      subscriptions.add(sealedSub);
    }
  }

  /// The stable device id: generated once, persisted outside the
  /// sealed license, and kept across logout/relogin so the shop
  /// reuses this device's slot instead of adding a second session.
  String ensureDeviceId() {
    if (deviceId == null) {
      deviceId = newDeviceId();
      _changed();
    }
    return deviceId!;
  }

  /// Measured delays by profile id, in milliseconds; -1 did not answer.
  final Map<String, int> delays = {};

  /// Profiles with a test in flight, counted: a single ping and a
  /// test-all can overlap on one profile, and one finishing (or
  /// being stopped) must not clear the other's mark (important 4).
  final Map<String, int> _testingCounts = {};
  Set<String> get testing => _testingCounts.keys.toSet();

  void _testingDone(String id) {
    final count = _testingCounts[id];
    if (count == null) return;
    if (count <= 1) {
      _testingCounts.remove(id);
    } else {
      _testingCounts[id] = count - 1;
    }
  }

  /// Server countries for the home flag (package 4, v1.46.0),
  /// keyed by a hash of the server host so no license address is
  /// written to the readable settings. Persisted in settings.
  Map<String, String> serverCountries = {};
  final Set<String> _countryAttempts = {};

  /// Android's engine state, polled while BlueGate mode is chosen (the
  /// core status there still speaks for Mozilla).
  bool xrayOn = false;

  /// Android: a probe through the running engine carried traffic.
  bool xrayProbed = false;

  /// A start/stop tap is still settling on Android: the UI says
  /// "connecting" instead of guessing from the last poll.
  bool xrayConnecting = false;
  int xrayUp = 0;
  int xrayDown = 0;
  Timer? _poll;

  Future<void> _saveTail = Future.value();
  var _seq = 0;

  XrayProfile? get selected {
    for (final p in profiles) {
      if (p.id == selectedId) return p;
    }
    return profiles.isEmpty ? null : profiles.first;
  }

  int countOf(String subscriptionId) =>
      profiles.where((p) => p.subscriptionId == subscriptionId).length;

  /// Applies a settings map (the saved file's, or a backup's) with
  /// the same sanitising either way: unknown or out-of-range values
  /// fall back to the defaults instead of breaking the engine.
  void _applySettings(Map<String, Object?> settings) {
    routing = XrayRouting.fromWire(settings['routing']);
    routingRules = [
      for (final r in _listOrEmpty(settings['routing_rules']))
        ?XrayRoutingRule.fromJson(r),
    ];
    remoteDns = _strOrNull(settings['remote_dns']) ?? '';
    directDns = _strOrNull(settings['direct_dns']) ?? '';
    bootstrapDns = _strOrNull(settings['bootstrap_dns']) ?? '';
    final hosts = settings['dns_hosts'];
    dnsHosts = hosts is Map
        ? {
            for (final e in hosts.entries)
              if (e.key is String && e.value is String)
                e.key as String: e.value as String,
          }
        : {};
    final strategy = settings['dns_query_strategy'];
    dnsQueryStrategy = const {'UseIP', 'UseIPv4', 'UseIPv6'}.contains(strategy)
        ? strategy as String
        : '';
    dnsParallel = settings['dns_parallel'] == true;
    dnsServeStale = settings['dns_serve_stale'] == true;
    sniffing = settings['sniffing'] != false;
    mux = settings['mux'] == true;
    fragment = settings['fragment'] == true;
    final packets = settings['fragment_packets'];
    if (packets is String && isValidFragmentPackets(packets)) {
      fragmentPackets = packets;
    }
    final fragLength = settings['fragment_length'];
    if (fragLength is String &&
        isValidFragmentRange(fragLength, min: 1, max: 10000)) {
      fragmentLength = fragLength;
    }
    final fragInterval = settings['fragment_interval'];
    if (fragInterval is String &&
        isValidFragmentRange(fragInterval, min: 0, max: 1000)) {
      fragmentInterval = fragInterval;
    }
    final maxSplit = settings['fragment_max_split'];
    fragmentMaxSplit = maxSplit is int && maxSplit >= 0 && maxSplit <= 1000
        ? maxSplit
        : 0;
    final muxConc = settings['mux_concurrency'];
    muxConcurrency = muxConc is int && muxConc >= 0 && muxConc <= 1024
        ? muxConc
        : 0;
    final muxXudp = settings['mux_xudp_concurrency'];
    muxXudpConcurrency = muxXudp is int && muxXudp >= 0 && muxXudp <= 1024
        ? muxXudp
        : 0;
    final udp443 = settings['mux_xudp_proxy_udp443'];
    muxXudpProxyUdp443 = const {'reject', 'allow', 'skip'}.contains(udp443)
        ? udp443 as String
        : '';
    final dest = settings['sniff_dest_override'];
    if (dest is List) {
      final clean = [
        for (final d in dest)
          if (d is String &&
              const {'http', 'tls', 'quic', 'fakedns'}.contains(d))
            d,
      ];
      if (clean.isNotEmpty) sniffDestOverride = clean;
    }
    sniffRouteOnly = settings['sniff_route_only'] == true;
    final logLevel = settings['log_level'];
    coreLogLevel =
        const {'debug', 'info', 'warning', 'error', 'none'}.contains(logLevel)
        ? logLevel as String
        : '';
    final domStrategy = settings['domain_strategy'];
    domainStrategy =
        const {'AsIs', 'IPIfNonMatch', 'IPOnDemand'}.contains(domStrategy)
        ? domStrategy as String
        : '';
    sort = ProfileSort.values.asNameMap()[settings['sort']] ?? ProfileSort.none;
    // Before v1.60.0 both defaults were stored as 0 even when the
    // user had never chosen anything, so a pre-marker 0 takes the
    // new 6-hour default. Any other stored interval is the user's
    // own choice and is preserved; after the marker exists, an
    // explicit 0 (sub off / license every open) is preserved too.
    final defaultsV2 = settings['auto_update_defaults_v2'] == true;
    final hours = settings['sub_auto_update_hours'];
    subAutoUpdateHours = hours is int && hours >= 0
        ? (!defaultsV2 && hours == 0 ? defaultSubAutoUpdateHours : hours)
        : defaultSubAutoUpdateHours;
    final licenseHours = settings['license_auto_refresh_hours'];
    licenseAutoRefreshHours = licenseHours is int && licenseHours >= -1
        ? (!defaultsV2 && licenseHours == 0
              ? defaultLicenseAutoRefreshHours
              : licenseHours)
        : defaultLicenseAutoRefreshHours;
    licenseAutoTest = settings['license_auto_test'] == true;
    policyGroups = [
      for (final g in _listOrEmpty(settings['policy_groups']))
        ?PolicyGroup.fromJson(g),
    ];
    selectedGroupId = _strOrNull(settings['selected_group_id']);
    proxyChains = [
      for (final c in _listOrEmpty(settings['proxy_chains']))
        ?ProxyChain.fromJson(c),
    ];
    selectedChainId = _strOrNull(settings['selected_chain_id']);
    licensePolicyEnabled = settings['license_policy_enabled'] == true;
    licensePolicyStrategy = PolicyStrategy.fromWire(
      settings['license_policy_strategy'],
    );
    final countries = settings['server_countries'];
    serverCountries = countries is Map
        ? {
            for (final e in countries.entries)
              if (e.key is String &&
                  RegExp(r'^[0-9a-f]{64}$').hasMatch(e.key as String) &&
                  validCountryCode(e.value as String?) != null)
                e.key as String: validCountryCode(e.value as String?)!,
          }
        : {};
  }

  static Future<XrayProfileStore> load(
    String dataDir, {
    SubscriptionFetcher? fetcher,
    LicenseKeyWrapper? keyWrapper,
  }) async {
    final store = XrayProfileStore(
      file: File('$dataDir${Platform.pathSeparator}xray-profiles.json'),
      fetcher: fetcher,
      keyWrapper: keyWrapper,
    );
    var migratePlaintext = false;
    try {
      final j = jsonDecode(await store.file!.readAsString());
      if (j is Map<String, Object?>) {
        store.profiles = [
          for (final p in _listOrEmpty(j['profiles'])) ?XrayProfile.fromJson(p),
        ];
        store.subscriptions = [
          for (final s in _listOrEmpty(j['subscriptions']))
            ?XraySubscription.fromJson(s),
        ];
        store.selectedId = _strOrNull(j['selected_id']);
        final settings = j['settings'];
        if (settings is Map<String, Object?>) {
          store._applySettings(settings);
        }
        store.mode = EngineMode.values.asNameMap()[j['mode']] ?? store.mode;
        store.deviceId = _strOrNull(j['device_id']);
        final sealed = SealedLicense.fromJson(j['license_encrypted']);
        if (sealed != null) {
          store._lastSealedLicense =
              j['license_encrypted'] as Map<String, Object?>;
          try {
            // The platform key channel (Android Keystore, Windows
            // DPAPI, macOS Keychain) may not be registered yet when
            // main() loads the store before runApp: retry briefly
            // instead of treating the license as locked/gone.
            Map<String, Object?>? license;
            for (var attempt = 0; attempt < 8; attempt++) {
              try {
                license = await store._sealer.open(sealed);
                break;
              } catch (_) {
                // StateError too: the wrapper throws it when the
                // channel answers nothing yet.
                if (attempt == 7) rethrow;
                await Future<void>.delayed(const Duration(milliseconds: 250));
              }
            }
            store._readLicense(license!);
          } catch (_) {
            // Wrong/gone key or tampering: keep the blob untouched.
            store._lockedLicenseBlob =
                j['license_encrypted'] as Map<String, Object?>;
            store.licenseError = LicenseErrorKind.unknown;
          }
        } else if (j['license'] is Map<String, Object?>) {
          // Plaintext license data is attacker-editable: never trust
          // its token, profiles, or entitlements. Keep only the
          // device id and erase the plaintext section on save; the
          // user signs in again to get a sealed license.
          final legacy = j['license'] as Map<String, Object?>;
          store.deviceId ??= _strOrNull(legacy['device_id']);
          store.profiles.removeWhere(
            (p) => p.subscriptionId == licenseSubscriptionId,
          );
          store.subscriptions.removeWhere((s) => s.id == licenseSubscriptionId);
          if (!store.profiles.any((p) => p.id == store.selectedId)) {
            store.selectedId = null;
          }
          migratePlaintext = true;
        }
      }
    } on FileSystemException {
      // First run: empty.
    } on FormatException {
      // A broken file: empty, rewritten on the next change.
    }
    if (store.deviceId == null) {
      // First run, or an older file whose id lived only inside the
      // sealed license (read above when it opened): pin it now.
      store.deviceId = newDeviceId();
      migratePlaintext = true;
    }
    if (migratePlaintext) {
      // Remove the plaintext license section from disk now, not on
      // some later change.
      await store._save();
    }
    store._startPolling();
    // The engine may already be running (app restarted over a live
    // VPN): read it now, not at the first poll tick.
    unawaited(store.refreshAndroidState());
    return store;
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_seq++).toRadixString(36)}';

  /// Adds every usable link in [text] (one per line) as a hand-added
  /// profile, skipping links already held. Returns how many were
  /// added and how many lines failed or were duplicates.
  ({int added, int bad}) addLinks(String text) {
    final result = _addProfileLinks([
      for (final raw in text.split('\n')) raw.trim(),
    ]);
    return (added: result.added, bad: result.skipped);
  }

  /// Adds [links] as hand-added profiles, skipping duplicates of
  /// links already held (in any group) and of each other.
  ({int added, int skipped}) _addProfileLinks(List<String> links) {
    final held = {for (final p in profiles) p.link};
    var added = 0, skipped = 0;
    for (final line in links) {
      if (line.isEmpty) continue;
      if (!held.add(line)) {
        skipped++;
        continue;
      }
      try {
        final parsed = parseProfileLink(line);
        if (parsed.protocol == 'wireguard' && !can(Entitlement.wireGuard)) {
          // The gate lives here so base64 blobs and uppercase
          // schemes cannot slip past the page's text check
          // (audit important 11).
          skipped++;
          continue;
        }
        profiles.add(
          XrayProfile(
            id: _newId(),
            name: parsed.name,
            link: line,
            protocol: parsed.protocol,
            server: parsed.server,
          ),
        );
        added++;
      } on FormatException {
        skipped++;
      }
    }
    if (added > 0) {
      selectedId ??= profiles.last.id;
      _changed();
    }
    return (added: added, skipped: skipped);
  }

  /// The one import action (clipboard or QR): a subscription URL is
  /// fetched and kept as a subscription (an already-held URL is
  /// refreshed instead of duplicated), config links and base64
  /// blobs become hand-added profiles. Returns what was added and
  /// skipped; throws [FormatException] for empty/incompatible text
  /// and whatever the fetch throws for a subscription.
  Future<({ClipboardImportKind kind, int added, int skipped})> importText(
    String? raw,
  ) async {
    final classified = classifyClipboardImport(raw);
    switch (classified.kind) {
      case ClipboardImportKind.empty:
      case ClipboardImportKind.incompatible:
        throw FormatException(classified.kind.name);
      case ClipboardImportKind.profiles:
        final result = _addProfileLinks(classified.links);
        return (
          kind: classified.kind,
          added: result.added,
          skipped: result.skipped + classified.bad,
        );
      case ClipboardImportKind.subscription:
        final url = classified.url!;
        final held = subscriptions.where((s) => !s.managed && s.url == url);
        if (held.isNotEmpty) {
          final result = await updateSubscription(held.first.id);
          return (
            kind: classified.kind,
            added: result.added,
            skipped: result.bad,
          );
        }
        final sub = await addSubscription('', url);
        return (kind: classified.kind, added: countOf(sub.id), skipped: 0);
    }
  }

  /// Adds a subscription and fetches it at once. Throws when the URL
  /// is not https or the fetch fails; nothing is kept then.
  Future<XraySubscription> addSubscription(String name, String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty) {
      throw const FormatException('subscription URL must be http or https');
    }
    final sub = XraySubscription(
      id: _newId(),
      name: name.trim().isEmpty ? uri.host : name.trim(),
      url: url.trim(),
    );
    subscriptions.add(sub);
    try {
      await updateSubscription(sub.id);
    } catch (_) {
      subscriptions.removeWhere((s) => s.id == sub.id);
      profiles.removeWhere((p) => p.subscriptionId == sub.id);
      _changed();
      rethrow;
    }
    return subscriptions.firstWhere((s) => s.id == sub.id);
  }

  /// Fetches [id] again and replaces its profiles, applying the
  /// subscription's filter and address/port override, and keeping
  /// the usage/expiry it reports. The selection follows its link
  /// when the new list still holds it. Returns how many profiles
  /// it brought and how many lines were unusable or filtered out.
  Future<({int added, int bad})> updateSubscription(String id) async {
    final sub = subscriptions.firstWhere((s) => s.id == id);
    if (sub.managed) {
      throw const FormatException('managed subscription');
    }
    RegExp? filter;
    if (sub.filterRegex.isNotEmpty) {
      try {
        filter = RegExp(sub.filterRegex);
      } on FormatException {
        throw const FormatException('invalid subscription filter');
      }
    }
    final response = await _fetcher((
      url: Uri.parse(sub.url),
      userAgent: sub.userAgent,
      headers: sub.headers,
    ));
    final decoded = decodeSubscriptionBody(response.body);
    final links = <String>[];
    var bad = decoded.bad;
    for (final raw in decoded.links) {
      final link = sub.hasOverride
          ? applySubscriptionOverride(
              raw,
              sub.overrideAddress,
              sub.overridePort,
            )
          : raw;
      try {
        final parsed = parseProfileLink(link);
        if (parsed.protocol == 'wireguard' && !can(Entitlement.wireGuard)) {
          bad++;
          continue;
        }
        if (filter != null && !filter.hasMatch(parsed.name)) {
          bad++;
          continue;
        }
        links.add(link);
      } on FormatException {
        bad++;
      }
    }
    if (links.isEmpty) {
      throw const FormatException('subscription has no profiles');
    }
    final selectedLink = selected?.link;
    // Duplicate links each keep their own id, consumed in order:
    // one shared id made selection, ping and delete hit every
    // copy at once (audit important 3).
    final keptIds = <String, List<String>>{};
    for (final p in profiles) {
      if (p.subscriptionId == id) {
        keptIds.putIfAbsent(p.link, () => []).add(p.id);
      }
    }
    profiles.removeWhere((p) => p.subscriptionId == id);
    for (final link in links) {
      final parsed = parseProfileLink(link);
      final kept = keptIds[link];
      profiles.add(
        XrayProfile(
          id: (kept != null && kept.isNotEmpty) ? kept.removeAt(0) : _newId(),
          name: parsed.name,
          link: link,
          protocol: parsed.protocol,
          server: parsed.server,
          subscriptionId: id,
        ),
      );
    }
    if (selectedLink != null &&
        !profiles.any((p) => p.id == selectedId && p.link == selectedLink)) {
      final again = profiles.where((p) => p.link == selectedLink);
      selectedId = again.isEmpty ? profiles.first.id : again.first.id;
    }
    selectedId ??= profiles.first.id;
    final info = SubscriptionUserInfo.parseHeader(
      response.headers['subscription-userinfo'],
    );
    subscriptions = [
      for (final s in subscriptions)
        s.id == id
            ? s.copyWith(
                updatedAt: DateTime.now(),
                userInfo: info,
                clearUserInfo: info == null,
              )
            : s,
    ];
    _changed();
    return (added: links.length, bad: bad);
  }

  /// Takes in a successful activate/configs answer: the managed
  /// BlueGate group is replaced wholesale. The selection follows its
  /// link; on activation ([selectFirst]) the first license profile
  /// is chosen. Returns whether the selected link changed, so a live
  /// connection can be re-applied.
  bool applyLicense(LicenseResult result, {bool selectFirst = false}) {
    _lockedLicenseBlob = null;
    final beforeLink = selected?.link;
    final beforeGroupLinks = selectedGroupId == licensePolicyGroupId
        ? profiles
              .where((p) => p.subscriptionId == licenseSubscriptionId)
              .map((p) => p.link)
              .join('\n')
        : null;
    if (result.token != null) licenseToken = result.token;
    licenseInfo = result.info;
    licenseActive = true;
    licenseError = null;
    licenseUpgradeMinVersion = null;
    licenseUpgradeForVersion = null;
    // Security package 1: an answer without signed entitlements
    // clears the previous state. A weaker/new license (or an old
    // shop answer) must never inherit stale gates.
    // Security package 2: pins carry forward; an open answer that
    // lost its Ed25519 token after pinning locks (no HMAC
    // downgrade), while a pre-key shop keeps the HMAC transition.
    entitlementState = result.entitlements?.withPreviousPins(
      entitlementState?.signingKeys ?? const {},
    );
    if (result.licenses.isNotEmpty) licenses = result.licenses;
    if (result.devices.isNotEmpty) {
      licenseDevices = _markCurrentDevice(result.devices);
    } else if (result.token != null) {
      licenseDevices = const [];
    }
    // A new token (activation/switch) must not inherit the old
    // license's catalog when the answer carried none.
    applyAetherCatalog(
      result.aetherCatalog,
      clearWhenAbsent: result.token != null,
    );
    const id = licenseSubscriptionId;
    final keptIds = <String, List<String>>{};
    for (final p in profiles) {
      if (p.subscriptionId == id) {
        keptIds.putIfAbsent(p.link, () => []).add(p.id);
      }
    }
    profiles.removeWhere((p) => p.subscriptionId == id);
    final brought = <XrayProfile>[];
    for (final link in result.configs) {
      try {
        final parsed = parseProfileLink(link);
        final kept = keptIds[link];
        brought.add(
          XrayProfile(
            id: (kept != null && kept.isNotEmpty) ? kept.removeAt(0) : _newId(),
            name: parsed.name,
            link: link,
            protocol: parsed.protocol,
            server: parsed.server,
            subscriptionId: id,
          ),
        );
      } on FormatException {
        // The shop sent something unusable; skip it, keep the rest.
      }
    }
    profiles.addAll(brought);
    subscriptions.removeWhere((s) => s.id == id);
    // Access-only / BlueGate-disabled: no empty managed group.
    if (brought.isNotEmpty || !result.info.configsNotExpected) {
      subscriptions.add(
        XraySubscription(
          id: id,
          name: 'BlueGate',
          url: '',
          updatedAt: DateTime.now(),
          managed: true,
        ),
      );
    }
    if (selectFirst && brought.isNotEmpty) {
      selectedId = brought.first.id;
      selectedGroupId = licensePolicyEnabled ? licensePolicyGroupId : null;
      selectedChainId = null;
    }
    _pruneDecoy222();
    if (brought.isEmpty) {
      // Access-only / BlueGate-disabled license: managed profiles
      // are gone, personal profiles and a personal selection stay.
      // Never leave the virtual license group or a removed managed
      // profile selected.
      if (selectedGroupId == licensePolicyGroupId) selectedGroupId = null;
      if (!profiles.any((p) => p.id == selectedId)) {
        selectedId = profiles
            .where((p) => p.subscriptionId != id)
            .firstOrNull
            ?.id;
        selectedGroupId = null;
        selectedChainId = null;
      }
    } else if (!(selectFirst && brought.isNotEmpty) &&
        !profiles.any((p) => p.id == selectedId)) {
      final again = profiles.where((p) => p.link == beforeLink);
      selectedId = again.isNotEmpty ? again.first.id : brought.first.id;
    }
    _changed();
    if (beforeGroupLinks != null) {
      return brought.map((p) => p.link).join('\n') != beforeGroupLinks;
    }
    return selected?.link != beforeLink;
  }

  List<LicenseDevice> _markCurrentDevice(List<LicenseDevice> devices) => [
    for (final d in devices)
      d.current || d.id != deviceId ? d : d.copyWith(current: true),
  ];

  /// Takes in a fresh device list (device management refresh /
  /// removal answer) and the counts riding with it.
  void applyLicenseDevices(
    List<LicenseDevice> devices, {
    int deviceCount = 0,
    int deviceCap = 0,
  }) {
    licenseDevices = _markCurrentDevice(devices);
    final info = licenseInfo;
    if (info != null && (deviceCount > 0 || deviceCap > 0)) {
      licenseInfo = LicenseInfo(
        planName: info.planName,
        status: info.status,
        expiryTime: info.expiryTime,
        usedBytes: info.usedBytes,
        totalBytes: info.totalBytes,
        deviceCount: deviceCount > 0 ? deviceCount : devices.length,
        deviceCap: deviceCap > 0 ? deviceCap : info.deviceCap,
        configsUpdatedAt: info.configsUpdatedAt,
        planKind: info.planKind,
        trafficMode: info.trafficMode,
        accesses: info.accesses,
        deliveryMode: info.deliveryMode,
        configsExpected: info.configsExpected,
      );
    }
    _changed();
  }

  /// Drops only the managed BlueGate profiles/subscription and
  /// the catalog; personal profiles, groups and selection data
  /// are preserved (selection falls back to a personal profile).
  void _clearManagedProfiles() {
    const id = licenseSubscriptionId;
    profiles.removeWhere((p) => p.subscriptionId == id);
    subscriptions.removeWhere((s) => s.id == id);
    aetherCatalog = aetherCatalog?.cleared();
    if (selectedGroupId == licensePolicyGroupId) selectedGroupId = null;
    if (!profiles.any((p) => p.id == selectedId)) {
      selectedId = profiles.firstOrNull?.id;
      selectedGroupId = null;
      selectedChainId = null;
    }
    _pruneDecoy222();
  }

  /// Entitlements-only refresh (admin changes, license list):
  /// access state and info move, configs stay untouched unless
  /// the license is no longer active or no longer carries
  /// BlueGate configs (package 3 cutoff).
  void applyEntitlements(LicenseResult result) {
    // No signed entitlements in the answer: clear stale gates and
    // treat the license as inactive until a signed refresh.
    entitlementState = result.entitlements?.withPreviousPins(
      entitlementState?.signingKeys ?? const {},
    );
    licenseActive = result.entitlements?.isActive ?? false;
    if (licenseActive) {
      licenseError = null;
      licenseUpgradeMinVersion = null;
      licenseUpgradeForVersion = null;
    }
    if (result.licenses.isNotEmpty) licenses = result.licenses;
    if (result.devices.isNotEmpty) {
      licenseDevices = _markCurrentDevice(result.devices);
    }
    licenseInfo = result.info;
    applyAetherCatalog(result.aetherCatalog);
    if (!licenseActive) {
      _clearManagedProfiles();
      _changed();
      return;
    }
    if (result.info.configsNotExpected) {
      // The plan no longer carries BlueGate configs: drop only the
      // managed group now instead of leaving stale configs usable
      // until the next configs refresh. Personal data stays.
      _clearManagedProfiles();
      if (mode == EngineMode.xray && selected == null) {
        mode =
            result.info.accesses['psiphon'] == true &&
                can(Entitlement.connectPsiphon)
            ? EngineMode.aether
            : EngineMode.mozilla;
      }
    }
    _changed();
  }

  /// The entitlement is gone (expired, revoked, depleted,
  /// disabled): package 3 real cutoff — managed configs and the
  /// catalog are cleared, every gated area closes, and the
  /// enforcer disconnects the live connection. Personal data is
  /// preserved; a renewal + refresh restores configs/catalog.
  void markLicenseInactive(LicenseErrorKind kind, {String? minAppVersion}) {
    licenseActive = false;
    licenseError = kind;
    if (kind == LicenseErrorKind.upgradeRequired) {
      licenseUpgradeMinVersion = cleanAppVersion(minAppVersion);
      licenseUpgradeForVersion = appVersion;
    } else {
      licenseUpgradeMinVersion = null;
      licenseUpgradeForVersion = null;
    }
    _clearManagedProfiles();
    entitlementState =
        entitlementState?.closed(kind.name) ??
        EntitlementState(
          kind: 'paid',
          status: kind.name,
          open: {for (final e in Entitlement.values) e: false},
          validUntil: 0,
        );
    _changed();
  }

  /// Security package 3: the shop rejected this build as too old.
  /// Managed configs and the catalog are cleared and every gate
  /// closes (the enforcer disconnects a live connection), but the
  /// token, license info, device id and all personal data stay,
  /// so updating from the original source and reopening restores
  /// everything on the next refresh. No update UI is shown.
  void markUpgradeRequired({String? minAppVersion}) => markLicenseInactive(
    LicenseErrorKind.upgradeRequired,
    minAppVersion: minAppVersion,
  );

  /// Forgets the license here: token, info, and its profiles.
  void clearLicense() {
    _lockedLicenseBlob = null;
    _lastSealedLicense = null;
    licenseToken = null;
    licenseInfo = null;
    licenseActive = false;
    licenseError = null;
    licenseUpgradeMinVersion = null;
    licenseUpgradeForVersion = null;
    entitlementState = null;
    licenses = const [];
    licenseDevices = const [];
    aetherCatalog = null;
    aetherCatalogSelectedId = null;
    aetherCatalogOverrides = {};
    aetherCatalogInitialized = false;
    decoy222EnabledIds = {};
    const id = licenseSubscriptionId;
    final gone = profiles
        .where((p) => p.subscriptionId == id)
        .map((p) => p.id)
        .toSet();
    profiles.removeWhere((p) => p.subscriptionId == id);
    subscriptions.removeWhere((s) => s.id == id);
    delays.removeWhere((k, _) => gone.contains(k));
    if (gone.contains(selectedId)) {
      selectedId = profiles.isEmpty ? null : profiles.first.id;
    }
    if (selectedGroupId == licensePolicyGroupId) selectedGroupId = null;
    _changed();
  }

  /// Bulk delete for multi-select. License profiles are skipped.
  void deleteProfiles(Set<String> ids) {
    final gone = profiles
        .where(
          (p) =>
              ids.contains(p.id) && p.subscriptionId != licenseSubscriptionId,
        )
        .map((p) => p.id)
        .toSet();
    if (gone.isEmpty) return;
    profiles.removeWhere((p) => gone.contains(p.id));
    _prunePolicyGroups();
    _testingCounts.removeWhere((k, _) => gone.contains(k));
    delays.removeWhere((k, _) => gone.contains(k));
    if (gone.contains(selectedId)) {
      selectedId = profiles.isEmpty ? null : profiles.first.id;
    }
    _changed();
  }

  /// Manual (drag) order: [orderedIds] is one group's profiles in
  /// their new order; other groups keep their slots untouched.
  void reorderGroup(List<String> orderedIds) {
    final byId = {for (final p in profiles) p.id: p};
    final queue = [
      for (final id in orderedIds)
        if (byId[id] != null) byId[id]!,
    ];
    if (queue.length < 2) return;
    final ids = orderedIds.toSet();
    var next = 0;
    profiles = [
      for (final p in profiles) ids.contains(p.id) ? queue[next++] : p,
    ];
    _changed();
  }

  void deleteProfile(String id) {
    // License profiles are managed by the shop, not by hand.
    if (profiles.any(
      (p) => p.id == id && p.subscriptionId == licenseSubscriptionId,
    )) {
      return;
    }
    profiles.removeWhere((p) => p.id == id);
    _prunePolicyGroups();
    _testingCounts.remove(id);
    delays.remove(id);
    if (selectedId == id) {
      selectedId = profiles.isEmpty ? null : profiles.first.id;
    }
    _changed();
  }

  /// Edits a hand-added profile's link (and name when given).
  /// Subscription and license profiles are managed by their source
  /// and refuse. Throws [FormatException] on an unusable link;
  /// nothing changes then.
  void editManualProfile(String id, {required String link, String? name}) {
    final index = profiles.indexWhere((p) => p.id == id);
    if (index < 0 || profiles[index].subscriptionId != null) {
      throw const FormatException('not a manual profile');
    }
    final trimmed = link.trim();
    final parsed = parseProfileLink(trimmed);
    final trimmedName = name?.trim() ?? '';
    profiles[index] = profiles[index].copyWith(
      name: trimmedName.isEmpty ? parsed.name : trimmedName,
      link: trimmed,
      protocol: parsed.protocol,
      server: parsed.server,
    );
    delays.remove(id);
    _changed();
  }

  /// Adds one hand-made profile from an editor-built [link].
  XrayProfile addManualProfile(String link, {String? name}) {
    final parsed = parseProfileLink(link);
    final profile = XrayProfile(
      id: _newId(),
      name: name?.trim().isNotEmpty == true ? name!.trim() : parsed.name,
      link: link,
      protocol: parsed.protocol,
      server: parsed.server,
    );
    profiles.add(profile);
    // A newly created profile is not auto-selected, as in PattNG.
    _changed();
    return profile;
  }

  /// Duplicates a non-license profile as a hand-added copy named
  /// [copyName]. License configs stay managed and refuse.
  XrayProfile? duplicateProfile(String id, String copyName) {
    final source = profiles.where((p) => p.id == id).firstOrNull;
    if (source == null || source.subscriptionId == licenseSubscriptionId) {
      return null;
    }
    final copy = XrayProfile(
      id: _newId(),
      name: copyName,
      link: source.link,
      protocol: source.protocol,
      server: source.server,
    );
    profiles.add(copy);
    _changed();
    return copy;
  }

  void deleteSubscription(String id) {
    if (id == licenseSubscriptionId) return;
    subscriptions.removeWhere((s) => s.id == id);
    final gone = profiles
        .where((p) => p.subscriptionId == id)
        .map((p) => p.id)
        .toSet();
    profiles.removeWhere((p) => p.subscriptionId == id);
    _prunePolicyGroups();
    delays.removeWhere((k, _) => gone.contains(k));
    _testingCounts.removeWhere((k, _) => gone.contains(k));
    if (gone.contains(selectedId)) {
      selectedId = profiles.isEmpty ? null : profiles.first.id;
    }
    _changed();
  }

  void select(String id) {
    if (selectedId == id &&
        selectedGroupId == null &&
        selectedChainId == null) {
      return;
    }
    selectedId = id;
    selectedGroupId = null;
    selectedChainId = null;
    _changed();
  }

  void setMode(EngineMode next) {
    if (mode == next) return;
    mode = next;
    _changed();
    _startPolling();
  }

  void noteDelay(String id, int ms) {
    delays[id] = ms;
    _testingDone(id);
    notifyListeners();
  }

  /// Clears one in-flight test mark without recording a result:
  /// a stopped/cancelled test-all leaves no profile spinning
  /// forever and does not overwrite a known delay (important 4).
  void clearTesting(String id) {
    _testingDone(id);
    notifyListeners();
  }

  /// The selected server's country for the home flag, or null
  /// when it is not known — the card then shows a globe, never a
  /// guessed flag. Remark flag first (shop configs carry one),
  /// then the cache.
  String? countryFor(XrayProfile? profile) {
    if (profile == null) return null;
    return countryFromFlagEmoji(profile.name) ??
        serverCountries[serverCountryKey(profile.server)];
  }

  /// Fills the country cache for the selected profile when it is
  /// still unknown. Only the user's own profiles are looked up
  /// over the network; a license server's address is never sent
  /// to a GeoIP service. One attempt per server per run.
  Future<void> ensureCountryForSelected() async {
    final profile = selected;
    if (profile == null || countryFor(profile) != null) return;
    if (profile.subscriptionId == licenseSubscriptionId) return;
    final key = serverCountryKey(profile.server);
    if (!_countryAttempts.add(key)) return;
    final code = await lookupServerCountry(serverHostOf(profile.server));
    if (code == null) return;
    serverCountries = {...serverCountries, key: code};
    _changed();
  }

  void noteTesting(String id) {
    _testingCounts[id] = (_testingCounts[id] ?? 0) + 1;
    notifyListeners();
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = null;
    if (!Platform.isAndroid) return;
    _poll = Timer.periodic(const Duration(seconds: 2), (_) async {
      final running = await XrayAndroid.running();
      final probed = running && await XrayAndroid.connected();
      final (up, down) = running ? await XrayAndroid.stats() : (0, 0);
      if (running != xrayOn ||
          probed != xrayProbed ||
          up != xrayUp ||
          down != xrayDown) {
        xrayOn = running;
        xrayProbed = probed;
        xrayUp = up;
        xrayDown = down;
        notifyListeners();
      }
      // Reconcile the shared phase (reopen/background truth), but
      // never while a connect/disconnect is settling: a poll that
      // lands mid-start still says "off" and used to flap the UI.
      if (mode == EngineMode.xray) {
        connectionMachine.observe(running && xrayProbed);
      }
    });
  }

  /// Reads Android's engine state now (after a start/stop tap).
  Future<void> refreshAndroidState() async {
    if (!Platform.isAndroid) return;
    xrayOn = await XrayAndroid.running();
    xrayProbed = xrayOn && await XrayAndroid.connected();
    final (up, down) = xrayOn ? await XrayAndroid.stats() : (0, 0);
    xrayUp = up;
    xrayDown = down;
    notifyListeners();
  }

  /// Waits until Android's engine reports [want] (the service starts
  /// it asynchronously, so an immediate read still says off).
  /// Returns whether [want] was reached: a timeout is a clear
  /// failure for the caller, not a silent "disconnected" the user
  /// has to tap through again. [xrayConnecting] covers the wait.
  Future<bool> settleAndroidState(bool want) async {
    if (!Platform.isAndroid) return true;
    xrayConnecting = true;
    notifyListeners();
    try {
      // Turning on waits for the probe (30s core budget), not merely
      // a running engine; turning off settles quickly.
      final tries = want ? 140 : 40;
      for (var i = 0; i < tries; i++) {
        await refreshAndroidState();
        if (want && (await XrayAndroid.probeError()).isNotEmpty) {
          return false;
        }
        if (want ? (xrayOn && xrayProbed) : !xrayOn) return true;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      await refreshAndroidState();
      return want ? (xrayOn && xrayProbed) : !xrayOn;
    } finally {
      xrayConnecting = false;
      notifyListeners();
    }
  }

  void _changed() {
    notifyListeners();
    _queueSave();
  }

  void _queueSave() {
    // _save records its own failure for flushSaves; the chain must
    // survive it so the next change still reaches disk.
    _saveTail = _saveTail.then((_) => _save(), onError: (_) => _save());
  }

  Future<void> _save() async {
    final f = file;
    if (f == null) return;
    Object? saveError;
    try {
      await f.parent.create(recursive: true);
      // The license section (token, device id, configs) is sealed;
      // manual profiles/subscriptions stay readable (the user's own
      // links, and a safer migration). A locked blob is preserved
      // verbatim. If sealing fails, the license is left out rather
      // than written as plaintext.
      Map<String, Object?>? sealedJson = _lockedLicenseBlob;
      if (sealedJson == null && _hasLicenseState) {
        try {
          final sealed = await _sealer.seal({
            'device_id': deviceId,
            'token': licenseToken,
            'info': licenseInfo?.toJson(),
            'active': licenseActive,
            'error': licenseError?.name,
            'upgrade_min_version': licenseUpgradeMinVersion,
            'upgrade_for_version': licenseUpgradeForVersion,
            'entitlements': entitlementState?.toJson(),
            'licenses': [for (final s in licenses) s.toJson()],
            'devices': [for (final d in licenseDevices) d.toJson()],
            'aether_catalog': aetherCatalog?.toJson(),
            'aether_catalog_selected_id': aetherCatalogSelectedId,
            'aether_catalog_overrides': aetherCatalogOverrides,
            'aether_catalog_initialized': aetherCatalogInitialized,
            'decoy222_enabled_ids': decoy222EnabledIds.toList(),
            'profiles': [
              for (final p in profiles)
                if (p.subscriptionId == licenseSubscriptionId) p.toJson(),
            ],
            'subscription': subscriptions
                .where((s) => s.id == licenseSubscriptionId)
                .firstOrNull
                ?.toJson(),
          });
          sealedJson = sealed.toJson();
          _lastSealedLicense = sealedJson;
        } catch (e) {
          // StateError too: the platform wrapper throws it. Never
          // drop a stored license because sealing failed once:
          // keep the previous sealed section on disk, and let
          // flushSaves report that this state was not persisted.
          saveError = e;
          sealedJson = _lastSealedLicense;
        }
      }
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(
        const JsonEncoder.withIndent('  ').convert({
          'version': 2,
          'mode': mode.name,
          'device_id': deviceId,
          'settings': settingsJson,
          'selected_id': selectedId,
          'profiles': [
            for (final p in profiles)
              if (p.subscriptionId != licenseSubscriptionId) p.toJson(),
          ],
          'subscriptions': [
            for (final s in subscriptions)
              if (s.id != licenseSubscriptionId) s.toJson(),
          ],
          'license_encrypted': ?sealedJson,
        }),
      );
      if (!Platform.isWindows) {
        // Links are secrets: owner-only, like the core's config.
        await Process.run('chmod', [
          '600',
          tmp.path,
        ]).catchError((_) => ProcessResult(0, 0, '', ''));
      }
      await tmp.rename(f.path);
      _lastSaveError = saveError;
    } catch (e) {
      // Recorded for flushSaves instead of poisoning the chain.
      _lastSaveError = e;
    }
  }

  /// The backup document for everything personal: profiles,
  /// subscriptions, groups, chains and settings. License state and
  /// license-only settings are stripped, never exported.
  String exportBackupJson() {
    final settings = Map<String, Object?>.of(settingsJson)
      ..remove('license_auto_refresh_hours')
      ..remove('license_auto_test')
      ..remove('license_policy_enabled')
      ..remove('license_policy_strategy')
      ..remove('selected_group_id')
      ..remove('selected_chain_id')
      ..remove('server_countries');
    return const JsonEncoder.withIndent('  ').convert({
      'kind': ProfileBackup.kind,
      'version': 1,
      'exported_at': DateTime.now().toUtc().toIso8601String(),
      'profiles': [
        for (final p in profiles)
          if (p.subscriptionId != licenseSubscriptionId) p.toJson(),
      ],
      'subscriptions': [
        for (final s in subscriptions)
          if (s.id != licenseSubscriptionId) s.toJson(),
      ],
      'settings': settings,
    });
  }

  /// Merges a backup in: profiles dedupe by link, subscriptions by
  /// URL, groups/chains by name and members, so importing twice or
  /// over existing data never duplicates or overwrites. Ids are
  /// remapped to fresh ones. Settings replace the current ones
  /// only when [applySettings] (the preview dialog's explicit
  /// choice); license settings and the current selection always
  /// stay. Returns what was added and what was already here.
  ({int profiles, int subscriptions, int groups, int chains, int skipped})
  importBackup(ProfileBackup backup, {bool applySettings = false}) {
    // Parse groups/chains before touching anything: a malformed
    // backup must not half-import (audit important 6).
    final backupGroups = [
      for (final e in _listOrEmpty(backup.settings['policy_groups']))
        ?PolicyGroup.fromJson(e),
    ];
    final backupChains = [
      for (final e in _listOrEmpty(backup.settings['proxy_chains']))
        ?ProxyChain.fromJson(e),
    ];
    var skipped = backup.invalid;
    final subIds = <String, String>{};
    var addedSubs = 0;
    for (final sub in backup.subscriptions) {
      final existing = subscriptions.where((s) => s.url == sub.url).firstOrNull;
      if (existing != null) {
        subIds[sub.id] = existing.id;
        skipped++;
      } else {
        final id = _newId();
        subIds[sub.id] = id;
        subscriptions.add(
          XraySubscription.fromJson({...sub.toJson(), 'id': id})!,
        );
        addedSubs++;
      }
    }
    final profileIds = <String, String>{};
    var addedProfiles = 0;
    for (final profile in backup.profiles) {
      final existing = profiles
          .where((p) => p.link == profile.link)
          .firstOrNull;
      if (existing != null) {
        profileIds[profile.id] = existing.id;
        skipped++;
        continue;
      }
      final id = _newId();
      profileIds[profile.id] = id;
      profiles.add(
        XrayProfile(
          id: id,
          name: profile.name,
          link: profile.link,
          protocol: profile.protocol,
          server: profile.server,
          subscriptionId: profile.subscriptionId == null
              ? null
              : subIds[profile.subscriptionId],
        ),
      );
      addedProfiles++;
    }
    List<String> remap(List<String> ids) => [
      for (final id in ids)
        if (profileIds[id] != null) profileIds[id]!,
    ];
    var addedGroups = 0, addedChains = 0;
    for (final group in backupGroups) {
      final members = remap(group.profileIds).toSet().toList();
      final dupe = policyGroups.any(
        (g) =>
            g.name == group.name &&
            g.profileIds.toSet().containsAll(members) &&
            members.toSet().containsAll(g.profileIds),
      );
      if (members.length < 2 || dupe) {
        skipped++;
        continue;
      }
      policyGroups.add(
        PolicyGroup(
          id: _newId(),
          name: group.name,
          strategy: group.strategy,
          profileIds: members,
        ),
      );
      addedGroups++;
    }
    for (final chain in backupChains) {
      final members = remap(chain.profileIds);
      final dupe = proxyChains.any(
        (c) => c.name == chain.name && c.profileIds.join() == members.join(),
      );
      if (members.length < 2 || dupe) {
        skipped++;
        continue;
      }
      proxyChains.add(
        ProxyChain(id: _newId(), name: chain.name, profileIds: members),
      );
      addedChains++;
    }
    if (applySettings) {
      // Groups/chains/selection/license settings are this device's:
      // keep them, take only routing/DNS/core/sort from the backup.
      final keepGroups = policyGroups;
      final keepChains = proxyChains;
      final keepGroupId = selectedGroupId;
      final keepChainId = selectedChainId;
      final keepLicenseHours = licenseAutoRefreshHours;
      final keepLicenseTest = licenseAutoTest;
      final keepLicensePolicy = licensePolicyEnabled;
      final keepLicenseStrategy = licensePolicyStrategy;
      _applySettings({...settingsJson, ...backup.settings});
      policyGroups = keepGroups;
      proxyChains = keepChains;
      selectedGroupId = keepGroupId;
      selectedChainId = keepChainId;
      licenseAutoRefreshHours = keepLicenseHours;
      licenseAutoTest = keepLicenseTest;
      licensePolicyEnabled = keepLicensePolicy;
      licensePolicyStrategy = keepLicenseStrategy;
    }
    _changed();
    return (
      profiles: addedProfiles,
      subscriptions: addedSubs,
      groups: addedGroups,
      chains: addedChains,
      skipped: skipped,
    );
  }

  /// Waits for queued saves (tests, shutdown paths). Throws the
  /// last save failure, if any, so sign-in cannot report success
  /// for a license that never reached disk in readable form.
  Future<void> flushSaves() async {
    await _saveTail;
    final error = _lastSaveError;
    if (error != null) throw error;
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }
}
