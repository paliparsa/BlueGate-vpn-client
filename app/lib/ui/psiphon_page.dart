import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/core_api.dart';
import '../core/core_controller.dart';
import '../core/engine_actions.dart';
import '../core/license.dart';
import '../core/xray_profiles.dart';
import '../l10n/app_localizations.dart';
import 'country_choice.dart';
import 'design.dart';
import 'entitlement_gate.dart';
import 'psiphon_pencil_page.dart';
import 'widgets.dart';

/// The Psiphon tab: route (WARP, Psiphon, WARP+Psiphon), exit
/// country, and WARP protocol, over the core's Aether engine.
/// Settings save through the core, which switches a live session
/// with rollback; the pencil opens the advanced settings for the
/// selected protocol.
class PsiphonPage extends StatefulWidget {
  const PsiphonPage({super.key, required this.core, required this.store});

  final CoreController core;
  final XrayProfileStore store;

  @override
  State<PsiphonPage> createState() => _PsiphonPageState();
}

/// Routes in display order, as the core names them.
const psiphonRoutes = ['warp', 'psiphon', 'warp-psiphon'];

/// Protocols in display order, as the core names them. GOOL is the
/// classic WG-in-WG; `gool` on the wire is WG-over-MASQUE.
const psiphonProtocols = ['masque', 'wg', 'gool-classic', 'mim', 'gool'];

String psiphonRouteLabel(AppLocalizations l, String route) => switch (route) {
  'warp' => l.warp,
  'psiphon' => l.psiphonRoutePsiphon,
  'warp-psiphon' => l.psiphonRouteWarpPsiphon,
  _ => route,
};

String psiphonProtocolLabel(String protocol) => switch (protocol) {
  'masque' => 'MASQUE',
  'wg' => 'WG',
  'gool-classic' => 'GOOL',
  'mim' => 'MIM',
  'gool' => 'WG-over-MASQUE',
  _ => protocol,
};

/// A core Aether error code (or a `code: message` error) in the
/// user's words. Unknown codes read as a plain failure, never as
/// the core's English.
String psiphonErrorText(AppLocalizations l, String codeOrMessage) {
  // The core's Normalize is authoritative; its field errors arrive
  // as `aether config: <field> ...` and read in the user's words,
  // never as the core's English.
  if (codeOrMessage.startsWith('aether config:')) {
    final message = codeOrMessage;
    if (message.contains('common.dns')) return l.psiphonPencilErrorDns;
    if (message.contains('common.reconnectDelaySeconds')) {
      return l.psiphonPencilErrorReconnectDelay;
    }
    if (message.contains('must differ')) {
      return l.psiphonPencilErrorEndpointsDiffer;
    }
    if (message.contains('is not IP:port')) {
      return l.psiphonPencilErrorEndpoint;
    }
    if (message.contains('.sni')) return l.psiphonPencilErrorSni;
    if (message.contains('keepaliveSeconds')) {
      return l.psiphonPencilErrorKeepalive;
    }
    if (message.contains('.nat64')) return l.psiphonPencilErrorNat64;
    if (message.contains('psiphon.cdnSets')) {
      return l.psiphonPencilErrorCdnSets;
    }
    if (message.contains('psiphon.readyTimeoutSeconds')) {
      return l.psiphonPencilErrorReadyTimeout;
    }
    return l.psiphonErrorInvalidSettings;
  }
  final code = codeOrMessage.split(':').first.trim();
  return switch (code) {
    'entitlement_closed' => l.lockedHint,
    'aether_busy' => l.psiphonErrorBusy,
    'aether_connected' => l.psiphonErrorConnected,
    'engine_missing' ||
    'psiphon_helper_missing' ||
    'psiphon_capability_missing' ||
    'psiphon_capability_invalid' => l.psiphonErrorEngineMissing,
    'authorized_config_missing' ||
    'authorized_config_invalid' ||
    'authorized_config_expired' ||
    'dedicated_broken' => l.psiphonErrorConfig,
    'cancelled' => l.psiphonCancelled,
    'engine_exited' => l.psiphonErrorStart,
    'connection_probe_failed' || 'connection_failed' => l.psiphonErrorProbe,
    'engine_start_failed' => l.psiphonErrorStart,
    'warp_key_register_failed' ||
    'warp_key_swap_failed' => l.psiphonRenewFailed,
    'scan_slot_invalid' || 'scan_result_unknown' => l.psiphonScanFailed,
    _ => l.psiphonErrorGeneric,
  };
}

/// The safe operation detail code in the user's words.
String psiphonDetailText(AppLocalizations l, String detail) => switch (detail) {
  'queued' => l.psiphonDetailQueued,
  'stopping-previous' => l.psiphonDetailStopping,
  'starting-engine' => l.psiphonDetailStarting,
  'scanning' => l.psiphonDetailScanning,
  'handshake' => l.psiphonDetailHandshake,
  'exit-loc' => l.psiphonDetailExitLoc,
  'probing' => l.psiphonDetailProbing,
  'rolling-back' => l.psiphonDetailRollingBack,
  'cancelling' => l.psiphonDetailCancelling,
  _ => l.stateConnecting,
};

class _PsiphonPageState extends State<PsiphonPage> {
  AetherStatus? _status;

  /// The settings being saved, shown until the core answers: on
  /// success they are the saved ones, on failure the core's stored
  /// (rolled-back) ones replace them.
  AetherSettings? _saving;

  bool _busy = false;
  String? _error;
  String _scanSlot = 'outer';
  String? _actionMessage;
  Timer? _poll;
  bool _fetching = false;

  /// The catalog state last reconciled with the core's settings
  /// (revision + selected id + override), and the one whose apply
  /// already failed once, so polling never retries a rollback in
  /// a loop. A connect tap forces one more attempt.
  String? _catalogKey;
  String? _catalogFailedKey;
  bool _reconciling = false;

  CoreController get _core => widget.core;
  XrayProfileStore get _store => widget.store;
  bool get _allowed => psiphonAllowed(_store);

  AetherSettings? get _settings => _saving ?? _status?.settings;

  @override
  void initState() {
    super.initState();
    _core.addListener(_changed);
    _store.addListener(_changed);
    _fetch();
    _schedulePoll();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _core.removeListener(_changed);
    _store.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
    // Became entitled while the tab is open: load the settings.
    if (_allowed && _status == null && !_fetching) _fetch();
    // A catalog refresh landed while the tab is open: reconcile
    // the selection with the core (apply, or first-time capture).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_reconcileCatalog());
    });
  }

  /// Faster while the tab is open, fastest while something is
  /// connecting or switching: Psiphon can take a while to come up
  /// and the phase must move as it does.
  void _schedulePoll() {
    _poll?.cancel();
    final busy = _busy || (_status?.busy ?? false);
    _poll = Timer(Duration(milliseconds: busy ? 400 : 1000), () async {
      await _fetch();
      if (mounted) _schedulePoll();
    });
  }

  Future<void> _fetch() async {
    if (!_allowed || _fetching) return;
    _fetching = true;
    try {
      final status = await _core.call((api) => api.aetherStatus());
      if (mounted) {
        setState(() => _status = status);
        unawaited(_reconcileCatalog());
      }
    } on Object {
      // The shell shows a lost core; a passing failure keeps the
      // last status and the next poll retries.
    } finally {
      _fetching = false;
    }
  }

  /// Saves [next] through the core. Returns an error text, or null
  /// on success. A live Psiphon session switches with the core's
  /// rollback, so a failure leaves the previous settings running
  /// and stored.
  Future<String?> _save(AetherSettings next) async {
    final l = AppLocalizations.of(context);
    if (_busy) return l.psiphonErrorBusy;
    setState(() {
      _busy = true;
      _saving = next;
      _error = null;
    });
    _schedulePoll();
    try {
      if (_store.mode == EngineMode.aether) {
        await reportConnectCurrent(_core, _store);
      }
      AetherStatus status;
      try {
        status = await _core.call((api) => api.saveAetherSettings(next));
      } on CoreApiException catch (e) {
        // The core gates saving on connectCurrent+connectPsiphon.
        // With another engine selected whose own gate is closed,
        // connectCurrent is false even for an entitled Psiphon
        // user; selecting Psiphon (stopped) makes it true. Only
        // when nothing is connected: a live connection is never
        // moved by a settings edit.
        final nothingOn =
            !connectionMachine.desiredOn && !engineOn(_core, _store);
        if (!e.message.startsWith('entitlement_closed') ||
            !_allowed ||
            _store.mode == EngineMode.aether ||
            !nothingOn) {
          rethrow;
        }
        await switchEngineMode(_core, _store, EngineMode.aether);
        await reportConnectCurrent(_core, _store);
        status = await _core.call((api) => api.saveAetherSettings(next));
      }
      if (mounted) setState(() => _status = status);
      // A live country/protocol/pencil switch runs in the core;
      // wait for its terminal state by polling (the UI stays
      // responsive and Cancel/Back can stop it), following the
      // operation deadline the core published.
      final outcome = await _waitOperation(status);
      if (outcome == null) return null;
      return psiphonErrorText(l, outcome);
    } on CoreApiException catch (e) {
      await _fetch();
      return psiphonErrorText(l, e.message);
    } on EntitlementLockedException {
      return l.lockedHint;
    } on CoreUnavailable catch (e) {
      return describeProblem(l, e);
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _saving = null;
        });
        _schedulePoll();
      }
    }
  }

  /// Polls until operation [started] finishes; returns its error
  /// code, or null on success. A disconnected save starts no
  /// operation and succeeds at once.
  Future<String?> _waitOperation(AetherStatus started) async {
    if (!started.operationBusy) return null;
    final gen = started.operationGeneration;
    final deadline = started.deadlineAtMs > 0
        ? DateTime.fromMillisecondsSinceEpoch(started.deadlineAtMs)
              .add(const Duration(seconds: 30))
        : DateTime.now().add(const Duration(seconds: 330));
    var status = started;
    while (status.operationBusy && status.operationGeneration == gen) {
      if (DateTime.now().isAfter(deadline)) return 'connection_probe_failed';
      await Future<void>.delayed(const Duration(milliseconds: 300));
      try {
        status = await _core.call((api) => api.aetherStatus());
      } on Object {
        continue; // the shell shows a lost core; keep waiting
      }
      if (mounted) setState(() => _status = status);
    }
    if (status.phase == 'connected' && status.errorCode.isEmpty) {
      return null;
    }
    if (status.errorCode.isNotEmpty) return status.errorCode;
    return status.phase == 'connected' ? null : 'connection_failed';
  }

  /// Cancel/Stop for a running connect or save: cancels the core
  /// operation at once (no rollback) and, for a connect, turns the
  /// engine off through the machine.
  Future<void> _cancelOperation() async {
    try {
      final status = await _core.call((api) => api.cancelAetherOperation());
      if (mounted) setState(() => _status = status);
    } on Object {
      // Disconnect below still stops the session.
    }
    if (connectionMachine.desiredOn) {
      unawaited(setEngineOn(_core, _store, false));
    }
  }

  Future<void> _saveShowingError(AetherSettings next) async {
    final error = await _saveCatalogAware(next);
    if (error != null && mounted) {
      setState(() => _error = error);
      showError(context, error);
    }
  }

  /// A user edit (route, protocol, country, pencil): saves
  /// through the core, and on success records it as the selected
  /// catalog config's override, so reselecting the config (or an
  /// admin update to its base) keeps the user's changes. A save
  /// that rolls back records nothing.
  Future<String?> _saveCatalogAware(AetherSettings next) async {
    final error = await _save(next);
    if (error == null) {
      final item = _store.selectedAetherCatalogItem;
      if (item != null) {
        _store.saveAetherCatalogOverride(item, next);
        _store.markAetherCatalogInitialized();
        _catalogKey = _currentCatalogKey(item);
      }
    }
    return error;
  }

  String _currentCatalogKey(AetherCatalogItem item) =>
      '${_store.aetherCatalog?.revision}:${item.id}:'
      '${aetherCanonicalJson(_store.aetherCatalogOverride(item.id) ?? const {})}';

  /// Picks a catalog config: applies its admin base plus the
  /// saved override through the core (live switch with rollback);
  /// a failed apply reverts the pick to the previous config.
  Future<void> _selectCatalogItem(AetherCatalogItem item) async {
    if (_busy || item.id == _store.selectedAetherCatalogItem?.id) return;
    final previous = _store.aetherCatalogSelectedId;
    _store.selectAetherCatalogItem(item.id);
    _store.markAetherCatalogInitialized();
    final error = await _save(_store.aetherCatalogEffectiveSettings(item));
    if (!mounted) return;
    if (error != null) {
      _store.selectAetherCatalogItem(previous);
      setState(() => _error = error);
      showError(context, error);
    } else {
      _catalogKey = _currentCatalogKey(item);
      _catalogFailedKey = null;
    }
  }

  /// Brings the core's settings in line with the selected catalog
  /// config when the catalog or selection moved: first delivery,
  /// an admin update, a deleted pick falling back. The very first
  /// time, settings the user customized before any catalog
  /// existed are captured as the default config's override
  /// instead of being overwritten; an untouched preset simply
  /// takes the admin base. An empty/untrusted catalog reconciles
  /// nothing: current settings stay, no selector shows.
  Future<String?> _reconcileCatalog({bool force = false}) async {
    final item = _store.selectedAetherCatalogItem;
    final settings = _settings;
    if (item == null || settings == null || _busy || _reconciling) {
      return null;
    }
    final key = _currentCatalogKey(item);
    if (!force && (key == _catalogKey || key == _catalogFailedKey)) {
      return null;
    }
    final effective = _store.aetherCatalogEffectiveSettings(item);
    if (aetherSettingsEqual(effective, settings)) {
      _catalogKey = key;
      _store.markAetherCatalogInitialized();
      return null;
    }
    _reconciling = true;
    try {
      if (!_store.aetherCatalogInitialized &&
          !aetherSettingsEqual(settings, aetherDefaultPresetSettings())) {
        _store.saveAetherCatalogOverride(item, settings);
        _store.markAetherCatalogInitialized();
        _catalogKey = _currentCatalogKey(item);
        return null;
      }
      final error = await _save(effective);
      if (error == null) {
        _catalogKey = key;
        _catalogFailedKey = null;
        _store.markAetherCatalogInitialized();
      } else {
        _catalogFailedKey = key;
        if (mounted) {
          setState(() => _error = error);
          showError(context, error);
        }
      }
      return error;
    } finally {
      _reconciling = false;
    }
  }

  /// The pencil page's save: the same core save as the tab's own
  /// controls, with whether a live session was switched (and
  /// probed, or rolled back) so the page can say so honestly.
  Future<PsiphonPencilSaveOutcome> _savePencil(AetherSettings next) async {
    final live = _aetherOn;
    final error = await _saveCatalogAware(next);
    return PsiphonPencilSaveOutcome(error: error, live: live);
  }

  Future<void> _openPencil() async {
    final settings = _settings;
    if (settings == null) return;
    final protocol = psiphonProtocols.contains(settings.protocol)
        ? settings.protocol
        : 'masque';
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PsiphonPencilPage(
          settings: settings,
          protocolLabel: psiphonProtocolLabel(protocol),
          onSave: _savePencil,
          onCancel: _cancelOperation,
          catalogBase: _store.selectedAetherCatalogItem?.baseSettings,
          catalogRemark: _store.selectedAetherCatalogItem?.remark,
        ),
      ),
    );
    unawaited(_fetch());
  }

  bool get _aetherOn =>
      _store.mode == EngineMode.aether &&
      (engineOn(_core, _store) || (_status?.connected ?? false));

  Future<void> _toggle() async {
    final l = AppLocalizations.of(context);
    if (_busy || (_status?.operationBusy ?? false)) {
      // The button reads Cancel while connecting/saving.
      await _cancelOperation();
      return;
    }
    if (!_aetherOn) {
      // A catalog update that landed while the tab was closed
      // applies before connecting, never after.
      final error = await _reconcileCatalog(force: true);
      if (error != null || !mounted) return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    _schedulePoll();
    try {
      if (_aetherOn) {
        await setEngineOn(_core, _store, false);
      } else {
        // Selecting Psiphon first moves a live connection onto it;
        // stopped, it only chooses the engine, and power follows.
        if (_store.mode != EngineMode.aether) {
          connectionPhase(_core, _store);
          await switchEngineMode(_core, _store, EngineMode.aether);
        }
        await setEngineOn(_core, _store, true);
      }
      await _fetch();
    } on CoreApiException catch (e) {
      final text = psiphonErrorText(l, e.message);
      if (mounted) {
        setState(() => _error = text);
        showError(context, text);
      }
    } on EntitlementLockedException {
      if (mounted) showError(context, l.lockedHint);
    } on CoreUnavailable catch (e) {
      if (mounted) showError(context, describeProblem(l, e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _schedulePoll();
      }
      unawaited(_fetch());
    }
  }

  bool get _nothingOn =>
      !connectionMachine.desiredOn && !engineOn(_core, _store) && !_aetherOn;

  Future<void> _ensureAetherStopped() async {
    if (_store.mode != EngineMode.aether) {
      await switchEngineMode(_core, _store, EngineMode.aether);
    }
    await reportConnectCurrent(_core, _store);
  }

  Future<bool> _runAction(
    Future<AetherStatus> Function(CoreApi api) action, {
    String? doneMessage,
    bool allowConnected = false,
  }) async {
    final l = AppLocalizations.of(context);
    if (_busy) return false;
    if (!_nothingOn && !allowConnected) {
      showError(context, l.psiphonActionsDisconnectedOnly);
      return false;
    }
    setState(() {
      _busy = true;
      _error = null;
      _actionMessage = null;
    });
    _schedulePoll();
    try {
      if (!allowConnected) await _ensureAetherStopped();
      final status = await _core.call(action);
      if (mounted) {
        setState(() {
          _status = status;
          _actionMessage = doneMessage;
        });
      }
      return true;
    } on CoreApiException catch (e) {
      final text = psiphonErrorText(l, e.message);
      if (mounted) showError(context, text);
    } on EntitlementLockedException {
      if (mounted) showError(context, l.lockedHint);
    } on CoreUnavailable catch (e) {
      if (mounted) showError(context, describeProblem(l, e));
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _schedulePoll();
      }
      unawaited(_fetch());
    }
    return false;
  }

  Future<void> _renewKey() async {
    // The core runs renewal in the background; _runAction returns
    // when it starts, so wait for its terminal state here.
    await _renewKeyInner();
    final deadline = DateTime.now().add(const Duration(minutes: 4));
    while (mounted &&
        (_status?.actions.renewWarpKey.busy ?? false) &&
        DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await _fetch();
    }
    if (!mounted) return;
    final renew = _status?.actions.renewWarpKey;
    if (renew?.state == 'error' || renew?.state == 'cancelled') {
      showError(context, AppLocalizations.of(context).psiphonRenewFailed);
    }
  }

  Future<void> _renewKeyInner() async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.psiphonRenewConfirmTitle),
        content: Text(l.psiphonRenewConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.psiphonRenewKey),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _runAction(
      (api) => api.renewWarpKey(confirm: true),
      doneMessage: l.psiphonRenewDone,
    );
  }

  Future<void> _startScan(String protocol) async {
    final slot = aetherIsDoubleLayer(protocol) ? _scanSlot : 'endpoint';
    await _runAction(
      (api) => api.scanEndpoints(settings: _settings, slot: slot),
    );
  }

  Future<void> _cancelScan() async {
    await _runAction((api) => api.cancelAetherScan(), allowConnected: true);
  }

  Future<void> _applyEndpoint(AetherEndpointCandidate r) async {
    final l = AppLocalizations.of(context);
    final ok = await _runAction(
      (api) => api.applyScannedEndpoint(r.slot, r.endpoint),
      doneMessage: l.psiphonScanApplied,
    );
    // The scanned endpoint is a user edit like any other: it
    // becomes part of the selected config's override.
    final item = _store.selectedAetherCatalogItem;
    final settings = _status?.settings;
    if (ok && item != null && settings != null) {
      _store.saveAetherCatalogOverride(item, settings);
      _catalogKey = _currentCatalogKey(item);
    }
  }

  Future<void> _openCountries() async {
    final status = _status;
    final settings = _settings;
    if (status == null || settings == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(AppLocalizations.of(context).psiphonCountry),
          ),
          body: SafeArea(
            top: false,
            child: OwnTopBar(
              child: PsiphonCountryPage(
                status: status,
                selectedRegion: settings.psiphonRegion,
                onChoose: (region) =>
                    _saveCatalogAware(settings.copyWith(psiphonRegion: region)),
              ),
            ),
          ),
        ),
      ),
    );
    unawaited(_fetch());
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    if (!_allowed) {
      // No license, or no Psiphon in it: the clean locked card.
      // Saved settings stay in the core, untouched.
      return ListView(
        padding: pagePadding(context),
        children: [
          PageTitle(l.navPsiphon),
          const SizedBox(height: 12),
          LockedCard(core: _core, store: _store),
        ],
      );
    }
    final status = _status;
    final settings = _settings;
    if (status == null || settings == null) {
      return ListView(
        padding: pagePadding(context),
        children: [
          PageTitle(l.navPsiphon),
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }
    final route = psiphonRoutes.contains(settings.route)
        ? settings.route
        : 'warp-psiphon';
    final protocol = psiphonProtocols.contains(settings.protocol)
        ? settings.protocol
        : 'masque';
    final busy = _busy || status.busy;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final region = settings.psiphonRegion;
    final countryTitle = region == 'auto' || region.isEmpty
        ? l.autoSection
        : countryName(l, region);
    return ListView(
      padding: pagePadding(context),
      children: [
        PageTitle(l.navPsiphon),
        const SizedBox(height: 12),
        _StatusCard(
          status: status,
          settings: settings,
          on: _aetherOn,
          busy: busy,
          error: _error,
          onToggle: _toggle,
          catalogRemark: _store.selectedAetherCatalogItem?.remark,
        ),
        if (_store.aetherCatalogItems.isNotEmpty) ...[
          const SizedBox(height: 20),
          CountrySectionHeader(title: l.psiphonCatalogConfig),
          _CatalogSelector(
            items: _store.aetherCatalogItems,
            selectedId: _store.selectedAetherCatalogItem?.id,
            editedIds: {
              for (final e in _store.aetherCatalogOverrides.entries)
                if (e.value.isNotEmpty) e.key,
            },
            enabled: !busy,
            onSelected: _selectCatalogItem,
          ),
          const SizedBox(height: 8),
          Text(l.psiphonCatalogHint, style: muted),
        ],
        const SizedBox(height: 20),
        CountrySectionHeader(title: l.psiphonRoute),
        _Segmented(
          values: psiphonRoutes,
          selected: route,
          label: (v) => psiphonRouteLabel(l, v),
          icon: (v) => switch (v) {
            'warp' => Icons.cloud_outlined,
            'psiphon' => Icons.public_rounded,
            _ => Icons.alt_route_rounded,
          },
          onSelected: busy
              ? null
              : (v) => _saveShowingError(settings.copyWith(route: v)),
        ),
        if (route != 'warp') ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(l.psiphonUdpNote, style: muted)),
            ],
          ),
        ],
        const SizedBox(height: 20),
        CountrySectionHeader(title: l.psiphonCountry),
        CountryChoiceCard(
          children: [
            CountryChoiceRow(
              leading: CountryFlag(
                code: region == 'auto' || region.isEmpty ? 'REC' : region,
                width: 36,
              ),
              title: countryTitle,
              subtitle:
                  route != 'warp' && status.actualRegion.isNotEmpty && _aetherOn
                  ? l.psiphonActualExit(countryName(l, status.actualRegion))
                  : null,
              selected: false,
              busy: _busy,
              enabled: route != 'warp' && !busy,
              onTap: _openCountries,
            ),
          ],
        ),
        const SizedBox(height: 20),
        CountrySectionHeader(
          title: l.psiphonProtocol,
          action: IconButton(
            onPressed: busy ? null : _openPencil,
            tooltip: l.psiphonAdvanced,
            icon: const Icon(Icons.edit_outlined),
          ),
        ),
        _ProtocolSelector(
          selected: protocol,
          enabled: route != 'psiphon' && !busy,
          onSelected: (v) => _saveShowingError(settings.copyWith(protocol: v)),
        ),
        const SizedBox(height: 20),
        CountrySectionHeader(title: l.psiphonActions),
        _ActionsCard(
          status: status,
          protocol: protocol,
          enabled: _nothingOn && !busy,
          scanSlot: _scanSlot,
          message: _actionMessage,
          onSlot: (v) => setState(() => _scanSlot = v),
          onRenew: _renewKey,
          onScan: () => _startScan(protocol),
          onCancelScan: _cancelScan,
          onApply: _applyEndpoint,
        ),
      ],
    );
  }
}

/// Renew-WARP-key and endpoint scanner. Both run only while
/// disconnected; the core enforces that too. Scan results are real
/// engine probes, ranked by the core; only a successful result from
/// the same scan can be applied.
class _ActionsCard extends StatelessWidget {
  const _ActionsCard({
    required this.status,
    required this.protocol,
    required this.enabled,
    required this.scanSlot,
    required this.message,
    required this.onSlot,
    required this.onRenew,
    required this.onScan,
    required this.onCancelScan,
    required this.onApply,
  });

  final AetherStatus status;
  final String protocol;
  final bool enabled;
  final String scanSlot;
  final String? message;
  final ValueChanged<String> onSlot;
  final VoidCallback onRenew;
  final VoidCallback onScan;
  final VoidCallback onCancelScan;
  final ValueChanged<AetherEndpointCandidate> onApply;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final renew = status.actions.renewWarpKey;
    final scan = status.actions.scan;
    final doubleLayer = aetherIsDoubleLayer(protocol);
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BgRadius.lg),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: enabled ? onRenew : null,
                    icon: renew.busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.key_rounded),
                    label: Text(l.psiphonRenewKey),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: scan.busy
                        ? onCancelScan
                        : enabled
                        ? onScan
                        : null,
                    icon: Icon(
                      scan.busy ? Icons.stop_rounded : Icons.radar_rounded,
                    ),
                    label: Text(
                      scan.busy ? l.psiphonScanCancel : l.psiphonScanStart,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l.psiphonRenewKeyHint, style: muted),
            Text(l.psiphonScanHint, style: muted),
            if (!enabled && !scan.busy && !renew.busy) ...[
              const SizedBox(height: 6),
              Text(l.psiphonActionsDisconnectedOnly, style: muted),
            ],
            if (doubleLayer) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final slot in ['outer', 'inner'])
                    ChoiceChip(
                      label: Text(
                        slot == 'outer'
                            ? l.psiphonScanSlotOuter
                            : l.psiphonScanSlotInner,
                      ),
                      selected: scanSlot == slot,
                      onSelected: enabled && !scan.busy
                          ? (_) => onSlot(slot)
                          : null,
                    ),
                ],
              ),
            ],
            if (scan.busy || scan.total > 0) ...[
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: scan.total > 0 ? scan.progress : null,
              ),
              const SizedBox(height: 6),
              Text(
                scan.busy
                    ? l.psiphonScanProgress(scan.done, scan.total)
                    : scan.state == 'cancelled'
                    ? l.psiphonScanCancelled
                    : scan.state == 'error'
                    ? l.psiphonScanFailed
                    : l.psiphonScanDone,
                style: muted,
              ),
            ],
            if (renew.state == 'done') ...[
              const SizedBox(height: 8),
              Text(l.psiphonRenewDone, style: muted),
            ] else if (renew.state == 'error') ...[
              const SizedBox(height: 8),
              Text(l.psiphonRenewFailed, style: muted),
            ],
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message!, style: muted),
            ],
            if (scan.results.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final r in scan.results)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    r.success
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: r.success
                        ? BgColors.statusGreen
                        : BgColors.statusRed,
                  ),
                  title: Text(
                    r.endpoint,
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  subtitle: Text(
                    '${psiphonProtocolLabel(r.protocol)} · ${r.transport} · ${r.ipVersion}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (r.success) Text(l.psiphonScanLatency(r.latencyMs)),
                      if (r.success)
                        TextButton(
                          onPressed: enabled ? () => onApply(r) : null,
                          child: Text(l.psiphonScanApply),
                        ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The connection state, in the home cards' style: headline, capsule,
/// what it runs, and the connect/disconnect button.
class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.status,
    required this.settings,
    required this.on,
    required this.busy,
    required this.error,
    required this.onToggle,
    this.catalogRemark,
  });

  final AetherStatus status;
  final AetherSettings settings;
  final bool on;
  final bool busy;
  final String? error;
  final VoidCallback? onToggle;

  /// The selected admin config's remark, when a catalog is held.
  final String? catalogRemark;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final phase = status.phase;
    final connecting =
        status.operationBusy ||
        phase == 'starting' ||
        phase == 'probing' ||
        phase == 'rolling-back';
    final label = connecting
        ? l.stateConnecting
        : on
        ? l.stateConnected
        : phase == 'error'
        ? l.stateError
        : l.stateOff;
    final kind = connecting
        ? BgStatusKind.busy
        : on
        ? BgStatusKind.connected
        : phase == 'error'
        ? BgStatusKind.error
        : BgStatusKind.idle;
    final region = settings.psiphonRegion;
    final detail = [
      ?catalogRemark,
      psiphonRouteLabel(l, settings.route),
      if (settings.route != 'psiphon') psiphonProtocolLabel(settings.protocol),
      if (settings.route != 'warp')
        region == 'auto' || region.isEmpty
            ? l.autoSection
            : countryName(l, region),
    ].join(' · ');
    final errorText =
        error ??
        (status.errorCode.isEmpty
            ? null
            : psiphonErrorText(l, status.errorCode));
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BgRadius.lg),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: on
                          ? BgColors.statusGreen
                          : phase == 'error' && !connecting
                          ? BgColors.statusRed
                          : scheme.onSurface,
                    ),
                  ),
                ),
                BgStatusCapsule(label: label, kind: kind),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              detail,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (connecting) ...[
              const SizedBox(height: 4),
              Text(
                psiphonDetailText(l, status.detail),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (on &&
                !connecting &&
                status.actualRegion.isNotEmpty &&
                settings.route != 'warp') ...[
              const SizedBox(height: 4),
              Text(
                l.psiphonActualExit(countryName(l, status.actualRegion)),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
            if (errorText != null && !on && !connecting) ...[
              const SizedBox(height: 8),
              Text(
                errorText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: BgColors.statusRed,
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: connecting
                  ? OutlinedButton.icon(
                      onPressed: onToggle,
                      icon: const Icon(Icons.close_rounded),
                      label: Text(l.cancel),
                    )
                  : on
                  ? OutlinedButton.icon(
                      onPressed: onToggle,
                      icon: const Icon(Icons.power_settings_new_rounded),
                      label: Text(l.psiphonDisconnect),
                    )
                  : FilledButton.icon(
                      onPressed: onToggle,
                      icon: busy
                          ? const SizedBox.square(
                              dimension: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.power_settings_new_rounded),
                      label: Text(l.psiphonConnect),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The admin catalog configs as remark chips, in the protocol
/// selector's style. Remark only: a config's endpoint or link is
/// never shown, copied or shared. A config the user edited
/// carries the edited mark.
class _CatalogSelector extends StatelessWidget {
  const _CatalogSelector({
    required this.items,
    required this.selectedId,
    required this.editedIds,
    required this.enabled,
    required this.onSelected,
  });

  final List<AetherCatalogItem> items;
  final String? selectedId;
  final Set<String> editedIds;
  final bool enabled;
  final ValueChanged<AetherCatalogItem> onSelected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final item in items)
            ChoiceChip(
              key: ValueKey('aether-catalog-${item.id}'),
              avatar: editedIds.contains(item.id)
                  ? Icon(
                      Icons.edit_rounded,
                      size: 14,
                      color: item.id == selectedId
                          ? scheme.surface
                          : scheme.onSurfaceVariant,
                    )
                  : null,
              label: Text(
                editedIds.contains(item.id)
                    ? '${item.remark} · ${l.psiphonCatalogEdited}'
                    : item.remark,
              ),
              selected: item.id == selectedId,
              onSelected: enabled
                  ? (_) {
                      if (item.id != selectedId) onSelected(item);
                    }
                  : null,
              selectedColor: scheme.onSurface,
              labelStyle: theme.textTheme.labelLarge?.copyWith(
                color: item.id == selectedId
                    ? scheme.surface
                    : scheme.onSurfaceVariant,
                fontWeight: item.id == selectedId
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
              showCheckmark: false,
              side: BorderSide(color: scheme.outlineVariant),
              shape: const StadiumBorder(),
            ),
        ],
      ),
    );
  }
}

/// The route choice as one rounded track with a sliding pill: the
/// overview mode switch's pattern, in the page theme.
class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.values,
    required this.selected,
    required this.label,
    required this.icon,
    required this.onSelected,
  });

  final List<String> values;
  final String selected;
  final String Function(String) label;
  final IconData Function(String) icon;

  /// Null while a change is under way.
  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final n = values.length;
    final index = values.indexOf(selected);
    final still = MediaQuery.of(context).disableAnimations;
    Widget option(String v) {
      final chosen = v == selected;
      final color = chosen ? scheme.surface : scheme.onSurfaceVariant;
      return Semantics(
        button: true,
        selected: chosen,
        enabled: onSelected != null,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onSelected == null || chosen ? null : () => onSelected!(v),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon(v), size: 18, color: color),
                const SizedBox(width: 6),
                Text(
                  label(v),
                  maxLines: 1,
                  softWrap: false,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: color,
                    fontWeight: chosen ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // FittedBox + IntrinsicWidth, as the overview switch: every
    // mode is as wide as the widest label, and the whole track
    // shrinks to fit a narrow phone instead of truncating a label.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: AnimatedOpacity(
        opacity: onSelected == null ? 0.6 : 1,
        duration: const Duration(milliseconds: 150),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: scheme.surfaceContainerLow,
            shape: StadiumBorder(
              side: BorderSide(color: scheme.outlineVariant),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            child: IntrinsicWidth(
              child: Stack(
                children: [
                  if (index >= 0)
                    Positioned.fill(
                      child: AnimatedAlign(
                        alignment: AlignmentDirectional(
                          n == 1 ? 0 : -1 + 2 * index / (n - 1),
                          0,
                        ),
                        duration: still
                            ? Duration.zero
                            : const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        child: FractionallySizedBox(
                          widthFactor: 1 / n,
                          heightFactor: 1,
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              color: scheme.onSurface,
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Material(
                    type: MaterialType.transparency,
                    child: Row(
                      children: [
                        for (final v in values) Expanded(child: option(v)),
                      ],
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

/// The WARP protocol choices as chips; disabled on the Psiphon-only
/// route, where no WARP protocol is used.
class _ProtocolSelector extends StatelessWidget {
  const _ProtocolSelector({
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  final String selected;
  final bool enabled;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final v in psiphonProtocols)
            ChoiceChip(
              label: Text(psiphonProtocolLabel(v)),
              selected: v == selected,
              onSelected: enabled
                  ? (_) {
                      if (v != selected) onSelected(v);
                    }
                  : null,
              selectedColor: scheme.onSurface,
              labelStyle: theme.textTheme.labelLarge?.copyWith(
                color: v == selected ? scheme.surface : scheme.onSurfaceVariant,
                fontWeight: v == selected ? FontWeight.w700 : FontWeight.w500,
              ),
              showCheckmark: false,
              side: BorderSide(color: scheme.outlineVariant),
              shape: const StadiumBorder(),
            ),
        ],
      ),
    );
  }
}

/// The Psiphon exit-country list, in the Firefox server list's
/// design: Automatic first, then the locations Psiphon reported,
/// alphabetical in the app's language. The actual exit carries a
/// badge where the server list shows a delay. A selected country
/// Psiphon no longer offers stays, marked unavailable; before the
/// first connect the list is empty and says so, with the saved
/// country still selected.
class PsiphonCountryPage extends StatefulWidget {
  const PsiphonCountryPage({
    super.key,
    required this.status,
    required this.selectedRegion,
    required this.onChoose,
  });

  final AetherStatus status;

  /// `auto` or a country code, as saved.
  final String selectedRegion;

  /// Saves the choice; returns an error text, or null on success
  /// (the page then closes).
  final Future<String?> Function(String region) onChoose;

  @override
  State<PsiphonCountryPage> createState() => _PsiphonCountryPageState();
}

class _PsiphonCountryPageState extends State<PsiphonCountryPage> {
  String? _busy;

  Future<void> _choose(String region) async {
    if (_busy != null || region == widget.selectedRegion) return;
    setState(() => _busy = region);
    final error = await widget.onChoose(region);
    if (!mounted) return;
    setState(() => _busy = null);
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final selected = widget.selectedRegion.toUpperCase();
    final available = {
      for (final r in widget.status.availableRegions) r.toUpperCase(),
    };
    final actual = widget.status.actualRegion.toUpperCase();
    // The selected country stays even when Psiphon does not offer
    // it now, and the actual exit shows even if the reported list
    // somehow lacks it.
    final codes = {
      ...available,
      if (selected.length == 2) selected,
      if (actual.length == 2) actual,
    }.toList();
    codes.sort(
      (a, b) => nameSortKey(
        l.localeName,
        countryName(l, a),
      ).compareTo(nameSortKey(l.localeName, countryName(l, b))),
    );
    return ListView(
      padding: pagePadding(context),
      children: [
        PageTitle(l.psiphonCountry),
        CountrySectionHeader(title: l.autoSection),
        CountryChoiceCard(
          children: [
            CountryChoiceRow(
              leading: const CountryFlag(code: 'REC', width: 36),
              title: l.autoSection,
              subtitle: l.psiphonAutomaticHint,
              selected: selected == 'AUTO' || selected.isEmpty,
              busy: _busy == 'auto',
              onTap: () => _choose('auto'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        CountrySectionHeader(title: l.locationsSection),
        if (codes.isNotEmpty)
          CountryChoiceCard(
            children: [
              for (final code in codes)
                CountryChoiceRow(
                  key: ValueKey(code),
                  leading: CountryFlag(code: code, width: 36),
                  title: countryName(l, code),
                  subtitle: code == selected && !available.contains(code)
                      ? l.psiphonCountryUnavailable
                      : null,
                  trailing: code == actual && widget.status.connected
                      ? Pill(l.psiphonExitBadge, color: StatusColors.good)
                      : null,
                  selected: code == selected,
                  busy: _busy == code,
                  onTap: () => _choose(code),
                ),
            ],
          ),
        if (available.isEmpty) ...[
          if (codes.isNotEmpty) const SizedBox(height: 12),
          Panel(
            child: BgEmptyState(
              icon: Icons.public_rounded,
              title: l.psiphonNoCountries,
              subtitle: l.psiphonNoCountriesHint,
            ),
          ),
        ],
      ],
    );
  }
}
