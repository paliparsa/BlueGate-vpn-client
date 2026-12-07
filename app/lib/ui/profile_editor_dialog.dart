import 'package:material_ui/material_ui.dart';

import '../core/profile_editor.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

/// The outcome of the profile editor: the built share link on save,
/// or [deleted] when the user deleted the profile from the editor.
class ProfileEditorResult {
  const ProfileEditorResult.saved(this.link) : deleted = false;
  const ProfileEditorResult.deleted() : link = null, deleted = true;

  final String? link;
  final bool deleted;
}

/// The full-screen personal-profile editor, following PattNG's
/// manual add/edit screen: one column on every platform, the
/// protocol name in the top bar with save (and, in edit mode,
/// delete) actions, technical field labels in PattNG's order, and
/// no section titles, link preview, or unsaved-changes warning.
/// BlueGate's own implementation in its white/black theme; license
/// and subscription configs never reach this editor.
Future<ProfileEditorResult?> showProfileEditor(
  BuildContext context, {
  required ProfileFields fields,
  bool canDelete = false,
}) {
  return Navigator.of(context).push<ProfileEditorResult>(
    MaterialPageRoute(
      builder: (context) =>
          _ProfileEditorPage(fields: fields, canDelete: canDelete),
    ),
  );
}

class _ProfileEditorPage extends StatefulWidget {
  const _ProfileEditorPage({required this.fields, required this.canDelete});

  final ProfileFields fields;

  /// Edit mode only, and hidden while the profile is running.
  final bool canDelete;

  @override
  State<_ProfileEditorPage> createState() => _ProfileEditorPageState();
}

class _ProfileEditorPageState extends State<_ProfileEditorPage> {
  late final ProfileFields _f = widget.fields;
  final Map<String, TextEditingController> _c = {};
  String? _errorKey;
  String? _errorText;

  TextEditingController _controller(String key, String value) =>
      _c.putIfAbsent(key, () => TextEditingController(text: value));

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  String _text(String key) => _c[key]?.text.trim() ?? '';

  /// Dropdown-backed values live on the fields themselves; only
  /// collect them when a text controller actually holds them.
  String _collected(String key, String current) =>
      _c.containsKey(key) ? _text(key) : current;

  void _collect() {
    final f = _f;
    f.name = _text('name');
    f.address = _text('address');
    f.port = int.tryParse(_text('port')) ?? 0;
    f.credential = _c['credential']?.text ?? '';
    f.username = _text('username');
    f.encryption = _text('encryption');
    f.flow = _collected('flow', f.flow);
    f.method = _collected('method', f.method);
    f.alterId = int.tryParse(_text('alterId')) ?? 0;
    f.securityCipher = _collected('securityCipher', f.securityCipher);
    f.host = _text('host');
    f.path = _text('path');
    f.serviceName = _text('serviceName');
    f.mode = _collected('mode', f.mode);
    f.headerType = _collected('headerType', f.headerType);
    f.seed = _text('seed');
    f.sni = _text('sni');
    f.alpn = _collected('alpn', f.alpn);
    f.fingerprint = _collected('fingerprint', f.fingerprint);
    f.cipherSuites = _text('cipherSuites');
    f.publicKey = _text('publicKey');
    f.shortId = _text('shortId');
    f.spiderX = _text('spiderX');
    f.ech = _text('ech');
    f.plugin = _text('plugin');
    f.dialMode = _text('dialMode');
    f.tcpUserTimeout = int.tryParse(_text('tcpUserTimeout')) ?? 0;
    f.finalMask = _text('finalMask');
    f.verifyPeerCertByName = _text('verifyPeerCertByName');
    f.pinnedCA256 = _text('pinnedCA256');
    f.customJson = _c['customJson']?.text ?? '';
  }

  void _save() {
    final l = AppLocalizations.of(context);
    _collect();
    try {
      Navigator.pop(context, ProfileEditorResult.saved(buildProfileLink(_f)));
    } on FormatException catch (e) {
      setState(() {
        _errorKey = switch (e.message) {
          'remarks' => 'name',
          'address' || 'port' || 'credential' || 'method' => e.message,
          'security' => 'security',
          'publicKey' => 'publicKey',
          'alterId' => 'alterId',
          'finalMask' => 'finalMask',
          'tcpUserTimeout' => 'tcpUserTimeout',
          'json' => 'customJson',
          _ => null,
        };
        _errorText = switch (e.message) {
          'remarks' => l.editorErrorRemarks,
          'address' => l.editorErrorAddress,
          'port' => l.editorErrorPort,
          'credential' => l.editorErrorCredential,
          'method' => l.editorErrorMethod,
          'security' => l.editorErrorSecurity,
          'publicKey' => l.editorErrorPublicKey,
          'alterId' => l.editorErrorAlterId,
          'finalMask' => l.editorErrorFinalMask,
          'tcpUserTimeout' => l.editorErrorTcpUserTimeout,
          'json' => l.editorErrorJson,
          _ => l.invalidProfileLink,
        };
      });
    }
  }

  Future<void> _delete() async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deleteProfile),
        content: Text(_f.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.deleteProfile),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      Navigator.pop(context, const ProfileEditorResult.deleted());
    }
  }

  Widget _field(
    String key,
    String label,
    String value, {
    bool number = false,
    int minLines = 1,
    int maxLines = 1,
  }) {
    return TextField(
      controller: _controller(key, value),
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      minLines: minLines,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        errorText: _errorKey == key ? _errorText : null,
      ),
      onChanged: (_) {
        if (_errorKey == key) setState(() => _errorKey = null);
      },
    );
  }

  Widget _dropdown(
    String label,
    String value,
    List<String> options,
    ValueChanged<String> onChanged, {
    String? errorKey,
  }) {
    final items = {...options, if (value.isNotEmpty) value}.toList();
    return DropdownButtonFormField<String>(
      initialValue: items.contains(value) ? value : items.first,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        errorText: errorKey != null && _errorKey == errorKey
            ? _errorText
            : null,
      ),
      items: [
        for (final o in items) DropdownMenuItem(value: o, child: Text(o)),
      ],
      onChanged: (v) {
        if (v != null) {
          setState(() {
            onChanged(v);
            if (errorKey != null && _errorKey == errorKey) _errorKey = null;
          });
        }
      },
    );
  }

  String get _title => switch (_f.protocol) {
    'ss' => 'SHADOWSOCKS',
    final p => p.toUpperCase(),
  };

  String get _hostLabel => switch (_f.transport) {
    'ws' => 'ws host',
    'grpc' => 'gRPC Authority',
    'tcp' || 'httpupgrade' || 'xhttp' || 'http' => 'http host',
    _ => 'Host (SNI) (optional)',
  };

  String get _pathLabel => switch (_f.transport) {
    'ws' => 'ws path',
    'httpupgrade' => 'httpupgrade path',
    'xhttp' => 'xhttp path',
    'http' => 'h2 path',
    _ => 'path',
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = _f;
    final isProxy = f.protocol == 'socks' || f.protocol == 'http';
    final isCustom = f.protocol == 'custom';
    final hasStream = !isProxy && !isCustom && f.protocol != 'ss';

    final fields = <Widget>[
      _field('name', 'remarks', f.name),
      if (!isCustom) ...[
        _field('address', 'address', f.address),
        _field('port', 'port', '${f.port}', number: true),
      ],
      // Protocol fields, in PattNG's order per protocol.
      if (f.protocol == 'vless') ...[
        _field('credential', 'id', f.credential),
        _field('encryption', 'encryption', f.encryption),
        _dropdown('flow', f.flow, const ['', 'xtls-rprx-vision'], (v) {
          f.flow = v;
        }),
      ],
      if (f.protocol == 'vmess') ...[
        _field('credential', 'id', f.credential),
        _field('alterId', 'alterId', '${f.alterId}', number: true),
        _dropdown('security', f.securityCipher, const [
          '',
          'auto',
          'aes-128-gcm',
          'chacha20-poly1305',
          'none',
          'zero',
        ], (v) => f.securityCipher = v),
      ],
      if (f.protocol == 'trojan')
        _field('credential', 'password', f.credential),
      if (f.protocol == 'ss') ...[
        _field('credential', 'password', f.credential),
        _dropdown(
          'security',
          f.method,
          const [
            '',
            'aes-256-gcm',
            'aes-128-gcm',
            'chacha20-poly1305',
            'xchacha20-poly1305',
            '2022-blake3-aes-256-gcm',
            '2022-blake3-aes-128-gcm',
            '2022-blake3-chacha20-poly1305',
            'none',
          ],
          (v) => f.method = v,
          errorKey: 'method',
        ),
        _field('plugin', 'plugin', f.plugin),
      ],
      if (isProxy) ...[
        _field('username', 'User (optional)', f.username),
        _field('credential', 'Password (optional)', f.credential),
      ],
      if (isCustom)
        _field(
          'customJson',
          'Content',
          f.customJson,
          minLines: 8,
          maxLines: 14,
        ),
      // Network fields, in PattNG's order.
      if (hasStream) ...[
        _dropdown('Network', f.transport, editorTransports, (v) {
          f.transport = v;
        }),
        if (f.transport == 'tcp' || f.transport == 'kcp')
          _dropdown(
            'head type',
            f.headerType.isEmpty ? 'none' : f.headerType,
            f.transport == 'tcp' ? editorTcpHeaderTypes : editorKcpHeaderTypes,
            (v) => f.headerType = v,
          ),
        if (f.transport == 'grpc' || f.transport == 'xhttp')
          _dropdown(
            f.transport == 'grpc' ? 'gRPC mode' : 'XHTTP Mode',
            f.mode,
            [
              '',
              ...(f.transport == 'grpc' ? editorGrpcModes : editorXhttpModes),
            ],
            (v) => f.mode = v,
          ),
        if (f.transport != 'kcp') _field('host', _hostLabel, f.host),
        if (f.transport == 'grpc')
          _field('serviceName', 'gRPC serviceName', f.serviceName)
        else if (f.transport == 'ws' ||
            f.transport == 'httpupgrade' ||
            f.transport == 'xhttp' ||
            f.transport == 'http')
          _field('path', _pathLabel, f.path),
        if (f.transport == 'kcp') _field('seed', 'kcp seed', f.seed),
      ],
      if (!isCustom) ...[
        _field(
          'finalMask',
          'finalMask raw JSON, format: { FinalMaskObject }',
          f.finalMask,
        ),
        _field('dialMode', 'dialMode', f.dialMode),
        _field(
          'tcpUserTimeout',
          'tcpUserTimeout',
          f.tcpUserTimeout == 0 ? '' : '${f.tcpUserTimeout}',
          number: true,
        ),
        if (hasStream && (f.transport == 'ws' || f.transport == 'xhttp'))
          _dropdown(
            'Enable Browser Dialer',
            f.browserDialer,
            editorBrowserDialers,
            (v) => f.browserDialer = v,
          ),
        _dropdown(
          'targetStrategy',
          // PattNG shows the AsIs default while none is chosen; the
          // stored value stays empty until the user picks one.
          f.targetStrategy.isEmpty ? 'AsIs' : f.targetStrategy,
          editorTargetStrategies.where((o) => o.isNotEmpty).toList(),
          (v) => f.targetStrategy = v,
        ),
      ],
      // Stream security, in PattNG's order; nothing shows while the
      // security selection is empty.
      if (hasStream) ...[
        _dropdown(
          'TLS',
          f.security,
          const ['', 'tls', 'reality'],
          (v) => f.security = v,
          errorKey: 'security',
        ),
        if (f.security.isNotEmpty) ...[
          _field('sni', 'SNI', f.sni),
          _dropdown(
            'Fingerprint',
            f.fingerprint,
            editorFingerprints,
            (v) => f.fingerprint = v,
          ),
        ],
        if (f.security == 'tls') ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('allowInsecure'),
            value: f.allowInsecure,
            onChanged: (v) => setState(() => f.allowInsecure = v),
          ),
          _dropdown('ALPN', f.alpn, editorAlpnOptions, (v) {
            f.alpn = v;
          }),
          _field('cipherSuites', 'Cipher Suites', f.cipherSuites),
          _dropdown(
            'Curve Preferences',
            f.curvePreferences,
            editorCurvePreferences,
            (v) => f.curvePreferences = v,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enable Session Resumption'),
            value: f.sessionResumption,
            onChanged: (v) => setState(() => f.sessionResumption = v),
          ),
          _field('ech', 'echConfigList', f.ech),
          _field(
            'verifyPeerCertByName',
            'Verify peer certificate by name',
            f.verifyPeerCertByName,
          ),
          _field(
            'pinnedCA256',
            'Certificate fingerprint (SHA-256)',
            f.pinnedCA256,
          ),
        ],
        if (f.security == 'reality') ...[
          _field('publicKey', 'PublicKey', f.publicKey),
          _field('shortId', 'ShortId', f.shortId),
          _field('spiderX', 'SpiderX', f.spiderX),
        ],
      ],
      if (_errorKey == null && _errorText != null)
        Text(
          _errorText!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_title),
        actions: [
          if (widget.canDelete)
            IconButton(
              tooltip: l.deleteProfile,
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: _delete,
            ),
          IconButton(
            tooltip: l.save,
            icon: const Icon(Icons.check_rounded),
            onPressed: _save,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          BgSpacing.lg,
          BgSpacing.sm,
          BgSpacing.lg,
          BgSpacing.xxxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final field in fields) ...[
              field,
              const SizedBox(height: BgSpacing.sm),
            ],
          ],
        ),
      ),
    );
  }
}
