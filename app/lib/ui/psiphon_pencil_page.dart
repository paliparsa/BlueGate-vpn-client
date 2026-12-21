import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:material_ui/material_ui.dart';

import '../core/aether.dart';
import '../l10n/app_localizations.dart';
import 'country_choice.dart';
import 'country_names.dart';
import 'design.dart';
import 'widgets.dart';

/// The outcome of saving the pencil page through the core.
/// [error] is already in the user's words; [live] says a Psiphon
/// session was running, so the core applied the settings with a
/// traffic probe (or rolled back to the previous ones on error).
class PsiphonPencilSaveOutcome {
  const PsiphonPencilSaveOutcome({this.error, this.live = false});

  final String? error;
  final bool live;
}

/// The Psiphon pencil page: the advanced settings for the selected
/// protocol, in the profile editor's pattern (one column, dropdowns
/// and fields, save in the top bar). Common settings, the selected
/// protocol's own section (other protocols' sections are preserved
/// untouched), and the Psiphon leg. Nothing here can copy or share
/// a config; the endpoint is a plain editable field.
class PsiphonPencilPage extends StatefulWidget {
  const PsiphonPencilPage({
    super.key,
    required this.settings,
    required this.protocolLabel,
    required this.onSave,
    this.onCancel,
    this.catalogBase,
    this.catalogRemark,
  });

  final AetherSettings settings;

  /// The selected protocol's display name, e.g. `MASQUE`.
  final String protocolLabel;

  /// The selected admin catalog config's base, when one is
  /// selected: resets return to it instead of the preset
  /// defaults, and saving records the edit as that config's
  /// override (the caller does the recording).
  final AetherSettings? catalogBase;

  /// The selected catalog config's remark, shown in the header.
  /// The config itself is never displayed for copying.
  final String? catalogRemark;

  /// Saves through the core; the page closes on success.
  final Future<PsiphonPencilSaveOutcome> Function(AetherSettings settings)
  onSave;

  /// Cancels a running save's core operation (Back / Cancel while
  /// saving); the save then ends cancelled instead of probing on.
  final Future<void> Function()? onCancel;

  @override
  State<PsiphonPencilPage> createState() => _PsiphonPencilPageState();
}

String _str(Map<String, Object?> m, String key) =>
    m[key] is String ? m[key] as String : '';
int _int(Map<String, Object?> m, String key) =>
    m[key] is num ? (m[key] as num).toInt() : 0;
bool _bool(Map<String, Object?> m, String key) => m[key] == true;
List<String> _strList(Map<String, Object?> m, String key) => [
  for (final v in (m[key] as List<Object?>? ?? const []))
    if (v is String) v,
];

class _PsiphonPencilPageState extends State<PsiphonPencilPage> {
  late AetherSettings _base;
  late Map<String, Object?> _common;
  late Map<String, Object?> _proto;
  late Map<String, Object?> _psiphon;

  String get _protocol => aetherProtocolKeys.containsKey(_base.protocol)
      ? _base.protocol
      : 'masque';

  /// Follows the protocol actually being edited (a catalog
  /// reset-all can restore the admin base's protocol).
  String get _protocolLabel => switch (_protocol) {
    'masque' => 'MASQUE',
    'wg' => 'WG',
    'gool-classic' => 'GOOL',
    'mim' => 'MIM',
    'gool' => 'WG-over-MASQUE',
    _ => widget.protocolLabel,
  };
  bool get _masqueLayer => aetherHasMasqueLayer(_protocol);
  bool get _double => aetherIsDoubleLayer(_protocol);

  // Common state.
  String _scan = 'balanced';
  String _obfuscation = 'auto';
  String _ipVersion = 'v4';
  String _exitLoc = 'auto';
  bool _quickReconnect = true;

  // Selected-protocol state.
  String _transport = 'h2';
  bool _fragment = false;
  String _ech = 'off';
  String _opener = 'auto';
  String _nat64Mode = 'auto'; // auto | off | custom

  // Psiphon state.
  String _connection = 'direct';
  final Set<String> _cdnSets = {};

  final _dns = TextEditingController();
  final _reconnectDelay = TextEditingController();
  final _endpoint = TextEditingController();
  final _outerEndpoint = TextEditingController();
  final _innerEndpoint = TextEditingController();
  final _sni = TextEditingController();
  final _fragmentSize = TextEditingController();
  final _fragmentDelay = TextEditingController();
  final _keepalive = TextEditingController();
  final _nat64Custom = TextEditingController();
  final _readyTimeout = TextEditingController();

  final Map<String, GlobalKey> _fieldKeys = {};
  String? _errorKey;
  bool _saving = false;

  GlobalKey _key(String name) => _fieldKeys.putIfAbsent(name, GlobalKey.new);

  @override
  void initState() {
    super.initState();
    _base = aetherCompleteSettings(widget.settings);
    _loadSections(_base);
  }

  @override
  void dispose() {
    for (final c in [
      _dns,
      _reconnectDelay,
      _endpoint,
      _outerEndpoint,
      _innerEndpoint,
      _sni,
      _fragmentSize,
      _fragmentDelay,
      _keepalive,
      _nat64Custom,
      _readyTimeout,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String _numText(int v) => v == 0 ? '' : '$v';

  void _loadSections(AetherSettings settings) {
    _common = Map.of(settings.common);
    _proto = Map.of(settings.protocolSettings(_protocol));
    _psiphon = Map.of(settings.psiphon);
    _scan = _str(_common, 'scan');
    _obfuscation = _str(_common, 'obfuscation');
    _ipVersion = _str(_common, 'ipVersion');
    _exitLoc = _str(_common, 'exitLoc');
    if (_exitLoc.isEmpty) _exitLoc = 'auto';
    _quickReconnect = _bool(_common, 'quickReconnect');
    _dns.text = _strList(_common, 'dns').join(', ');
    _reconnectDelay.text = _numText(_int(_common, 'reconnectDelaySeconds'));
    _loadProtocolSection(_proto);
    _connection = _str(_psiphon, 'connection');
    _cdnSets
      ..clear()
      ..addAll(_strList(_psiphon, 'cdnSets'));
    _readyTimeout.text = '${_int(_psiphon, 'readyTimeoutSeconds')}';
    _errorKey = null;
  }

  void _loadProtocolSection(Map<String, Object?> proto) {
    _proto = Map.of(proto);
    _transport = _str(_proto, 'transport');
    _fragment = _bool(_proto, 'fragment');
    _ech = _str(_proto, 'ech');
    _opener = _str(_proto, 'opener');
    _endpoint.text = _str(_proto, 'endpoint');
    _outerEndpoint.text = _str(_proto, 'outerEndpoint');
    _innerEndpoint.text = _str(_proto, 'innerEndpoint');
    _sni.text = _str(_proto, 'sni');
    _fragmentSize.text = _numText(_int(_proto, 'fragmentSize'));
    _fragmentDelay.text = _numText(_int(_proto, 'fragmentDelayMs'));
    _keepalive.text = _numText(_int(_proto, 'keepaliveSeconds'));
    final nat64 = _str(_proto, 'nat64');
    _nat64Mode = nat64 == 'auto' || nat64 == 'off' ? nat64 : 'custom';
    _nat64Custom.text = _nat64Mode == 'custom' ? nat64 : '';
  }

  int _num(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  /// Validates the page and builds the settings to save, or the
  /// first error (field key + message). The core re-validates
  /// everything; this only gives a quick, local answer.
  (AetherSettings?, String?, String?) _collect(AppLocalizations l) {
    (AetherSettings?, String?, String?) fail(String key, String message) =>
        (null, key, message);

    final dns = _dns.text
        .split(RegExp(r'[,\s]+'))
        .where((s) => s.isNotEmpty)
        .toList();
    if (dns.length > 4 || dns.any((d) => !aetherValidIp(d))) {
      return fail('dns', l.psiphonPencilErrorDns);
    }
    final reconnectDelay = _num(_reconnectDelay);
    if (reconnectDelay < 0 || reconnectDelay > 120) {
      return fail('reconnectDelay', l.psiphonPencilErrorReconnectDelay);
    }

    final endpoint = _endpoint.text.trim();
    final outer = _outerEndpoint.text.trim();
    final inner = _innerEndpoint.text.trim();
    if (_double) {
      if (!aetherValidEndpoint(outer)) {
        return fail('outerEndpoint', l.psiphonPencilErrorEndpoint);
      }
      if (!aetherValidEndpoint(inner)) {
        return fail('innerEndpoint', l.psiphonPencilErrorEndpoint);
      }
      if (outer.isNotEmpty && outer == inner) {
        return fail('innerEndpoint', l.psiphonPencilErrorEndpointsDiffer);
      }
    } else if (!aetherValidEndpoint(endpoint)) {
      return fail('endpoint', l.psiphonPencilErrorEndpoint);
    }

    final sni = _sni.text.trim().toLowerCase();
    if (_masqueLayer && !aetherValidSni(sni)) {
      return fail('sni', l.psiphonPencilErrorSni);
    }
    final fragmentOn = _masqueLayer && _transport == 'h2' && _fragment;
    final fragmentSize = _num(_fragmentSize);
    final fragmentDelay = _num(_fragmentDelay);
    if (fragmentOn && (fragmentSize < 0 || fragmentSize > 512)) {
      return fail('fragmentSize', l.psiphonPencilErrorFragmentSize);
    }
    if (fragmentOn && (fragmentDelay < 0 || fragmentDelay > 1000)) {
      return fail('fragmentDelay', l.psiphonPencilErrorFragmentDelay);
    }
    final keepalive = _num(_keepalive);
    if (_protocol != 'masque' && (keepalive < 0 || keepalive > 120)) {
      return fail('keepalive', l.psiphonPencilErrorKeepalive);
    }
    var nat64 = 'auto';
    if (_protocol == 'gool') {
      if (_nat64Mode == 'custom') {
        if (!aetherValidNat64List(_nat64Custom.text)) {
          return fail('nat64', l.psiphonPencilErrorNat64);
        }
        nat64 = _nat64Custom.text
            .split(',')
            .map((c) => c.trim().toUpperCase())
            .join(',');
      } else {
        nat64 = _nat64Mode;
      }
    }

    if (_connection != 'direct' && _cdnSets.isEmpty) {
      return fail('cdnSets', l.psiphonPencilErrorCdnSets);
    }
    final readyTimeout = _num(_readyTimeout);
    if (readyTimeout < 10 || readyTimeout > 600) {
      return fail('readyTimeout', l.psiphonPencilErrorReadyTimeout);
    }

    final common = {
      ..._common,
      'scan': _scan,
      'obfuscation': _obfuscation,
      'ipVersion': _ipVersion,
      'dns': dns,
      'exitLoc': _exitLoc,
      'quickReconnect': _quickReconnect,
      'reconnectDelaySeconds': reconnectDelay,
    };
    final proto = {
      ..._proto,
      'transport': _masqueLayer ? _transport : 'udp',
      'endpoint': _double ? '' : endpoint,
      'outerEndpoint': _double ? outer : '',
      'innerEndpoint': _double ? inner : '',
      'sni': _masqueLayer ? (sni.isEmpty ? 'auto' : sni) : '',
      'fragment': fragmentOn,
      'fragmentSize': fragmentOn ? fragmentSize : 0,
      'fragmentDelayMs': fragmentOn ? fragmentDelay : 0,
      'ech': _masqueLayer ? _ech : 'off',
      'opener': _masqueLayer && _transport == 'h3' ? _opener : 'auto',
      'keepaliveSeconds': _protocol == 'masque' ? 0 : keepalive,
      'nat64': nat64,
    };
    final psiphon = {
      ..._psiphon,
      'connection': _connection,
      // Retained while direct, as the core keeps them; only
      // auto/cdn require (and use) a selection.
      'cdnSets': [
        for (final s in aetherCdnSets)
          if (_cdnSets.contains(s)) s,
      ],
      'readyTimeoutSeconds': readyTimeout,
    };
    return (
      _base.copyWith(common: common, psiphon: psiphon, protocolSettings: proto),
      null,
      null,
    );
  }

  Future<void> _save() async {
    if (_saving) return;
    final l = AppLocalizations.of(context);
    final (next, errorKey, errorMessage) = _collect(l);
    if (next == null) {
      setState(() => _errorKey = errorKey);
      showError(context, errorMessage!);
      final fieldContext = _fieldKeys[errorKey]?.currentContext;
      if (fieldContext != null) {
        await Scrollable.ensureVisible(
          fieldContext,
          duration: const Duration(milliseconds: 250),
          alignment: 0.2,
        );
      }
      return;
    }
    setState(() {
      _saving = true;
      _errorKey = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    final outcome = await widget.onSave(next);
    if (!mounted) return;
    setState(() => _saving = false);
    if (outcome.error == null) {
      Navigator.of(context).pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              outcome.live ? l.psiphonPencilSavedLive : l.psiphonPencilSaved,
            ),
            behavior: SnackBarBehavior.floating,
            width: 520,
          ),
        );
    } else {
      showError(
        context,
        outcome.live
            ? '${outcome.error} ${l.psiphonPencilRolledBack}'
            : outcome.error!,
      );
    }
  }

  Future<bool> _confirmReset(String title, String body) async {
    final l = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.reset),
          ),
        ],
      ),
    );
    return confirmed == true && mounted;
  }

  Future<void> _resetProtocol() async {
    final l = AppLocalizations.of(context);
    final catalogBase = widget.catalogBase;
    if (!await _confirmReset(
      l.psiphonPencilResetProtocol(_protocolLabel),
      catalogBase != null
          ? l.psiphonCatalogResetProtocolBody
          : l.psiphonPencilResetProtocolBody,
    )) {
      return;
    }
    setState(() {
      if (catalogBase != null) {
        // Back to the admin base's section for this protocol;
        // everything else (including other edits) stays.
        final next = Map<String, Object?>.of(_base.json);
        next[aetherProtocolKey(_protocol)] = aetherDeepCopyMap(
          aetherCompleteSettings(catalogBase).protocolSettings(_protocol),
        );
        _base = AetherSettings(next);
      } else {
        _base = aetherResetProtocol(_base, _protocol);
      }
      _loadProtocolSection(_base.protocolSettings(_protocol));
      _errorKey = null;
    });
  }

  Future<void> _resetAll() async {
    final l = AppLocalizations.of(context);
    final catalogBase = widget.catalogBase;
    if (!await _confirmReset(
      l.psiphonPencilResetAll,
      catalogBase != null
          ? l.psiphonCatalogResetAllBody
          : l.psiphonPencilResetAllBody,
    )) {
      return;
    }
    setState(() {
      // With a catalog config selected, reset-all returns the
      // whole admin base (route, protocol and country included),
      // so saving it clears the config's override. Without one,
      // the preset defaults, keeping route/protocol/country.
      _base = catalogBase != null
          ? aetherCompleteSettings(catalogBase)
          : aetherResetAll(_base);
      _loadSections(_base);
    });
  }

  Future<void> _openExitCountries() async {
    final chosen = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (context) => _ExitCountryPage(selected: _exitLoc),
      ),
    );
    if (chosen != null && mounted) {
      setState(() => _exitLoc = chosen);
    }
  }

  InputDecoration _decoration(
    String label,
    String keyName, {
    String? helperText,
    Widget? suffixIcon,
  }) {
    final error = _errorKey == keyName;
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

  Widget _field(
    String keyName,
    String label,
    TextEditingController controller, {
    String? helperText,
    bool number = false,
    bool enabled = true,
    Widget? suffixIcon,
  }) {
    return KeyedSubtree(
      key: _key(keyName),
      child: Directionality(
        textDirection: number ? TextDirection.ltr : Directionality.of(context),
        child: TextField(
          key: ValueKey('pencil-$keyName'),
          controller: controller,
          enabled: enabled,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: number ? TextInputType.number : TextInputType.text,
          inputFormatters: number
              ? [FilteringTextInputFormatter.digitsOnly]
              : null,
          decoration: _decoration(
            label,
            keyName,
            helperText: helperText,
            suffixIcon: suffixIcon,
          ),
        ),
      ),
    );
  }

  /// A technical field (endpoint, SNI, DNS): always left-to-right,
  /// even in a right-to-left language.
  Widget _techField(
    String keyName,
    String label,
    TextEditingController controller, {
    String? helperText,
    Widget? suffixIcon,
  }) {
    return KeyedSubtree(
      key: _key(keyName),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: TextField(
          key: ValueKey('pencil-$keyName'),
          controller: controller,
          autocorrect: false,
          enableSuggestions: false,
          decoration: _decoration(
            label,
            keyName,
            helperText: helperText,
            suffixIcon: suffixIcon,
          ),
        ),
      ),
    );
  }

  Widget _dropdown(
    String keyName,
    String label,
    String value,
    List<(String, String)> options,
    ValueChanged<String> onChanged,
  ) {
    final values = [for (final o in options) o.$1];
    return DropdownButtonFormField<String>(
      key: ValueKey('pencil-$keyName'),
      initialValue: values.contains(value) ? value : values.first,
      decoration: _decoration(label, keyName),
      items: [
        for (final o in options)
          DropdownMenuItem(value: o.$1, child: Text(o.$2)),
      ],
      onChanged: (v) {
        if (v != null) setState(() => onChanged(v));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final exitTitle = _exitLoc == 'auto'
        ? l.autoSection
        : countryName(l, _exitLoc);

    final fields = <Widget>[
      if (widget.catalogRemark != null) ...[
        CountrySectionHeader(title: l.psiphonCatalogConfig),
        Card(
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BgRadius.lg),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: ListTile(
            leading: const Icon(Icons.tune_rounded),
            title: Text(widget.catalogRemark!),
            subtitle: Text(l.psiphonCatalogHint),
          ),
        ),
        const SizedBox(height: BgSpacing.sm),
      ],
      CountrySectionHeader(title: l.psiphonPencilCommon),
      _dropdown('scan', l.psiphonPencilScan, _scan, [
        ('turbo', l.psiphonScanTurbo),
        ('balanced', l.psiphonValueBalanced),
        ('thorough', l.psiphonScanThorough),
        ('verified', l.psiphonScanVerified),
        ('ironclad', l.psiphonScanIronclad),
      ], (v) => _scan = v),
      _dropdown('obfuscation', l.psiphonPencilObfuscation, _obfuscation, [
        ('auto', l.psiphonValueAuto),
        ('off', l.psiphonValueOff),
        ('light', l.psiphonObfuscationLight),
        ('firewall', l.psiphonObfuscationFirewall),
        ('balanced', l.psiphonValueBalanced),
        ('gfw', l.psiphonObfuscationGfw),
        ('aggressive', l.psiphonObfuscationAggressive),
      ], (v) => _obfuscation = v),
      _dropdown('ipVersion', l.psiphonPencilIpVersion, _ipVersion, [
        ('v4', 'IPv4'),
        ('v6', 'IPv6'),
        ('both', l.psiphonIpBoth),
      ], (v) => _ipVersion = v),
      _techField(
        'dns',
        l.psiphonPencilDns,
        _dns,
        helperText: l.psiphonPencilDnsHint,
      ),
      CountrySectionHeader(title: l.psiphonPencilExitCountry),
      CountryChoiceCard(
        children: [
          CountryChoiceRow(
            leading: CountryFlag(
              code: _exitLoc == 'auto' ? 'REC' : _exitLoc,
              width: 36,
            ),
            title: exitTitle,
            subtitle: _exitLoc == 'auto' ? l.psiphonPencilExitHint : null,
            selected: false,
            busy: false,
            onTap: _openExitCountries,
          ),
        ],
      ),
      SwitchListTile(
        key: const ValueKey('pencil-quickReconnect'),
        contentPadding: EdgeInsets.zero,
        title: Text(l.psiphonPencilQuickReconnect),
        subtitle: Text(l.psiphonPencilQuickReconnectHint),
        value: _quickReconnect,
        onChanged: (v) => setState(() => _quickReconnect = v),
      ),
      _field(
        'reconnectDelay',
        l.psiphonPencilReconnectDelay,
        _reconnectDelay,
        helperText: l.psiphonPencilZeroDefault,
        number: true,
        enabled: _quickReconnect,
      ),
      const SizedBox(height: BgSpacing.md),
      CountrySectionHeader(title: _protocolLabel),
      if (_masqueLayer)
        _dropdown('transport', l.psiphonPencilTransport, _transport, [
          ('h2', l.transportH2),
          ('h3', l.transportH3),
        ], (v) => _transport = v)
      else
        // Classic WG/GOOL run over UDP only; shown, never faked
        // as a choice.
        DropdownButtonFormField<String>(
          key: const ValueKey('pencil-transport'),
          initialValue: 'udp',
          decoration: _decoration(l.psiphonPencilTransport, 'transport'),
          items: const [DropdownMenuItem(value: 'udp', child: Text('UDP'))],
          onChanged: null,
        ),
      if (widget.catalogBase != null)
        // A catalog config's endpoint is the provider's: locked
        // and hidden, never shown for copying. The controllers
        // still carry it, so saving keeps it (and a reset
        // restores the admin base's); the endpoint scanner can
        // still replace it as an override.
        Card(
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BgRadius.lg),
            side: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          child: ListTile(
            leading: const Icon(Icons.lock_outline_rounded),
            title: Text(l.psiphonPencilEndpoint),
            subtitle: const Text('••••••••'),
          ),
        )
      else if (_double) ...[
        _techField(
          'outerEndpoint',
          l.psiphonPencilOuterEndpoint,
          _outerEndpoint,
          helperText: l.psiphonPencilEndpointHint,
        ),
        _techField(
          'innerEndpoint',
          l.psiphonPencilInnerEndpoint,
          _innerEndpoint,
          helperText: l.psiphonPencilEndpointHint,
        ),
      ] else
        _techField(
          'endpoint',
          l.psiphonPencilEndpoint,
          _endpoint,
          helperText: l.psiphonPencilEndpointHint,
        ),
      if (_masqueLayer) ...[
        _techField(
          'sni',
          l.psiphonPencilSni,
          _sni,
          helperText: l.psiphonPencilSniHint,
          suffixIcon: PopupMenuButton<String>(
            icon: const Icon(Icons.arrow_drop_down_rounded),
            onSelected: (preset) => setState(() => _sni.text = preset),
            itemBuilder: (context) => [
              for (final preset in aetherSniPresets)
                PopupMenuItem(value: preset, child: Text(preset)),
            ],
          ),
        ),
        if (_transport == 'h2') ...[
          SwitchListTile(
            key: const ValueKey('pencil-fragment'),
            contentPadding: EdgeInsets.zero,
            title: Text(l.psiphonPencilFragment),
            value: _fragment,
            onChanged: (v) => setState(() => _fragment = v),
          ),
          if (_fragment) ...[
            _field(
              'fragmentSize',
              l.psiphonPencilFragmentSize,
              _fragmentSize,
              helperText: l.psiphonPencilZeroDefault,
              number: true,
            ),
            _field(
              'fragmentDelay',
              l.psiphonPencilFragmentDelay,
              _fragmentDelay,
              helperText: l.psiphonPencilZeroDefault,
              number: true,
            ),
          ],
        ],
        _dropdown('ech', l.psiphonPencilEch, _ech, [
          ('auto', l.psiphonValueAuto),
          ('off', l.psiphonValueOff),
        ], (v) => _ech = v),
        if (_transport == 'h3')
          _dropdown('opener', l.psiphonPencilOpener, _opener, [
            ('auto', l.psiphonValueAuto),
            ('stun', 'STUN'),
            ('quic-v2', 'QUIC v2'),
            ('off', l.psiphonValueOff),
          ], (v) => _opener = v),
      ],
      if (_protocol != 'masque')
        _field(
          'keepalive',
          l.psiphonPencilKeepalive,
          _keepalive,
          helperText: l.psiphonPencilZeroDefault,
          number: true,
        ),
      if (_protocol == 'gool') ...[
        _dropdown('nat64', l.psiphonPencilNat64, _nat64Mode, [
          ('auto', l.psiphonValueAuto),
          ('off', l.psiphonValueOff),
          ('custom', l.psiphonPencilNat64Custom),
        ], (v) => _nat64Mode = v),
        if (_nat64Mode == 'custom')
          _techField(
            'nat64Custom',
            l.psiphonPencilNat64Custom,
            _nat64Custom,
            helperText: l.psiphonPencilNat64Hint,
          ),
      ],
      const SizedBox(height: BgSpacing.md),
      CountrySectionHeader(title: l.psiphonRoutePsiphon),
      _dropdown('connection', l.psiphonPencilConnection, _connection, [
        ('auto', l.psiphonValueAuto),
        ('cdn', l.psiphonConnectionCdn),
        ('direct', l.psiphonConnectionDirect),
      ], (v) => _connection = v),
      if (_connection != 'direct') ...[
        CountrySectionHeader(title: l.psiphonPencilCdnSets),
        Text(
          l.psiphonPencilCdnHint,
          style: theme.textTheme.bodySmall?.copyWith(
            color: _errorKey == 'cdnSets'
                ? BgColors.statusRed
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
        for (final set in aetherCdnSets)
          CheckboxListTile(
            key: ValueKey('pencil-cdn-$set'),
            contentPadding: EdgeInsets.zero,
            dense: true,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(switch (set) {
              'cloudflare' => 'Cloudflare',
              'fastly' => 'Fastly',
              'akamai' => 'Akamai',
              'azure' => 'Azure',
              _ => 'Google',
            }),
            value: _cdnSets.contains(set),
            onChanged: (v) => setState(() {
              if (v == true) {
                _cdnSets.add(set);
              } else {
                _cdnSets.remove(set);
              }
            }),
          ),
      ],
      _field(
        'readyTimeout',
        l.psiphonPencilReadyTimeout,
        _readyTimeout,
        helperText: l.psiphonPencilReadyTimeoutHint,
        number: true,
      ),
      const SizedBox(height: BgSpacing.lg),
      OutlinedButton.icon(
        key: const ValueKey('pencil-resetProtocol'),
        onPressed: _resetProtocol,
        icon: const Icon(Icons.restart_alt_rounded),
        label: Text(l.psiphonPencilResetProtocol(_protocolLabel)),
      ),
      OutlinedButton.icon(
        key: const ValueKey('pencil-resetAll'),
        onPressed: _resetAll,
        icon: const Icon(Icons.restart_alt_rounded),
        label: Text(l.psiphonPencilResetAll),
      ),
      const SizedBox(height: BgSpacing.md),
      FilledButton.icon(
        key: const ValueKey('pencil-save'),
        onPressed: _saving ? null : _save,
        icon: _saving
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.check_rounded),
        label: Text(l.save),
      ),
    ];

    return PopScope(
      // Back while saving cancels the operation and leaves; it
      // never traps the user on a probing save.
      canPop: true,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop && _saving) {
          final cancel = widget.onCancel;
          if (cancel != null) {
            // Fire and forget: the page is already gone.
            cancel();
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(l.psiphonAdvanced),
          actions: [
            IconButton(
              tooltip: _saving ? l.cancel : l.save,
              icon: _saving
                  ? const Icon(Icons.close_rounded)
                  : const Icon(Icons.check_rounded),
              onPressed: _saving ? () => widget.onCancel?.call() : _save,
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: OwnTopBar(
            child: AbsorbPointer(
              absorbing: _saving,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: ListView(
                    padding: pagePadding(context),
                    children: [
                      for (final field in fields) ...[
                        field,
                        const SizedBox(height: BgSpacing.sm),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The WARP exit-country choice, in the same design as the Psiphon
/// country page: Automatic first, then every country alphabetical
/// in the app's language, with search. Choosing only sets the
/// pencil field; nothing saves until the pencil page saves.
class _ExitCountryPage extends StatefulWidget {
  const _ExitCountryPage({required this.selected});

  /// `auto` or a country code.
  final String selected;

  @override
  State<_ExitCountryPage> createState() => _ExitCountryPageState();
}

class _ExitCountryPageState extends State<_ExitCountryPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final selected = widget.selected.toUpperCase();
    final query = _query.trim().toLowerCase();
    final codes = countryNames.keys.toList()
      ..sort(
        (a, b) => nameSortKey(
          l.localeName,
          countryName(l, a),
        ).compareTo(nameSortKey(l.localeName, countryName(l, b))),
      );
    final shown = [
      for (final code in codes)
        if (query.isEmpty ||
            code.toLowerCase().contains(query) ||
            countryName(l, code).toLowerCase().contains(query))
          code,
    ];
    final showAuto =
        query.isEmpty || l.autoSection.toLowerCase().contains(query);
    final padding = pagePadding(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.psiphonPencilExitCountry)),
      body: SafeArea(
        top: false,
        child: OwnTopBar(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      padding.left,
                      padding.top,
                      padding.right,
                      BgSpacing.sm,
                    ),
                    child: TextField(
                      key: const ValueKey('exit-country-search'),
                      autocorrect: false,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: l.search,
                        prefixIcon: const Icon(Icons.search_rounded),
                      ),
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        padding.left,
                        0,
                        padding.right,
                        padding.bottom,
                      ),
                      child: Card(
                        margin: EdgeInsets.zero,
                        clipBehavior: Clip.antiAlias,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(BgRadius.lg),
                          side: BorderSide(
                            color: Theme.of(context).colorScheme.outlineVariant,
                          ),
                        ),
                        child: ListView.builder(
                          itemCount: shown.length + (showAuto ? 1 : 0),
                          itemBuilder: (context, index) {
                            final Widget row;
                            if (showAuto && index == 0) {
                              row = CountryChoiceRow(
                                leading: const CountryFlag(
                                  code: 'REC',
                                  width: 36,
                                ),
                                title: l.autoSection,
                                subtitle: l.psiphonPencilExitHint,
                                selected: selected == 'AUTO',
                                busy: false,
                                onTap: () => Navigator.of(context).pop('auto'),
                              );
                            } else {
                              final code = shown[index - (showAuto ? 1 : 0)];
                              row = CountryChoiceRow(
                                key: ValueKey(code),
                                leading: CountryFlag(code: code, width: 36),
                                title: countryName(l, code),
                                selected: code == selected,
                                busy: false,
                                onTap: () => Navigator.of(context).pop(code),
                              );
                            }
                            return Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (index > 0) const Divider(height: 1),
                                row,
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
