import 'dart:async';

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

  /// Any field change since opening; closing then asks first.
  bool _dirty = false;
  bool _allowPop = false;
  bool _confirmingDiscard = false;

  void _markDirty() => _dirty = true;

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

  void _collect([ProfileFields? target]) {
    final f = target ?? _f;
    f.name = _text('name');
    f.address = _text('address');
    f.port = int.tryParse(_text('port')) ?? 0;
    f.credential = _c['credential']?.text ?? '';
    f.username = _text('username');
    f.encryption = _text('encryption');
    f.flow = _text('flow');
    f.method = _text('method');
    f.alterId = int.tryParse(_text('alterId')) ?? 0;
    f.securityCipher = _text('securityCipher');
    f.host = _text('host');
    f.path = _text('path');
    f.serviceName = _text('serviceName');
    f.mode = _text('mode');
    f.headerType = _text('headerType');
    f.seed = _text('seed');
    f.sni = _text('sni');
    f.alpn = _text('alpn');
    f.fingerprint = _text('fingerprint');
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

  ProfileFields _copyFields() => ProfileFields(
    protocol: _f.protocol,
    name: _f.name,
    address: _f.address,
    port: _f.port,
    credential: _f.credential,
    username: _f.username,
    encryption: _f.encryption,
    flow: _f.flow,
    method: _f.method,
    alterId: _f.alterId,
    securityCipher: _f.securityCipher,
    transport: _f.transport,
    host: _f.host,
    path: _f.path,
    serviceName: _f.serviceName,
    mode: _f.mode,
    headerType: _f.headerType,
    seed: _f.seed,
    security: _f.security,
    sni: _f.sni,
    alpn: _f.alpn,
    fingerprint: _f.fingerprint,
    allowInsecure: _f.allowInsecure,
    cipherSuites: _f.cipherSuites,
    publicKey: _f.publicKey,
    shortId: _f.shortId,
    spiderX: _f.spiderX,
    ech: _f.ech,
    plugin: _f.plugin,
    customJson: _f.customJson,
    dialMode: _f.dialMode,
    tcpUserTimeout: _f.tcpUserTimeout,
    targetStrategy: _f.targetStrategy,
    browserDialer: _f.browserDialer,
    finalMask: _f.finalMask,
    curvePreferences: _f.curvePreferences,
    sessionResumption: _f.sessionResumption,
    verifyPeerCertByName: _f.verifyPeerCertByName,
    pinnedCA256: _f.pinnedCA256,
    extra: {..._f.extra},
    extraJson: {..._f.extraJson},
  );

  /// The link as it would be saved right now, or null while the
  /// required fields are still incomplete/invalid.
  String? _previewLink() {
    final copy = _copyFields();
    _collect(copy);
    try {
      return buildProfileLink(copy);
    } on FormatException {
      return null;
    }
  }

  Future<void> _pop([String? result]) async {
    setState(() => _allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) Navigator.pop(context, result);
  }

  Future<void> _requestClose() async {
    if (!_dirty) {
      Navigator.pop(context);
      return;
    }
    if (_confirmingDiscard) return;
    _confirmingDiscard = true;
    final l = AppLocalizations.of(context);
    final discard = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.unsavedChangesTitle),
        content: Text(l.unsavedChangesBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.keepEditing),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.discardChanges),
          ),
        ],
      ),
    );
    _confirmingDiscard = false;
    if (discard == true && mounted) await _pop();
  }

  void _save() {
    final l = AppLocalizations.of(context);
    _collect();
    try {
      unawaited(_pop(buildProfileLink(_f)));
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
        _markDirty();
        // Rebuild so the link preview follows every keystroke.
        setState(() {
          if (_errorKey == key) _errorKey = null;
        });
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
          _markDirty();
          setState(() => onChanged(v));
        }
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
            onChanged: (v) => setState(() {
              _markDirty();
              f.sessionResumption = v;
            }),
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
            onChanged: (v) => setState(() {
              _markDirty();
              f.allowInsecure = v;
            }),
          ),
        ],
        if (f.security == 'reality') ...[
          _field('publicKey', l.editorPublicKey, f.publicKey),
          _field('shortId', l.editorShortId, f.shortId),
          _field('spiderX', l.editorSpiderX, f.spiderX),
        ],
      ],
    ];

    return PopScope(
      canPop: !_dirty || _allowPop,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) unawaited(_requestClose());
      },
      child: AlertDialog(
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
                    _section(
                      l.editorSectionProtocol,
                      protocolFields,
                      twoColumn,
                    ),
                    _section(l.editorSectionNetwork, network, twoColumn),
                    _section(l.editorSectionSecurity, security, twoColumn),
                    const SizedBox(height: BgSpacing.lg),
                    Text(
                      l.linkPreview,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: BgSpacing.md),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(BgSpacing.md),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .colorScheme
                            .surfaceContainerLow,
                        border: Border.all(
                          color: Theme.of(context).colorScheme.outlineVariant,
                        ),
                        borderRadius: BorderRadius.circular(BgRadius.md),
                      ),
                      child: Builder(
                        builder: (context) {
                          final preview = _previewLink();
                          return SelectableText(
                            preview ?? l.linkPreviewInvalid,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontFamily: 'monospace',
                                  color: preview == null
                                      ? Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant
                                      : null,
                                ),
                          );
                        },
                      ),
                    ),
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
            onPressed: () => unawaited(_requestClose()),
            child: Text(l.cancel),
          ),
          FilledButton(onPressed: _save, child: Text(l.save)),
        ],
      ),
    );
  }
}
