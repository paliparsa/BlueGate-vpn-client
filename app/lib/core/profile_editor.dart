import 'dart:convert';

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
    this.mode = '',
    this.headerType = '',
    this.seed = '',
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
    this.plugin = '',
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

  /// vless, vmess, trojan, ss, socks, http, or custom.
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
  String mode;
  String headerType;
  String seed;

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
  String plugin;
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
];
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
  '',
  'AsIs',
  'UseIP',
  'UseIPv4',
  'UseIPv6',
  'UseIPv4v6',
  'UseIPv6v4',
];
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
  'ws',
  'grpc',
  'httpupgrade',
  'xhttp',
  'kcp',
  'http',
  'quic',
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
    'vless' || 'trojan' || 'socks' || 'http' => _parseUrl(raw, scheme),
    _ => throw FormatException('unsupported scheme $scheme'),
  };
}

String _normalizeTransport(String v) => switch (v.toLowerCase().trim()) {
  '' || 'tcp' || 'raw' => 'tcp',
  'websocket' => 'ws',
  'gun' => 'grpc',
  'h2' => 'http',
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
  return f;
}

void _applyQuery(ProfileFields f, Map<String, String> q) {
  for (final e in q.entries) {
    final v = e.value;
    switch (e.key.toLowerCase()) {
      case 'type':
        f.transport = _normalizeTransport(v);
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
      case 'mode':
        f.mode = v;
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
      case 'headertype':
        f.headerType = v;
      case 'seed' || 'key':
        if (f.seed.isEmpty) f.seed = v;
      case 'ciphersuites' || 'cipher-suites' || 'cs':
        f.cipherSuites = v;
      case 'allowinsecure' || 'insecure':
        f.allowInsecure = _truthy(v);
      case 'ech' || 'echconfiglist':
        f.ech = v;
      case 'plugin':
        f.plugin = v;
      case 'dialmode' || 'dm':
        f.dialMode = v;
      case 'tcpusertimeout' || 'tut':
        f.tcpUserTimeout = int.tryParse(v) ?? 0;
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
      case 'verifypeercertbyname' || 'vpcbn':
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
  final f = ProfileFields(
    protocol: 'vmess',
    name: s('ps'),
    address: s('add'),
    port: int.tryParse(s('port')) ?? 0,
    credential: s('id'),
    alterId: int.tryParse(s('aid')) ?? 0,
    securityCipher: s('scy'),
    transport: _normalizeTransport(s('net')),
    headerType: s('type'),
    host: s('host'),
    path: s('path'),
    sni: s('sni'),
    alpn: s('alpn'),
    fingerprint: s('fp'),
    ech: s('ech'),
    dialMode: s('dialMode'),
    tcpUserTimeout: int.tryParse(s('tcpUserTimeout')) ?? 0,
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
  if (f.transport == 'grpc') f.serviceName = f.path;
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
    'tls',
    'sni',
    'alpn',
    'fp',
    'ech',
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
  if (decoded is! Map<String, Object?> ||
      '${decoded['protocol'] ?? ''}'.trim().isEmpty) {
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

/// Rebuilds the share link from [f]. Throws [FormatException] whose
/// message is a stable error code: remarks, address, port,
/// credential, method, security, publicKey, or json.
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
  if (f.port < 1 || f.port > 65535) throw const FormatException('port');
  switch (f.protocol) {
    case 'vless' || 'vmess' || 'trojan':
      if (f.credential.trim().isEmpty) {
        throw const FormatException('credential');
      }
    case 'ss':
      if (f.method.trim().isEmpty) throw const FormatException('method');
      if (f.credential.isEmpty) throw const FormatException('credential');
  }
  if (f.protocol == 'trojan' && f.security.trim().isEmpty) {
    throw const FormatException('security');
  }
  if (f.tcpUserTimeout < 0) throw const FormatException('tcpUserTimeout');
  if (f.finalMask.trim().isNotEmpty) {
    try {
      jsonDecode(f.finalMask);
    } on FormatException {
      throw const FormatException('finalMask');
    }
  }
  if (f.protocol == 'vmess' && f.alterId < 0) {
    throw const FormatException('alterId');
  }
  if (f.security == 'reality' &&
      f.protocol != 'ss' &&
      f.publicKey.trim().isEmpty) {
    throw const FormatException('publicKey');
  }
  return switch (f.protocol) {
    'vmess' => _buildVmess(f),
    'ss' => _buildSs(f),
    'socks' || 'http' => _buildProxy(f),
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

  // Only the fields the chosen transport/security actually use are
  // written, matching the editor's conditional fields; unknown
  // parameters in [ProfileFields.extra] are still preserved.
  final t = f.transport;
  if (t != 'tcp') q['type'] = t;
  if (t == 'tcp' || t == 'kcp') {
    if (f.headerType.trim() != 'none') set('headerType', f.headerType);
  }
  if (t == 'grpc' || t == 'xhttp') set('mode', f.mode);
  if (t != 'kcp') set('host', f.host);
  if (t == 'ws' || t == 'httpupgrade' || t == 'xhttp' || t == 'http') {
    set('path', f.path);
  }
  if (t == 'grpc') set('serviceName', f.serviceName);
  if (t == 'kcp') set('seed', f.seed);
  set('flow', f.flow);
  if (f.protocol == 'vless' &&
      f.encryption.trim().isNotEmpty &&
      f.encryption.trim() != 'none') {
    set('encryption', f.encryption);
  }
  if (f.security.trim().isNotEmpty) {
    q['security'] = f.security.trim();
    set('sni', f.sni);
    set('fp', f.fingerprint);
  }
  if (f.security == 'tls') {
    set('alpn', f.alpn);
    set('cipherSuites', f.cipherSuites);
    set('ech', f.ech);
    if (f.allowInsecure) q['allowInsecure'] = '1';
  }
  if (f.security == 'reality') {
    set('pbk', f.publicKey);
    set('sid', f.shortId);
    set('spx', f.spiderX);
  }
  set('dialMode', f.dialMode);
  if (f.tcpUserTimeout > 0) q['tcpUserTimeout'] = '${f.tcpUserTimeout}';
  set('targetStrategy', f.targetStrategy);
  if (t == 'ws' || t == 'xhttp') set('browserDialer', f.browserDialer);
  set('finalMask', f.finalMask);
  if (f.security == 'tls') {
    set('curvePreferences', f.curvePreferences);
    if (f.sessionResumption) q['sessionResumption'] = '1';
    set('verifyPeerCertByName', f.verifyPeerCertByName);
    set('pinnedCA256', f.pinnedCA256);
  }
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

String _buildProxy(ProfileFields f) {
  final user = f.username.trim();
  final userInfo = user.isEmpty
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
    'aid': '${f.alterId}',
    'scy': f.securityCipher.trim(),
    'net': f.transport,
    'type': (f.transport == 'tcp' || f.transport == 'kcp')
        ? f.headerType.trim()
        : '',
    'host': f.transport == 'kcp' ? '' : f.host.trim(),
    'path': f.transport == 'grpc' && f.serviceName.trim().isNotEmpty
        ? f.serviceName.trim()
        : f.path.trim(),
    'tls': f.security.trim(),
    'sni': f.security.trim().isEmpty ? '' : f.sni.trim(),
    'alpn': f.security == 'tls' ? f.alpn.trim() : '',
    'fp': f.security.trim().isEmpty ? '' : f.fingerprint.trim(),
    if (f.security == 'tls' && f.ech.trim().isNotEmpty) 'ech': f.ech.trim(),
    'dialMode': f.dialMode.trim(),
    'tcpUserTimeout': f.tcpUserTimeout,
    'targetStrategy': f.targetStrategy.trim(),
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
