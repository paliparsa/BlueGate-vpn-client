import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'license.dart';
import 'profile_editor.dart';
import 'secure_store.dart';
import 'xray_android.dart';

/// Which connection engine the home power button drives: Mozilla's
/// servers, or BlueGate (Xray) with the selected profile.
enum EngineMode { mozilla, xray }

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

/// How profile lists are ordered.
enum ProfileSort { none, name, delay }

/// Whether [value] is a usable remote DNS entry: empty (the
/// defaults), an IP, a hostname, or an https:// DoH URL. Mirrors
/// xrayprofile.ValidateDNSServer in the Go core.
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

  /// vless, vmess, trojan, ss, socks, http, or custom.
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
        subscriptionId: j['subscription_id'] as String?,
      );
    } on FormatException {
      return null;
    }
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
  });

  final String id;
  final String name;
  final String url;
  final DateTime? updatedAt;

  /// The BlueGate license group: brought in by activation, refreshed
  /// from the shop, never edited or deleted by hand.
  final bool managed;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'url': url,
    'updated_at': updatedAt?.toIso8601String(),
    'managed': managed,
  };

  static XraySubscription? fromJson(Object? j) {
    if (j is! Map<String, Object?>) return null;
    final id = j['id'], url = j['url'];
    if (id is! String || url is! String) return null;
    return XraySubscription(
      id: id,
      name: j['name'] is String && (j['name'] as String).isNotEmpty
          ? j['name'] as String
          : url,
      url: url,
      updatedAt: DateTime.tryParse('${j['updated_at']}'),
      managed: j['managed'] == true,
    );
  }

  XraySubscription copyWith({DateTime? updatedAt}) => XraySubscription(
    id: id,
    name: name,
    url: url,
    updatedAt: updatedAt ?? this.updatedAt,
    managed: managed,
  );
}

/// What [parseProfileLink] reads out of a share link.
typedef ParsedProfile = ({String name, String protocol, String server});

const profileSchemes = {
  'vless',
  'vmess',
  'trojan',
  'ss',
  'socks',
  'http',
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

/// Fetches a subscription body; injectable for tests.
typedef SubscriptionFetcher = Future<String> Function(Uri url);

Future<String> _fetchHttps(Uri url) async {
  if (url.scheme != 'https' && url.scheme != 'http') {
    throw const FormatException('subscription URL must be http or https');
  }
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..userAgent = 'BlueGate VPN';
  try {
    final request = await client.getUrl(url);
    final response = await request.close().timeout(const Duration(seconds: 20));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException('HTTP ${response.statusCode}', uri: url);
    }
    final bytes = <int>[];
    await for (final chunk in response) {
      bytes.addAll(chunk);
      if (bytes.length > 2 * 1024 * 1024) {
        throw const HttpException('subscription too large');
      }
    }
    return utf8.decode(bytes, allowMalformed: true);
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
        uri.userInfo.isEmpty) {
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

/// The profiles, subscriptions, selection, and engine mode, kept in
/// `xray-profiles.json` in the data folder beside the core's files
/// (owner-only where the platform has file modes: links are secrets).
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

  /// License refresh backoff (package 7): transient failures push
  /// the next automatic refresh out; manual refresh ignores it.
  int licenseRefreshFailures = 0;
  DateTime? licenseRefreshNotBefore;

  List<XrayProfile> profiles = [];
  List<XraySubscription> subscriptions = [];
  String? selectedId;
  EngineMode mode = EngineMode.xray;

  /// The Xray settings (package 6), persisted with the profiles.
  XrayRouting routing = XrayRouting.global;
  String remoteDns = '';
  bool sniffing = true;
  bool mux = false;
  ProfileSort sort = ProfileSort.none;

  /// Subscription auto-update interval in hours; 0 is off.
  int subAutoUpdateHours = 0;

  /// The settings as the engines take them (desktop API fields and
  /// the Android options JSON share these names).
  Map<String, Object?> get engineOptions => {
    'routing': routing.wire,
    'remote_dns': remoteDns,
    'sniffing': sniffing,
    'mux': mux,
  };

  String get engineOptionsJson => jsonEncode(engineOptions);

  void setRouting(XrayRouting value) {
    if (routing == value) return;
    routing = value;
    _changed();
  }

  void setRemoteDns(String value) {
    final v = value.trim();
    if (remoteDns == v) return;
    remoteDns = v;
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

  void setSort(ProfileSort value) {
    if (sort == value) return;
    sort = value;
    _changed();
  }

  void setSubAutoUpdateHours(int value) {
    if (subAutoUpdateHours == value) return;
    subAutoUpdateHours = value;
    _changed();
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

  /// Subscriptions whose auto-update is due at [now].
  List<XraySubscription> dueSubscriptions(DateTime now) {
    if (subAutoUpdateHours <= 0) return const [];
    final interval = Duration(hours: subAutoUpdateHours);
    return [
      for (final sub in subscriptions)
        if (!sub.managed &&
            (sub.updatedAt == null ||
                now.difference(sub.updatedAt!) >= interval))
          sub,
    ];
  }

  /// Updates every due subscription, best effort: one failing
  /// subscription does not stop the others. Returns how many
  /// updated. Checked on app start and when profiles open.
  Future<int> autoUpdateSubscriptions({DateTime? now}) async {
    var updated = 0;
    for (final sub in dueSubscriptions(now ?? DateTime.now())) {
      try {
        await updateSubscription(sub.id);
        updated++;
      } on Exception {
        // Offline or the provider is down: try again next check.
      }
    }
    return updated;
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

  bool get hasLicense => licenseToken != null;

  /// Set by the home page when it sends the user to the BlueGate
  /// storefront/license tab; consumed by the profiles page on open.
  /// Transient: never persisted.
  bool openBlueGateTabOnce = false;

  bool get _hasLicenseState =>
      deviceId != null ||
      licenseToken != null ||
      profiles.any((p) => p.subscriptionId == licenseSubscriptionId);

  void _readLicense(Map<String, Object?> license) {
    deviceId = license['device_id'] as String?;
    licenseToken = license['token'] as String?;
    licenseInfo = LicenseInfo.fromJson(license['info']);
    licenseActive = license['active'] == true;
    licenseError = LicenseErrorKind.values.asNameMap()[license['error']];
    final sealedProfiles = license['profiles'];
    if (sealedProfiles is List<Object?>) {
      profiles.addAll([
        for (final p in sealedProfiles) ?XrayProfile.fromJson(p),
      ]);
    }
    final sealedSub = XraySubscription.fromJson(license['subscription']);
    if (sealedSub != null &&
        !subscriptions.any((s) => s.id == licenseSubscriptionId)) {
      subscriptions.add(sealedSub);
    }
  }

  /// The stable device id, generated on first use.
  String ensureDeviceId() => deviceId ??= newDeviceId();

  /// Measured delays by profile id, in milliseconds; -1 did not answer.
  final Map<String, int> delays = {};
  final Set<String> testing = {};

  /// Android's engine state, polled while BlueGate mode is chosen (the
  /// core status there still speaks for Mozilla).
  bool xrayOn = false;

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
          for (final p in (j['profiles'] as List<Object?>? ?? const []))
            ?XrayProfile.fromJson(p),
        ];
        store.subscriptions = [
          for (final s in (j['subscriptions'] as List<Object?>? ?? const []))
            ?XraySubscription.fromJson(s),
        ];
        store.selectedId = j['selected_id'] as String?;
        final settings = j['settings'];
        if (settings is Map<String, Object?>) {
          store.routing = XrayRouting.fromWire(settings['routing']);
          store.remoteDns = settings['remote_dns'] as String? ?? '';
          store.sniffing = settings['sniffing'] != false;
          store.mux = settings['mux'] == true;
          store.sort =
              ProfileSort.values.asNameMap()[settings['sort']] ??
              ProfileSort.none;
          final hours = settings['sub_auto_update_hours'];
          store.subAutoUpdateHours = hours is int && hours > 0 ? hours : 0;
        }
        store.mode = EngineMode.values.asNameMap()[j['mode']] ?? store.mode;
        final sealed = SealedLicense.fromJson(j['license_encrypted']);
        if (sealed != null) {
          try {
            final license = await store._sealer.open(sealed);
            store._readLicense(license);
          } on Exception {
            // Wrong/gone key or tampering: keep the blob untouched.
            store._lockedLicenseBlob =
                j['license_encrypted'] as Map<String, Object?>;
            store.licenseError = LicenseErrorKind.unknown;
          }
        } else if (j['license'] is Map<String, Object?>) {
          // Pre-package-7 plaintext: read it, then rewrite sealed.
          store._readLicense(j['license'] as Map<String, Object?>);
          migratePlaintext = store._hasLicenseState;
        }
      }
    } on FileSystemException {
      // First run: empty.
    } on FormatException {
      // A broken file: empty, rewritten on the next change.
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

  /// Fetches [id] again and replaces its profiles. The selection
  /// follows its link when the new list still holds it. Returns how
  /// many profiles it brought and how many lines were unusable.
  Future<({int added, int bad})> updateSubscription(String id) async {
    final sub = subscriptions.firstWhere((s) => s.id == id);
    if (sub.managed) {
      throw const FormatException('managed subscription');
    }
    final body = await _fetcher(Uri.parse(sub.url));
    final decoded = decodeSubscriptionBody(body);
    if (decoded.links.isEmpty) {
      throw const FormatException('subscription has no profiles');
    }
    final selectedLink = selected?.link;
    final keptIds = {
      for (final p in profiles)
        if (p.subscriptionId == id) p.link: p.id,
    };
    profiles.removeWhere((p) => p.subscriptionId == id);
    for (final link in decoded.links) {
      final parsed = parseProfileLink(link);
      profiles.add(
        XrayProfile(
          id: keptIds[link] ?? _newId(),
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
    subscriptions = [
      for (final s in subscriptions)
        s.id == id ? s.copyWith(updatedAt: DateTime.now()) : s,
    ];
    _changed();
    return (added: decoded.links.length, bad: decoded.bad);
  }

  /// Takes in a successful activate/configs answer: the managed
  /// BlueGate group is replaced wholesale. The selection follows its
  /// link; on activation ([selectFirst]) the first license profile
  /// is chosen. Returns whether the selected link changed, so a live
  /// connection can be re-applied.
  bool applyLicense(LicenseResult result, {bool selectFirst = false}) {
    _lockedLicenseBlob = null;
    final beforeLink = selected?.link;
    if (result.token != null) licenseToken = result.token;
    licenseInfo = result.info;
    licenseActive = true;
    licenseError = null;
    const id = licenseSubscriptionId;
    final keptIds = {
      for (final p in profiles)
        if (p.subscriptionId == id) p.link: p.id,
    };
    profiles.removeWhere((p) => p.subscriptionId == id);
    final brought = <XrayProfile>[];
    for (final link in result.configs) {
      try {
        final parsed = parseProfileLink(link);
        brought.add(
          XrayProfile(
            id: keptIds[link] ?? _newId(),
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
    subscriptions.add(
      XraySubscription(
        id: id,
        name: 'BlueGate',
        url: '',
        updatedAt: DateTime.now(),
        managed: true,
      ),
    );
    if (selectFirst && brought.isNotEmpty) {
      selectedId = brought.first.id;
    } else if (!profiles.any((p) => p.id == selectedId)) {
      final again = profiles.where((p) => p.link == beforeLink);
      selectedId = again.isNotEmpty
          ? again.first.id
          : (brought.isNotEmpty
                ? brought.first.id
                : (profiles.isEmpty ? null : profiles.first.id));
    }
    _changed();
    return selected?.link != beforeLink;
  }

  /// The entitlement is gone (expired, revoked, ...): the last
  /// configs stay, marked inactive, until the user sorts it out.
  void markLicenseInactive(LicenseErrorKind kind) {
    licenseActive = false;
    licenseError = kind;
    _changed();
  }

  /// Forgets the license here: token, info, and its profiles.
  void clearLicense() {
    _lockedLicenseBlob = null;
    licenseToken = null;
    licenseInfo = null;
    licenseActive = false;
    licenseError = null;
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
    delays.removeWhere((k, _) => gone.contains(k));
    if (gone.contains(selectedId)) {
      selectedId = profiles.isEmpty ? null : profiles.first.id;
    }
    _changed();
  }

  void select(String id) {
    if (selectedId == id) return;
    selectedId = id;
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
    testing.remove(id);
    notifyListeners();
  }

  void noteTesting(String id) {
    testing.add(id);
    notifyListeners();
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = null;
    if (!Platform.isAndroid) return;
    _poll = Timer.periodic(const Duration(seconds: 2), (_) async {
      final running = await XrayAndroid.running();
      final (up, down) = running ? await XrayAndroid.stats() : (0, 0);
      if (running != xrayOn || up != xrayUp || down != xrayDown) {
        xrayOn = running;
        xrayUp = up;
        xrayDown = down;
        notifyListeners();
      }
    });
  }

  /// Reads Android's engine state now (after a start/stop tap).
  Future<void> refreshAndroidState() async {
    if (!Platform.isAndroid) return;
    xrayOn = await XrayAndroid.running();
    final (up, down) = xrayOn ? await XrayAndroid.stats() : (0, 0);
    xrayUp = up;
    xrayDown = down;
    notifyListeners();
  }

  /// Waits until Android's engine reports [want] (the service starts
  /// it asynchronously, so an immediate read still says off), or
  /// gives up after a few seconds and reports what is true then.
  /// [xrayConnecting] covers the wait for the UI.
  Future<void> settleAndroidState(bool want) async {
    if (!Platform.isAndroid) return;
    xrayConnecting = true;
    notifyListeners();
    try {
      for (var i = 0; i < 24; i++) {
        await refreshAndroidState();
        if (xrayOn == want) return;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
      await refreshAndroidState();
    } finally {
      xrayConnecting = false;
      notifyListeners();
    }
  }

  void _changed() {
    notifyListeners();
    _saveTail = _saveTail.then((_) => _save());
  }

  Future<void> _save() async {
    final f = file;
    if (f == null) return;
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
        } on Exception {
          sealedJson = null;
        }
      }
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(
        const JsonEncoder.withIndent('  ').convert({
          'version': 2,
          'mode': mode.name,
          'settings': {
            'routing': routing.wire,
            'remote_dns': remoteDns,
            'sniffing': sniffing,
            'mux': mux,
            'sort': sort.name,
            'sub_auto_update_hours': subAutoUpdateHours,
          },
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
    } on FileSystemException {
      // Not fatal: the choice holds until the app quits.
    }
  }

  /// Waits for queued saves (tests, shutdown paths).
  Future<void> flushSaves() => _saveTail;

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }
}
