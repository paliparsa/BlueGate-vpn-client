import 'dart:convert';
import 'dart:io';

/// Editable fields of one personal (hand-added) profile, mirroring
/// the field set desktop/mobile Xray clients expose per protocol.
/// [parseProfileFields] reads a share link into fields and
/// [buildProfileLink] rebuilds the link; unknown query parameters
/// (and unknown VMess JSON keys) are preserved in [extra]/[extraJson]
/// so an edit does not silently drop them. This is BlueGate's own
/// implementation; no PattNG/PattN (GPL-3.0) code is used.
class ProfileFields {
  ProfileFields({
    required this.protocol,
    this.name = '',
    this.address = '',
    this.port = 443,
    this.credential = '',
    this.username = '',
    this.encryption = '',
    this.flow = '',
    this.method = '',
    this.alterId = 0,
    this.securityCipher = '',
    this.transport = 'tcp',
    this.host = '',
    this.path = '',
    this.serviceName = '',
    this.authority = '',
    this.mode = '',
    this.xhttpMode = '',
    this.headerType = '',
    this.seed = '',
    this.kcpMtu = 0,
    this.kcpTti = 0,
    this.xhttpExtra = '',
    this.xdriveService = '',
    this.xdriveSecrets = '',
    this.xdriveExtra = '',
    this.security = '',
    this.sni = '',
    this.alpn = '',
    this.fingerprint = '',
    this.allowInsecure = false,
    this.cipherSuites = '',
    this.publicKey = '',
    this.shortId = '',
    this.spiderX = '',
    this.ech = '',
    this.echOutbound = '',
    this.mldsa65Verify = '',
    this.plugin = '',
    this.wgPresharedKey = '',
    this.wgInterfaceAddress = '',
    this.wgReserved = '',
    this.wgMtu = 0,
    this.wgDns = '',
    this.customJson = '',
    this.dialMode = '',
    this.tcpUserTimeout = 0,
    this.targetStrategy = '',
    this.browserDialer = '',
    this.finalMask = '',
    this.curvePreferences = '',
    this.sessionResumption = false,
    this.verifyPeerCertByName = '',
    this.pinnedCA256 = '',
    Map<String, String>? extra,
    Map<String, Object?>? extraJson,
  }) : extra = extra ?? {},
       extraJson = extraJson ?? {};

  /// vless, vmess, trojan, ss, socks, http, wireguard, or custom.
  String protocol;
  String name;
  String address;
  int port;

  /// UUID (vless/vmess), password (trojan/ss), or password (socks/http).
  String credential;
  String username;
  String encryption;
  String flow;
  String method;
  int alterId;
  String securityCipher;
  String transport;
  String host;
  String path;
  String serviceName;
  String authority;

  /// gRPC mode; [xhttpMode] is kept separately, as in PattNG, so
  /// switching transports does not lose either value.
  String mode;
  String xhttpMode;
  String headerType;
  String seed;
  int kcpMtu;
  int kcpTti;
  String xhttpExtra;
  String xdriveService;
  String xdriveSecrets;
  String xdriveExtra;

  /// Empty, tls, or reality.
  String security;
  String sni;
  String alpn;
  String fingerprint;
  bool allowInsecure;
  String cipherSuites;
  String publicKey;
  String shortId;
  String spiderX;
  String ech;
  String echOutbound;
  String mldsa65Verify;
  String plugin;
  // WireGuard fields; [credential] is the private key and
  // [publicKey] the peer public key.
  String wgPresharedKey;
  String wgInterfaceAddress;
  String wgReserved;
  int wgMtu;
  String wgDns;
  String dialMode;
  int tcpUserTimeout;
  String targetStrategy;
  String browserDialer;
  String finalMask;
  String curvePreferences;
  bool sessionResumption;
  String verifyPeerCertByName;
  String pinnedCA256;

  /// Raw outbound JSON for the custom protocol.
  String customJson;
  final Map<String, String> extra;
  final Map<String, Object?> extraJson;
}

const editorProtocols = [
  'vless',
  'vmess',
  'trojan',
  'ss',
  'socks',
  'http',
  'wireguard',
  'custom',
];

/// PattNG/PattN option lists (values only; own implementation).
const editorTcpHeaderTypes = ['none', 'http'];
const editorKcpHeaderTypes = [
  'none',
  'srtp',
  'utp',
  'wechat-video',
  'dtls',
  'wireguard',
  'dns',
];
const editorFlows = ['', 'xtls-rprx-vision', 'xtls-rprx-vision-udp443'];
const editorVmessMethods = [
  '',
  'chacha20-poly1305',
  'aes-128-gcm',
  'auto',
  'none',
  'zero',
];
const editorSsMethods = [
  '',
  'aes-256-gcm',
  'aes-128-gcm',
  'chacha20-poly1305',
  'chacha20-ietf-poly1305',
  'xchacha20-poly1305',
  'xchacha20-ietf-poly1305',
  'none',
  'plain',
  '2022-blake3-aes-128-gcm',
  '2022-blake3-aes-256-gcm',
  '2022-blake3-chacha20-poly1305',
];
const editorXdriveServices = ['google-drive', 's3', 'template', 'local'];
const editorGrpcModes = ['gun', 'multi'];
const editorXhttpModes = ['auto', 'packet-up', 'stream-up', 'stream-one'];
const editorFingerprints = [
  '',
  'chrome',
  'hellochrome_120',
  'firefox',
  'safari',
  'ios',
  'android',
  'edge',
  '360',
  'qq',
  'random',
  'randomized',
  'unsafe',
];
const editorTargetStrategies = [
  'AsIs',
  'UseIP',
  'UseIPv4',
  'UseIPv6',
  'UseIPv4v6',
  'UseIPv6v4',
  'ForceIP',
  'ForceIPv4',
  'ForceIPv6',
  'ForceIPv4v6',
  'ForceIPv6v4',
];

/// One ready-made value a preset field offers by name.
class EditorPreset {
  const EditorPreset(this.name, this.value);
  final String name;
  final String value;
}

const editorFinalMaskPresets = [
  EditorPreset(
    'tlshello-0-len (0-104-1-0-0-114-1-1-11)',
    '{\n'
        '  "tcp": [\n'
        '    {"type": "fragment", "settings": {"packets": "tlshello", "lengths": ["0", "104", "1"], "delays": ["0"], "maxSplit": "0"}},\n'
        '    {"type": "fragment", "settings": {"packets": "1-1", "lengths": ["114", "1"], "delays": ["1"], "maxSplit": "11"}}\n'
        '  ]\n'
        '}',
  ),
  EditorPreset(
    'tlshello (6-98-1-0-0-114-1-1-11)',
    '{\n'
        '  "tcp": [\n'
        '    {"type": "fragment", "settings": {"packets": "tlshello", "lengths": ["6", "98", "1"], "delays": ["0"], "maxSplit": "0"}},\n'
        '    {"type": "fragment", "settings": {"packets": "1-1", "lengths": ["114", "1"], "delays": ["1"], "maxSplit": "11"}}\n'
        '  ]\n'
        '}',
  ),
  EditorPreset(
    'udp-noise (rnd-24-1200-1230)',
    '{\n'
        '  "udp": [\n'
        '    {\n'
        '      "type": "noise",\n'
        '      "settings": {\n'
        '        "reset": "28",\n'
        '        "noise": [\n'
        '          {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"},\n'
        '          {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"},\n'
        '          {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"},\n'
        '          {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"},\n'
        '          {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"},\n'
        '          {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"},\n'
        '          {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"},\n'
        '          {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"}, {"rand": "1200-1230", "delay": "10"}\n'
        '        ]\n'
        '      }\n'
        '    }\n'
        '  ]\n'
        '}',
  ),
  EditorPreset(
    'merge',
    '{\n'
        '  "tcp": [\n'
        '    {"type": "merge", "settings": {"times": 100, "delayMs": 30, "maxBytes": 16384}}\n'
        '  ]\n'
        '}',
  ),
];
const editorCipherSuitesPresets = [
  EditorPreset(
    'semi-python-cipherSuites',
    'TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384:TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384:TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256:TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256:TLS_ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256:TLS_ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256:TLS_ECDHE_ECDSA_WITH_AES_256_CBC_SHA:TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA:TLS_ECDHE_ECDSA_WITH_AES_128_CBC_SHA256:TLS_ECDHE_RSA_WITH_AES_128_CBC_SHA256',
  ),
  EditorPreset(
    'real-firefox-cipherSuites',
    'TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256:TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256:TLS_ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256:TLS_ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256:TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384:TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384:TLS_ECDHE_ECDSA_WITH_AES_128_CBC_SHA:TLS_ECDHE_RSA_WITH_AES_256_CBC_SHA:TLS_RSA_WITH_AES_128_GCM_SHA256:TLS_RSA_WITH_AES_256_GCM_SHA384:TLS_RSA_WITH_AES_128_CBC_SHA:TLS_RSA_WITH_AES_256_CBC_SHA',
  ),
];
const editorDialModePresets = [EditorPreset('oob', 'oob.0')];

/// How a preset field recognizes the value it already holds.
enum EditorPresetMatch { json, names, exact }

/// The preset [value] holds, or null for a value of the user's own.
/// A blank value holds the default pick, reported as 'default'.
String? editorPresetName(
  String value,
  List<EditorPreset> presets,
  EditorPresetMatch match,
) {
  if (value.trim().isEmpty) return 'default';
  for (final preset in presets) {
    final held = switch (match) {
      EditorPresetMatch.exact => value == preset.value,
      EditorPresetMatch.names => _sameNames(
        value.split(':'),
        preset.value.split(':'),
      ),
      EditorPresetMatch.json => _sameJson(value, preset.value),
    };
    if (held) return preset.name;
  }
  return null;
}

bool _sameNames(List<String> a, List<String> b) {
  final left = [for (final v in a) v.trim()];
  final right = [for (final v in b) v.trim()];
  if (left.length != right.length) return false;
  for (var i = 0; i < left.length; i++) {
    if (left[i] != right[i]) return false;
  }
  return true;
}

bool _sameJson(String a, String b) {
  try {
    return _deepEquals(jsonDecode(a), jsonDecode(b));
  } on FormatException {
    return false;
  }
}

bool _deepEquals(Object? a, Object? b) {
  if (a is Map && b is Map) {
    if (a.length != b.length) return false;
    for (final key in a.keys) {
      if (!b.containsKey(key) || !_deepEquals(a[key], b[key])) return false;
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

/// Whether tcpUserTimeout counts for [f]: only where the outbound
/// connects over TCP (PattNG's rule). SOCKS/HTTP always; the stream
/// protocols unless mKCP, or XHTTP/xdrive with TLS and ALPN h3
/// alone, which dials QUIC. A hidden value is kept, unused.
bool tcpUserTimeoutApplies(ProfileFields f) => switch (f.protocol) {
  'socks' || 'http' => true,
  'vmess' || 'vless' || 'ss' || 'trojan' => switch (f.transport) {
    'kcp' => false,
    'xhttp' || 'xdrive' =>
      !(f.security == 'tls' &&
          f.alpn
                  .split(',')
                  .map((v) => v.trim())
                  .where((v) => v.isNotEmpty)
                  .toList()
                  .join(',') ==
              'h3'),
    _ => true,
  },
  _ => false,
};
const editorBrowserDialers = ['', 'Disable', 'OkHttp', 'WebView'];
const editorCurvePreferences = [
  '',
  'X25519MLKEM768',
  'X25519',
  'X25519MLKEM768,X25519',
];
const editorAlpnOptions = [
  '',
  'h3',
  'h2',
  'http/1.1',
  'h3,h2,http/1.1',
  'h3,h2',
  'h2,http/1.1',
];

/// New-profile defaults exactly as PattNG's manual-add screen:
/// port 443 for every protocol (SOCKS and HTTP included), stream
/// security empty for every protocol (Trojan included), method,
/// encryption, and gRPC/XHTTP mode empty until the user chooses;
/// tcp transport with head type none.
ProfileFields defaultProfileFields(String protocol) => ProfileFields(
  protocol: protocol,
  port: 443,
  security: '',
  headerType: 'none',
  customJson: protocol == 'custom'
      ? '{\n  "protocol": "vless",\n  "settings": {\n    "vnext": [{\n      "address": "example.com",\n      "port": 443,\n      "users": [{"id": "", "encryption": "none"}]\n    }]\n  }\n}'
      : '',
);

const editorTransports = [
  'tcp',
  'kcp',
  'ws',
  'httpupgrade',
  'xhttp',
  'h2',
  'grpc',
  'xdrive',
];

/// Reads [link] into editable fields. Throws [FormatException].
ProfileFields parseProfileFields(String link) {
  final raw = link.trim();
  final cut = raw.indexOf('://');
  if (cut <= 0) throw const FormatException('not a profile link');
  final scheme = raw.substring(0, cut).toLowerCase();
  return switch (scheme) {
    'vmess' => _parseVmess(raw),
    'ss' => _parseSs(raw),
    'custom' => _parseCustom(raw),
    'vless' ||
    'trojan' ||
    'socks' ||
    'http' ||
    'wireguard' => _parseUrl(raw, scheme),
    _ => throw FormatException('unsupported scheme $scheme'),
  };
}

String _normalizeTransport(String v) => switch (v.toLowerCase().trim()) {
  '' || 'tcp' || 'raw' => 'tcp',
  'websocket' => 'ws',
  'gun' => 'grpc',
  'http' => 'h2',
  'splithttp' => 'xhttp',
  'mkcp' => 'kcp',
  final other => other,
};

ProfileFields _parseUrl(String raw, String scheme) {
  final uri = Uri.tryParse(raw);
  if (uri == null || uri.host.isEmpty) {
    throw const FormatException('missing server');
  }
  final f = ProfileFields(
    protocol: scheme,
    name: _fragment(uri),
    address: uri.host,
    port: uri.hasPort ? uri.port : 443,
  );
  final userInfo = uri.userInfo;
  if (scheme == 'socks' || scheme == 'http') {
    final colon = userInfo.indexOf(':');
    if (colon >= 0) {
      f.username = Uri.decodeComponent(userInfo.substring(0, colon));
      f.credential = Uri.decodeComponent(userInfo.substring(colon + 1));
    } else if (userInfo.isNotEmpty) {
      // Some clients base64 the whole user:pass in socks links.
      try {
        final decoded = utf8.decode(_b64(userInfo));
        final c = decoded.indexOf(':');
        if (c > 0) {
          f.username = decoded.substring(0, c);
          f.credential = decoded.substring(c + 1);
        } else {
          f.username = Uri.decodeComponent(userInfo);
        }
      } on FormatException {
        f.username = Uri.decodeComponent(userInfo);
      }
    }
    _applyQuery(f, uri.queryParameters);
    return f;
  }
  f.credential = Uri.decodeComponent(userInfo);
  _applyQuery(f, uri.queryParameters);
  if (scheme == 'trojan' &&
      !uri.queryParameters.keys.any((k) => k.toLowerCase() == 'security')) {
    // Absent security means TLS for Trojan, never plaintext.
    f.security = 'tls';
  }
  return f;
}

int _queryInt(String key, String value) {
  final parsed = int.tryParse(value.trim());
  if (parsed == null) throw FormatException(key);
  return parsed;
}

int _aliasPriority(String key) => switch (key.toLowerCase()) {
  'peer' ||
  'fingerprint' ||
  'xhttpextra' ||
  'publickey' ||
  'shortid' ||
  'spiderx' ||
  'mldsa65verify' ||
  'kcpmtu' ||
  'kcptti' ||
  'key' ||
  'cipher-suites' ||
  'cs' ||
  'insecure' ||
  'echconfiglist' ||
  'dm' ||
  'tut' ||
  'ts' ||
  'bd' ||
  'fm' ||
  'cp' ||
  'enablesessionresumption' ||
  'esr' ||
  'vpcbn' ||
  'vcn' ||
  'pinnedpeercertificatechainsha256' ||
  'pcs' ||
  'mode' => 0,
  _ => 1,
};

void _applyQuery(ProfileFields f, Map<String, String> q) {
  // Aliases first, canonical spellings last: a link carrying both
  // resolves deterministically, matching the Go parser.
  final entries = q.entries.toList()
    ..sort((a, b) {
      final byPriority = _aliasPriority(a.key).compareTo(_aliasPriority(b.key));
      return byPriority != 0
          ? byPriority
          : a.key.toLowerCase().compareTo(b.key.toLowerCase());
    });
  // Transport first: a bare mode= belongs to gRPC or XHTTP by it.
  for (final e in entries) {
    if (e.key.toLowerCase() == 'type') {
      f.transport = _normalizeTransport(e.value);
    }
  }
  for (final e in entries) {
    final v = e.value;
    switch (e.key.toLowerCase()) {
      case 'type':
        break;
      case 'security':
        final sec = v.toLowerCase();
        f.security = sec == 'none' ? '' : sec;
      case 'sni' || 'peer':
        f.sni = v;
      case 'host':
        f.host = v;
      case 'path':
        f.path = v;
      case 'servicename':
        f.serviceName = v;
      case 'authority':
        f.authority = v;
      case 'mode':
        if (f.transport == 'xhttp' &&
            !q.keys.any((k) => k.toLowerCase() == 'xhttpmode')) {
          f.xhttpMode = v;
        } else {
          f.mode = v;
        }
      case 'grpcmode':
        f.mode = v;
      case 'xhttpmode':
        f.xhttpMode = v;
      case 'extra' || 'xhttpextra':
        f.xhttpExtra = v;
      case 'xdriveservice':
        f.xdriveService = v;
      case 'xdrivesecrets':
        f.xdriveSecrets = v;
      case 'xdriveextra':
        f.xdriveExtra = v;
      case 'flow':
        f.flow = v;
      case 'encryption':
        f.encryption = v;
      case 'fp' || 'fingerprint':
        f.fingerprint = v;
      case 'alpn':
        f.alpn = v;
      case 'pbk' || 'publickey':
        f.publicKey = v;
      case 'sid' || 'shortid':
        f.shortId = v;
      case 'spx' || 'spiderx':
        f.spiderX = v;
      case 'pqv' || 'mldsa65verify':
        f.mldsa65Verify = v;
      case 'headertype':
        f.headerType = v;
      case 'seed':
        f.seed = v;
      case 'key':
        // Older panels carry the mKCP seed as key=.
        if (f.seed.isEmpty) f.seed = v;
      case 'mtu' || 'kcpmtu':
        if (f.protocol == 'wireguard') {
          f.wgMtu = _queryInt(e.key, v);
        } else {
          f.kcpMtu = _queryInt(e.key, v);
        }
      case 'tti' || 'kcptti':
        f.kcpTti = _queryInt(e.key, v);
      case 'ciphersuites' || 'cipher-suites' || 'cs':
        f.cipherSuites = v;
      case 'allowinsecure' || 'insecure':
        f.allowInsecure = _truthy(v);
      case 'ech' || 'echconfiglist':
        f.ech = v;
      case 'echoutbound':
        f.echOutbound = v;
      case 'plugin':
        f.plugin = v;
      case 'presharedkey':
        f.wgPresharedKey = v;
      case 'address':
        if (f.protocol == 'wireguard') {
          f.wgInterfaceAddress = v;
        } else {
          f.extra[e.key] = v;
        }
      case 'reserved':
        f.wgReserved = v;
      case 'dns':
        if (f.protocol == 'wireguard') {
          f.wgDns = v;
        } else {
          f.extra[e.key] = v;
        }
      case 'dialmode' || 'dm':
        f.dialMode = v;
      case 'tcpusertimeout' || 'tut':
        f.tcpUserTimeout = _queryInt(e.key, v);
      case 'targetstrategy' || 'ts':
        f.targetStrategy = v;
      case 'browserdialer' || 'bd':
        f.browserDialer = v;
      case 'finalmask' || 'fm':
        f.finalMask = v;
      case 'curvepreferences' || 'cp':
        f.curvePreferences = v;
      case 'sessionresumption' || 'enablesessionresumption' || 'esr':
        f.sessionResumption = _truthy(v);
      case 'verifypeercertbyname' || 'vcn' || 'vpcbn':
        f.verifyPeerCertByName = v;
      case 'pinnedca256' || 'pinnedpeercertificatechainsha256' || 'pcs':
        f.pinnedCA256 = v;
      default:
        f.extra[e.key] = v;
    }
  }
}

bool _truthy(String v) =>
    const {'1', 'true', 'yes'}.contains(v.toLowerCase().trim());

String _fragment(Uri uri) {
  if (uri.fragment.isEmpty) return '';
  try {
    return Uri.decodeComponent(uri.fragment).trim();
  } on FormatException {
    return uri.fragment.trim();
  }
}

List<int> _b64(String text) {
  var s = text
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll('-', '+')
      .replaceAll('_', '/');
  while (s.length % 4 != 0) {
    s += '=';
  }
  return base64.decode(s);
}

ProfileFields _parseVmess(String raw) {
  final body = raw.substring('vmess://'.length).split('#').first;
  final Object? decoded;
  try {
    decoded = jsonDecode(utf8.decode(_b64(body)));
  } on FormatException {
    throw const FormatException('vmess payload is not base64 JSON');
  }
  if (decoded is! Map<String, Object?>) {
    throw const FormatException('vmess payload is not an object');
  }
  final map = decoded;
  String s(String k) => '${map[k] ?? ''}'.trim();
  int n(String k) {
    final value = map[k];
    if (value == null || '$value'.trim().isEmpty) return 0;
    final parsed = value is num
        ? (value == value.truncate() ? value.toInt() : null)
        : int.tryParse('$value'.trim());
    if (parsed == null) throw FormatException(k);
    return parsed;
  }

  final f = ProfileFields(
    protocol: 'vmess',
    name: s('ps'),
    address: s('add'),
    port: int.tryParse(s('port')) ?? 0,
    credential: s('id'),
    alterId: n('aid'),
    securityCipher: s('scy'),
    transport: _normalizeTransport(s('net')),
    headerType: s('type'),
    host: s('host'),
    path: s('path'),
    serviceName: s('serviceName'),
    authority: s('authority'),
    mode: s('mode'),
    xhttpMode: s('xhttpMode'),
    seed: s('seed'),
    kcpMtu: n('kcpMtu'),
    kcpTti: n('kcpTti'),
    xhttpExtra: s('xhttpExtra'),
    xdriveService: s('xdriveService'),
    xdriveSecrets: s('xdriveSecrets'),
    xdriveExtra: s('xdriveExtra'),
    sni: s('sni'),
    alpn: s('alpn'),
    fingerprint: s('fp'),
    ech: s('ech'),
    cipherSuites: s('cipherSuites'),
    allowInsecure: _truthy(s('allowInsecure')),
    echOutbound: s('echOutbound'),
    publicKey: s('pbk'),
    shortId: s('sid'),
    spiderX: s('spx'),
    mldsa65Verify: s('pqv'),
    dialMode: s('dialMode'),
    tcpUserTimeout: n('tcpUserTimeout'),
    targetStrategy: s('targetStrategy'),
    browserDialer: s('browserDialer'),
    finalMask: s('finalMask'),
    curvePreferences: s('curvePreferences'),
    sessionResumption:
        map['sessionResumption'] == true || _truthy(s('sessionResumption')),
    verifyPeerCertByName: s('verifyPeerCertByName'),
    pinnedCA256: s('pinnedCA256'),
  );
  f.security = switch (s('tls').toLowerCase()) {
    'tls' => 'tls',
    'reality' => 'reality',
    _ => '',
  };
  if (f.transport == 'grpc' && f.serviceName.isEmpty) {
    // Classic VMess JSON carries the gRPC service name in path and
    // the authority in host.
    f.serviceName = f.path;
    if (f.authority.isEmpty) f.authority = f.host;
  }
  if (f.transport == 'xhttp' && f.xhttpMode.isEmpty) {
    f.xhttpMode = f.mode;
  }
  const known = {
    'v',
    'ps',
    'add',
    'port',
    'id',
    'aid',
    'scy',
    'net',
    'type',
    'host',
    'path',
    'serviceName',
    'authority',
    'mode',
    'xhttpMode',
    'seed',
    'kcpMtu',
    'kcpTti',
    'xhttpExtra',
    'xdriveService',
    'xdriveSecrets',
    'xdriveExtra',
    'tls',
    'sni',
    'alpn',
    'fp',
    'ech',
    'cipherSuites',
    'allowInsecure',
    'echOutbound',
    'pbk',
    'sid',
    'spx',
    'pqv',
    'dialMode',
    'tcpUserTimeout',
    'targetStrategy',
    'browserDialer',
    'finalMask',
    'curvePreferences',
    'sessionResumption',
    'verifyPeerCertByName',
    'pinnedCA256',
  };
  for (final e in map.entries) {
    if (!known.contains(e.key)) f.extraJson[e.key] = e.value;
  }
  return f;
}

ProfileFields _parseSs(String raw) {
  var rest = raw.substring('ss://'.length);
  var name = '';
  final hash = rest.indexOf('#');
  if (hash >= 0) {
    name = Uri.decodeComponent(rest.substring(hash + 1)).trim();
    rest = rest.substring(0, hash);
  }
  final f = ProfileFields(protocol: 'ss', name: name);
  if (rest.contains('@')) {
    final at = rest.lastIndexOf('@');
    var hostPart = rest.substring(at + 1);
    final q = hostPart.indexOf('?');
    if (q >= 0) {
      _applyQuery(f, Uri.splitQueryString(hostPart.substring(q + 1)));
      hostPart = hostPart.substring(0, q);
    }
    hostPart = hostPart.replaceAll(RegExp(r'/$'), '');
    final uri = Uri.tryParse('ss://$hostPart');
    if (uri == null || uri.host.isEmpty || !uri.hasPort) {
      throw const FormatException('ss missing server or port');
    }
    f.address = uri.host;
    f.port = uri.port;
    final userinfo = rest.substring(0, at);
    if (userinfo.contains(':')) {
      final colon = userinfo.indexOf(':');
      f.method = userinfo.substring(0, colon);
      f.credential = Uri.decodeComponent(userinfo.substring(colon + 1));
    } else {
      final decoded = utf8.decode(_b64(userinfo));
      final colon = decoded.indexOf(':');
      if (colon <= 0) throw const FormatException('ss missing method');
      f.method = decoded.substring(0, colon);
      f.credential = decoded.substring(colon + 1);
    }
    return f;
  }
  final decoded = utf8.decode(_b64(rest));
  final at = decoded.lastIndexOf('@');
  if (at <= 0) throw const FormatException('ss missing server');
  final cred = decoded.substring(0, at);
  final colon = cred.indexOf(':');
  if (colon <= 0) throw const FormatException('ss missing method');
  f.method = cred.substring(0, colon);
  f.credential = cred.substring(colon + 1);
  final uri = Uri.tryParse('ss://${decoded.substring(at + 1)}');
  if (uri == null || uri.host.isEmpty || !uri.hasPort) {
    throw const FormatException('ss missing server or port');
  }
  f.address = uri.host;
  f.port = uri.port;
  return f;
}

/// Custom profiles travel as `custom://<base64url outbound JSON>#name`
/// so the existing link plumbing (store, selection, engine apply)
/// carries them unchanged; the Go core turns the JSON into the
/// proxy outbound verbatim.
ProfileFields _parseCustom(String raw) {
  var rest = raw.substring('custom://'.length);
  var name = '';
  final hash = rest.indexOf('#');
  if (hash >= 0) {
    name = Uri.decodeComponent(rest.substring(hash + 1)).trim();
    rest = rest.substring(0, hash);
  }
  final String json;
  try {
    json = utf8.decode(_b64(rest));
  } on FormatException {
    throw const FormatException('custom payload is not base64');
  }
  final f = ProfileFields(protocol: 'custom', name: name, customJson: json);
  _checkCustomJson(json);
  return f;
}

Map<String, Object?> _checkCustomJson(String json) {
  final Object? decoded;
  try {
    decoded = jsonDecode(json);
  } on FormatException {
    throw const FormatException('json');
  }
  const allowed = {
    'vless',
    'vmess',
    'trojan',
    'shadowsocks',
    'socks',
    'http',
    'wireguard',
    'hysteria',
  };
  if (json.length > 64 * 1024 ||
      decoded is! Map<String, Object?> ||
      !allowed.contains('${decoded['protocol'] ?? ''}'.trim().toLowerCase())) {
    throw const FormatException('json');
  }
  return decoded;
}

/// Server label for a custom outbound: its first server/vnext
/// address when present, else the outbound protocol.
String customServerLabel(String json) {
  try {
    final decoded = _checkCustomJson(json);
    final settings = decoded['settings'];
    if (settings is Map<String, Object?>) {
      for (final key in ['servers', 'vnext']) {
        final list = settings[key];
        if (list is List && list.isNotEmpty && list.first is Map) {
          final first = list.first as Map;
          final address = '${first['address'] ?? ''}'.trim();
          final port = first['port'];
          if (address.isNotEmpty) {
            return port == null ? address : '$address:$port';
          }
        }
      }
    }
    return '${decoded['protocol']}';
  } on FormatException {
    return 'custom';
  }
}

void _checkJsonField(String value, String code) {
  if (value.trim().isEmpty) return;
  try {
    jsonDecode(value);
  } on FormatException {
    throw FormatException(code);
  }
}

/// Rebuilds the share link from [f]. Throws [FormatException] whose
/// message is a stable error code naming the offending field
/// (remarks, address, port, credential, method, security, alpn,
/// cipherSuites, curvePreferences, finalMask, xhttpExtra,
/// xdriveExtra, echOutbound), or a general code (alterId, json)
/// for an error no single field owns.
String buildProfileLink(ProfileFields f) {
  if (f.name.trim().isEmpty) throw const FormatException('remarks');
  if (f.protocol == 'custom') {
    final decoded = _checkCustomJson(f.customJson.trim());
    final encoded = base64Url
        .encode(utf8.encode(jsonEncode(decoded)))
        .replaceAll('=', '');
    final name = f.name.trim();
    return 'custom://$encoded${name.isEmpty ? '' : '#${Uri.encodeComponent(name)}'}';
  }
  if (f.address.trim().isEmpty) throw const FormatException('address');
  // The store's link parse rejects ports above 65535, so the editor
  // must refuse them here with the field error instead of accepting
  // and losing the edit on save (audit important 12).
  if (f.port < 1 || f.port > 65535) throw const FormatException('port');
  switch (f.protocol) {
    case 'vless' || 'vmess' || 'trojan':
      if (f.credential.trim().isEmpty) {
        throw const FormatException('credential');
      }
    case 'ss':
      if (f.method.trim().isEmpty) throw const FormatException('method');
      if (f.credential.isEmpty) throw const FormatException('credential');
    case 'wireguard':
      if (f.credential.trim().isEmpty) {
        throw const FormatException('credential');
      }
      if (f.publicKey.trim().isEmpty) {
        throw const FormatException('publicKey');
      }
      if (f.wgMtu < 0) throw const FormatException('wgMtu');
      for (final part in f.wgReserved.split(',')) {
        final t = part.trim();
        if (t.isEmpty) continue;
        final n = int.tryParse(t);
        if (n == null || n < 0 || n > 255) {
          throw const FormatException('wgReserved');
        }
      }
  }
  if (f.protocol == 'trojan' && f.security.trim().isEmpty) {
    throw const FormatException('security');
  }
  // An invalid tcpUserTimeout is silently dropped, as in PattNG.
  if (f.tcpUserTimeout < 0) f.tcpUserTimeout = 0;
  _checkJsonField(f.xhttpExtra, 'xhttpExtra');
  _checkJsonField(f.xdriveExtra, 'xdriveExtra');
  _checkJsonField(f.finalMask, 'finalMask');
  // PattNG's TLS rules: cipherSuites and curvePreferences are only
  // accepted with the unsafe fingerprint, and ALPN on ws and
  // httpupgrade may only be empty or http/1.1.
  final hasStream = switch (f.protocol) {
    'vmess' || 'vless' || 'trojan' || 'ss' => true,
    _ => false,
  };
  if (hasStream && f.security.trim() == 'tls') {
    if ((f.transport == 'ws' || f.transport == 'httpupgrade') &&
        f.alpn.trim().isNotEmpty &&
        f.alpn.trim() != 'http/1.1') {
      throw const FormatException('alpn');
    }
    if (f.cipherSuites.trim().isNotEmpty && f.fingerprint.trim() != 'unsafe') {
      throw const FormatException('cipherSuites');
    }
    if (f.curvePreferences.trim().isNotEmpty &&
        f.fingerprint.trim() != 'unsafe') {
      throw const FormatException('curvePreferences');
    }
  }
  _checkJsonField(f.echOutbound, 'echOutbound');
  if (f.protocol == 'vmess' && f.alterId < 0) {
    throw const FormatException('alterId');
  }
  // Reality's PublicKey is not required in PattNG.
  return switch (f.protocol) {
    'vmess' => _buildVmess(f),
    'ss' => _buildSs(f),
    'socks' || 'http' => _buildProxy(f),
    'wireguard' => _buildWireguard(f),
    _ => _buildUrl(f),
  };
}

String _hostPort(ProfileFields f) {
  final address = f.address.trim();
  final host = address.contains(':') && !address.startsWith('[')
      ? '[$address]'
      : address;
  return '$host:${f.port}';
}

Map<String, String> _query(ProfileFields f) {
  final q = <String, String>{};
  void set(String k, String v) {
    if (v.trim().isNotEmpty) q[k] = v.trim();
  }

  // Every field the profile holds is written, shown or hidden by
  // the chosen transport/security, so an edit never drops a value
  // PattNG keeps (host/path/authority, seed/MTU/TTI, the other
  // mode, TLS and REALITY fields, tcpUserTimeout where it does not
  // count). Unknown parameters in [ProfileFields.extra] are kept.
  final t = f.transport;
  if (t != 'tcp') q['type'] = t;
  set('headerType', f.headerType == 'none' ? '' : f.headerType);
  set('host', f.host);
  set('path', f.path);
  set('serviceName', f.serviceName);
  set('authority', f.authority);
  set('mode', f.mode);
  set('xhttpMode', f.xhttpMode);
  set('extra', f.xhttpExtra);
  set('xdriveService', f.xdriveService);
  set('xdriveSecrets', f.xdriveSecrets);
  set('xdriveExtra', f.xdriveExtra);
  set('seed', f.seed);
  if (f.kcpMtu > 0) q['mtu'] = '${f.kcpMtu}';
  if (f.kcpTti > 0) q['tti'] = '${f.kcpTti}';
  set('flow', f.flow);
  if (f.encryption.trim() != 'none') set('encryption', f.encryption);
  if (f.security.trim().isNotEmpty) q['security'] = f.security.trim();
  set('sni', f.sni);
  set('fp', f.fingerprint);
  set('alpn', f.alpn);
  set('cipherSuites', f.cipherSuites);
  set('ech', f.ech);
  set('echOutbound', f.echOutbound);
  if (f.allowInsecure) q['allowInsecure'] = '1';
  set('curvePreferences', f.curvePreferences);
  if (f.sessionResumption) q['sessionResumption'] = '1';
  set('verifyPeerCertByName', f.verifyPeerCertByName);
  set('pinnedCA256', f.pinnedCA256);
  set('pbk', f.publicKey);
  set('sid', f.shortId);
  set('spx', f.spiderX);
  set('pqv', f.mldsa65Verify);
  set('dialMode', f.dialMode);
  if (f.tcpUserTimeout > 0) q['tcpUserTimeout'] = '${f.tcpUserTimeout}';
  // AsIs is the default targetStrategy; PattNG stores it as none.
  if (f.targetStrategy.trim() != 'AsIs') {
    set('targetStrategy', f.targetStrategy);
  }
  set('browserDialer', f.browserDialer);
  set('finalMask', f.finalMask);
  for (final e in f.extra.entries) {
    q.putIfAbsent(e.key, () => e.value);
  }
  return q;
}

String _buildUrl(ProfileFields f) {
  final uri = Uri(
    scheme: f.protocol,
    userInfo: Uri.encodeComponent(f.credential.trim()),
    host: f.address.trim(),
    port: f.port,
    queryParameters: _query(f).isEmpty ? null : _query(f),
    fragment: f.name.trim().isEmpty ? null : f.name.trim(),
  );
  return uri.toString();
}

String _buildWireguard(ProfileFields f) {
  final q = <String, String>{};
  void set(String k, String v) {
    if (v.trim().isNotEmpty) q[k] = v.trim();
  }

  set('publickey', f.publicKey);
  set('presharedkey', f.wgPresharedKey);
  set('address', f.wgInterfaceAddress);
  set('reserved', f.wgReserved);
  if (f.wgMtu > 0) q['mtu'] = '${f.wgMtu}';
  set('dns', f.wgDns);
  set('dialMode', f.dialMode);
  set('finalMask', f.finalMask);
  for (final e in f.extra.entries) {
    q.putIfAbsent(e.key, () => e.value);
  }
  final uri = Uri(
    scheme: 'wireguard',
    userInfo: Uri.encodeComponent(f.credential.trim()),
    host: f.address.trim(),
    port: f.port,
    queryParameters: q.isEmpty ? null : q,
    fragment: f.name.trim().isEmpty ? null : f.name.trim(),
  );
  return uri.toString();
}

String _buildProxy(ProfileFields f) {
  final user = f.username.trim();
  final userInfo = user.isEmpty && f.credential.isEmpty
      ? null
      : '${Uri.encodeComponent(user)}:${Uri.encodeComponent(f.credential)}';
  final uri = Uri(
    scheme: f.protocol,
    userInfo: userInfo,
    host: f.address.trim(),
    port: f.port,
    queryParameters: _query(f).isEmpty ? null : _query(f),
    fragment: f.name.trim().isEmpty ? null : f.name.trim(),
  );
  return uri.toString();
}

String _buildVmess(ProfileFields f) {
  final payload = <String, Object?>{
    ...f.extraJson,
    'v': '2',
    'ps': f.name.trim(),
    'add': f.address.trim(),
    'port': '${f.port}',
    'id': f.credential.trim(),
    // alterId has no editor field in PattNG; the prior value is
    // carried through untouched.
    'aid': '${f.alterId}',
    'scy': f.securityCipher.trim(),
    'net': f.transport,
    'type': f.headerType.trim(),
    'host': f.host.trim(),
    'path': f.path.trim(),
    'serviceName': f.serviceName.trim(),
    'authority': f.authority.trim(),
    'mode': f.mode.trim(),
    'xhttpMode': f.xhttpMode.trim(),
    'seed': f.seed.trim(),
    'kcpMtu': f.kcpMtu,
    'kcpTti': f.kcpTti,
    'xhttpExtra': f.xhttpExtra.trim(),
    'xdriveService': f.xdriveService.trim(),
    'xdriveSecrets': f.xdriveSecrets.trim(),
    'xdriveExtra': f.xdriveExtra.trim(),
    'tls': f.security.trim(),
    'sni': f.sni.trim(),
    'alpn': f.alpn.trim(),
    'fp': f.fingerprint.trim(),
    'ech': f.ech.trim(),
    'cipherSuites': f.cipherSuites.trim(),
    'allowInsecure': f.allowInsecure ? '1' : '',
    'echOutbound': f.echOutbound.trim(),
    'pbk': f.publicKey.trim(),
    'sid': f.shortId.trim(),
    'spx': f.spiderX.trim(),
    'pqv': f.mldsa65Verify.trim(),
    'dialMode': f.dialMode.trim(),
    'tcpUserTimeout': f.tcpUserTimeout,
    'targetStrategy': f.targetStrategy.trim() == 'AsIs'
        ? ''
        : f.targetStrategy.trim(),
    'browserDialer': f.browserDialer.trim(),
    'finalMask': f.finalMask.trim(),
    'curvePreferences': f.curvePreferences.trim(),
    'sessionResumption': f.sessionResumption,
    'verifyPeerCertByName': f.verifyPeerCertByName.trim(),
    'pinnedCA256': f.pinnedCA256.trim(),
  };
  return 'vmess://${base64.encode(utf8.encode(jsonEncode(payload)))}';
}

String _buildSs(ProfileFields f) {
  final userinfo = base64Url
      .encode(utf8.encode('${f.method.trim()}:${f.credential}'))
      .replaceAll('=', '');
  final q = <String, String>{
    if (f.plugin.trim().isNotEmpty) 'plugin': f.plugin.trim(),
    ..._query(f),
  };
  var link = 'ss://$userinfo@${_hostPort(f)}';
  if (q.isNotEmpty) {
    link += '/?${Uri(queryParameters: q).query}';
  }
  if (f.name.trim().isNotEmpty) {
    link += '#${Uri.encodeComponent(f.name.trim())}';
  }
  return link;
}

/// SHA-256 of [bytes] as lowercase hex. Implemented here because
/// the app carries no crypto dependency; covered by the standard
/// test vectors in the editor tests.
String sha256Hex(List<int> bytes) {
  const k = [
    0x428a2f98,
    0x71374491,
    0xb5c0fbcf,
    0xe9b5dba5,
    0x3956c25b,
    0x59f111f1,
    0x923f82a4,
    0xab1c5ed5,
    0xd807aa98,
    0x12835b01,
    0x243185be,
    0x550c7dc3,
    0x72be5d74,
    0x80deb1fe,
    0x9bdc06a7,
    0xc19bf174,
    0xe49b69c1,
    0xefbe4786,
    0x0fc19dc6,
    0x240ca1cc,
    0x2de92c6f,
    0x4a7484aa,
    0x5cb0a9dc,
    0x76f988da,
    0x983e5152,
    0xa831c66d,
    0xb00327c8,
    0xbf597fc7,
    0xc6e00bf3,
    0xd5a79147,
    0x06ca6351,
    0x14292967,
    0x27b70a85,
    0x2e1b2138,
    0x4d2c6dfc,
    0x53380d13,
    0x650a7354,
    0x766a0abb,
    0x81c2c92e,
    0x92722c85,
    0xa2bfe8a1,
    0xa81a664b,
    0xc24b8b70,
    0xc76c51a3,
    0xd192e819,
    0xd6990624,
    0xf40e3585,
    0x106aa070,
    0x19a4c116,
    0x1e376c08,
    0x2748774c,
    0x34b0bcb5,
    0x391c0cb3,
    0x4ed8aa4a,
    0x5b9cca4f,
    0x682e6ff3,
    0x748f82ee,
    0x78a5636f,
    0x84c87814,
    0x8cc70208,
    0x90befffa,
    0xa4506ceb,
    0xbef9a3f7,
    0xc67178f2,
  ];
  var h = [
    0x6a09e667,
    0xbb67ae85,
    0x3c6ef372,
    0xa54ff53a,
    0x510e527f,
    0x9b05688c,
    0x1f83d9ab,
    0x5be0cd19,
  ];
  int rotr(int x, int n) => ((x >> n) | (x << (32 - n))) & 0xffffffff;
  final data = [...bytes, 0x80];
  while (data.length % 64 != 56) {
    data.add(0);
  }
  final bitLength = bytes.length * 8;
  for (var i = 7; i >= 0; i--) {
    data.add((bitLength >> (8 * i)) & 0xff);
  }
  final w = List<int>.filled(64, 0);
  for (var chunk = 0; chunk < data.length; chunk += 64) {
    for (var i = 0; i < 16; i++) {
      final j = chunk + i * 4;
      w[i] =
          (data[j] << 24) |
          (data[j + 1] << 16) |
          (data[j + 2] << 8) |
          data[j + 3];
    }
    for (var i = 16; i < 64; i++) {
      final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >> 3);
      final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >> 10);
      w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xffffffff;
    }
    var [a, b, c, d, e, f, g, hh] = h;
    for (var i = 0; i < 64; i++) {
      final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
      final ch = (e & f) ^ (~e & g);
      final t1 = (hh + s1 + ch + k[i] + w[i]) & 0xffffffff;
      final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final t2 = (s0 + maj) & 0xffffffff;
      hh = g;
      g = f;
      f = e;
      e = (d + t1) & 0xffffffff;
      d = c;
      c = b;
      b = a;
      a = (t1 + t2) & 0xffffffff;
    }
    h = [
      (h[0] + a) & 0xffffffff,
      (h[1] + b) & 0xffffffff,
      (h[2] + c) & 0xffffffff,
      (h[3] + d) & 0xffffffff,
      (h[4] + e) & 0xffffffff,
      (h[5] + f) & 0xffffffff,
      (h[6] + g) & 0xffffffff,
      (h[7] + hh) & 0xffffffff,
    ];
  }
  return h.map((v) => v.toRadixString(16).padLeft(8, '0')).join();
}

/// Connects to [address]:[port] over TLS (accepting any
/// certificate, as PattNG's fetch does) and returns the peer
/// certificate's SHA-256 fingerprint as lowercase hex, ready for
/// the pinnedCA256 field. [serverName] is sent as SNI when given.
Future<String> fetchCertificateFingerprint({
  required String address,
  required int port,
  String serverName = '',
}) async {
  const timeout = Duration(seconds: 5);
  final raw = await Socket.connect(address, port, timeout: timeout);
  try {
    final secure = await SecureSocket.secure(
      raw,
      host: serverName.isNotEmpty ? serverName : address,
      onBadCertificate: (_) => true,
    ).timeout(timeout);
    final cert = secure.peerCertificate;
    secure.destroy();
    if (cert == null) {
      throw const SocketException('no peer certificate');
    }
    return sha256Hex(cert.der);
  } catch (_) {
    raw.destroy();
    rethrow;
  }
}
