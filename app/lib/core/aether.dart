/// Dart contract for the future Psiphon tab (core `/api/aether*`).
///
/// The hidden default preset and the Psiphon config values never reach
/// Dart: settings carry only route/protocol/region and pencil fields,
/// status carries only the config source name, and there is no
/// copyable/shareable config or link anywhere in this contract.
library;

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
      _map(json[name ?? protocol]);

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
      next[protocol ?? this.protocol] = protocolSettings;
    }
    return AetherSettings(next);
  }

  Map<String, Object?> toJson() => json;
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

  bool get connected => phase == 'connected';
  bool get busy =>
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
  );
}
