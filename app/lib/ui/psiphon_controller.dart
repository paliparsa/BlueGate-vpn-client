import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/core_api.dart';
import '../core/core_controller.dart';
import '../core/engine_actions.dart';
import '../core/license.dart';
import '../core/xray_profiles.dart';
import '../l10n/app_localizations.dart';
import 'psiphon_pencil_page.dart';
import 'widgets.dart';

/// Routes in display order, as the core names them.
const psiphonRoutes = ['warp', 'warp-psiphon', 'psiphon-warp', 'psiphon'];

/// Protocols in display order, as the core names them. GOOL is the
/// classic WG-in-WG; `gool` on the wire is WG-over-MASQUE.
const psiphonProtocols = ['masque', 'wg', 'gool-classic', 'mim', 'gool'];

String psiphonRouteLabel(AppLocalizations l, String route) => switch (route) {
  'warp' => l.warp,
  'psiphon' => l.psiphonRoutePsiphon,
  'warp-psiphon' => l.psiphonRouteWarpPsiphon,
  'psiphon-warp' => l.psiphonRoutePsiphonWarp,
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
    'engine_exited' || 'bind_conflict' => l.psiphonErrorStart,
    'connection_probe_failed' || 'connection_failed' => l.psiphonErrorProbe,
    'engine_start_failed' => l.psiphonErrorStart,
    'warp_key_register_failed' ||
    'warp_key_swap_failed' => l.psiphonRenewFailed,
    'scan_timeout' ||
    'scan_not_found' ||
    'scan_save_failed' => l.psiphonScanFailed,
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
  'probing' => l.psiphonDetailProbing,
  'rolling-back' => l.psiphonDetailRollingBack,
  'cancelling' => l.psiphonDetailCancelling,
  _ => l.stateConnecting,
};

/// The one shared Psiphon state for the home capsule/boxes and the
/// Psiphon settings page (package 2, v1.80.0): status, settings,
/// busy/error, polling, catalog reconcile/selection/overrides, save,
/// renew and scan. The shell owns the single instance and passes it
/// to mobile, desktop, overview and settings, so the surfaces can
/// never disagree or poll twice.
///
/// Polling runs only while a surface that shows Psiphon state is
/// mounted (the home boxes in Psiphon mode, or the settings page):
/// those surfaces [acquire] on mount and [release] on dispose.
/// [prepareConnect] works without polling, for the power button and
/// a live engine switch onto Psiphon.
class PsiphonController extends ChangeNotifier {
  PsiphonController({required this.core, required this.store}) {
    core.addListener(_changed);
    store.addListener(_changed);
  }

  final CoreController core;
  final XrayProfileStore store;

  AetherStatus? status;

  /// The settings being saved, shown until the core answers: on
  /// success they are the saved ones, on failure the core's stored
  /// (rolled-back) ones replace them.
  AetherSettings? _saving;

  bool busy = false;

  /// The last failure in the user's words, shown on home and in the
  /// settings page until dismissed or a later action succeeds.
  String? error;
  String? actionMessage;

  Timer? _poll;
  bool _fetching = false;
  int _active = 0;
  bool _disposed = false;

  /// The words for errors raised without a caller (a catalog
  /// refresh landing while a surface is open). Active surfaces keep
  /// this current from their build.
  AppLocalizations? _l;

  /// The catalog state last reconciled with the core's settings
  /// (revision + selected id + override), and the one whose apply
  /// already failed once, so polling never retries a rollback in
  /// a loop. A connect tap forces one more attempt.
  String? _catalogKey;
  String? _catalogFailedKey;
  bool _reconciling = false;

  /// The scan (by start stamp) whose found endpoint was already
  /// recorded as the selected catalog config's override.
  int _recordedScanStartedAt = 0;

  bool get allowed => psiphonAllowed(store);
  AetherSettings? get settings => _saving ?? status?.settings;
  bool get active => _active > 0;

  /// A save/action is running here or in the core.
  bool get busyEffective => busy || (status?.busy ?? false);

  bool get aetherOn =>
      store.mode == EngineMode.aether &&
      (engineOn(core, store) || (status?.connected ?? false));

  bool get nothingOn =>
      !connectionMachine.desiredOn && !engineOn(core, store) && !aetherOn;

  void bindLocalizations(AppLocalizations l) => _l = l;

  void clearError() {
    if (error == null) return;
    error = null;
    _notify();
  }

  /// A Psiphon surface mounted: start (or keep) the one poll loop.
  void acquire() {
    _active++;
    if (_active == 1) {
      unawaited(refresh());
      _schedulePoll();
    }
  }

  /// A Psiphon surface unmounted: the last one stops polling.
  void release() {
    if (_active > 0) _active--;
    if (_active == 0) {
      _poll?.cancel();
      _poll = null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _poll?.cancel();
    core.removeListener(_changed);
    store.removeListener(_changed);
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _changed() {
    _notify();
    if (!active) return;
    // Became entitled while a surface is open: load the settings.
    if (allowed && status == null && !_fetching) unawaited(refresh());
    // A catalog refresh landed while a surface is open: reconcile
    // the selection with the core (apply, or first-time capture).
    final l = _l;
    if (l != null) {
      scheduleMicrotask(() {
        if (active && !_disposed) unawaited(reconcileCatalog(l));
      });
    }
  }

  /// Faster while a surface is open, fastest while something is
  /// connecting or switching: Psiphon can take a while to come up
  /// and the phase must move as it does. One timer, however many
  /// surfaces are mounted.
  void _schedulePoll() {
    _poll?.cancel();
    _poll = null;
    if (!active || _disposed) return;
    _poll = Timer(Duration(milliseconds: busyEffective ? 400 : 1000), () async {
      await refresh();
      _schedulePoll();
    });
  }

  Future<void> refresh() async {
    // Even after Psiphon/catalog revocation, a previously applied
    // catalog must be read once so it can be reset in the core.
    if ((!allowed && !store.aetherCatalogInitialized) ||
        _fetching ||
        _disposed) {
      return;
    }
    _fetching = true;
    try {
      final next = await core.call((api) => api.aetherStatus());
      if (_disposed) return;
      status = next;
      _recordScanFoundOverride();
      _notify();
      final l = _l;
      if (active && l != null) unawaited(reconcileCatalog(l));
    } on Object {
      // The shell shows a lost core; a passing failure keeps the
      // last status and the next poll retries.
    } finally {
      _fetching = false;
    }
  }

  /// Before the power button connects Psiphon, or a live connection
  /// switches onto it: fetch the status and reconcile the catalog
  /// selection, so an admin update that landed while no Psiphon
  /// surface was open applies before connecting, never after.
  /// Returns an error text (also kept in [error] for home to show)
  /// when connecting must not proceed, or null when it may.
  Future<String?> prepareConnect(AppLocalizations l) async {
    bindLocalizations(l);
    if (!allowed) {
      // Reset any revoked catalog settings before reporting locked.
      await refresh();
      if (status != null) await reconcileCatalog(l, force: true);
      error = l.lockedHint;
      _notify();
      return error;
    }
    await refresh();
    if (status == null) {
      error = l.psiphonErrorGeneric;
      _notify();
      return error;
    }
    final failure = await reconcileCatalog(l, force: true);
    if (failure != null) {
      error = failure;
      _notify();
      return failure;
    }
    if (error != null) {
      error = null;
      _notify();
    }
    return null;
  }

  /// Saves [next] through the core. Returns an error text, or null
  /// on success. A live Psiphon session switches with the core's
  /// rollback, so a failure leaves the previous settings running
  /// and stored.
  Future<String?> save(AppLocalizations l, AetherSettings next) async {
    bindLocalizations(l);
    if (busy) return l.psiphonErrorBusy;
    busy = true;
    _saving = next;
    error = null;
    _notify();
    _schedulePoll();
    try {
      if (store.mode == EngineMode.aether) {
        await reportConnectCurrent(core, store);
      }
      AetherStatus nextStatus;
      try {
        nextStatus = await core.call((api) => api.saveAetherSettings(next));
      } on CoreApiException catch (e) {
        // The core gates saving on connectCurrent+connectPsiphon.
        // With another engine selected whose own gate is closed,
        // connectCurrent is false even for an entitled Psiphon
        // user; selecting Psiphon (stopped) makes it true. Only
        // when nothing is connected: a live connection is never
        // moved by a settings edit.
        final nothing = !connectionMachine.desiredOn && !engineOn(core, store);
        if (!e.message.startsWith('entitlement_closed') ||
            aetherSettingsEqual(next, aetherDefaultPresetSettings()) ||
            !allowed ||
            store.mode == EngineMode.aether ||
            !nothing) {
          rethrow;
        }
        await switchEngineMode(core, store, EngineMode.aether);
        await reportConnectCurrent(core, store);
        nextStatus = await core.call((api) => api.saveAetherSettings(next));
      }
      status = nextStatus;
      _notify();
      // A live country/protocol/pencil switch runs in the core;
      // wait for its terminal state by polling (the UI stays
      // responsive and Cancel/Back can stop it), following the
      // operation deadline the core published.
      final outcome = await _waitOperation(nextStatus);
      if (outcome == null) return null;
      return psiphonErrorText(l, outcome);
    } on CoreApiException catch (e) {
      await refresh();
      return psiphonErrorText(l, e.message);
    } on EntitlementLockedException catch (e) {
      return e.licenseError == LicenseErrorKind.upgradeRequired
          ? licenseErrorText(l, e.licenseError, minAppVersion: e.minAppVersion)
          : l.lockedHint;
    } on CoreUnavailable catch (e) {
      return describeProblem(l, e);
    } finally {
      busy = false;
      _saving = null;
      _notify();
      _schedulePoll();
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
    var current = started;
    while (current.operationBusy && current.operationGeneration == gen) {
      if (DateTime.now().isAfter(deadline)) return 'connection_probe_failed';
      await Future<void>.delayed(const Duration(milliseconds: 300));
      try {
        current = await core.call((api) => api.aetherStatus());
      } on Object {
        continue; // the shell shows a lost core; keep waiting
      }
      status = current;
      _notify();
    }
    if (current.phase == 'connected' && current.errorCode.isEmpty) {
      return null;
    }
    if (current.errorCode.isNotEmpty) return current.errorCode;
    return current.phase == 'connected' ? null : 'connection_failed';
  }

  /// Cancel/Stop for a running connect or save: cancels the core
  /// operation at once (no rollback) and, for a connect, turns the
  /// engine off through the machine.
  Future<void> cancelOperation() async {
    try {
      status = await core.call((api) => api.cancelAetherOperation());
      _notify();
    } on Object {
      // Disconnect below still stops the session.
    }
    if (connectionMachine.desiredOn) {
      unawaited(setEngineOn(core, store, false));
    }
  }

  /// A user edit (route, protocol, country, pencil): saves through
  /// the core, and on success records it as the selected catalog
  /// config's override, so reselecting the config (or an admin
  /// update to its base) keeps the user's changes. A save that
  /// rolls back records nothing. The error, if any, is kept in
  /// [error] for home/settings to show and also returned.
  Future<String?> saveCatalogAware(
    AppLocalizations l,
    AetherSettings next,
  ) async {
    final failure = await save(l, next);
    if (failure == null) {
      final item = store.selectedAetherCatalogItem;
      if (item != null) {
        store.saveAetherCatalogOverride(item, next);
        store.markAetherCatalogInitialized();
        _catalogKey = _currentCatalogKey(item);
      }
      if (error != null) {
        error = null;
        _notify();
      }
    } else {
      error = failure;
      _notify();
    }
    return failure;
  }

  String _currentCatalogKey(AetherCatalogItem item) =>
      '${store.aetherCatalog?.revision}:${item.id}:'
      '${aetherCanonicalJson(store.aetherCatalogOverride(item.id) ?? const {})}';

  /// Picks a catalog config: applies its admin base plus the saved
  /// override through the core (live switch with rollback); a
  /// failed apply reverts the pick to the previous config.
  /// Returns an error text, or null on success.
  Future<String?> selectCatalogItem(
    AppLocalizations l,
    AetherCatalogItem item,
  ) async {
    bindLocalizations(l);
    if (busy || item.id == store.selectedAetherCatalogItem?.id) return null;
    final previous = store.aetherCatalogSelectedId;
    store.selectAetherCatalogItem(item.id);
    store.markAetherCatalogInitialized();
    final failure = await save(l, store.aetherCatalogEffectiveSettings(item));
    if (failure != null) {
      store.selectAetherCatalogItem(previous);
      error = failure;
      _notify();
      return failure;
    }
    _catalogKey = _currentCatalogKey(item);
    _catalogFailedKey = null;
    if (error != null) {
      error = null;
      _notify();
    }
    return null;
  }

  /// A scan found an endpoint and the core auto-saved it into the
  /// stored settings. Record it as the selected catalog config's
  /// override (once per scan), so a later reconcile — an admin base
  /// update, or the forced reconcile before connecting — keeps it
  /// instead of restoring the old endpoint. Resetting the config
  /// still returns the admin original: the override is only a diff,
  /// and once reset the core settings no longer carry the found
  /// endpoint, so this never re-records it.
  void _recordScanFoundOverride() {
    final scan = status?.actions.scan;
    final current = status?.settings;
    final item = store.selectedAetherCatalogItem;
    if (scan == null || !scan.found || current == null || item == null) {
      return;
    }
    if (scan.startedAtMs != 0 && scan.startedAtMs == _recordedScanStartedAt) {
      return;
    }
    final settings = current.protocolSettings();
    final carries = switch (current.protocol) {
      'gool-classic' || 'mim' =>
        settings['outerEndpoint'] == scan.outerEndpoint &&
            settings['innerEndpoint'] == scan.innerEndpoint,
      'gool' => settings['outerEndpoint'] == scan.outerEndpoint,
      _ => settings['endpoint'] == scan.endpoint,
    };
    if (!carries) return;
    _recordedScanStartedAt = scan.startedAtMs;
    final effective = store.aetherCatalogEffectiveSettings(item);
    if (!aetherSettingsEqual(effective, current)) {
      store.saveAetherCatalogOverride(item, current);
      store.markAetherCatalogInitialized();
      _catalogKey = _currentCatalogKey(item);
    }
  }

  /// Brings the core's settings in line with the selected catalog
  /// config when the catalog or selection moved: first delivery, an
  /// admin update, a deleted pick falling back. The very first
  /// time, settings the user customized before any catalog existed
  /// are captured as the default config's override instead of being
  /// overwritten; an untouched preset simply takes the admin base.
  /// An empty/untrusted catalog reconciles nothing: current
  /// settings stay, no selector shows.
  Future<String?> reconcileCatalog(
    AppLocalizations l, {
    bool force = false,
  }) async {
    bindLocalizations(l);
    final item = store.selectedAetherCatalogItem;
    final current = settings;
    if (current == null || busy || _reconciling) return null;
    if (item == null) {
      // Security package 1: catalog revoked/expired, license
      // switched, or admin catalog emptied. If catalog settings
      // were applied to the core, restore the hidden preset so a
      // later Psiphon connect cannot reuse the old catalog config.
      if (!store.aetherCatalogInitialized) return null;
      final preset = aetherDefaultPresetSettings();
      if (aetherSettingsEqual(preset, current)) {
        _catalogKey = null;
        _catalogFailedKey = null;
        store.clearAetherCatalogInitialized();
        return null;
      }
      _reconciling = true;
      try {
        final failure = await save(l, preset);
        if (failure == null) {
          _catalogKey = null;
          _catalogFailedKey = null;
          store.clearAetherCatalogInitialized();
        } else {
          error = failure;
          _notify();
        }
        return failure;
      } finally {
        _reconciling = false;
      }
    }
    final key = _currentCatalogKey(item);
    if (!force && (key == _catalogKey || key == _catalogFailedKey)) {
      return null;
    }
    final effective = store.aetherCatalogEffectiveSettings(item);
    if (aetherSettingsEqual(effective, current)) {
      _catalogKey = key;
      store.markAetherCatalogInitialized();
      return null;
    }
    _reconciling = true;
    try {
      if (!store.aetherCatalogInitialized &&
          !aetherSettingsEqual(current, aetherDefaultPresetSettings())) {
        store.saveAetherCatalogOverride(item, current);
        store.markAetherCatalogInitialized();
        _catalogKey = _currentCatalogKey(item);
        return null;
      }
      final failure = await save(l, effective);
      if (failure == null) {
        _catalogKey = key;
        _catalogFailedKey = null;
        store.markAetherCatalogInitialized();
      } else {
        _catalogFailedKey = key;
        error = failure;
        _notify();
      }
      return failure;
    } finally {
      _reconciling = false;
    }
  }

  /// The pencil page's save: the same core save as the settings
  /// page's own controls, with whether a live session was switched
  /// (and probed, or rolled back) so the page can say so honestly.
  Future<PsiphonPencilSaveOutcome> savePencil(
    AppLocalizations l,
    AetherSettings next,
  ) async {
    final live = aetherOn;
    final failure = await saveCatalogAware(l, next);
    return PsiphonPencilSaveOutcome(error: failure, live: live);
  }

  Future<void> _ensureAetherStopped() async {
    if (store.mode != EngineMode.aether) {
      await switchEngineMode(core, store, EngineMode.aether);
    }
    await reportConnectCurrent(core, store);
  }

  /// One disconnected-only action (renew/scan/apply) through the
  /// core. Returns an error text, or null on success.
  Future<String?> _runAction(
    AppLocalizations l,
    Future<AetherStatus> Function(CoreApi api) action, {
    String? doneMessage,
    bool allowConnected = false,
  }) async {
    bindLocalizations(l);
    if (busy) return l.psiphonErrorBusy;
    if (!nothingOn && !allowConnected) {
      return l.psiphonActionsDisconnectedOnly;
    }
    busy = true;
    error = null;
    actionMessage = null;
    _notify();
    _schedulePoll();
    try {
      if (!allowConnected) await _ensureAetherStopped();
      status = await core.call(action);
      actionMessage = doneMessage;
      _notify();
      return null;
    } on CoreApiException catch (e) {
      return psiphonErrorText(l, e.message);
    } on EntitlementLockedException catch (e) {
      return e.licenseError == LicenseErrorKind.upgradeRequired
          ? licenseErrorText(l, e.licenseError, minAppVersion: e.minAppVersion)
          : l.lockedHint;
    } on CoreUnavailable catch (e) {
      return describeProblem(l, e);
    } finally {
      busy = false;
      _notify();
      _schedulePoll();
      unawaited(refresh());
    }
  }

  /// Renews the WARP key (the settings page confirms first). The
  /// core runs renewal in the background; this waits for its
  /// terminal state. Returns an error text, or null on success.
  Future<String?> renewKey(AppLocalizations l) async {
    final failure = await _runAction(
      l,
      (api) => api.renewWarpKey(confirm: true),
      doneMessage: l.psiphonRenewDone,
    );
    if (failure != null) {
      error = failure;
      _notify();
      return failure;
    }
    final deadline = DateTime.now().add(const Duration(minutes: 4));
    while (!_disposed &&
        (status?.actions.renewWarpKey.busy ?? false) &&
        DateTime.now().isBefore(deadline)) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      await refresh();
    }
    final renew = status?.actions.renewWarpKey;
    if (renew?.state == 'error' || renew?.state == 'cancelled') {
      error = l.psiphonRenewFailed;
      _notify();
      return error;
    }
    return null;
  }

  /// Starts the one pinned scan run. The core auto-saves a found
  /// endpoint; [refresh] records it as the catalog override.
  Future<String?> startScan(AppLocalizations l) async {
    final failure = await _runAction(
      l,
      (api) => api.scanEndpoints(settings: settings),
    );
    if (failure != null) {
      error = failure;
      _notify();
    }
    return failure;
  }

  Future<String?> cancelScan(AppLocalizations l) async {
    final failure = await _runAction(
      l,
      (api) => api.cancelAetherScan(),
      allowConnected: true,
    );
    if (failure != null) {
      error = failure;
      _notify();
    }
    return failure;
  }
}
