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
  bool _fetchingCert = false;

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
    // A field the current transport/security does not show has no
    // controller; its stored value is kept, as PattNG keeps it.
    // alterId and plugin have no editor field at all and are
    // carried through untouched.
    f.name = _collected('name', f.name);
    f.address = _collected('address', f.address);
    if (_c.containsKey('port')) {
      f.port = int.tryParse(_text('port')) ?? 0;
    }
    f.credential = _c['credential']?.text ?? f.credential;
    f.username = _collected('username', f.username);
    f.encryption = _collected('encryption', f.encryption);
    f.flow = _collected('flow', f.flow);
    f.method = _collected('method', f.method);
    f.securityCipher = _collected('securityCipher', f.securityCipher);
    f.host = _collected('host', f.host);
    f.path = _collected('path', f.path);
    f.serviceName = _collected('serviceName', f.serviceName);
    f.authority = _collected('authority', f.authority);
    f.seed = _collected('seed', f.seed);
    if (_c.containsKey('kcpMtu')) {
      f.kcpMtu = int.tryParse(_text('kcpMtu')) ?? 0;
    }
    if (_c.containsKey('kcpTti')) {
      f.kcpTti = int.tryParse(_text('kcpTti')) ?? 0;
    }
    f.xhttpExtra = _collected('xhttpExtra', f.xhttpExtra);
    f.xdriveSecrets = _collected('xdriveSecrets', f.xdriveSecrets);
    f.xdriveExtra = _collected('xdriveExtra', f.xdriveExtra);
    f.sni = _collected('sni', f.sni);
    f.alpn = _collected('alpn', f.alpn);
    f.fingerprint = _collected('fingerprint', f.fingerprint);
    f.cipherSuites = _collected('cipherSuites', f.cipherSuites);
    f.publicKey = _collected('publicKey', f.publicKey);
    f.shortId = _collected('shortId', f.shortId);
    f.spiderX = _collected('spiderX', f.spiderX);
    f.mldsa65Verify = _collected('mldsa65Verify', f.mldsa65Verify);
    f.ech = _collected('ech', f.ech);
    f.echOutbound = _collected('echOutbound', f.echOutbound);
    f.dialMode = _collected('dialMode', f.dialMode);
    if (_c.containsKey('tcpUserTimeout')) {
      f.tcpUserTimeout = int.tryParse(_text('tcpUserTimeout')) ?? 0;
    }
    f.finalMask = _collected('finalMask', f.finalMask);
    f.verifyPeerCertByName = _collected(
      'verifyPeerCertByName',
      f.verifyPeerCertByName,
    );
    f.pinnedCA256 = _collected('pinnedCA256', f.pinnedCA256);
    f.wgPresharedKey = _collected('wgPresharedKey', f.wgPresharedKey);
    f.wgInterfaceAddress = _collected(
      'wgInterfaceAddress',
      f.wgInterfaceAddress,
    );
    f.wgReserved = _collected('wgReserved', f.wgReserved);
    if (_c.containsKey('wgMtu')) {
      f.wgMtu = int.tryParse(_text('wgMtu')) ?? 0;
    }
    f.wgDns = _collected('wgDns', f.wgDns);
    f.customJson = _c['customJson']?.text ?? f.customJson;
  }

  /// Field decoration; the field a failed save marked gets a red
  /// outline and nothing else, as in PattNG.
  InputDecoration _decoration(
    String label,
    bool error, {
    String? helperText,
    Widget? suffixIcon,
  }) {
    OutlineInputBorder red(double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: BgColors.statusRed, width: width),
    );
    return InputDecoration(
      labelText: label,
      isDense: true,
      helperText: helperText,
      suffixIcon: suffixIcon,
      border: error ? red(1) : null,
      enabledBorder: error ? red(1) : null,
      focusedBorder: error ? red(1.5) : null,
    );
  }

  void _save() {
    _collect();
    try {
      Navigator.pop(context, ProfileEditorResult.saved(buildProfileLink(_f)));
    } on FormatException catch (e) {
      // PattNG marks the offending field with a red outline only,
      // with no error text under it; the mark stays until the next
      // save attempt, typing does not clear it. An error no single
      // field owns is shown as a toast instead.
      final key = switch (e.message) {
        'remarks' => 'name',
        'address' ||
        'port' ||
        'credential' ||
        'credential' ||
        'method' ||
        'security' ||
        'alpn' ||
        'cipherSuites' ||
        'curvePreferences' ||
        'finalMask' ||
        'xhttpExtra' ||
        'xdriveExtra' ||
        'echOutbound' ||
        'publicKey' ||
        'wgReserved' ||
        'wgMtu' => e.message,
        'json' => 'customJson',
        _ => null,
      };
      setState(() => _errorKey = key);
      if (key == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context).invalidProfileLink),
          ),
        );
      }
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
      decoration: _decoration(label, _errorKey == key),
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
      decoration: _decoration(label, errorKey != null && _errorKey == errorKey),
      items: [
        for (final o in items) DropdownMenuItem(value: o, child: Text(o)),
      ],
      onChanged: (v) {
        if (v != null) {
          setState(() => onChanged(v));
        }
      },
    );
  }

  /// A free-text field with PattNG's preset menu: default (clears
  /// the field) and the named presets. The held preset's name
  /// shows under the field; replacing a value of the user's own
  /// asks first.
  Widget _presetField(
    String key,
    String label,
    String confirmLabel,
    String value,
    List<EditorPreset> presets,
    EditorPresetMatch match,
  ) {
    final controller = _controller(key, value);
    return TextField(
      controller: controller,
      autocorrect: false,
      enableSuggestions: false,
      decoration: _decoration(
        label,
        _errorKey == key,
        helperText: editorPresetName(controller.text, presets, match),
        suffixIcon: PopupMenuButton<String>(
          icon: const Icon(Icons.arrow_drop_down_rounded),
          onSelected: (name) async {
            if (name.isEmpty) {
              setState(() => controller.text = '');
              return;
            }
            final preset = presets.firstWhere((p) => p.name == name);
            if (editorPresetName(controller.text, presets, match) == null) {
              final confirmed = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: Text('Replace the $confirmLabel?'),
                  content: Text(
                    'The current $confirmLabel is not on the list and '
                    'will be lost. Replace it with ${preset.name}?',
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: Text(AppLocalizations.of(context).cancel),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Replace'),
                    ),
                  ],
                ),
              );
              if (confirmed != true || !mounted) return;
            }
            setState(() => controller.text = preset.value);
          },
          itemBuilder: (context) => [
            const PopupMenuItem(value: '', child: Text('default')),
            const PopupMenuDivider(),
            for (final preset in presets)
              PopupMenuItem(value: preset.name, child: Text(preset.name)),
          ],
        ),
      ),
      onChanged: (_) => setState(() {}),
    );
  }

  Future<void> _fetchCert() async {
    _collect();
    final f = _f;
    bool isIp(String v) => RegExp(r'^[0-9.]+$').hasMatch(v) || v.contains(':');
    final sni = f.sni.isNotEmpty
        ? f.sni
        : (f.host.isNotEmpty && !isIp(f.host)
              ? f.host
              : (f.authority.isNotEmpty && !isIp(f.authority)
                    ? f.authority
                    : (isIp(f.address) ? '' : f.address)));
    if (f.address.trim().isEmpty || f.port <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to fetch certificate fingerprint'),
        ),
      );
      return;
    }
    setState(() => _fetchingCert = true);
    try {
      final fingerprint = await fetchCertificateFingerprint(
        address: f.address.trim(),
        port: f.port,
        serverName: sni,
      );
      if (!mounted) return;
      setState(() {
        _controller('pinnedCA256', f.pinnedCA256).text = fingerprint;
        f.pinnedCA256 = fingerprint;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Certificate fingerprint fetched')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Failed to fetch certificate fingerprint'),
        ),
      );
    } finally {
      if (mounted) setState(() => _fetchingCert = false);
    }
  }

  String get _title => switch (_f.protocol) {
    'ss' => 'SHADOWSOCKS',
    final p => p.toUpperCase(),
  };

  String get _hostLabel => switch (_f.transport) {
    'ws' => 'ws host',
    'kcp' => 'Host (SNI) (optional)',
    _ => 'http host',
  };

  String get _pathLabel => switch (_f.transport) {
    'ws' => 'ws path',
    'httpupgrade' => 'httpupgrade path',
    'xhttp' => 'xhttp path',
    'h2' => 'h2 path',
    'xdrive' => 'xdrive remote folder',
    _ => 'path',
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = _f;
    final isProxy = f.protocol == 'socks' || f.protocol == 'http';
    final isCustom = f.protocol == 'custom';
    final isWireguard = f.protocol == 'wireguard';
    final hasStream = !isProxy && !isCustom && !isWireguard;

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
        _dropdown('flow', f.flow, editorFlows, (v) {
          f.flow = v;
        }),
      ],
      if (f.protocol == 'vmess') ...[
        _field('credential', 'id', f.credential),
        _dropdown(
          'security',
          f.securityCipher,
          editorVmessMethods,
          (v) => f.securityCipher = v,
        ),
      ],
      if (f.protocol == 'trojan')
        _field('credential', 'password', f.credential),
      if (f.protocol == 'ss') ...[
        _field('credential', 'password', f.credential),
        _dropdown(
          'security',
          f.method,
          editorSsMethods,
          (v) => f.method = v,
          errorKey: 'method',
        ),
      ],
      if (isWireguard) ...[
        _field('credential', 'privateKey', f.credential),
        _field('publicKey', 'publicKey', f.publicKey),
        _field('wgPresharedKey', 'presharedKey', f.wgPresharedKey),
        _field(
          'wgInterfaceAddress',
          'interfaceAddress',
          f.wgInterfaceAddress,
        ),
        _field('wgReserved', 'reserved', f.wgReserved),
        _field(
          'wgMtu',
          'MTU (optional, default 1280)',
          f.wgMtu == 0 ? '' : '${f.wgMtu}',
          number: true,
        ),
        _field('wgDns', 'DNS', f.wgDns),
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
        if (f.transport == 'grpc')
          _dropdown('gRPC mode', f.mode, const ['', ...editorGrpcModes], (v) {
            f.mode = v;
          }),
        if (f.transport == 'xhttp')
          _dropdown('XHTTP Mode', f.xhttpMode, const [
            '',
            ...editorXhttpModes,
          ], (v) => f.xhttpMode = v),
        if (f.transport == 'xdrive')
          _dropdown(
            'xdrive service',
            f.xdriveService.isEmpty ? 'google-drive' : f.xdriveService,
            editorXdriveServices,
            (v) => f.xdriveService = v,
          ),
        if (f.transport == 'grpc')
          _field('authority', 'gRPC Authority', f.authority)
        else if (f.transport != 'xdrive')
          _field('host', _hostLabel, f.host),
        if (f.transport == 'grpc')
          _field('serviceName', 'gRPC serviceName', f.serviceName)
        else if (f.transport != 'kcp')
          _field('path', _pathLabel, f.path),
        if (f.transport == 'xhttp')
          _field(
            'xhttpExtra',
            'XHTTP Extra raw JSON, format: { XHTTPObject}',
            f.xhttpExtra,
          ),
        if (f.transport == 'xdrive') ...[
          _field(
            'xdriveSecrets',
            'xdrive secrets, comma separated (Google Drive: '
                'ClientID,ClientSecret,RefreshToken; S3: '
                'AccessKey,SecretKey[,SessionToken])',
            f.xdriveSecrets,
          ),
          _field(
            'xdriveExtra',
            'xdrive Extra raw JSON, format: { XDriveObject} '
                '(s3, template, xmux…)',
            f.xdriveExtra,
          ),
        ],
        if (f.transport == 'kcp') ...[
          _field('seed', 'kcp seed', f.seed),
          _field(
            'kcpMtu',
            'mKCP MTU (optional, default 1350)',
            f.kcpMtu == 0 ? '' : '${f.kcpMtu}',
            number: true,
          ),
          _field(
            'kcpTti',
            'mKCP TTI (optional, default 50 ms)',
            f.kcpTti == 0 ? '' : '${f.kcpTti}',
            number: true,
          ),
        ],
      ],
      if (!isCustom) ...[
        _presetField(
          'finalMask',
          'finalMask raw JSON, format: { FinalMaskObject}',
          'finalMask',
          f.finalMask,
          editorFinalMaskPresets,
          EditorPresetMatch.json,
        ),
        _presetField(
          'dialMode',
          'dialMode',
          'dialMode',
          f.dialMode,
          editorDialModePresets,
          EditorPresetMatch.exact,
        ),
        if (tcpUserTimeoutApplies(f))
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
          editorTargetStrategies,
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
          }, errorKey: 'alpn'),
          _presetField(
            'cipherSuites',
            'Cipher Suites',
            'Cipher Suites',
            f.cipherSuites,
            editorCipherSuitesPresets,
            EditorPresetMatch.names,
          ),
          _dropdown(
            'Curve Preferences',
            f.curvePreferences,
            editorCurvePreferences,
            (v) => f.curvePreferences = v,
            errorKey: 'curvePreferences',
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Enable Session Resumption'),
            value: f.sessionResumption,
            onChanged: (v) => setState(() => f.sessionResumption = v),
          ),
          _field('ech', 'echConfigList', f.ech),
          _field(
            'echOutbound',
            'echOutbound raw JSON, format: { OutboundObject}',
            f.echOutbound,
          ),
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
          OutlinedButton(
            onPressed: _fetchingCert ? null : _fetchCert,
            child: const Text('Fetch certificate fingerprint'),
          ),
        ],
        if (f.security == 'reality') ...[
          _field('publicKey', 'PublicKey', f.publicKey),
          _field('shortId', 'ShortId', f.shortId),
          _field('spiderX', 'SpiderX', f.spiderX),
          _field('mldsa65Verify', 'mldsa65Verify', f.mldsa65Verify),
        ],
      ],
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
