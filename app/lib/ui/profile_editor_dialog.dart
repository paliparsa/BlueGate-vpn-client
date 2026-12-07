import 'package:material_ui/material_ui.dart';

import '../core/profile_editor.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';

/// The full personal-profile editor (PattNG/PattN-style field set,
/// BlueGate's own implementation): one form per protocol, wider and
/// two-column on desktop. Returns the built share link, or null when
/// cancelled. Validation errors are specific per field.
Future<String?> showProfileEditor(
  BuildContext context, {
  required ProfileFields fields,
  required String title,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _ProfileEditorDialog(fields: fields, title: title),
  );
}

class _ProfileEditorDialog extends StatefulWidget {
  const _ProfileEditorDialog({required this.fields, required this.title});

  final ProfileFields fields;
  final String title;

  @override
  State<_ProfileEditorDialog> createState() => _ProfileEditorDialogState();
}

class _ProfileEditorDialogState extends State<_ProfileEditorDialog> {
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

  void _collect() {
    _f.name = _text('name');
    _f.address = _text('address');
    _f.port = int.tryParse(_text('port')) ?? 0;
    _f.credential = _c['credential']?.text ?? '';
    _f.username = _text('username');
    _f.encryption = _text('encryption');
    _f.flow = _text('flow');
    _f.method = _text('method');
    _f.alterId = int.tryParse(_text('alterId')) ?? 0;
    _f.securityCipher = _text('securityCipher');
    _f.host = _text('host');
    _f.path = _text('path');
    _f.serviceName = _text('serviceName');
    _f.mode = _text('mode');
    _f.headerType = _text('headerType');
    _f.seed = _text('seed');
    _f.sni = _text('sni');
    _f.alpn = _text('alpn');
    _f.fingerprint = _text('fingerprint');
    _f.cipherSuites = _text('cipherSuites');
    _f.publicKey = _text('publicKey');
    _f.shortId = _text('shortId');
    _f.spiderX = _text('spiderX');
    _f.ech = _text('ech');
    _f.plugin = _text('plugin');
    _f.dialMode = _text('dialMode');
    _f.tcpUserTimeout = int.tryParse(_text('tcpUserTimeout')) ?? 0;
    _f.finalMask = _text('finalMask');
    _f.verifyPeerCertByName = _text('verifyPeerCertByName');
    _f.pinnedCA256 = _text('pinnedCA256');
    _f.customJson = _c['customJson']?.text ?? '';
  }

  void _save() {
    final l = AppLocalizations.of(context);
    _collect();
    try {
      Navigator.pop(context, buildProfileLink(_f));
    } on FormatException catch (e) {
      // Per-field error, shown under the offending field like Patt.
      setState(() {
        _errorKey = switch (e.message) {
          'address' || 'port' || 'credential' || 'method' => e.message,
          'publicKey' => 'publicKey',
          'alterId' => 'alterId',
          'finalMask' => 'finalMask',
          'tcpUserTimeout' => 'tcpUserTimeout',
          'json' => 'customJson',
          _ => null,
        };
        _errorText = switch (e.message) {
          'address' => l.editorErrorAddress,
          'port' => l.editorErrorPort,
          'credential' => l.editorErrorCredential,
          'method' => l.editorErrorMethod,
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
        if (v != null) setState(() => onChanged(v));
      },
    );
  }

  Widget _section(String title, List<Widget> fields, bool twoColumn) {
    if (fields.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: BgSpacing.lg),
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: BgSpacing.md),
        if (twoColumn)
          Wrap(
            spacing: BgSpacing.md,
            runSpacing: BgSpacing.md,
            children: [
              for (final field in fields) SizedBox(width: 300, child: field),
            ],
          )
        else
          for (final field in fields) ...[
            field,
            const SizedBox(height: BgSpacing.md),
          ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final f = _f;
    final isProxy = f.protocol == 'socks' || f.protocol == 'http';
    final isCustom = f.protocol == 'custom';
    final hasStream = !isProxy && !isCustom && f.protocol != 'ss';

    final basic = <Widget>[
      _field('name', l.profileName, f.name),
      if (!isCustom) ...[
        _field('address', l.editorAddress, f.address),
        _field('port', l.editorPort, '${f.port}', number: true),
      ],
    ];

    final protocolFields = <Widget>[
      if (f.protocol == 'vless' || f.protocol == 'vmess')
        _field('credential', l.editorUuid, f.credential),
      if (f.protocol == 'trojan' || f.protocol == 'ss' || isProxy)
        _field('credential', l.password, f.credential),
      if (isProxy) _field('username', l.editorUsername, f.username),
      if (f.protocol == 'vless') ...[
        _field('encryption', l.editorEncryption, f.encryption),
        _dropdown(l.editorFlow, f.flow, const ['', 'xtls-rprx-vision'], (v) {
          f.flow = v;
        }),
      ],
      if (f.protocol == 'vmess') ...[
        _field('alterId', l.editorAlterId, '${f.alterId}', number: true),
        _dropdown(
          l.editorVmessSecurity,
          f.securityCipher,
          const ['auto', 'aes-128-gcm', 'chacha20-poly1305', 'none', 'zero'],
          (v) {
            f.securityCipher = v;
          },
        ),
      ],
      if (f.protocol == 'ss') ...[
        _dropdown(
          l.editorMethod,
          f.method,
          const [
            'aes-256-gcm',
            'aes-128-gcm',
            'chacha20-poly1305',
            'xchacha20-poly1305',
            '2022-blake3-aes-256-gcm',
            '2022-blake3-aes-128-gcm',
            '2022-blake3-chacha20-poly1305',
            'none',
          ],
          (v) {
            f.method = v;
          },
          errorKey: 'method',
        ),
        _field('plugin', l.editorPlugin, f.plugin),
      ],
      if (isCustom)
        _field(
          'customJson',
          l.editorCustomJson,
          f.customJson,
          minLines: 8,
          maxLines: 14,
        ),
    ];

    final network = <Widget>[
      if (hasStream) ...[
        _dropdown(l.editorTransport, f.transport, editorTransports, (v) {
          f.transport = v;
          // Patt defaults for the newly shown conditional field.
          if (v == 'tcp' || v == 'kcp') f.headerType = 'none';
          if (v == 'grpc') f.mode = 'gun';
          if (v == 'xhttp') f.mode = 'auto';
        }),
        if (f.transport == 'tcp' || f.transport == 'kcp')
          _dropdown(
            l.editorHeaderType,
            f.headerType.isEmpty ? 'none' : f.headerType,
            f.transport == 'tcp' ? editorTcpHeaderTypes : editorKcpHeaderTypes,
            (v) => f.headerType = v,
          ),
        if (f.transport == 'grpc' || f.transport == 'xhttp')
          _dropdown(
            l.editorMode,
            f.mode.isEmpty ? (f.transport == 'grpc' ? 'gun' : 'auto') : f.mode,
            f.transport == 'grpc' ? editorGrpcModes : editorXhttpModes,
            (v) => f.mode = v,
          ),
        if (f.transport != 'kcp') _field('host', l.editorHost, f.host),
        if (f.transport == 'grpc')
          _field('serviceName', l.editorServiceName, f.serviceName)
        else if (f.transport == 'ws' ||
            f.transport == 'httpupgrade' ||
            f.transport == 'xhttp' ||
            f.transport == 'http')
          _field('path', l.editorPath, f.path),
        if (f.transport == 'kcp') _field('seed', l.editorSeed, f.seed),
        if (f.transport == 'ws' || f.transport == 'xhttp')
          _dropdown(
            l.editorBrowserDialer,
            f.browserDialer,
            editorBrowserDialers,
            (v) => f.browserDialer = v,
          ),
      ],
      if (!isCustom) ...[
        _field('finalMask', l.editorFinalMask, f.finalMask),
        _field('dialMode', l.editorDialMode, f.dialMode),
        _field(
          'tcpUserTimeout',
          l.editorTcpUserTimeout,
          f.tcpUserTimeout == 0 ? '' : '${f.tcpUserTimeout}',
          number: true,
        ),
        _dropdown(
          l.editorTargetStrategy,
          f.targetStrategy,
          editorTargetStrategies,
          (v) => f.targetStrategy = v,
        ),
      ],
    ];

    final security = <Widget>[
      if (hasStream) ...[
        _dropdown(
          l.editorSecurity,
          f.security,
          const ['none', 'tls', 'reality'],
          (v) {
            f.security = v;
          },
        ),
        if (f.security != 'none') ...[
          _field('sni', l.editorSni, f.sni),
          _dropdown(
            l.editorFingerprint,
            f.fingerprint,
            editorFingerprints,
            (v) => f.fingerprint = v,
          ),
        ],
        if (f.security == 'tls') ...[
          _dropdown(l.editorAlpn, f.alpn, editorAlpnOptions, (v) {
            f.alpn = v;
          }),
          _field('cipherSuites', l.editorCipherSuites, f.cipherSuites),
          _field('ech', l.editorEch, f.ech),
          _dropdown(
            l.editorCurvePreferences,
            f.curvePreferences,
            editorCurvePreferences,
            (v) => f.curvePreferences = v,
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.editorSessionResumption),
            value: f.sessionResumption,
            onChanged: (v) => setState(() => f.sessionResumption = v),
          ),
          _field(
            'verifyPeerCertByName',
            l.editorVerifyPeerCertByName,
            f.verifyPeerCertByName,
          ),
          _field('pinnedCA256', l.editorPinnedCA256, f.pinnedCA256),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.editorAllowInsecure),
            value: f.allowInsecure,
            onChanged: (v) => setState(() => f.allowInsecure = v),
          ),
        ],
        if (f.security == 'reality') ...[
          _field('publicKey', l.editorPublicKey, f.publicKey),
          _field('shortId', l.editorShortId, f.shortId),
          _field('spiderX', l.editorSpiderX, f.spiderX),
        ],
      ],
    ];

    return AlertDialog(
      title: Text('${widget.title} · ${f.protocol.toUpperCase()}'),
      content: SizedBox(
        width: 640,
        child: SingleChildScrollView(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final twoColumn = constraints.maxWidth > 560;
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _section(l.editorSectionBasic, basic, twoColumn),
                  _section(l.editorSectionProtocol, protocolFields, twoColumn),
                  _section(l.editorSectionNetwork, network, twoColumn),
                  _section(l.editorSectionSecurity, security, twoColumn),
                  if (_errorKey == null && _errorText != null) ...[
                    const SizedBox(height: BgSpacing.md),
                    Text(
                      _errorText!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}
