/// Dart contract for the Psiphon tab (core `/api/aether*`).
///
/// The Psiphon config values never reach Dart: settings carry only
/// route/protocol/region and pencil fields (the default preset's
/// endpoint is one of those fields and may be shown and edited in
/// the pencil page), status carries only the config source name,
/// and there is no copyable/shareable config or link anywhere in
/// this contract. The core's Normalize is authoritative; the
/// defaults, enums, bounds and validators below mirror
/// `core/internal/warp/aether_config.go` exactly so the pencil page
/// can validate quickly and reset faithfully.
library;

import 'dart:io' show InternetAddress;

String _str(Object? v) => v is String ? v : '';
int _int(Object? v) => v is num ? v.toInt() : 0;
bool _bool(Object? v) => v == true;
Map<String, Object?> _map(Object? v) =>
    v is Map<String, Object?> ? v : const {};

/// Pencil settings as the core stores them (schema v2). Kept as a map
/// so new pencil fields round-trip without a Dart change; typed
/// getters cover what the tab header needs.
class AetherSettings {
  const AetherSettings(this.json);

  final Map<String, Object?> json;

  String get route => _str(json['route']);
  String get protocol => _str(json['protocol']);
  String get psiphonRegion => _str(json['psiphonRegion']);
  Map<String, Object?> get common => _map(json['common']);
  Map<String, Object?> get psiphon => _map(json['psiphon']);
  Map<String, Object?> protocolSettings([String? name]) =>
      _map(json[aetherProtocolKey(name ?? protocol)]);

  AetherSettings copyWith({
    String? route,
    String? protocol,
    String? psiphonRegion,
    Map<String, Object?>? common,
    Map<String, Object?>? psiphon,
    Map<String, Object?>? protocolSettings,
  }) {
    final next = Map<String, Object?>.of(json);
    if (route != null) next['route'] = route;
    if (protocol != null) next['protocol'] = protocol;
    if (psiphonRegion != null) next['psiphonRegion'] = psiphonRegion;
    if (common != null) next['common'] = common;
    if (psiphon != null) next['psiphon'] = psiphon;
    if (protocolSettings != null) {
      next[aetherProtocolKey(protocol ?? this.protocol)] = protocolSettings;
    }
    return AetherSettings(next);
  }

  Map<String, Object?> toJson() => json;
}

/// Protocol name to its settings key in the schema-v2 map. Only
/// GOOL (classic WG-in-WG) differs: `gool-classic` on the wire,
/// `goolClassic` as the settings key, as the core names them.
const aetherProtocolKeys = {
  'masque': 'masque',
  'wg': 'wg',
  'gool-classic': 'goolClassic',
  'mim': 'mim',
  'gool': 'gool',
};

String aetherProtocolKey(String protocol) =>
    aetherProtocolKeys[protocol] ?? protocol;

/// The pencil enums, exactly as the core accepts them.
const aetherScans = ['turbo', 'balanced', 'thorough', 'verified', 'ironclad'];
const aetherObfuscations = [
  'auto',
  'off',
  'light',
  'firewall',
  'balanced',
  'gfw',
  'aggressive',
];
const aetherIpVersions = ['v4', 'v6', 'both'];
const aetherMasqueTransports = ['h2', 'h3'];
const aetherSniPresets = [
  'auto',
  'www.cloudflare.com',
  'consumer-masque.cloudflareclient.com',
];
const aetherEchValues = ['auto', 'off'];
const aetherOpeners = ['auto', 'stun', 'quic-v2', 'off'];
const aetherPsiphonConnections = ['auto', 'cdn', 'direct'];
const aetherCdnSets = ['cloudflare', 'fastly', 'akamai', 'azure', 'google'];

/// Protocols with a MASQUE layer (transport/SNI/fragment/ECH/opener).
bool aetherHasMasqueLayer(String protocol) =>
    protocol == 'masque' || protocol == 'mim' || protocol == 'gool';

/// Protocols with outer/inner endpoints instead of a single one.
bool aetherIsDoubleLayer(String protocol) =>
    protocol == 'gool-classic' || protocol == 'mim' || protocol == 'gool';

/// The default preset's MASQUE endpoint, as the core's
/// DefaultAetherConfig sets it. It is a pencil field like any
/// other: visible and editable in the pencil page, never offered
/// for copying or sharing.
const aetherDefaultMasqueEndpoint = '162.159.198.60:500';

/// Common defaults (core DefaultAetherConfig).
Map<String, Object?> aetherDefaultCommon() => {
  'scan': 'balanced',
  'obfuscation': 'auto',
  'ipVersion': 'v4',
  'dns': <String>[],
  'exitLoc': 'auto',
  'quickReconnect': true,
  'reconnectDelaySeconds': 0,
};

/// One protocol's defaults (core defaultProtocolSettings, in
/// normalized form). Resetting MASQUE alone clears its endpoint to
/// automatic; only reset-all restores the preset endpoint, exactly
/// as the core's ResetProtocol/ResetAll do.
Map<String, Object?> aetherDefaultProtocolSettings(String protocol) {
  final masque = aetherHasMasqueLayer(protocol);
  return {
    'transport': masque ? 'h2' : 'udp',
    'endpoint': '',
    'outerEndpoint': '',
    'innerEndpoint': '',
    'sni': masque ? 'auto' : '',
    'fragment': false,
    'fragmentSize': 0,
    'fragmentDelayMs': 0,
    'ech': 'off',
    'opener': 'auto',
    'keepaliveSeconds': 0,
    'nat64': 'auto',
  };
}

/// Psiphon-leg defaults (core DefaultAetherConfig).
Map<String, Object?> aetherDefaultPsiphon() => {
  'connection': 'direct',
  'cdnSets': ['cloudflare'],
  'readyTimeoutSeconds': 180,
};

Map<String, Object?> _merged(
  Map<String, Object?> defaults,
  Map<String, Object?> stored,
) => {...defaults, ...stored};

/// [settings] with every pencil section present: stored values
/// over the core defaults, so a partial map (or one from an older
/// core) still edits and saves as a complete schema-v2 config.
/// Other protocols' stored sections pass through untouched.
AetherSettings aetherCompleteSettings(AetherSettings settings) {
  final next = Map<String, Object?>.of(settings.json);
  next['schemaVersion'] = 2;
  if ((next['route'] as String? ?? '').isEmpty) next['route'] = 'warp-psiphon';
  if ((next['protocol'] as String? ?? '').isEmpty) next['protocol'] = 'masque';
  if ((next['psiphonRegion'] as String? ?? '').isEmpty) {
    next['psiphonRegion'] = 'auto';
  }
  next['common'] = _merged(aetherDefaultCommon(), settings.common);
  next['psiphon'] = _merged(aetherDefaultPsiphon(), settings.psiphon);
  for (final protocol in aetherProtocolKeys.keys) {
    final defaults = aetherDefaultProtocolSettings(protocol);
    if (protocol == 'masque') {
      // The core parses over DefaultAetherConfig, so a missing
      // MASQUE section (or endpoint) keeps the preset endpoint;
      // a stored empty endpoint still means automatic.
      defaults['endpoint'] = aetherDefaultMasqueEndpoint;
    }
    next[aetherProtocolKey(protocol)] = _merged(
      defaults,
      settings.protocolSettings(protocol),
    );
  }
  return AetherSettings(next);
}

/// Core ResetProtocol: one protocol's pencil settings to defaults,
/// everything else untouched.
AetherSettings aetherResetProtocol(AetherSettings settings, String protocol) {
  final complete = aetherCompleteSettings(settings);
  final next = Map<String, Object?>.of(complete.json);
  next[aetherProtocolKey(protocol)] = aetherDefaultProtocolSettings(protocol);
  return AetherSettings(next);
}

/// Core ResetAll: every pencil setting to the default preset,
/// keeping route, protocol and Psiphon region.
AetherSettings aetherResetAll(AetherSettings settings) {
  final complete = aetherCompleteSettings(settings);
  final next = Map<String, Object?>.of(complete.json);
  next['common'] = aetherDefaultCommon();
  next['psiphon'] = aetherDefaultPsiphon();
  for (final protocol in aetherProtocolKeys.keys) {
    next[aetherProtocolKey(protocol)] = aetherDefaultProtocolSettings(protocol);
  }
  (next['masque'] as Map<String, Object?>)['endpoint'] =
      aetherDefaultMasqueEndpoint;
  return AetherSettings(next);
}

/// A valid IP address, v4 or v6 (core `net.ParseIP`).
bool aetherValidIp(String value) =>
    InternetAddress.tryParse(value.trim()) != null;

/// A valid endpoint: empty (automatic) or IP:port, IPv6 bracketed
/// (core `validEndpoint`).
bool aetherValidEndpoint(String value) {
  final s = value.trim();
  if (s.isEmpty) return true;
  final String host;
  final String portText;
  if (s.startsWith('[')) {
    final close = s.indexOf(']');
    if (close < 0 || close + 1 >= s.length || s[close + 1] != ':') {
      return false;
    }
    host = s.substring(1, close);
    portText = s.substring(close + 2);
  } else {
    final colon = s.lastIndexOf(':');
    if (colon <= 0) return false;
    host = s.substring(0, colon);
    portText = s.substring(colon + 1);
    if (host.contains(':')) return false; // unbracketed IPv6
  }
  if (!aetherValidIp(host)) return false;
  final port = int.tryParse(portText);
  return port != null && port >= 1 && port <= 65535;
}

/// A valid SNI hostname (core `validHostname`): lowercase labels
/// with a dot, no leading/trailing hyphen per label.
bool aetherValidHostname(String value) {
  final s = value.trim().toLowerCase();
  if (s.isEmpty || s.length > 253 || !s.contains('.')) return false;
  if (RegExp(r'[\s/\\:@_]').hasMatch(s)) return false;
  for (final label in s.split('.')) {
    if (label.isEmpty || label.length > 63) return false;
    if (label.startsWith('-') || label.endsWith('-')) return false;
    if (!RegExp(r'^[a-z0-9-]+$').hasMatch(label)) return false;
  }
  return true;
}

/// A valid SNI value: a preset or a hostname (empty means auto).
bool aetherValidSni(String value) {
  final s = value.trim().toLowerCase();
  return s.isEmpty || aetherSniPresets.contains(s) || aetherValidHostname(s);
}

/// A valid NAT64 country list: two-letter codes, comma separated.
bool aetherValidNat64List(String value) {
  final parts = value.split(',');
  if (parts.isEmpty) return false;
  return parts.every((p) => RegExp(r'^[A-Za-z]{2}$').hasMatch(p.trim()));
}

class AetherEndpointCandidate {
  const AetherEndpointCandidate({
    required this.endpoint,
    required this.latencyMs,
    required this.success,
    required this.protocol,
    required this.transport,
    required this.ipVersion,
    required this.slot,
  });

  final String endpoint;
  final int latencyMs;
  final bool success;
  final String protocol;
  final String transport;
  final String ipVersion;
  final String slot; // endpoint | outer | inner

  static AetherEndpointCandidate fromJson(Map<String, Object?> j) =>
      AetherEndpointCandidate(
        endpoint: _str(j['endpoint']),
        latencyMs: _int(j['latency_ms']),
        success: _bool(j['success']),
        protocol: _str(j['protocol']),
        transport: _str(j['transport']),
        ipVersion: _str(j['ip_version']),
        slot: _str(j['slot']),
      );
}

class AetherRenewalState {
  const AetherRenewalState({required this.state, this.errorCode = ''});

  final String state; // idle | running | done | error | cancelled
  final String errorCode;
  bool get busy => state == 'running';

  static AetherRenewalState fromJson(Object? j) {
    final m = _map(j);
    return AetherRenewalState(
      state: _str(m['state']).isEmpty ? 'idle' : _str(m['state']),
      errorCode: _str(m['error_code']),
    );
  }
}

class AetherScanState {
  const AetherScanState({
    required this.state,
    this.done = 0,
    this.total = 0,
    this.results = const [],
    this.errorCode = '',
  });

  final String state; // idle | running | done | error | cancelled
  final int done;
  final int total;
  final List<AetherEndpointCandidate> results;
  final String errorCode;
  bool get busy => state == 'running';
  double get progress => total <= 0 ? 0 : done / total;

  static AetherScanState fromJson(Object? j) {
    final m = _map(j);
    return AetherScanState(
      state: _str(m['state']).isEmpty ? 'idle' : _str(m['state']),
      done: _int(m['done']),
      total: _int(m['total']),
      results: [
        for (final r in (m['results'] as List<Object?>? ?? const []))
          if (r is Map<String, Object?>) AetherEndpointCandidate.fromJson(r),
      ],
      errorCode: _str(m['error_code']),
    );
  }
}

class AetherActionState {
  const AetherActionState({required this.renewWarpKey, required this.scan});

  final AetherRenewalState renewWarpKey;
  final AetherScanState scan;
  bool get busy => renewWarpKey.busy || scan.busy;

  static AetherActionState fromJson(Object? j) {
    final m = _map(j);
    return AetherActionState(
      renewWarpKey: AetherRenewalState.fromJson(m['renew_warp_key']),
      scan: AetherScanState.fromJson(m['scan_endpoints']),
    );
  }
}

/// Session status + saved settings + action state for the tab.
class AetherStatus {
  const AetherStatus({
    required this.phase,
    required this.route,
    required this.protocol,
    required this.requestedRegion,
    required this.availableRegions,
    required this.actualRegion,
    required this.psiphonConfigSource,
    required this.preset,
    required this.errorCode,
    required this.actions,
    required this.settings,
    this.operationGeneration = 0,
    this.desiredGeneration = 0,
    this.appliedGeneration = 0,
    this.operationBusy = false,
    this.cancellable = false,
    this.cancelRequested = false,
    this.startedAtMs = 0,
    this.updatedAtMs = 0,
    this.deadlineAtMs = 0,
    this.detail = '',
  });

  final String phase;
  final String route;
  final String protocol;
  final String requestedRegion;
  final List<String> availableRegions;
  final String actualRegion;

  /// `public-bootstrap` or `dedicated`; never config values.
  final String psiphonConfigSource;
  final String preset;
  final String errorCode;
  final AetherActionState actions;
  final AetherSettings settings;

  /// The switch operation (connect / country / pencil save) the
  /// busy/cancel fields belong to, its safe phase detail, and its
  /// coordinated deadline (unix ms; 0 when no operation ran).
  final int operationGeneration;
  final int desiredGeneration;
  final int appliedGeneration;
  final bool operationBusy;
  final bool cancellable;
  final bool cancelRequested;
  final int startedAtMs;
  final int updatedAtMs;
  final int deadlineAtMs;
  final String detail;

  bool get connected => phase == 'connected';
  bool get busy =>
      operationBusy ||
      actions.busy ||
      phase == 'starting' ||
      phase == 'probing' ||
      phase == 'rolling-back';

  static AetherStatus fromJson(Map<String, Object?> j) => AetherStatus(
    phase: _str(j['phase']),
    route: _str(j['route']),
    protocol: _str(j['protocol']),
    requestedRegion: _str(j['requested_region']),
    availableRegions: [
      for (final r in (j['available_regions'] as List<Object?>? ?? const []))
        if (r is String) r,
    ],
    actualRegion: _str(j['actual_region']),
    psiphonConfigSource: _str(j['psiphon_config_source']),
    preset: _str(j['preset']),
    errorCode: _str(j['error_code']),
    actions: AetherActionState.fromJson(j['actions']),
    settings: AetherSettings(_map(j['settings'])),
    operationGeneration: _int(j['operation_generation']),
    desiredGeneration: _int(j['desired_generation']),
    appliedGeneration: _int(j['applied_generation']),
    operationBusy: _bool(j['busy']),
    cancellable: _bool(j['cancellable']),
    cancelRequested: _bool(j['cancel_requested']),
    startedAtMs: _int(j['started_at']),
    updatedAtMs: _int(j['updated_at']),
    deadlineAtMs: _int(j['deadline_at']),
    detail: _str(j['detail']),
  );
}

/// The hidden default preset as complete settings (core
/// DefaultAetherConfig): WARP+Psiphon over MASQUE/h2, region RO.
/// Used to tell an untouched install from one the user customized
/// when the first admin catalog arrives.
AetherSettings aetherDefaultPresetSettings() => aetherCompleteSettings(
  const AetherSettings({
    'schemaVersion': 2,
    'route': 'warp-psiphon',
    'protocol': 'masque',
    'psiphonRegion': 'RO',
  }),
);

/// A deep copy of a settings-shaped map (maps and lists copied,
/// scalars shared), so stored catalog configs and overrides can
/// never be mutated through a settings map handed to the core.
Map<String, Object?> aetherDeepCopyMap(Map<String, Object?> map) => {
  for (final e in map.entries) e.key: _deepCopyValue(e.value),
};

Object? _deepCopyValue(Object? v) => switch (v) {
  Map<String, Object?> m => aetherDeepCopyMap(m),
  Map m => {for (final e in m.entries) '${e.key}': _deepCopyValue(e.value)},
  List l => [for (final e in l) _deepCopyValue(e)],
  _ => v,
};

bool _deepEquals(Object? a, Object? b) {
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final e in a.entries) {
      if (!b.containsKey(e.key) || !_deepEquals(e.value, b[e.key])) {
        return false;
      }
    }
    return true;
  }
  if (a is List && b is List) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (!_deepEquals(a[i], b[i])) return false;
    }
    return true;
  }
  return a == b;
}

/// The per-config pencil override: only the leaves of [edited]
/// that differ from the admin [base], nested maps recursed, lists
/// and scalars taken wholesale. Empty when the edit is the base
/// itself (a reset), so storing it clears the override. Keeping
/// a diff instead of a full copy means an admin update to the
/// base still lands everywhere the user did not touch.
Map<String, Object?> aetherSettingsDiff(
  Map<String, Object?> base,
  Map<String, Object?> edited,
) {
  final out = <String, Object?>{};
  for (final e in edited.entries) {
    final baseValue = base[e.key];
    final value = e.value;
    if (value is Map<String, Object?> && baseValue is Map<String, Object?>) {
      final nested = aetherSettingsDiff(baseValue, value);
      if (nested.isNotEmpty) out[e.key] = nested;
    } else if (!_deepEquals(baseValue, value)) {
      out[e.key] = _deepCopyValue(value);
    }
  }
  return out;
}

/// [base] with a stored override diff merged over it.
Map<String, Object?> aetherApplyOverride(
  Map<String, Object?> base,
  Map<String, Object?> override,
) {
  final out = aetherDeepCopyMap(base);
  for (final e in override.entries) {
    final current = out[e.key];
    final value = e.value;
    if (value is Map<String, Object?> && current is Map<String, Object?>) {
      out[e.key] = aetherApplyOverride(current, value);
    } else {
      out[e.key] = _deepCopyValue(value);
    }
  }
  return out;
}

/// Canonical JSON of a settings map (keys sorted at every depth),
/// for comparing the core's stored settings with a catalog item's
/// effective settings regardless of map order.
String aetherCanonicalJson(Object? value) {
  final buffer = StringBuffer();
  void write(Object? v) {
    switch (v) {
      case Map m:
        final keys = [for (final k in m.keys) '$k']..sort();
        buffer.write('{');
        var first = true;
        for (final k in keys) {
          if (!first) buffer.write(',');
          first = false;
          write(k);
          buffer.write(':');
          write(m[k]);
        }
        buffer.write('}');
      case List l:
        buffer.write('[');
        for (var i = 0; i < l.length; i++) {
          if (i > 0) buffer.write(',');
          write(l[i]);
        }
        buffer.write(']');
      case String s:
        buffer.write('"${s.replaceAll('\\', '\\\\').replaceAll('"', '\\"')}"');
      default:
        buffer.write('$v');
    }
  }

  write(value);
  return buffer.toString();
}

/// Whether two settings maps are the same config, comparing the
/// complete (defaults-filled) form of each.
bool aetherSettingsEqual(AetherSettings a, AetherSettings b) =>
    aetherCanonicalJson(aetherCompleteSettings(a).json) ==
    aetherCanonicalJson(aetherCompleteSettings(b).json);
