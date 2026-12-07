import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import '../app_info.dart';

/// BlueGate license activation against the BlueGateShop API. The shop
/// validates the code, caps devices, and returns the customer's
/// configs; the app never sees the subscription URL behind them.
/// The code and the device token are secrets: never logged.

/// Where the shop API lives: the shop's own domain (the workers.dev
/// guess this replaced never pointed at the shop, so activation
/// 404ed into a generic error).
const kBlueGateShopBaseUrl = 'https://bluegate.roshava.app';

/// Where trial and purchase start: the shop bot. One place, so the
/// owner can swap in the real shop bot username when it is confirmed.
const kBlueGateBotUrl = 'https://t.me/bluegateshop_bot';

String _botDeepLink(String start) {
  final separator = kBlueGateBotUrl.contains('?') ? '&' : '?';
  return '$kBlueGateBotUrl${separator}start=$start';
}

/// Bot deep link that starts a free-trial license.
String get blueGateTrialUrl => _botDeepLink('trial');

/// Bot deep link that starts a purchase or renewal.
String get blueGateBuyUrl => _botDeepLink('buy');

/// Crockford base32 body, four groups of four: BG-XXXX-XXXX-XXXX-XXXX.
final _codePattern = RegExp(r'^BG(-[0-9A-HJKMNP-TV-Z]{4}){4}$');

/// Formats whatever the user typed or pasted (lowercase, spaces, no
/// dashes, missing BG prefix) into the grouped display form. Partial
/// input formats as far as it goes, for use while typing.
String formatLicenseCode(String raw) {
  var clean = raw.toUpperCase().replaceAll(RegExp(r'[^0-9A-Z]'), '');
  if (clean.length < 2 && 'BG'.startsWith(clean)) return clean;
  if (clean.startsWith('BG')) clean = clean.substring(2);
  if (clean.length > 16) clean = clean.substring(0, 16);
  final groups = <String>[
    for (var i = 0; i < clean.length; i += 4)
      clean.substring(i, min(i + 4, clean.length)),
  ];
  return groups.isEmpty ? 'BG' : 'BG-${groups.join('-')}';
}

bool isValidLicenseCode(String raw) =>
    _codePattern.hasMatch(formatLicenseCode(raw));

/// Why a license call failed, in the shop's words where it has them.
enum LicenseErrorKind {
  invalidCode,
  revoked,
  expired,
  depleted,
  disabled,
  deviceLimit,
  rateLimited,
  upstream,
  busy,
  unauthorized,
  network,

  /// The shop answered, but not as the license API: a 404 or 5xx, a
  /// non-JSON body (a landing page, a proxy error), or an answer
  /// missing what activation needs. Distinct from a bad code and
  /// from no connection at all.
  server,
  unknown;

  /// The entitlement is gone: keep the last configs, mark inactive.
  bool get isEntitlement => switch (this) {
    revoked || expired || depleted || disabled || unauthorized => true,
    _ => false,
  };

  static LicenseErrorKind fromServer(String? error) => switch (error) {
    'invalid_code' => invalidCode,
    'revoked' => revoked,
    'expired' => expired,
    'depleted' => depleted,
    'disabled' => disabled,
    'device_limit' => deviceLimit,
    'rate_limited' => rateLimited,
    'upstream_unavailable' => upstream,
    'busy' => busy,
    'unauthorized' => unauthorized,
    _ => unknown,
  };
}

class LicenseException implements Exception {
  const LicenseException(this.kind, [this.status = 0]);

  final LicenseErrorKind kind;
  final int status;

  @override
  String toString() => 'LicenseException(${kind.name}, $status)';
}

/// What the shop says about the subscription behind the license.
class LicenseInfo {
  const LicenseInfo({
    required this.planName,
    required this.status,
    required this.expiryTime,
    required this.usedBytes,
    required this.totalBytes,
    required this.deviceCount,
    required this.deviceCap,
    required this.configsUpdatedAt,
  });

  final String planName;
  final String status;

  /// Milliseconds since epoch; 0 means no expiry.
  final int expiryTime;
  final int usedBytes;

  /// 0 means unlimited.
  final int totalBytes;
  final int deviceCount;
  final int deviceCap;
  final int configsUpdatedAt;

  /// Expiry within the next three days (already-expired counts too;
  /// the inactive state is shown separately by the caller).
  bool expiringSoon([DateTime? now]) =>
      expiryTime > 0 &&
      expiryTime <=
          (now ?? DateTime.now())
              .add(const Duration(days: 3))
              .millisecondsSinceEpoch;

  /// At least 90% of a finite quota used.
  bool get quotaAlmostUsed => totalBytes > 0 && usedBytes >= totalBytes * 0.9;

  /// Worth showing the renewal banner for.
  bool needsRenewal([DateTime? now]) => expiringSoon(now) || quotaAlmostUsed;

  /// Whole days until expiry, rounded up; null without expiry,
  /// 0 once expired.
  int? daysLeft([DateTime? now]) {
    if (expiryTime <= 0) return null;
    final ms = expiryTime - (now ?? DateTime.now()).millisecondsSinceEpoch;
    if (ms <= 0) return 0;
    return (ms + Duration.millisecondsPerDay - 1) ~/
        Duration.millisecondsPerDay;
  }

  bool expired([DateTime? now]) =>
      expiryTime > 0 &&
      expiryTime <= (now ?? DateTime.now()).millisecondsSinceEpoch;

  /// 0..1 of a finite quota; null when unlimited.
  double? get quotaFraction =>
      totalBytes > 0 ? (usedBytes / totalBytes).clamp(0, 1) : null;

  /// Bytes left of a finite quota; null when unlimited.
  int? get remainingBytes =>
      totalBytes > 0 ? (totalBytes - usedBytes).clamp(0, totalBytes) : null;

  Map<String, Object?> toJson() => {
    'plan_name': planName,
    'status': status,
    'expiry_time': expiryTime,
    'used_bytes': usedBytes,
    'total_bytes': totalBytes,
    'device_count': deviceCount,
    'device_cap': deviceCap,
    'configs_updated_at': configsUpdatedAt,
  };

  static LicenseInfo? fromJson(Object? j) {
    if (j is! Map<String, Object?>) return null;
    int num_(Object? v) => v is num ? v.toInt() : 0;
    return LicenseInfo(
      planName: '${j['plan_name'] ?? ''}',
      status: '${j['status'] ?? ''}',
      expiryTime: num_(j['expiry_time']),
      usedBytes: num_(j['used_bytes']),
      totalBytes: num_(j['total_bytes']),
      deviceCount: num_(j['device_count']),
      deviceCap: num_(j['device_cap']),
      configsUpdatedAt: num_(j['configs_updated_at']),
    );
  }
}

/// A successful activate/configs answer.
class LicenseResult {
  const LicenseResult({this.token, required this.info, required this.configs});

  /// Only on activate; re-activation rotates it.
  final String? token;
  final LicenseInfo info;
  final List<String> configs;
}

/// One HTTP round trip; injectable for tests.
typedef LicenseTransport = Future<({int status, String body})> Function(
  String method,
  Uri url,
  Map<String, String> headers,
  String? body,
);

Future<({int status, String body})> _httpsTransport(
  String method,
  Uri url,
  Map<String, String> headers,
  String? body,
) async {
  if (url.scheme != 'https') {
    throw const LicenseException(LicenseErrorKind.network);
  }
  final client = HttpClient()
    ..connectionTimeout = const Duration(seconds: 15)
    ..userAgent = 'BlueGate VPN';
  try {
    final request = await client.openUrl(method, url);
    headers.forEach(request.headers.set);
    if (body != null) request.write(body);
    final response = await request.close().timeout(const Duration(seconds: 20));
    final bytes = <int>[];
    await for (final chunk in response) {
      bytes.addAll(chunk);
      if (bytes.length > 2 * 1024 * 1024) {
        throw const LicenseException(LicenseErrorKind.server);
      }
    }
    return (
      status: response.statusCode,
      body: utf8.decode(bytes, allowMalformed: true),
    );
  } on LicenseException {
    rethrow;
  } on Exception {
    throw const LicenseException(LicenseErrorKind.network);
  } finally {
    client.close(force: true);
  }
}

class LicenseClient {
  LicenseClient({LicenseTransport? transport, String? baseUrl})
    : _transport = transport ?? _httpsTransport,
      _base = baseUrl ?? kBlueGateShopBaseUrl;

  final LicenseTransport _transport;
  final String _base;

  Future<LicenseResult> activate({
    required String code,
    required String deviceId,
  }) async {
    final j = await _call(
      'POST',
      '/api/license/activate',
      body: {
        'code': formatLicenseCode(code),
        'deviceId': deviceId,
        'deviceName': deviceName(),
        'platform': Platform.operatingSystem,
        'appVersion': appVersion,
      },
    );
    return _result(j, needToken: true);
  }

  Future<LicenseResult> configs(String token) async {
    final j = await _call('GET', '/api/license/configs', token: token);
    return _result(j);
  }

  Future<({int deviceCount, int deviceCap})> deactivate(String token) async {
    final j = await _call('POST', '/api/license/deactivate', token: token);
    int num_(Object? v) => v is num ? v.toInt() : 0;
    return (
      deviceCount: num_(j['deviceCount']),
      deviceCap: num_(j['deviceCap']),
    );
  }

  Future<Map<String, Object?>> _call(
    String method,
    String path, {
    String? token,
    Map<String, Object?>? body,
  }) async {
    final answer = await _transport(method, Uri.parse('$_base$path'), {
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    }, body == null ? null : jsonEncode(body));
    final Object? decoded;
    try {
      decoded = jsonDecode(answer.body);
    } on FormatException {
      // Not the license API answering (not deployed there, a landing
      // page, a proxy error page): never blame the code for it.
      throw LicenseException(LicenseErrorKind.server, answer.status);
    }
    if (decoded is! Map<String, Object?> || decoded['ok'] != true) {
      final error = decoded is Map<String, Object?>
          ? decoded['error'] as String?
          : null;
      var kind = LicenseErrorKind.fromServer(error);
      if (kind == LicenseErrorKind.unknown) {
        // No reason given: the status still tells the story.
        kind = switch (answer.status) {
          429 => LicenseErrorKind.rateLimited,
          404 || >= 500 => LicenseErrorKind.server,
          _ => LicenseErrorKind.unknown,
        };
      }
      throw LicenseException(kind, answer.status);
    }
    return decoded;
  }

  LicenseResult _result(Map<String, Object?> j, {bool needToken = false}) {
    int num_(Object? v) => v is num ? v.toInt() : 0;
    final sub = j['subscription'];
    final token = j['token'] as String?;
    if (needToken && (token == null || token.isEmpty)) {
      throw const LicenseException(LicenseErrorKind.server);
    }
    return LicenseResult(
      token: token,
      info: LicenseInfo(
        planName: sub is Map ? '${sub['planName'] ?? ''}' : '',
        status: sub is Map ? '${sub['status'] ?? ''}' : '',
        expiryTime: sub is Map ? num_(sub['expiryTime']) : 0,
        usedBytes: sub is Map ? num_(sub['usedBytes']) : 0,
        totalBytes: sub is Map ? num_(sub['totalBytes']) : 0,
        deviceCount: num_(j['deviceCount']),
        deviceCap: num_(j['deviceCap']),
        configsUpdatedAt: num_(j['configsUpdatedAt']),
      ),
      configs: [
        for (final c in (j['configs'] as List<Object?>? ?? const []))
          if (c is String && c.trim().isNotEmpty) c.trim(),
      ],
    );
  }

  static String deviceName() {
    try {
      final host = Platform.localHostname.trim();
      if (host.isNotEmpty) return host;
    } on Exception {
      // Some platforms refuse; the OS name still identifies the slot.
    }
    return Platform.operatingSystem;
  }
}

/// A stable per-install device id, generated once and persisted by
/// the profile store beside the token.
String newDeviceId() {
  final random = Random.secure();
  final hex = [
    for (var i = 0; i < 16; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
  return 'bg-$hex';
}
