import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';

import '../app_info.dart';
import 'aether.dart';
import 'ed25519.dart';
import 'profile_editor.dart' show sha256Hex;

/// A malformed shop answer must read as a server error, never a
/// TypeError that wedges the sign-in dialog (audit important 7).
String? _strOrNull(Object? v) => v is String ? v : null;

Map<String, bool> _accessesFrom(Object? v) => {
  if (v is Map)
    for (final e in v.entries)
      if (e.key is String && e.value is bool) e.key as String: e.value as bool,
};

bool? _boolOrNull(Object? v) => v is bool ? v : null;

/// Security package 2 (app 1.87): pinned shop Ed25519 public keys,
/// kid -> base64url raw key. The pin is taken from an authenticated
/// shop answer (TLS + device token / license code) and persisted in
/// the sealed license; offline tokens must verify under a pinned
/// key. Rotation/recovery re-pins the same online way; the previous
/// pins are kept (max 3) so tokens issued before a rotation verify
/// until they expire (<=72h). A kid is only accepted when it is the
/// shop's derivation from the key itself, so a response cannot pair
/// a known kid with a different key.
Map<String, String> _signingKeysFrom(Object? v) {
  final out = <String, String>{};
  if (v is Map) {
    for (final e in v.entries) {
      if (e.key is String &&
          e.value is String &&
          _kidMatchesKey(e.key as String, e.value as String)) {
        out[e.key as String] = e.value as String;
      }
      if (out.length >= 3) break;
    }
  }
  return out;
}

bool _kidMatchesKey(String kid, String publicKeyB64) {
  try {
    final raw = base64Url.decode(
      publicKeyB64.padRight((publicKeyB64.length + 3) ~/ 4 * 4, '='),
    );
    return raw.length == 32 && kid == 'bg1-${sha256Hex(raw).substring(0, 16)}';
  } on Exception {
    return false;
  }
}

/// The `signingKey` object riding a shop answer, as a one-entry pin
/// set; empty when absent/invalid (pre-key shop, closed license).
Map<String, String> _signingKeyFromResponse(Map<String, Object?> j) {
  final raw = j['signingKey'];
  if (raw is Map && raw['alg'] == 'EdDSA') {
    return _signingKeysFrom({raw['kid']: raw['publicKey']});
  }
  return const {};
}

/// Current pins first, then previous ones, capped at 3.
Map<String, String> mergeSigningKeys(
  Map<String, String> current,
  Map<String, String> previous,
) {
  final out = <String, String>{...current};
  for (final e in previous.entries) {
    if (out.length >= 3) break;
    out.putIfAbsent(e.key, () => e.value);
  }
  return out;
}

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

  /// App-login outcomes: the one automatic trial is already used,
  /// trials are switched off, the account is blocked, or the user
  /// rejected the login in the bot.
  trialUsed,
  trialDisabled,
  blocked,
  rejected,

  /// Security package 3: the shop's minimum app version is above
  /// this build. Not a license problem — the license and token
  /// stay valid, but every connect gate locks fail-closed until
  /// the user updates from the original source and a refresh
  /// succeeds. No in-app update button/link/banner is shown.
  upgradeRequired,

  /// The shop answered, but not as the license API: a 404 or 5xx, a
  /// non-JSON body (a landing page, a proxy error), or an answer
  /// missing what activation needs. Distinct from a bad code and
  /// from no connection at all.
  server,
  unknown;

  /// The entitlement is gone (or, for upgradeRequired, unusable
  /// from this build): managed configs/catalog are cleared, the
  /// gates close and the live connection is disconnected, while
  /// the token and personal data are preserved.
  bool get isEntitlement => switch (this) {
    revoked ||
    expired ||
    depleted ||
    disabled ||
    unauthorized ||
    upgradeRequired => true,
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
    'upstream_unavailable' || 'provider' || 'internal' => upstream,
    'busy' => busy,
    'unauthorized' ||
    'deleted' ||
    'not_found' ||
    'license_deleted' ||
    'license_not_found' => unauthorized,
    'trial_used' => trialUsed,
    'trial_disabled' => trialDisabled,
    'blocked' => blocked,
    'rejected' => rejected,
    'upgrade_required' ||
    'upgradeRequired' ||
    'app_upgrade_required' ||
    'version_too_old' ||
    'unsupported_version' ||
    'min_version' => upgradeRequired,
    _ => unknown,
  };
}

class LicenseException implements Exception {
  const LicenseException(
    this.kind, [
    this.status = 0,
    this.retryAfter,
    this.devices = const [],
    this.deviceCount = 0,
    this.deviceCap = 0,
  ]) : minAppVersion = null,
       serverMessage = null;

  const LicenseException.upgrade({
    this.status = 0,
    this.minAppVersion,
    this.serverMessage,
  }) : kind = LicenseErrorKind.upgradeRequired,
       retryAfter = null,
       devices = const [],
       deviceCount = 0,
       deviceCap = 0;

  final LicenseErrorKind kind;
  final int status;

  /// On upgradeRequired, the shop's minimum app version when it
  /// sent a usable one ("1.88.0"); null when it sent none. The UI
  /// shows its own localized text, never [serverMessage] raw.
  final String? minAppVersion;
  final String? serverMessage;

  /// On device_limit the shop may list the active devices so the
  /// app can offer removing an old one and retrying in place.
  final List<LicenseDevice> devices;
  final int deviceCount;
  final int deviceCap;

  /// Server-requested wait before retrying, when it sent one.
  final Duration? retryAfter;

  bool get isTransient => switch (kind) {
    LicenseErrorKind.network ||
    LicenseErrorKind.busy ||
    LicenseErrorKind.rateLimited ||
    LicenseErrorKind.upstream ||
    LicenseErrorKind.server => true,
    _ => false,
  };

  @override
  String toString() => 'LicenseException(${kind.name}, $status)';
}

/// Compares dotted numeric versions ("1.87.1" vs "1.88"): build
/// and pre-release suffixes are ignored, missing parts read as 0.
/// Returns negative/zero/positive like [Comparable.compareTo].
int compareAppVersions(String a, String b) {
  List<int> parts(String v) => [
    for (final part in v.split(RegExp(r'[+-]')).first.split('.'))
      int.tryParse(part.trim()) ?? 0,
  ];
  final pa = parts(a);
  final pb = parts(b);
  for (var i = 0; i < max(pa.length, pb.length); i++) {
    final x = i < pa.length ? pa[i] : 0;
    final y = i < pb.length ? pb[i] : 0;
    if (x != y) return x.compareTo(y);
  }
  return 0;
}

final _versionPattern = RegExp(r'^\d+(\.\d+){0,3}([+-][0-9A-Za-z.-]+)?$');

/// A version string safe to show and compare, or null. Shop input
/// is never trusted into the UI unchecked.
String? cleanAppVersion(Object? v) {
  if (v is! String) return null;
  final s = v.trim();
  return s.length <= 32 && _versionPattern.hasMatch(s) ? s : null;
}

/// The shop's upgrade demand riding an answer, when there is one.
class UpgradeRequirement {
  const UpgradeRequirement({this.minAppVersion, this.serverMessage});

  final String? minAppVersion;
  final String? serverMessage;
}

/// Reads an upgrade demand from a shop answer, defensively across
/// the shapes the shop may send (security package 3):
/// `{error|code: 'upgrade_required', minAppVersion, message}`,
/// the same nested under `error: {code, ...}` or `upgrade: {...}`,
/// an `upgradeRequired: true` flag, HTTP 426, or a bare
/// `minAppVersion` above this build. A more specific error code
/// (revoked, expired, ...) wins over a bare minimum version, so
/// its own handling and message stay exact. A minimum at or below
/// this build, and answers without any of these fields (older
/// shop), return null and change nothing.
UpgradeRequirement? upgradeRequirementFromResponse(
  Map<String, Object?> j, {
  int status = 0,
  String currentVersion = appVersion,
}) {
  final nested = <Map<dynamic, dynamic>>[
    if (j['error'] is Map) j['error'] as Map,
    if (j['upgrade'] is Map) j['upgrade'] as Map,
    if (j['data'] is Map) j['data'] as Map,
  ];
  Object? pick(List<String> keys) {
    for (final key in keys) {
      if (j[key] != null) return j[key];
    }
    for (final map in nested) {
      for (final key in keys) {
        if (map[key] != null) return map[key];
      }
    }
    return null;
  }

  final codes = <String>[
    for (final v in [
      j['error'],
      j['code'],
      j['errorCode'],
      j['error_code'],
      j['status'],
      for (final map in nested) ...[map['code'], map['error'], map['type']],
    ])
      if (v is String) v,
  ];
  final minVersion = cleanAppVersion(
    pick(const [
      'minAppVersion',
      'min_app_version',
      'minimumAppVersion',
      'minimum_app_version',
      'minVersion',
      'min_version',
      'requiredVersion',
      'requiredAppVersion',
      'required_app_version',
    ]),
  );
  final rawMessage = pick(const ['message', 'errorMessage', 'error_message']);
  final message = rawMessage is String && rawMessage.trim().isNotEmpty
      ? rawMessage.trim().substring(0, min(rawMessage.trim().length, 300))
      : null;
  final flagged =
      j['upgradeRequired'] == true ||
      j['upgrade_required'] == true ||
      j['requiresUpgrade'] == true ||
      nested.any((map) => map['upgradeRequired'] == true);
  final explicit = codes.any(
    (code) =>
        LicenseErrorKind.fromServer(code) == LicenseErrorKind.upgradeRequired,
  );
  if (explicit || flagged || status == 426) {
    return UpgradeRequirement(
      minAppVersion: minVersion,
      serverMessage: message,
    );
  }
  // Bare minimum version: only when it is above this build and no
  // more specific error already explains the answer.
  final specific = codes.any(
    (code) => LicenseErrorKind.fromServer(code) != LicenseErrorKind.unknown,
  );
  if (!specific &&
      minVersion != null &&
      compareAppVersions(currentVersion, minVersion) < 0) {
    return UpgradeRequirement(
      minAppVersion: minVersion,
      serverMessage: message,
    );
  }
  return null;
}

/// One active device on the license (package 3 device list).
/// Ids are the shop's device record ids; names/platforms are
/// display only. [current] marks this device when the shop (or
/// the local device id) says so.
class LicenseDevice {
  const LicenseDevice({
    required this.id,
    this.name = '',
    this.platform = '',
    this.appVersion = '',
    this.city = '',
    this.country = '',
    this.createdAt = 0,
    this.lastSeenAt = 0,
    this.current = false,
  });

  final String id;
  final String name;
  final String platform;
  final String appVersion;
  final String city;
  final String country;
  final int createdAt;
  final int lastSeenAt;
  final bool current;

  LicenseDevice copyWith({bool? current}) => LicenseDevice(
    id: id,
    name: name,
    platform: platform,
    appVersion: appVersion,
    city: city,
    country: country,
    createdAt: createdAt,
    lastSeenAt: lastSeenAt,
    current: current ?? this.current,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'platform': platform,
    'app_version': appVersion,
    'city': city,
    'country': country,
    'created_at': createdAt,
    'last_seen_at': lastSeenAt,
    'current': current,
  };

  static LicenseDevice? fromJson(Object? j) {
    if (j is! Map) return null;
    int num_(Object? v) => v is num ? v.toInt() : 0;
    String str(Object? v) => v is String ? v : '';
    final id = str(j['id']);
    if (id.isEmpty || id.length > 128) return null;
    return LicenseDevice(
      id: id,
      name: str(j['name']),
      platform: str(j['platform']),
      appVersion: str(j['appVersion'] ?? j['app_version']),
      city: str(j['city']),
      country: str(j['country']),
      createdAt: num_(j['createdAt'] ?? j['created_at']),
      lastSeenAt: num_(j['lastSeenAt'] ?? j['last_seen_at']),
      current: j['current'] == true,
    );
  }

  static List<LicenseDevice> listFrom(Object? j) => [
    if (j is List)
      for (final d in j.take(50)) ?LicenseDevice.fromJson(d),
  ];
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
    this.planKind = '',
    this.trafficMode = '',
    this.accesses = const {},
    this.deliveryMode = '',
    this.configsExpected,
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

  /// App-subscription metadata from the shop (v1.81+). Older shop
  /// answers omit these; empty/null means "not stated", never a
  /// licence to treat a broken volume answer as access-only.
  final String planKind;
  final String trafficMode;
  final Map<String, bool> accesses;
  final String deliveryMode;
  final bool? configsExpected;

  /// Whether an empty BlueGate config list is the intended state:
  /// an access-only plan, BlueGate access switched off, or the
  /// shop explicitly saying no configs are expected. An explicit
  /// configsExpected=true wins over stale plan fields.
  bool get configsNotExpected => configsExpected != null
      ? !configsExpected!
      : trafficMode == 'access' || accesses['blueGate'] == false;

  bool access(String key) => accesses[key] == true;

  /// Fill metadata this answer omitted from another answer for the
  /// same license (Telegram poll -> configs, switch -> configs).
  LicenseInfo withMetadataFrom(LicenseInfo? other) {
    if (other == null) return this;
    return LicenseInfo(
      planName: planName.isNotEmpty ? planName : other.planName,
      status: status.isNotEmpty ? status : other.status,
      expiryTime: expiryTime != 0 ? expiryTime : other.expiryTime,
      usedBytes: usedBytes,
      totalBytes: totalBytes != 0 ? totalBytes : other.totalBytes,
      deviceCount: deviceCount != 0 ? deviceCount : other.deviceCount,
      deviceCap: deviceCap != 0 ? deviceCap : other.deviceCap,
      configsUpdatedAt: configsUpdatedAt,
      planKind: planKind.isNotEmpty ? planKind : other.planKind,
      trafficMode: trafficMode.isNotEmpty ? trafficMode : other.trafficMode,
      accesses: accesses.isNotEmpty ? accesses : other.accesses,
      deliveryMode: deliveryMode.isNotEmpty ? deliveryMode : other.deliveryMode,
      configsExpected: configsExpected ?? other.configsExpected,
    );
  }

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

  /// Finite volume fully used (access-only/time plans carry
  /// totalBytes 0 and never deplete by volume).
  bool get depleted => totalBytes > 0 && usedBytes >= totalBytes;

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
    'plan_kind': planKind,
    'traffic_mode': trafficMode,
    'accesses': accesses,
    'delivery_mode': deliveryMode,
    'configs_expected': configsExpected,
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
      planKind: '${j['planKind'] ?? j['plan_kind'] ?? ''}',
      trafficMode: '${j['trafficMode'] ?? j['traffic_mode'] ?? ''}',
      accesses: _accessesFrom(j['accesses']),
      deliveryMode: '${j['deliveryMode'] ?? j['delivery_mode'] ?? ''}',
      configsExpected: _boolOrNull(
        j['configsExpected'] ?? j['configs_expected'],
      ),
    );
  }
}

/// A successful activate/configs answer.
class LicenseResult {
  const LicenseResult({
    this.token,
    required this.info,
    required this.configs,
    this.entitlements,
    this.licenses = const [],
    this.aetherCatalog,
    this.devices = const [],
  });

  /// Only on activate; re-activation rotates it.
  final String? token;
  final LicenseInfo info;
  final List<String> configs;

  /// Resolved app access from the shop (v1.63+); null from an older
  /// shop answer, which leaves every gate locked until a refresh
  /// supplies signed entitlements.
  final EntitlementState? entitlements;

  /// Every active license on the account, for switching.
  final List<LicenseSummary> licenses;

  /// The signed admin Aether catalog riding this answer; null when
  /// the shop sent none (an older shop), which keeps the cached
  /// catalog. A present-but-empty or untrusted catalog replaces
  /// the cache with nothing usable.
  final AetherCatalogState? aetherCatalog;

  /// Active devices when the shop sent the list (package 3);
  /// empty from an older shop answer.
  final List<LicenseDevice> devices;
}

/// One app area the shop admin can open or close per license kind.
/// Wire names match the shop's ENTITLEMENT_KEYS exactly.
enum Entitlement {
  personalProfiles,
  addAccount,
  connectBlueGate,
  connectPersonal,
  personalSubscriptions,
  wireGuard,
  groupsChains,
  routingDnsCore,
  backup,
  connectPsiphon,
  // Package 3 (shop v1.82): exact per-plan gates. Absent from an
  // older signed token means closed until a refresh supplies them.
  connectMozilla,
  connectDecoy,
  connectCatalog;

  static Entitlement? fromWire(String wire) => values.asNameMap()[wire];
}

/// Thrown when a locked area is used anyway (connect shortcuts and
/// other paths that bypass the locked card).
class EntitlementLockedException implements Exception {
  const EntitlementLockedException(
    this.entitlement, {
    this.licenseError,
    this.minAppVersion,
  });

  final Entitlement entitlement;

  /// Why the gate is locked, when it is more specific than a
  /// missing entitlement (upgradeRequired), so the UI can say
  /// exactly that instead of a generic sign-in hint.
  final LicenseErrorKind? licenseError;
  final String? minAppVersion;

  @override
  String toString() => 'EntitlementLockedException(${entitlement.name})';
}

/// The shop's resolved access for the current license: which areas
/// are open, the signed token binding them, and how long the answer
/// may be trusted offline. v1.38.2 (audit finding 5): the token is
/// HMAC-signed with a key derived from this device's token hash, so
/// the app verifies it offline; a tampered stored state locks every
/// gate (data preserved) until a refresh. Offline expiry uses the
/// server-issued times plus a persisted high-water mark, so rolling
/// the device clock back cannot extend the window.
class EntitlementState {
  const EntitlementState({
    required this.kind,
    required this.status,
    required this.open,
    required this.validUntil,
    this.token,
    this.tokenEd25519,
    this.signingKeys = const {},
    this.issuedAt = 0,
    this.receivedAt = 0,
    this.lastSeenAt = 0,
    this.signatureValid = true,
    this.accesses = const {},
    this.planKind = '',
    this.trafficMode = '',
    this.configsExpected,
    this.expiryTime = 0,
    this.totalBytes = 0,
    this.usedBytes = 0,
    this.deviceCap = 0,
    this.deviceCount = 0,
    this.reason = '',
    this.deliveryMode = '',
    this.catalogAudience = '',
    this.durationDays = 0,
    this.remainingBytes,
  });

  /// 'trial' or 'paid'.
  final String kind;

  /// 'active', or why not: expired, depleted, revoked, disabled.
  final String status;
  final Map<Entitlement, bool> open;

  /// Milliseconds since epoch; the signed offline window's end.
  final int validUntil;

  /// Legacy HMAC token (dual-verify transition only).
  final String? token;

  /// Ed25519 token (app 1.87+): verified offline under [signingKeys].
  /// When present it is authoritative — an invalid Ed25519 token
  /// locks every gate and never falls back to HMAC. When absent
  /// while pins exist, the state is a downgrade and also locks.
  final String? tokenEd25519;

  /// Pinned shop public keys (kid -> base64url raw), max 3.
  final Map<String, String> signingKeys;

  /// Server issue time from the signed payload (ms since epoch).
  final int issuedAt;

  /// Local wall time when this state arrived (refresh scheduling).
  final int receivedAt;

  /// Highest wall time ever observed with this state (persisted).
  final int lastSeenAt;

  /// False when the stored/response token failed verification.
  final bool signatureValid;

  /// Package 3 access snapshot: per-plan accesses (blueGate,
  /// mozilla, psiphon, personal, decoy, catalog) plus the plan
  /// shape. Signed when the shop puts them in the token payload
  /// (authoritative; a response/storage mismatch locks every
  /// gate); otherwise taken from the answer's accessSnapshot /
  /// subscription meta and bounded by the same signed window.
  /// Empty accesses = legacy volume/bundled/trial answer: no
  /// per-plan restriction beyond the entitlements themselves.
  final Map<String, bool> accesses;
  final String planKind;
  final String trafficMode;
  final bool? configsExpected;
  final int expiryTime;
  final int totalBytes;
  final int usedBytes;
  final int deviceCap;
  final int deviceCount;

  /// Snapshot status reason (expired/depleted/revoked/...), the
  /// delivery mode, catalog audience, purchased duration and
  /// remaining volume (null = unlimited/access-only).
  final String reason;
  final String deliveryMode;
  final String catalogAudience;
  final int durationDays;
  final int? remainingBytes;

  /// Whether [key] access is open. An unstated legacy snapshot
  /// leaves the signed entitlement gates to decide; a stated
  /// snapshot is exact, so a missing key is closed.
  bool accessAllowed(String key) => accesses.isEmpty || accesses[key] == true;

  bool get configsNotExpected => configsExpected != null
      ? !configsExpected!
      : trafficMode == 'access' || accesses['blueGate'] == false;

  bool get isTrial => kind == 'trial';

  /// Active, or volume-depleted with non-BlueGate accesses still
  /// effective (shop package 3: volume cutoff closes BlueGate +
  /// Decoy only; Mozilla/Psiphon/personal run to expiry). A hard
  /// depleted/revoked/expired snapshot has every access false.
  bool get isActive =>
      status == 'active' ||
      (status == 'depleted' && accesses.values.any((v) => v));

  bool allows(Entitlement e, [DateTime? now]) {
    if (!signatureValid || !isActive || !(open[e] ?? false)) return false;
    final wall = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final effective = [wall, lastSeenAt, issuedAt].reduce(max);
    return validUntil > effective;
  }

  /// Copy with the high-water mark advanced to [now] if later.
  EntitlementState observedAt(DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    if (ms <= lastSeenAt) return this;
    return EntitlementState(
      kind: kind,
      status: status,
      open: open,
      validUntil: validUntil,
      token: token,
      tokenEd25519: tokenEd25519,
      signingKeys: signingKeys,
      issuedAt: issuedAt,
      receivedAt: receivedAt,
      lastSeenAt: ms,
      signatureValid: signatureValid,
      accesses: accesses,
      planKind: planKind,
      trafficMode: trafficMode,
      configsExpected: configsExpected,
      expiryTime: expiryTime,
      totalBytes: totalBytes,
      usedBytes: usedBytes,
      deviceCap: deviceCap,
      deviceCount: deviceCount,
      reason: reason,
      deliveryMode: deliveryMode,
      catalogAudience: catalogAudience,
      durationDays: durationDays,
      remainingBytes: remainingBytes,
    );
  }

  /// Every gate closed, for an entitlement error learned locally.
  EntitlementState closed(String status) => EntitlementState(
    kind: kind,
    status: status,
    open: {for (final e in Entitlement.values) e: false},
    validUntil: 0,
    signingKeys: signingKeys,
    issuedAt: issuedAt,
    receivedAt: receivedAt,
    lastSeenAt: lastSeenAt,
    accesses: accesses,
    planKind: planKind,
    trafficMode: trafficMode,
    configsExpected: configsExpected,
    expiryTime: expiryTime,
    totalBytes: totalBytes,
    usedBytes: usedBytes,
    deviceCap: deviceCap,
    deviceCount: deviceCount,
    reason: reason,
    deliveryMode: deliveryMode,
    catalogAudience: catalogAudience,
    durationDays: durationDays,
    remainingBytes: remainingBytes,
  );

  Map<String, Object?> toJson() => {
    'kind': kind,
    'status': status,
    'open': {for (final e in Entitlement.values) e.name: open[e] ?? false},
    'valid_until': validUntil,
    'token': token,
    'token_ed25519': tokenEd25519,
    'signing_keys': signingKeys,
    'issued_at': issuedAt,
    'received_at': receivedAt,
    'last_seen_at': lastSeenAt,
    'accesses': accesses,
    'plan_kind': planKind,
    'traffic_mode': trafficMode,
    'configs_expected': configsExpected,
    'expiry_time': expiryTime,
    'total_bytes': totalBytes,
    'used_bytes': usedBytes,
    'device_cap': deviceCap,
    'device_count': deviceCount,
    'reason': reason,
    'delivery_mode': deliveryMode,
    'catalog_audience': catalogAudience,
    'duration_days': durationDays,
    'remaining_bytes': remainingBytes,
  };

  static EntitlementState? fromJson(
    Object? j, {
    String? deviceToken,
    String? deviceId,
  }) {
    if (j is! Map<String, Object?>) return null;
    final open = j['open'];
    int num_(Object? v) => v is num ? v.toInt() : 0;
    final state = EntitlementState(
      kind: '${j['kind'] ?? 'paid'}',
      status: '${j['status'] ?? ''}',
      open: {
        for (final e in Entitlement.values)
          e: open is Map && open[e.name] == true,
      },
      validUntil: num_(j['valid_until']),
      token: _strOrNull(j['token']),
      tokenEd25519: _strOrNull(j['token_ed25519']),
      signingKeys: _signingKeysFrom(j['signing_keys']),
      issuedAt: num_(j['issued_at']),
      receivedAt: num_(j['received_at']),
      lastSeenAt: num_(j['last_seen_at']),
      accesses: _accessesFrom(j['accesses']),
      planKind: '${j['plan_kind'] ?? ''}',
      trafficMode: '${j['traffic_mode'] ?? ''}',
      configsExpected: _boolOrNull(j['configs_expected']),
      expiryTime: num_(j['expiry_time']),
      totalBytes: num_(j['total_bytes']),
      usedBytes: num_(j['used_bytes']),
      deviceCap: num_(j['device_cap']),
      deviceCount: num_(j['device_count']),
      reason: '${j['reason'] ?? ''}',
      deliveryMode: '${j['delivery_mode'] ?? ''}',
      catalogAudience: '${j['catalog_audience'] ?? ''}',
      durationDays: num_(j['duration_days']),
      remainingBytes: j['remaining_bytes'] is num
          ? num_(j['remaining_bytes'])
          : null,
    );
    return state._verified(deviceToken, deviceId: deviceId);
  }

  /// Parses the entitlement fields riding on activate/configs/
  /// app-login/entitlements answers. Null when the shop sent none.
  static EntitlementState? fromResponse(
    Map<String, Object?> j, {
    String? deviceToken,
    String? deviceId,
  }) {
    final raw = j['entitlements'];
    if (raw is! Map) return null;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    int num_(Object? v) => v is num ? v.toInt() : 0;
    final snap = j['accessSnapshot'] is Map
        ? j['accessSnapshot'] as Map
        : const {};
    final sub = j['subscription'] is Map ? j['subscription'] as Map : const {};
    Object? pick(String key) => snap[key] ?? sub[key] ?? j[key];
    final state = EntitlementState(
      kind: '${j['kind'] ?? 'paid'}',
      status: '${j['licenseStatus'] ?? ''}',
      open: {for (final e in Entitlement.values) e: raw[e.name] == true},
      validUntil: j['entitlementValidUntil'] is num
          ? (j['entitlementValidUntil'] as num).toInt()
          : 0,
      token: _strOrNull(j['entitlementToken']),
      tokenEd25519: _strOrNull(j['entitlementTokenEd25519']),
      signingKeys: _signingKeyFromResponse(j),
      receivedAt: nowMs,
      lastSeenAt: nowMs,
      accesses: _accessesFrom(
        snap['effectiveAccesses'] ?? j['accesses'] ?? pick('accesses'),
      ),
      planKind: '${pick('planKind') ?? ''}',
      trafficMode: '${pick('trafficMode') ?? ''}',
      configsExpected: _boolOrNull(pick('configsExpected')),
      expiryTime: num_(pick('expiryTime')),
      totalBytes: num_(pick('totalBytes')),
      usedBytes: num_(pick('usedBytes')),
      deviceCap: num_(j['deviceCap'] ?? pick('deviceCap')),
      deviceCount: num_(j['deviceCount'] ?? pick('deviceCount')),
      reason: '${j['statusReason'] ?? pick('reason') ?? ''}',
      deliveryMode: '${pick('deliveryMode') ?? ''}',
      catalogAudience: '${pick('catalogAudience') ?? ''}',
      durationDays: num_(pick('durationDays')),
      remainingBytes: pick('remainingBytes') is num
          ? num_(pick('remainingBytes'))
          : null,
    );
    return state._verified(
      deviceToken ?? _strOrNull(j['token']),
      deviceId: deviceId,
    );
  }

  /// This state with [signatureValid] set from verifying [token]
  /// against [deviceToken] and matching the payload to the fields.
  /// A state with no token (locally closed) needs no signature.
  EntitlementState _verified(String? deviceToken, {String? deviceId}) {
    final anyOpen = open.values.any((v) => v);
    // Security package 2: an Ed25519 token, when present, is the
    // only authority. Invalid/forged/expired-window/wrong-device
    // locks every gate — no HMAC fallback (downgrade defence). A
    // pinned state that arrives without its Ed25519 token (shop
    // key revoked, or a stripped stored state) locks the same way
    // until an online refresh re-pins; a locally closed state
    // (nothing open, no window) needs no signature.
    if (tokenEd25519 != null && tokenEd25519!.isNotEmpty) {
      final payload = verifyEd25519Token(
        tokenEd25519!,
        signingKeys,
        typ: 'BG-ENT',
        deviceId: deviceId,
      );
      if (payload == null) return _withValid(false);
      return _fromSignedPayload(payload, ed25519: true);
    }
    if (signingKeys.isNotEmpty && (anyOpen || validUntil > 0)) {
      return _withValid(false);
    }
    if (token == null || token!.isEmpty) {
      // An open state without a signed token is not trusted.
      return _withValid(!anyOpen && validUntil <= 0);
    }
    final payload = verifyEntitlementToken(token!, deviceToken);
    if (payload == null) return _withValid(false);
    return _fromSignedPayload(payload, ed25519: false);
  }

  /// Shared payload matching for the HMAC (v2/v3) and Ed25519 (v4)
  /// entitlement tokens: kind/status/exp and every signed gate and
  /// access must match the state, the signed snapshot is
  /// authoritative, and unsigned data never widens it.
  EntitlementState _fromSignedPayload(
    Map<String, Object?> payload, {
    required bool ed25519,
  }) {
    final ents = payload['entitlements'];
    if (ents is! Map) return _withValid(false);
    // Security package 1: a gate absent from the signed payload is
    // closed, whatever a stored/response map built from the newer
    // enum says. Older tokens therefore lose only the newer
    // Mozilla/Decoy/catalog gates until the next shop refresh;
    // keys the shop did sign must match exactly.
    final signedOpen = <Entitlement, bool>{
      for (final e in Entitlement.values)
        e: ents.containsKey(e.name) && ents[e.name] == true,
    };
    final matches =
        (ed25519
            ? payload['v'] == 4 && payload['type'] == 'entitlement'
            : payload['v'] == 2 || payload['v'] == 3) &&
        payload['kind'] == kind &&
        payload['status'] == status &&
        payload['exp'] == validUntil &&
        Entitlement.values.every(
          (e) =>
              !ents.containsKey(e.name) || signedOpen[e] == (open[e] ?? false),
        );
    if (!matches) return _withValid(false);
    final iat = payload['iat'] is num ? (payload['iat'] as num).toInt() : 0;
    // Package 3: a signed access snapshot in the payload is
    // authoritative. Tampering with the stored/response copy of
    // any signed field locks every gate, like the entitlements.
    final snap = payload['accessSnapshot'] is Map
        ? payload['accessSnapshot'] as Map
        : payload;
    int pnum(String key) => snap[key] is num ? (snap[key] as num).toInt() : 0;
    final signedAccesses = _accessesFrom(
      snap['effectiveAccesses'] ?? snap['accesses'],
    );
    // A v3/accessSnapshot token must carry the complete exact
    // access map. Missing/partial signed accesses fail closed
    // instead of falling back to unsigned response/storage data.
    const accessKeys = {
      'blueGate',
      'mozilla',
      'psiphon',
      'personal',
      'decoy',
      'catalog',
    };
    final hasSnapshot =
        ed25519 || payload['v'] == 3 || payload['accessSnapshot'] is Map;
    if (hasSnapshot && !accessKeys.every(signedAccesses.containsKey)) {
      return _withValid(false);
    }
    bool mapEq(Map<String, bool> a, Map<String, bool> b) =>
        a.length == b.length && a.entries.every((e) => b[e.key] == e.value);
    if (signedAccesses.isNotEmpty &&
        accesses.isNotEmpty &&
        !mapEq(signedAccesses, accesses)) {
      return _withValid(false);
    }
    String pstr(String key) => snap[key] is String ? snap[key] as String : '';
    final signedConfigsExpected = _boolOrNull(snap['configsExpected']);
    if (signedConfigsExpected != null &&
        configsExpected != null &&
        signedConfigsExpected != configsExpected) {
      return _withValid(false);
    }
    return EntitlementState(
      kind: kind,
      status: status,
      open: signedOpen,
      validUntil: validUntil,
      token: token,
      tokenEd25519: tokenEd25519,
      signingKeys: signingKeys,
      issuedAt: iat,
      receivedAt: receivedAt == 0 ? iat : receivedAt,
      lastSeenAt: max(lastSeenAt, iat),
      signatureValid: true,
      // Unsigned accesses never widen a legacy token. Only the
      // signed snapshot (when present) is authoritative.
      accesses: signedAccesses,
      planKind: pstr('planKind').isNotEmpty ? pstr('planKind') : planKind,
      trafficMode: pstr('trafficMode').isNotEmpty
          ? pstr('trafficMode')
          : trafficMode,
      configsExpected: signedConfigsExpected ?? configsExpected,
      expiryTime: pnum('expiryTime') != 0 ? pnum('expiryTime') : expiryTime,
      totalBytes: pnum('totalBytes') != 0 ? pnum('totalBytes') : totalBytes,
      usedBytes: snap['usedBytes'] is num ? pnum('usedBytes') : usedBytes,
      deviceCap: pnum('deviceCap') != 0 ? pnum('deviceCap') : deviceCap,
      deviceCount: snap['deviceCount'] is num
          ? pnum('deviceCount')
          : deviceCount,
      reason: pstr('reason').isNotEmpty
          ? pstr('reason')
          : (payload['reason'] is String
                ? payload['reason'] as String
                : reason),
      deliveryMode: pstr('deliveryMode').isNotEmpty
          ? pstr('deliveryMode')
          : deliveryMode,
      catalogAudience: pstr('catalogAudience').isNotEmpty
          ? pstr('catalogAudience')
          : catalogAudience,
      durationDays: pnum('durationDays') != 0
          ? pnum('durationDays')
          : durationDays,
      remainingBytes: snap['remainingBytes'] is num
          ? pnum('remainingBytes')
          : remainingBytes,
    );
  }

  /// Store-side transition guard: carries [previous] pins forward
  /// (rotation window) and locks an open state that lost its
  /// Ed25519 token after this shop was pinned (revoked key or a
  /// downgrade answer). Pre-key shops (no pins anywhere) keep the
  /// legacy HMAC path untouched, so 1.86-era shops/apps and this
  /// app stay coordinated until the admin generates a key.
  EntitlementState withPreviousPins(Map<String, String> previous) {
    if (previous.isEmpty) return this;
    final merged = mergeSigningKeys(signingKeys, previous);
    final downgrade =
        (tokenEd25519 == null || tokenEd25519!.isEmpty) &&
        (open.values.any((v) => v) || validUntil > 0);
    return EntitlementState(
      kind: kind,
      status: status,
      open: open,
      validUntil: validUntil,
      token: token,
      tokenEd25519: tokenEd25519,
      signingKeys: merged,
      issuedAt: issuedAt,
      receivedAt: receivedAt,
      lastSeenAt: lastSeenAt,
      signatureValid: signatureValid && !downgrade,
      accesses: accesses,
      planKind: planKind,
      trafficMode: trafficMode,
      configsExpected: configsExpected,
      expiryTime: expiryTime,
      totalBytes: totalBytes,
      usedBytes: usedBytes,
      deviceCap: deviceCap,
      deviceCount: deviceCount,
      reason: reason,
      deliveryMode: deliveryMode,
      catalogAudience: catalogAudience,
      durationDays: durationDays,
      remainingBytes: remainingBytes,
    );
  }

  EntitlementState _withValid(bool valid) => EntitlementState(
    kind: kind,
    status: status,
    open: open,
    validUntil: validUntil,
    token: token,
    tokenEd25519: tokenEd25519,
    signingKeys: signingKeys,
    issuedAt: issuedAt,
    receivedAt: receivedAt,
    lastSeenAt: lastSeenAt,
    signatureValid: valid,
    accesses: accesses,
    planKind: planKind,
    trafficMode: trafficMode,
    configsExpected: configsExpected,
    expiryTime: expiryTime,
    totalBytes: totalBytes,
    usedBytes: usedBytes,
    deviceCap: deviceCap,
    deviceCount: deviceCount,
    reason: reason,
    deliveryMode: deliveryMode,
    catalogAudience: catalogAudience,
    durationDays: durationDays,
    remainingBytes: remainingBytes,
  );
}

List<int> _hexBytes(String hex) => [
  for (var i = 0; i + 1 < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
];

List<int> _sha256(List<int> bytes) => _hexBytes(sha256Hex(bytes));

List<int> _hmacSha256(List<int> key, List<int> message) {
  final k = key.length > 64 ? _sha256(key) : key;
  final padded = [...k, ...List.filled(64 - k.length, 0)];
  final inner = _sha256([for (final b in padded) b ^ 0x36, ...message]);
  return _sha256([for (final b in padded) b ^ 0x5c, ...inner]);
}

/// Verifies a shop token signed for [deviceToken] under the HKDF
/// info label [info]: HMAC-SHA256 under HKDF-SHA256(tokenHash,
/// salt 'bluegate-license', info), mirroring the shop. The key is
/// derived from this device's token hash, which is what binds a
/// token to this device: only the device holding the token can
/// verify it. Returns the payload, or null on any mismatch.
Map<String, Object?>? _verifySignedToken(
  String token,
  String? deviceToken,
  String info,
) {
  try {
    if (deviceToken == null || deviceToken.isEmpty) return null;
    final parts = token.split('.');
    if (parts.length != 2) return null;
    List<int> b64url(String s) =>
        base64Url.decode(s.padRight((s.length + 3) ~/ 4 * 4, '='));
    final tokenHash = _hexBytes(
      sha256Hex(utf8.encode('bluegate-license-token:v1:$deviceToken')),
    );
    final prk = _hmacSha256(utf8.encode('bluegate-license'), tokenHash);
    final key = _hmacSha256(prk, [...utf8.encode(info), 1]);
    final expected = _hmacSha256(key, utf8.encode(parts[0]));
    final given = b64url(parts[1]);
    if (given.length != expected.length) return null;
    var diff = 0;
    for (var i = 0; i < given.length; i++) {
      diff |= given[i] ^ expected[i];
    }
    if (diff != 0) return null;
    final payload = jsonDecode(utf8.decode(b64url(parts[0])));
    return payload is Map<String, Object?> ? payload : null;
  } on Exception {
    return null;
  }
}

/// Verifies a shop entitlement token (v2) for [deviceToken].
Map<String, Object?>? verifyEntitlementToken(
  String token,
  String? deviceToken,
) => _verifySignedToken(token, deviceToken, 'entitlement-signing:v2');

/// Verifies a shop Aether catalog token (v1) for [deviceToken].
/// Its own domain-separated key, so an entitlement token can
/// never be replayed as a catalog token or vice versa.
Map<String, Object?>? verifyAetherCatalogToken(
  String token,
  String? deviceToken,
) => _verifySignedToken(token, deviceToken, 'aether-catalog-signing:v1');

/// Verifies a shop Ed25519 token (security package 2) against the
/// pinned public keys: JWS-compact shape, alg EdDSA, exact [typ]
/// (BG-ENT entitlement / BG-CAT catalog, never interchangeable),
/// kid pinned and bound to its key, signature, audience
/// 'bluegate-app', a signed window of at most 72h, a jti, and the
/// device binding (hash of this device's id) when [deviceId] is
/// known. Expiry itself is enforced by the state's allows/trusted
/// checks with the persisted high-water mark, like the HMAC path.
/// Returns the payload, or null on any mismatch. A legacy HMAC
/// token (two segments) can never pass.
Map<String, Object?>? verifyEd25519Token(
  String token,
  Map<String, String> pinnedKeysByKid, {
  required String typ,
  String? deviceId,
}) {
  try {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    List<int> b64url(String v) =>
        base64Url.decode(v.padRight((v.length + 3) ~/ 4 * 4, '='));
    final header = jsonDecode(utf8.decode(b64url(parts[0])));
    if (header is! Map<String, Object?> ||
        header['alg'] != 'EdDSA' ||
        header['typ'] != typ ||
        header['kid'] is! String) {
      return null;
    }
    final kid = header['kid'] as String;
    final publicKeyB64 = pinnedKeysByKid[kid];
    if (publicKeyB64 == null || !_kidMatchesKey(kid, publicKeyB64)) {
      return null;
    }
    final signature = b64url(parts[2]);
    if (signature.length != 64) return null;
    final ok = ed25519Verify(
      publicKey: b64url(publicKeyB64),
      message: utf8.encode('${parts[0]}.${parts[1]}'),
      signature: signature,
    );
    if (!ok) return null;
    final payload = jsonDecode(utf8.decode(b64url(parts[1])));
    if (payload is! Map<String, Object?>) return null;
    if (payload['aud'] != 'bluegate-app') return null;
    final iat = payload['iat'] is num ? (payload['iat'] as num).toInt() : 0;
    final exp = payload['exp'] is num ? (payload['exp'] as num).toInt() : 0;
    if (iat <= 0 ||
        exp <= iat ||
        exp - iat > const Duration(hours: 72).inMilliseconds) {
      return null;
    }
    if (payload['jti'] is! String || (payload['jti'] as String).isEmpty) {
      return null;
    }
    if (deviceId != null && deviceId.isNotEmpty) {
      // v1.89.2 hotfix: the shop binds tokens to the stored
      // deviceKeyHash (derived from this install id), because it
      // does not retain the raw install id on bearer refreshes.
      // Accept that binding and the legacy direct-id binding;
      // anything else (another device) still locks.
      if (!ed25519DeviceHashes(deviceId).contains(payload['deviceHash'])) {
        return null;
      }
    }
    return payload;
  } on Exception {
    return null;
  }
}

/// Device bindings a shop Ed25519 token may carry for this install:
/// the current deviceKeyHash-derived binding and the legacy
/// direct install-id binding.
Set<String> ed25519DeviceHashes(String deviceId) => {
  sha256Hex(utf8.encode('bluegate-ed25519-device:v1:$deviceId')),
  sha256Hex(
    utf8.encode(
      'bluegate-ed25519-device-key:v1:'
      '${sha256Hex(utf8.encode('bluegate-license-device:v1:$deviceId'))}',
    ),
  ),
};

/// One admin Aether config from the shop catalog: an id, the
/// remark the user sees, and the structured schema-v2 config.
/// The config (endpoints included) is never shown for copying,
/// shared, exported or logged; only the remark reaches the UI.
class AetherCatalogItem {
  const AetherCatalogItem({
    required this.id,
    required this.remark,
    required this.config,
  });

  final String id;
  final String remark;
  final Map<String, Object?> config;

  /// The admin base as core settings (a copy; mutating it cannot
  /// reach the stored catalog).
  AetherSettings get baseSettings =>
      aetherCompleteSettings(AetherSettings(aetherDeepCopyMap(config)));

  Map<String, Object?> toJson() => {
    'id': id,
    'remark': remark,
    'config': config,
  };
}

/// The signed admin Aether catalog delivered with a license
/// answer (shop v1.78+). Items arrive only for an active license
/// whose connectPsiphon gate is open, filtered to the license
/// kind; every other state delivers empty items with the current
/// revision so a stale catalog is dropped. The token binds
/// sub/user/kind/device/revision and a hash of the items, and
/// expires with the entitlement window (at most 72h, never past
/// the license). A tampered, expired or malformed catalog is
/// untrusted and never applied: the tab falls back to the
/// current settings / hidden preset with no selector.
class AetherCatalogState {
  const AetherCatalogState({
    required this.revision,
    required this.defaultId,
    required this.items,
    required this.expiresAt,
    this.token,
    this.tokenEd25519,
    this.signingKeys = const {},
    this.kind = '',
    this.issuedAt = 0,
    this.receivedAt = 0,
    this.lastSeenAt = 0,
    this.signatureValid = true,
  });

  final int revision;
  final String? defaultId;
  final List<AetherCatalogItem> items;

  /// Milliseconds since epoch; the signed window's end.
  final int expiresAt;

  /// Legacy HMAC token (dual-verify transition only).
  final String? token;

  /// Ed25519 catalog token (app 1.87+), authoritative when present:
  /// invalid locks the catalog, no HMAC fallback. Absent while pins
  /// exist = downgrade, also untrusted (empty deliveries excepted:
  /// they carry nothing to apply).
  final String? tokenEd25519;
  final Map<String, String> signingKeys;

  /// The license kind the items were filtered for.
  final String kind;
  final int issuedAt;
  final int receivedAt;

  /// Highest wall time ever observed with this catalog (persisted),
  /// so rolling the clock back cannot extend its window.
  final int lastSeenAt;
  final bool signatureValid;

  bool get isEmpty => items.isEmpty;

  bool expired([DateTime? now]) {
    final wall = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final effective = [wall, lastSeenAt, issuedAt].reduce(max);
    return expiresAt <= effective;
  }

  /// Safe to show and apply right now.
  bool trusted([DateTime? now]) =>
      signatureValid && items.isNotEmpty && !expired(now);

  AetherCatalogItem? itemById(String? id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  /// The admin default, or the first item when the default is
  /// absent from this delivery.
  AetherCatalogItem? get defaultItem =>
      itemById(defaultId) ?? (items.isEmpty ? null : items.first);

  /// This catalog with the high-water mark advanced, for the
  /// store to persist alongside the entitlements.
  AetherCatalogState observedAt(DateTime now) {
    final ms = now.millisecondsSinceEpoch;
    if (ms <= lastSeenAt) return this;
    return AetherCatalogState(
      revision: revision,
      defaultId: defaultId,
      items: items,
      expiresAt: expiresAt,
      token: token,
      tokenEd25519: tokenEd25519,
      signingKeys: signingKeys,
      kind: kind,
      issuedAt: issuedAt,
      receivedAt: receivedAt,
      lastSeenAt: ms,
      signatureValid: signatureValid,
    );
  }

  /// Nothing usable, keeping the revision so a later delivery can
  /// be compared. Used when the entitlement closes or a delivery
  /// fails verification.
  AetherCatalogState cleared() => AetherCatalogState(
    revision: revision,
    defaultId: null,
    items: const [],
    expiresAt: 0,
    signingKeys: signingKeys,
    kind: kind,
    receivedAt: receivedAt,
    lastSeenAt: lastSeenAt,
    signatureValid: false,
  );

  Map<String, Object?> toJson() => {
    'revision': revision,
    'default_id': defaultId,
    'items': [for (final i in items) i.toJson()],
    'token': token,
    'token_ed25519': tokenEd25519,
    'signing_keys': signingKeys,
    'expires_at': expiresAt,
    'kind': kind,
    'issued_at': issuedAt,
    'received_at': receivedAt,
    'last_seen_at': lastSeenAt,
  };

  static AetherCatalogState? fromJson(
    Object? j, {
    String? deviceToken,
    String? deviceId,
  }) {
    if (j is! Map<String, Object?>) return null;
    int num_(Object? v) => v is num ? v.toInt() : 0;
    return _parse(
      revision: num_(j['revision']),
      defaultId: _strOrNull(j['default_id']),
      rawItems: j['items'],
      token: _strOrNull(j['token']),
      tokenEd25519: _strOrNull(j['token_ed25519']),
      signingKeys: _signingKeysFrom(j['signing_keys']),
      expiresAt: num_(j['expires_at']),
      kind: '${j['kind'] ?? ''}',
      receivedAt: num_(j['received_at']),
      lastSeenAt: num_(j['last_seen_at']),
      deviceToken: deviceToken,
      deviceId: deviceId,
    );
  }

  /// Parses the `aetherCatalog` field riding a license answer.
  /// Null when the shop sent none (older shop: keep the cache).
  static AetherCatalogState? fromResponse(
    Map<String, Object?> j, {
    String? deviceToken,
    String? deviceId,
  }) {
    final raw = j['aetherCatalog'];
    if (raw is! Map<String, Object?>) return null;
    int num_(Object? v) => v is num ? v.toInt() : 0;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    return _parse(
      revision: num_(raw['revision']),
      defaultId: _strOrNull(raw['defaultId']),
      rawItems: raw['items'],
      token: _strOrNull(raw['token']),
      tokenEd25519: _strOrNull(raw['tokenEd25519']),
      signingKeys: _signingKeyFromResponse(j),
      expiresAt: num_(raw['expiresAt']),
      kind: '${j['kind'] ?? ''}',
      receivedAt: nowMs,
      lastSeenAt: nowMs,
      deviceToken: deviceToken ?? _strOrNull(j['token']),
      deviceId: deviceId,
    );
  }

  /// Store-side transition guard, mirroring the entitlement's:
  /// carry previous pins forward; a non-empty delivery that lost
  /// its Ed25519 token after pinning is untrusted. Empty
  /// deliveries (gate closed / catalog cleared) stay empty.
  AetherCatalogState withPreviousPins(Map<String, String> previous) {
    if (previous.isEmpty) return this;
    final downgrade =
        items.isNotEmpty && (tokenEd25519 == null || tokenEd25519!.isEmpty);
    return AetherCatalogState(
      revision: revision,
      defaultId: defaultId,
      items: items,
      expiresAt: expiresAt,
      token: token,
      tokenEd25519: tokenEd25519,
      signingKeys: mergeSigningKeys(signingKeys, previous),
      kind: kind,
      issuedAt: issuedAt,
      receivedAt: receivedAt,
      lastSeenAt: lastSeenAt,
      signatureValid: signatureValid && !downgrade,
    );
  }

  static String _cleanRemark(Object? v) {
    final s = '${v ?? ''}'
        .replaceAll(RegExp(r'[\u0000-\u001f\u007f]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return s.length > 80 ? s.substring(0, 80) : s;
  }

  static AetherCatalogState _parse({
    required int revision,
    required String? defaultId,
    required Object? rawItems,
    required String? token,
    required String? tokenEd25519,
    required Map<String, String> signingKeys,
    required int expiresAt,
    required String kind,
    required int receivedAt,
    required int lastSeenAt,
    required String? deviceToken,
    required String? deviceId,
  }) {
    AetherCatalogState untrusted(List<AetherCatalogItem> items) =>
        AetherCatalogState(
          revision: revision,
          defaultId: defaultId,
          items: items,
          expiresAt: expiresAt,
          token: token,
          tokenEd25519: tokenEd25519,
          signingKeys: signingKeys,
          kind: kind,
          receivedAt: receivedAt,
          lastSeenAt: lastSeenAt,
          signatureValid: false,
        );
    if (revision < 0 || rawItems is! List || rawItems.length > 50) {
      return untrusted(const []);
    }
    if (rawItems.isEmpty) {
      // The shop's empty delivery is unsigned by design (gate
      // closed, no items for this kind, admin cleared it): it
      // carries nothing to apply, so it simply clears the cache.
      return AetherCatalogState(
        revision: revision,
        defaultId: null,
        items: const [],
        expiresAt: expiresAt,
        signingKeys: signingKeys,
        kind: kind,
        receivedAt: receivedAt,
        lastSeenAt: lastSeenAt,
      );
    }
    final items = <AetherCatalogItem>[];
    final ids = <String>{};
    for (final raw in rawItems) {
      if (raw is! Map<String, Object?>) return untrusted(const []);
      final id = _strOrNull(raw['id']) ?? '';
      final remark = _cleanRemark(raw['remark']);
      final config = raw['config'];
      if (id.isEmpty ||
          id.length > 64 ||
          !ids.add(id) ||
          remark.isEmpty ||
          config is! Map<String, Object?> ||
          config['schemaVersion'] != 2) {
        return untrusted(const []);
      }
      items.add(
        AetherCatalogItem(
          id: id,
          remark: remark,
          config: aetherDeepCopyMap(config),
        ),
      );
    }
    // Security package 2: Ed25519 when present is authoritative;
    // absent while pinned is a downgrade. HMAC only pre-key.
    final Map<String, Object?>? payload;
    final bool ed25519;
    final edToken = tokenEd25519;
    if (edToken != null && edToken.isNotEmpty) {
      ed25519 = true;
      payload = verifyEd25519Token(
        edToken,
        signingKeys,
        typ: 'BG-CAT',
        deviceId: deviceId,
      );
    } else if (signingKeys.isNotEmpty) {
      return untrusted(items);
    } else {
      ed25519 = false;
      if (token == null || token.isEmpty) return untrusted(items);
      payload = verifyAetherCatalogToken(token, deviceToken);
    }
    if (payload == null) return untrusted(items);
    // The items hash covers the items exactly as delivered
    // (id/remark/config, config key order preserved by the JSON
    // round trip), mirroring the shop's JSON.stringify input.
    final itemsHash = sha256Hex(
      utf8.encode(
        jsonEncode({
          'revision': revision,
          'defaultId': defaultId,
          'items': [
            for (final raw in rawItems)
              {
                'id': (raw as Map<String, Object?>)['id'],
                'remark': raw['remark'],
                'config': raw['config'],
              },
          ],
        }),
      ),
    );
    final iat = payload['iat'] is num ? (payload['iat'] as num).toInt() : 0;
    final exp = payload['exp'] is num ? (payload['exp'] as num).toInt() : 0;
    // Ed25519 deliveries also bind every item individually.
    var itemHashesOk = true;
    if (ed25519) {
      final signed = payload['itemHashes'];
      itemHashesOk =
          signed is List &&
          signed.length == rawItems.length &&
          [
            for (var i = 0; i < rawItems.length; i++)
              signed[i] is Map &&
                  (signed[i] as Map)['id'] ==
                      (rawItems[i] as Map<String, Object?>)['id'] &&
                  (signed[i] as Map)['hash'] ==
                      sha256Hex(
                        utf8.encode(
                          jsonEncode({
                            'id': (rawItems[i] as Map<String, Object?>)['id'],
                            'remark': rawItems[i]['remark'],
                            'config': rawItems[i]['config'],
                          }),
                        ),
                      ),
          ].every((v) => v);
    }
    final matches =
        (ed25519 ? payload['v'] == 2 : payload['v'] == 1) &&
        payload['type'] == 'aether-catalog' &&
        payload['revision'] == revision &&
        payload['defaultId'] == defaultId &&
        payload['itemsHash'] == itemsHash &&
        itemHashesOk &&
        exp == expiresAt &&
        exp > iat &&
        exp - iat <= const Duration(hours: 72, minutes: 5).inMilliseconds &&
        (kind.isEmpty || payload['kind'] == kind);
    if (!matches) return untrusted(items);
    return AetherCatalogState(
      revision: revision,
      defaultId: defaultId,
      items: items,
      expiresAt: expiresAt,
      token: token,
      tokenEd25519: tokenEd25519,
      signingKeys: signingKeys,
      kind: '${payload['kind'] ?? kind}',
      issuedAt: iat,
      receivedAt: receivedAt == 0 ? iat : receivedAt,
      lastSeenAt: max(lastSeenAt, iat),
      signatureValid: true,
    );
  }
}

/// One active license on the account, as listed for switching.
class LicenseSummary {
  const LicenseSummary({
    required this.id,
    required this.kind,
    required this.planName,
    required this.expiryTime,
    required this.usedBytes,
    required this.totalBytes,
    required this.deviceCount,
    required this.deviceCap,
    required this.current,
    this.usageComplete = true,
    this.usageUncertain = false,
    this.planKind = '',
    this.trafficMode = '',
    this.accesses = const {},
    this.deliveryMode = '',
    this.configsExpected,
  });

  final String id;
  final String kind;
  final String planName;
  final int expiryTime;
  final int usedBytes;
  final int totalBytes;
  final int deviceCount;
  final int deviceCap;
  final bool current;

  /// Combined Sanaei + Blue Worker usage completeness (v1.38.2):
  /// false/uncertain when the worker could not be read.
  final bool usageComplete;
  final bool usageUncertain;
  final String planKind;
  final String trafficMode;
  final Map<String, bool> accesses;
  final String deliveryMode;
  final bool? configsExpected;

  bool get configsNotExpected => configsExpected != null
      ? !configsExpected!
      : trafficMode == 'access' || accesses['blueGate'] == false;

  bool get isTrial => kind == 'trial';
  int? get remainingBytes =>
      totalBytes > 0 ? (totalBytes - usedBytes).clamp(0, totalBytes) : null;

  int? daysLeft([DateTime? now]) {
    if (expiryTime <= 0) return null;
    final ms = expiryTime - (now ?? DateTime.now()).millisecondsSinceEpoch;
    if (ms <= 0) return 0;
    return (ms + Duration.millisecondsPerDay - 1) ~/
        Duration.millisecondsPerDay;
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind,
    'plan_name': planName,
    'expiry_time': expiryTime,
    'used_bytes': usedBytes,
    'total_bytes': totalBytes,
    'device_count': deviceCount,
    'device_cap': deviceCap,
    'current': current,
    'usage_complete': usageComplete,
    'usage_uncertain': usageUncertain,
    'plan_kind': planKind,
    'traffic_mode': trafficMode,
    'accesses': accesses,
    'delivery_mode': deliveryMode,
    'configs_expected': configsExpected,
  };

  static LicenseSummary? fromJson(Object? j) {
    if (j is! Map) return null;
    int num_(Object? v) => v is num ? v.toInt() : 0;
    final id = '${j['id'] ?? ''}';
    if (id.isEmpty) return null;
    return LicenseSummary(
      id: id,
      kind: '${j['kind'] ?? 'paid'}',
      planName: '${j['planName'] ?? j['plan_name'] ?? ''}',
      expiryTime: num_(j['expiryTime'] ?? j['expiry_time']),
      usedBytes: num_(j['usedBytes'] ?? j['used_bytes']),
      totalBytes: num_(j['totalBytes'] ?? j['total_bytes']),
      deviceCount: num_(j['deviceCount'] ?? j['device_count']),
      deviceCap: num_(j['deviceCap'] ?? j['device_cap']),
      current: j['current'] == true,
      usageComplete: (j['usageComplete'] ?? j['usage_complete']) == true,
      usageUncertain: (j['usageUncertain'] ?? j['usage_uncertain']) == true,
      planKind: '${j['planKind'] ?? j['plan_kind'] ?? ''}',
      trafficMode: '${j['trafficMode'] ?? j['traffic_mode'] ?? ''}',
      accesses: _accessesFrom(j['accesses']),
      deliveryMode: '${j['deliveryMode'] ?? j['delivery_mode'] ?? ''}',
      configsExpected: _boolOrNull(
        j['configsExpected'] ?? j['configs_expected'],
      ),
    );
  }

  static List<LicenseSummary> listFrom(Object? j) => [
    if (j is List)
      for (final e in j) ?LicenseSummary.fromJson(e),
  ];
}

/// A started Telegram app-login: open [deepLink] in the bot, then
/// poll with [code] until approved, rejected, or expired.
class AppLoginStart {
  const AppLoginStart({
    required this.code,
    required this.deepLink,
    required this.expiresAt,
  });

  final String code;
  final String? deepLink;
  final int expiresAt;
}

/// One poll of an app-login. Approved carries the device token and
/// the resolved license; the configs come from the configs call.
class AppLoginPoll {
  const AppLoginPoll({
    required this.status,
    this.error,
    this.token,
    this.createdTrial = false,
    this.info,
    this.entitlements,
    this.licenses = const [],
    this.aetherCatalog,
    this.retryAfter,
    this.devices = const [],
  });

  /// pending, approved, rejected, expired, failed, invalid_code.
  final String status;
  final LicenseErrorKind? error;
  final String? token;
  final bool createdTrial;
  final LicenseInfo? info;
  final EntitlementState? entitlements;
  final List<LicenseSummary> licenses;

  /// The signed admin Aether catalog, when the approved poll
  /// carried one.
  final AetherCatalogState? aetherCatalog;
  final Duration? retryAfter;
  final List<LicenseDevice> devices;

  bool get isPending => status == 'pending';

  /// A failed answer caused by a momentary shop/provider problem.
  /// Older shop versions reported lock contention this way; it must
  /// not end a login that may still be approved.
  bool get isTransientFailure =>
      status == 'failed' &&
      switch (error) {
        LicenseErrorKind.busy ||
        LicenseErrorKind.rateLimited ||
        LicenseErrorKind.upstream ||
        LicenseErrorKind.server ||
        LicenseErrorKind.network => true,
        _ => false,
      };
  bool get isApproved => status == 'approved' && token != null;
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
  LicenseClient({
    LicenseTransport? transport,
    String? baseUrl,
    Future<void> Function(Duration)? delay,
  }) : _transport = transport ?? _httpsTransport,
       _base = baseUrl ?? kBlueGateShopBaseUrl,
       _delay = delay ?? Future<void>.delayed;

  final LicenseTransport _transport;
  final String _base;
  final Future<void> Function(Duration) _delay;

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
        'deviceName': await deviceName(),
        'platform': Platform.operatingSystem,
        'appVersion': appVersion,
      },
    );
    return _result(j, needToken: true, deviceId: deviceId);
  }

  Future<LicenseResult> configs(String token, {String? deviceId}) async {
    final j = await _call(
      'POST',
      '/api/license/configs',
      token: token,
      body: await _deviceInfo(),
    );
    return _result(j, deviceToken: token, deviceId: deviceId);
  }

  /// Starts a Telegram app-login for this device. A momentary
  /// network/shop failure is retried with backoff; a lost answer
  /// only leaves an unused one-time code to expire.
  Future<AppLoginStart> startAppLogin({required String deviceId}) async {
    final name = await deviceName();
    for (var attempt = 1; ; attempt++) {
      try {
        final j = await _call(
          'POST',
          '/api/license/app-login',
          body: {
            'deviceId': deviceId,
            'deviceName': name,
            'platform': Platform.operatingSystem,
            'appVersion': appVersion,
          },
        );
        final code = _strOrNull(j['code']);
        if (code == null || code.isEmpty) {
          throw const LicenseException(LicenseErrorKind.server);
        }
        return AppLoginStart(
          code: code,
          deepLink: _strOrNull(j['deepLink']),
          expiresAt: j['expiresAt'] is num
              ? (j['expiresAt'] as num).toInt()
              : 0,
        );
      } on LicenseException catch (e) {
        if (!e.isTransient || attempt >= 4) rethrow;
        await _delay(_retryWait(e.retryAfter, attempt));
      }
    }
  }

  static Duration _retryWait(Duration? requested, int attempt) {
    final backoff = Duration(seconds: 1 << (attempt - 1));
    final wait = requested != null && requested > backoff ? requested : backoff;
    return wait > const Duration(seconds: 10)
        ? const Duration(seconds: 10)
        : wait;
  }

  /// Polls an app-login. Rejected/expired/failed answers are normal
  /// outcomes here, not exceptions; only transport/server problems
  /// throw.
  Future<AppLoginPoll> pollAppLogin(String code, {String? deviceId}) async {
    final answer = await _callRaw(
      'POST',
      '/api/license/app-login/status',
      body: {'code': code},
    );
    final j = answer.body;
    // An upgrade demand ends the login at once (never retried,
    // never polled through): the dialog shows the update message.
    final upgrade = upgradeRequirementFromResponse(j, status: answer.status);
    if (upgrade != null) {
      throw LicenseException.upgrade(
        status: answer.status,
        minAppVersion: upgrade.minAppVersion,
        serverMessage: upgrade.serverMessage,
      );
    }
    final status = '${j['status'] ?? ''}';
    if (status.isEmpty) {
      throw const LicenseException(LicenseErrorKind.server);
    }
    final sub = j['subscription'];
    int num_(Object? v) => v is num ? v.toInt() : 0;
    return AppLoginPoll(
      status: status,
      error: switch (_strOrNull(j['error']) ??
          _strOrNull(j['code']) ??
          (j['error'] is Map
              ? _strOrNull((j['error'] as Map)['code'])
              : null)) {
        final code? => LicenseErrorKind.fromServer(code),
        null => null,
      },
      token: _strOrNull(j['token']),
      createdTrial: j['createdTrial'] == true,
      info: sub is Map
          ? LicenseInfo(
              planName: '${sub['planName'] ?? ''}',
              status: '${sub['status'] ?? ''}',
              expiryTime: num_(sub['expiryTime']),
              usedBytes: num_(sub['usedBytes']),
              totalBytes: num_(sub['totalBytes']),
              deviceCount: num_(j['deviceCount']),
              deviceCap: num_(j['deviceCap'] ?? sub['deviceCap']),
              configsUpdatedAt: num_(j['configsUpdatedAt']),
              planKind: '${sub['planKind'] ?? sub['plan_kind'] ?? ''}',
              trafficMode: '${sub['trafficMode'] ?? sub['traffic_mode'] ?? ''}',
              accesses: _accessesFrom(sub['accesses']),
              deliveryMode:
                  '${sub['deliveryMode'] ?? sub['delivery_mode'] ?? ''}',
              configsExpected: _boolOrNull(
                j['configsExpected'] ??
                    sub['configsExpected'] ??
                    sub['configs_expected'],
              ),
            )
          : null,
      entitlements: EntitlementState.fromResponse(j, deviceId: deviceId),
      licenses: LicenseSummary.listFrom(j['licenses']),
      aetherCatalog: AetherCatalogState.fromResponse(j, deviceId: deviceId),
      retryAfter: _retryAfter(j),
      devices: LicenseDevice.listFrom(
        j['devices'] ??
            (j['accessSnapshot'] is Map
                ? (j['accessSnapshot'] as Map)['devices']
                : null),
      ),
    );
  }

  /// Current entitlements + license list for a device token, without
  /// fetching configs. Admin changes land here on refresh.
  Future<LicenseResult> entitlements(String token, {String? deviceId}) async {
    final j = await _call(
      'POST',
      '/api/license/entitlements',
      token: token,
      body: await _deviceInfo(),
    );
    return _result(j, deviceToken: token, deviceId: deviceId);
  }

  /// Moves this device to another active license on the same
  /// account. Returns the new device token for that license.
  Future<LicenseResult> switchLicense(
    String token, {
    required String licenseId,
    required String deviceId,
  }) async {
    final j = await _call(
      'POST',
      '/api/license/switch',
      token: token,
      body: {
        'licenseId': licenseId,
        'deviceId': deviceId,
        'deviceName': await deviceName(),
        'platform': Platform.operatingSystem,
        'appVersion': appVersion,
      },
    );
    return _result(j, needToken: true, deviceId: deviceId);
  }

  Future<({int deviceCount, int deviceCap})> deactivate(String token) async {
    final j = await _call('POST', '/api/license/deactivate', token: token);
    int num_(Object? v) => v is num ? v.toInt() : 0;
    return (
      deviceCount: num_(j['deviceCount']),
      deviceCap: num_(j['deviceCap']),
    );
  }

  /// Package 3 device management. With a device token the shop
  /// lists/removes devices on the current license; with the
  /// license code (the device_limit path, before this device has
  /// a token) the code holder lists/removes, then activation is
  /// retried. Removing the current device is refused shop-side.
  Future<({List<LicenseDevice> devices, int deviceCount, int deviceCap})>
  devices({String? token, String? code, String? currentDeviceId}) async {
    final j = await _call(
      'POST',
      '/api/license/devices',
      token: token,
      body: {
        if (code case final c?) 'code': formatLicenseCode(c),
        'deviceId': ?currentDeviceId,
        'appVersion': appVersion,
      },
    );
    return _deviceList(j);
  }

  Future<({List<LicenseDevice> devices, int deviceCount, int deviceCap})>
  removeDevice(
    String deviceId, {
    String? token,
    String? code,
    String? currentDeviceId,
  }) async {
    final j = await _call(
      'POST',
      '/api/license/devices/remove',
      token: token,
      body: {
        'deviceId': deviceId,
        if (code case final c?) 'code': formatLicenseCode(c),
        'currentDeviceId': ?currentDeviceId,
        'appVersion': appVersion,
      },
    );
    return _deviceList(j);
  }

  ({List<LicenseDevice> devices, int deviceCount, int deviceCap}) _deviceList(
    Map<String, Object?> j,
  ) {
    int num_(Object? v) => v is num ? v.toInt() : 0;
    final devices = LicenseDevice.listFrom(j['devices']);
    return (
      devices: devices,
      deviceCount: j['deviceCount'] is num
          ? num_(j['deviceCount'])
          : devices.length,
      deviceCap: num_(j['deviceCap']),
    );
  }

  /// One call returning the decoded body even when ok is false (the
  /// app-login poll's rejected/expired answers). Transport and
  /// non-JSON answers still throw.
  Future<({int status, Map<String, Object?> body})> _callRaw(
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
      // HTTP 426 is an upgrade demand even without a JSON body.
      if (answer.status == 426) {
        throw const LicenseException.upgrade(status: 426);
      }
      // Not the license API answering (not deployed there, a landing
      // page, a proxy error page): never blame the code for it.
      throw LicenseException(LicenseErrorKind.server, answer.status);
    }
    if (decoded is! Map<String, Object?>) {
      if (answer.status == 426) {
        throw const LicenseException.upgrade(status: 426);
      }
      throw LicenseException(LicenseErrorKind.server, answer.status);
    }
    return (status: answer.status, body: decoded);
  }

  static Duration? _retryAfter(Map<String, Object?> j) {
    final ms = j['retryAfterMs'];
    if (ms is! num || ms <= 0) return null;
    return Duration(milliseconds: ms.toInt());
  }

  Future<Map<String, Object?>> _call(
    String method,
    String path, {
    String? token,
    Map<String, Object?>? body,
  }) async {
    final answer = await _callRaw(method, path, token: token, body: body);
    final decoded = answer.body;
    // Security package 3: an upgrade demand is checked before the
    // ok flag, so even an ok:true answer carrying a minimum above
    // this build fails closed instead of applying its configs.
    // Every license endpoint (activate, configs, entitlements,
    // app-login, switch, devices, deactivate) passes through here.
    final upgrade = upgradeRequirementFromResponse(
      decoded,
      status: answer.status,
    );
    if (upgrade != null) {
      throw LicenseException.upgrade(
        status: answer.status,
        minAppVersion: upgrade.minAppVersion,
        serverMessage: upgrade.serverMessage,
      );
    }
    if (decoded['ok'] != true) {
      // The code may ride `error`, `code`, or a nested error object.
      final nestedError = decoded['error'];
      final error =
          _strOrNull(decoded['error']) ??
          _strOrNull(decoded['code']) ??
          _strOrNull(decoded['errorCode']) ??
          (nestedError is Map
              ? _strOrNull(nestedError['code']) ??
                    _strOrNull(nestedError['error'])
              : null);
      var kind = LicenseErrorKind.fromServer(error);
      if (kind == LicenseErrorKind.unknown) {
        // No reason given: the status still tells the story.
        kind = switch (answer.status) {
          429 => LicenseErrorKind.rateLimited,
          401 ||
          403 ||
          404 ||
          410 when token != null => LicenseErrorKind.unauthorized,
          404 => LicenseErrorKind.server,
          >= 500 => LicenseErrorKind.server,
          _ => LicenseErrorKind.unknown,
        };
      }
      int num_(Object? v) => v is num ? v.toInt() : 0;
      throw LicenseException(
        kind,
        answer.status,
        _retryAfter(decoded),
        LicenseDevice.listFrom(decoded['devices']),
        num_(decoded['deviceCount']),
        num_(decoded['deviceCap']),
      );
    }
    return decoded;
  }

  LicenseResult _result(
    Map<String, Object?> j, {
    bool needToken = false,
    String? deviceToken,
    String? deviceId,
  }) {
    int num_(Object? v) => v is num ? v.toInt() : 0;
    final sub = j['subscription'];
    final token = _strOrNull(j['token']);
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
        deviceCap: num_(
          j['deviceCap'] ?? (sub is Map ? sub['deviceCap'] : null),
        ),
        configsUpdatedAt: num_(j['configsUpdatedAt']),
        planKind: sub is Map
            ? '${sub['planKind'] ?? sub['plan_kind'] ?? ''}'
            : '',
        trafficMode: sub is Map
            ? '${sub['trafficMode'] ?? sub['traffic_mode'] ?? ''}'
            : '',
        accesses: sub is Map ? _accessesFrom(sub['accesses']) : const {},
        deliveryMode: sub is Map
            ? '${sub['deliveryMode'] ?? sub['delivery_mode'] ?? ''}'
            : '',
        configsExpected: _boolOrNull(
          j['configsExpected'] ??
              (sub is Map
                  ? sub['configsExpected'] ?? sub['configs_expected']
                  : null),
        ),
      ),
      configs: [
        for (final c
            in (j['configs'] is List ? j['configs'] as List : const []))
          if (c is String && c.trim().isNotEmpty) c.trim(),
      ],
      entitlements: EntitlementState.fromResponse(
        j,
        deviceToken: deviceToken ?? token,
        deviceId: deviceId,
      ),
      licenses: LicenseSummary.listFrom(j['licenses']),
      aetherCatalog: AetherCatalogState.fromResponse(
        j,
        deviceToken: deviceToken ?? token,
        deviceId: deviceId,
      ),
      devices: LicenseDevice.listFrom(
        j['devices'] ??
            (j['accessSnapshot'] is Map
                ? (j['accessSnapshot'] as Map)['devices']
                : null),
      ),
    );
  }

  static Future<String>? _deviceNameCache;

  /// Real device name: Android's user-set device name / model via the
  /// native channel (Platform.localHostname is "localhost" there),
  /// the computer name on desktop. Never "localhost".
  static Future<String> deviceName() =>
      _deviceNameCache ??= _resolveDeviceName();

  static Future<String> _resolveDeviceName() async {
    if (Platform.isAndroid) {
      try {
        final name = await const MethodChannel('app/android')
            .invokeMethod<String>('deviceName');
        final clean = cleanDeviceName(name, 'android');
        if (clean != 'Android device') return clean;
      } on Exception {
        // Channel unavailable (tests/old shell): fall through.
      }
      return 'Android device';
    }
    try {
      return cleanDeviceName(Platform.localHostname, Platform.operatingSystem);
    } on Exception {
      return cleanDeviceName(null, Platform.operatingSystem);
    }
  }

  static String cleanDeviceName(String? name, String platform) {
    final n = (name ?? '').trim();
    if (n.isNotEmpty &&
        !const {'localhost', '127.0.0.1', '::1'}.contains(n.toLowerCase())) {
      return n.length > 64 ? n.substring(0, 64) : n;
    }
    return switch (platform.toLowerCase()) {
      'android' => 'Android device',
      'windows' => 'Windows PC',
      'macos' => 'Mac',
      'linux' => 'Linux PC',
      _ => 'Device',
    };
  }

  Future<Map<String, Object?>> _deviceInfo() async => {
    'deviceName': await deviceName(),
    'platform': Platform.operatingSystem,
    'appVersion': appVersion,
  };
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
