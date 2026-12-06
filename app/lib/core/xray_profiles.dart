import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'license.dart';
import 'xray_android.dart';

/// Which connection engine the home power button drives: Mozilla's
/// servers, or BlueGate (Xray) with the selected profile.
enum EngineMode { mozilla, xray }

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

  /// vless, vmess, trojan, or ss.
  final String protocol;

  /// host:port the profile connects to.
  final String server;

  /// The subscription it came from; null for a hand-added profile.
  final String? subscriptionId;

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

const profileSchemes = {'vless', 'vmess', 'trojan', 'ss'};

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
  if (url.scheme != 'https') {
    throw const FormatException('subscription URL must be https');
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

/// The profiles, subscriptions, selection, and engine mode, kept in
/// `xray-profiles.json` in the data folder beside the core's files
/// (owner-only where the platform has file modes: links are secrets).
class XrayProfileStore extends ChangeNotifier {
  XrayProfileStore({this.file, SubscriptionFetcher? fetcher})
    : _fetcher = fetcher ?? _fetchHttps;

  final File? file;
  final SubscriptionFetcher _fetcher;

  List<XrayProfile> profiles = [];
  List<XraySubscription> subscriptions = [];
  String? selectedId;
  EngineMode mode = EngineMode.mozilla;

  /// The BlueGate license, when activated: its configs live in the
  /// managed subscription [licenseSubscriptionId]. Token and device
  /// id are secrets, kept in this same owner-only file.
  static const licenseSubscriptionId = 'license';
  String? deviceId;
  String? licenseToken;
  LicenseInfo? licenseInfo;
  bool licenseActive = false;
  LicenseErrorKind? licenseError;

  bool get hasLicense => licenseToken != null;

  /// The stable device id, generated on first use.
  String ensureDeviceId() => deviceId ??= newDeviceId();

  /// Measured delays by profile id, in milliseconds; -1 did not answer.
  final Map<String, int> delays = {};
  final Set<String> testing = {};

  /// Android's engine state, polled while BlueGate mode is chosen (the
  /// core status there still speaks for Mozilla).
  bool xrayOn = false;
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
  }) async {
    final store = XrayProfileStore(
      file: File('$dataDir${Platform.pathSeparator}xray-profiles.json'),
      fetcher: fetcher,
    );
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
        store.mode = EngineMode.values.asNameMap()[j['mode']] ?? store.mode;
        final license = j['license'];
        if (license is Map<String, Object?>) {
          store.deviceId = license['device_id'] as String?;
          store.licenseToken = license['token'] as String?;
          store.licenseInfo = LicenseInfo.fromJson(license['info']);
          store.licenseActive = license['active'] == true;
          store.licenseError = LicenseErrorKind.values
              .asNameMap()[license['error']];
        }
      }
    } on FileSystemException {
      // First run: empty.
    } on FormatException {
      // A broken file: empty, rewritten on the next change.
    }
    store._startPolling();
    return store;
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${(_seq++).toRadixString(36)}';

  /// Adds every usable link in [text] (one per line) as a hand-added
  /// profile. Returns how many were added and how many lines failed.
  ({int added, int bad}) addLinks(String text) {
    var added = 0, bad = 0;
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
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
        bad++;
      }
    }
    if (added > 0) {
      selectedId ??= profiles.last.id;
      _changed();
    }
    return (added: added, bad: bad);
  }

  /// Adds a subscription and fetches it at once. Throws when the URL
  /// is not https or the fetch fails; nothing is kept then.
  Future<XraySubscription> addSubscription(String name, String url) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
      throw const FormatException('subscription URL must be https');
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
    if (!Platform.isAndroid || mode != EngineMode.xray) return;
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

  void _changed() {
    notifyListeners();
    _saveTail = _saveTail.then((_) => _save());
  }

  Future<void> _save() async {
    final f = file;
    if (f == null) return;
    try {
      await f.parent.create(recursive: true);
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(
        const JsonEncoder.withIndent('  ').convert({
          'mode': mode.name,
          'selected_id': selectedId,
          'profiles': [for (final p in profiles) p.toJson()],
          'subscriptions': [for (final s in subscriptions) s.toJson()],
          'license': {
            'device_id': deviceId,
            'token': licenseToken,
            'info': licenseInfo?.toJson(),
            'active': licenseActive,
            'error': licenseError?.name,
          },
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

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }
}
