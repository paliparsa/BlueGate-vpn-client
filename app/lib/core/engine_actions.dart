import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'android_core.dart';
import 'connection.dart';
import 'core_api.dart';
import 'core_controller.dart';
import 'decoy222.dart';
import 'license.dart';
import 'models.dart';
import 'xray_android.dart';
import 'xray_profiles.dart';

export 'connection.dart';

/// Driving the two engines from the UI: the home power button and the
/// Mozilla/BlueGate mode switch, on the computer (through the core's
/// API) and on Android (through the VPN service's channel).

/// Whether the connection is on in the store's current mode.
bool engineOn(CoreController core, XrayProfileStore store) {
  if (store.mode == EngineMode.mozilla) return core.status?.proxyOn ?? false;
  if (store.mode == EngineMode.aether) {
    // Aether runs in the core on every platform (like Mozilla), so
    // the core status names it; a proxy still on the previous engine
    // is not Psiphon connected.
    final status = core.status;
    // Probing/rolling-back is not connected: only a passed session
    // probe counts (an old core without the phase falls back).
    final phase = status?.aetherPhase ?? '';
    return (status?.proxyOn ?? false) &&
        (status?.engine.isAether ?? false) &&
        (phase.isEmpty || phase == 'connected');
  }
  if (Platform.isAndroid) return store.xrayOn && store.xrayProbed;
  final status = core.status;
  return (status?.proxyOn ?? false) && (status?.engine.isXray ?? false);
}

/// The single connection phase for every surface. While an
/// operation settles the machine owns it; when idle, the observed
/// engine state reconciles it (reopening the app, returning from
/// the background, a connection started outside this tap).
DateTime? _desktopConnectingSince;

ConnectionPhase connectionPhase(
  CoreController core,
  XrayProfileStore store, {
  DateTime? now,
}) {
  if (connectionMachine.busy) return connectionMachine.phase;
  if (Platform.isAndroid &&
      store.mode == EngineMode.xray &&
      store.xrayOn &&
      !store.xrayProbed) {
    return ConnectionPhase.connecting;
  }
  final on = engineOn(core, store);
  final status = core.status;
  // Desktop: "connected" needs the applied identity, a passed probe
  // (Xray), and the chosen system proxy/TUN really in place. Running
  // alone used to claim connected while apps went direct.
  final desktopReady =
      Platform.isAndroid ||
      status == null ||
      (!status.systemProxySet && !status.tunMode) ||
      status.computerUsesVpn;
  final xrayReady =
      store.mode != EngineMode.xray ||
      Platform.isAndroid ||
      ((status?.engine.running ?? false) &&
          (status?.engine.probeOk ?? false) &&
          status!.engine.appliedIdentity.isNotEmpty &&
          status.engine.appliedIdentity == status.engine.desiredIdentity);
  // Aether is applied when the core's running engine is the desired
  // aether identity; the session probe happens inside the core
  // before that engine exists, so identity alone proves it.
  final aetherReady =
      store.mode != EngineMode.aether ||
      ((status?.engine.isAether ?? false) &&
          status!.engine.appliedIdentity.isNotEmpty &&
          status.engine.appliedIdentity == status.engine.desiredIdentity &&
          (status.aetherPhase.isEmpty || status.aetherPhase == 'connected'));
  if ((on || (status?.proxyOn ?? false)) &&
      !Platform.isAndroid &&
      (!desktopReady || !xrayReady || !aetherReady) &&
      (status?.proxyOn ?? false)) {
    // Desktop core accepted the power-on but Xray is not up yet.
    // Bounded: an engine that never comes up must not leave the
    // phase "connecting" forever (audit minor 4); after the bound
    // it settles disconnected and a tap can try again. If the
    // engine does come up later, the running branch below
    // reconciles back to connected.
    final at = now ?? DateTime.now();
    _desktopConnectingSince ??= at;
    // Psiphon may legitimately take minutes to come up (its ready
    // timeout is 180s); the other engines settle far sooner.
    final deadlineMs = status?.aetherDeadlineAtMs ?? 0;
    final bound = store.mode == EngineMode.aether && deadlineMs > 0
        ? Duration(
            milliseconds:
                deadlineMs -
                _desktopConnectingSince!.millisecondsSinceEpoch +
                30000,
          )
        : store.mode == EngineMode.aether
        ? const Duration(seconds: 330)
        : const Duration(seconds: 40);
    if (at.difference(_desktopConnectingSince!) > bound) {
      connectionMachine.observe(false);
      return ConnectionPhase.disconnected;
    }
    return ConnectionPhase.connecting;
  }
  _desktopConnectingSince = null;
  connectionMachine.observe(on);
  return connectionMachine.phase;
}

/// The BlueGate engine's state for status surfaces, on every
/// platform, derived from the one phase so the capsule, the home
/// headline and the power button can never disagree.
({bool on, bool connecting, bool disconnecting}) xrayEngineState(
  CoreController core,
  XrayProfileStore store,
) {
  final phase = connectionPhase(core, store);
  return (
    on:
        phase == ConnectionPhase.connected ||
        phase == ConnectionPhase.connecting,
    connecting: phase == ConnectionPhase.connecting,
    disconnecting: phase == ConnectionPhase.disconnecting,
  );
}

/// A running Aether connect wait that a disconnect/mode switch can
/// cancel at once instead of queueing behind minutes of probing.
class _AetherWait {
  bool cancelled = false;
}

_AetherWait? _aetherWait;

/// Cancels a probing Aether connect now: the Dart wait ends, the
/// core operation is cancelled (no rollback), and the proxy is
/// turned off. Fire-and-forget; the queued machine operation then
/// settles the final state.
void _cancelAetherConnect(CoreController core) {
  _aetherWait?.cancelled = true;
  unawaited(() async {
    try {
      await core.call((api) => api.cancelAetherOperation());
    } on Object {
      // The power-off below still stops the session.
    }
    try {
      await core.call((api) => api.setPower(false));
    } on Object {
      // The queued disconnect retries through the machine.
    }
  }());
}

/// Turns the current mode's engine on or off through the shared
/// state machine. Repeated identical taps coalesce into the one
/// running operation; only the latest queued intent runs next, so
/// tapping again while connecting never queues a flap. Throws with
/// a readable message when it cannot (no profile chosen, VPN not
/// allowed, the core refused the link, the engine never came up).
Future<void> setEngineOn(
  CoreController core,
  XrayProfileStore store,
  bool on, {
  bool restart = false,
  String? key,
}) {
  final phase = connectionPhase(core, store);
  if (!on && connectionMachine.busy && store.mode == EngineMode.aether) {
    // Disconnect during a Psiphon/WG connect cancels the probe at
    // once; it must not queue behind the whole candidate+rollback.
    _cancelAetherConnect(core);
  }
  if (!restart && !connectionMachine.busy) {
    if (on && phase == ConnectionPhase.connected) return Future.value();
    if (!on && phase == ConnectionPhase.disconnected) {
      return Future.value();
    }
  }
  return connectionMachine.run(
    key ?? (restart ? 'restart:${store.selected?.id}' : 'power:$on'),
    on,
    () => _setEngineOnNow(core, store, on),
  );
}

/// The power tap: inverts where the connection is headed, not a
/// possibly stale observed state, so a second tap while connecting
/// disconnects exactly once instead of queueing another connect.
Future<void> toggleEngine(CoreController core, XrayProfileStore store) {
  connectionPhase(core, store);
  return setEngineOn(core, store, !connectionMachine.desiredOn);
}

/// The one entitlement gate for connecting in [mode] (audit
/// package 1): the power button and a mode switch that moves a
/// live connection both pass through here, so switching engines
/// can never carry a connection somewhere the user has no access
/// to. Turning off never calls this.
/// Whether Psiphon may connect at all: an active license whose
/// entitlements open connectPsiphon. This is also what the core
/// checks as connectCurrent+connectPsiphon once Psiphon is the
/// selected engine (EntitlementSync reports connectCurrent from
/// this gate), so the app and the core can never disagree.
bool psiphonAllowed(XrayProfileStore store) =>
    store.hasLicense &&
    store.licenseActive &&
    store.can(Entitlement.connectPsiphon);

EntitlementLockedException _locked(
  XrayProfileStore store,
  Entitlement entitlement,
) => EntitlementLockedException(
  entitlement,
  licenseError: store.upgradeRequired ? LicenseErrorKind.upgradeRequired : null,
  minAppVersion: store.upgradeRequired ? store.licenseUpgradeMinVersion : null,
);

void checkConnectGate(XrayProfileStore store, EngineMode mode) {
  if (mode == EngineMode.aether) {
    if (!psiphonAllowed(store)) {
      throw _locked(store, Entitlement.connectPsiphon);
    }
    return;
  }
  if (mode == EngineMode.mozilla) {
    if (!store.canMozilla) {
      throw _locked(store, Entitlement.connectMozilla);
    }
    return;
  }
  final selected = store.selected;
  if (store.isSubscriptionDisabled(selected?.subscriptionId)) {
    throw const CoreApiException(0, 'This subscription is disabled.');
  }
  final gate =
      selected?.subscriptionId == XrayProfileStore.licenseSubscriptionId
      ? Entitlement.connectBlueGate
      : Entitlement.connectPersonal;
  if (!store.can(gate)) throw _locked(store, gate);
  final members = <XrayProfile>[
    ?selected,
    ...?store.activePolicyGroup?.members,
    ...?store.activeChain,
  ];
  final hasWireGuard = members.any((p) => p.protocol == 'wireguard');
  if (hasWireGuard && !store.can(Entitlement.wireGuard)) {
    throw _locked(store, Entitlement.wireGuard);
  }
  final grouped =
      store.selectedChainId != null ||
      (store.selectedGroupId != null &&
          store.selectedGroupId != XrayProfileStore.licensePolicyGroupId);
  if (grouped && !store.can(Entitlement.groupsChains)) {
    throw _locked(store, Entitlement.groupsChains);
  }
}

/// Whether the connection that is actually running may stay up.
/// Desktop status names the applied engine; Android's Xray state is
/// separate from the Mozilla core status.
bool currentConnectionAllowed(CoreController core, XrayProfileStore store) {
  try {
    final engine = core.status?.engine;
    final mode = Platform.isAndroid && store.xrayOn
        ? EngineMode.xray
        : (engine?.isAether ?? false) && (core.status?.proxyOn ?? false)
        ? EngineMode.aether
        : !Platform.isAndroid && (engine?.isXray ?? false)
        ? EngineMode.xray
        : EngineMode.mozilla;
    checkConnectGate(store, mode);
    // Recheck the exact feature a live connection is using:
    // revoking Decoy or the catalog must not leave that variant /
    // catalog config carrying traffic under a broader gate.
    if (mode == EngineMode.xray && store.decoy222Active && !store.canDecoy) {
      return false;
    }
    if (mode == EngineMode.aether &&
        store.aetherCatalogInitialized &&
        store.selectedAetherCatalogItem == null) {
      return false;
    }
    return true;
  } on Object {
    return false;
  }
}

bool _connectionRunning(CoreController core, XrayProfileStore store) =>
    store.xrayOn ||
    (core.status?.proxyOn ?? false) ||
    (core.status?.systemProxySet ?? false) ||
    (core.status?.tunMode ?? false);

/// Security package 1: entitlement loss is an enforcement event, not
/// just a locked card. Stop whichever engine is running, remove the
/// system proxy/TUN selection, and clear a retained license link.
/// Personal data and Mozilla accounts are preserved, but neither
/// engine may keep carrying traffic without its gate.
Future<bool> enforceEntitlements(
  CoreController core,
  XrayProfileStore store,
) async {
  if (currentConnectionAllowed(core, store)) return false;
  final running = _connectionRunning(core, store);
  final clearLicenseLink =
      !store.can(Entitlement.connectBlueGate) &&
      (store.selected?.subscriptionId ==
              XrayProfileStore.licenseSubscriptionId ||
          !store.licenseActive ||
          !store.hasLicense);
  if (!running && !clearLicenseLink) return false;
  if (Platform.isAndroid) {
    await XrayAndroid.stop();
    try {
      await core.setOn(false);
    } on Object {
      // Xray stop already ended the Android VPN service; a Mozilla
      // core that is not answering cannot be left as a success path
      // because the native gate is closed by EntitlementSync.
    }
  } else {
    try {
      await core.setOn(false);
    } on Object {
      // Keep clearing the retained link below; the watcher retries
      // while status still reports a running connection.
    }
    if (running) {
      try {
        await core.setSystemProxy('clear');
      } on Object {
        // Best effort; watcher retries while running.
      }
    }
    if (clearLicenseLink) {
      try {
        await core.call(
          (api) => api.setEngine(
            'mozilla',
            link: '-',
            options: {'policy_links': <String>[], 'chain_links': <String>[]},
          ),
        );
      } on Object {
        // Best effort; watcher retries while running.
      }
    }
  }
  await core.refresh();
  return true;
}

/// Watches entitlement and connection state for the app's lifetime,
/// including tray/background. A timer at the signed validity end
/// forces a shop refresh and then enforcement, so expiry does not
/// wait for a page open or the six-hour config refresh.
class EntitlementEnforcer {
  EntitlementEnforcer(this.core, this.store);

  final CoreController core;
  final XrayProfileStore store;
  Timer? _expiry;
  int _scheduledFor = 0;
  bool _running = false;
  bool _retryScheduled = false;
  DateTime? _lastAttempt;

  void start() {
    core.addListener(_check);
    store.addListener(_check);
    _check();
  }

  void _check() {
    _scheduleExpiry();
    if (_running || currentConnectionAllowed(core, store)) return;
    if (!_connectionRunning(core, store) &&
        store.can(Entitlement.connectBlueGate)) {
      return;
    }
    final now = DateTime.now();
    if (_lastAttempt != null &&
        now.difference(_lastAttempt!) < const Duration(seconds: 5)) {
      // Throttled, not dropped: a cutoff learned inside the window
      // (revoked/upgrade) must still disconnect without waiting
      // for some unrelated state change.
      if (!_retryScheduled) {
        _retryScheduled = true;
        Timer(const Duration(seconds: 5), () {
          _retryScheduled = false;
          _check();
        });
      }
      return;
    }
    _lastAttempt = now;
    _running = true;
    unawaited(
      enforceEntitlements(core, store).catchError((_) => false).whenComplete(
        () {
          _running = false;
          if (_connectionRunning(core, store) &&
              !currentConnectionAllowed(core, store)) {
            Timer(const Duration(seconds: 5), _check);
          }
        },
      ),
    );
  }

  void _scheduleExpiry() {
    final until = store.webEntitlements.validUntil;
    if (until == _scheduledFor) return;
    _scheduledFor = until;
    _expiry?.cancel();
    if (until <= 0) return;
    var wait = DateTime.fromMillisecondsSinceEpoch(until)
        .difference(DateTime.now());
    if (wait.isNegative) {
      // Already past: retry at most every 30s (or the refresh
      // backoff), never in a tight loop against the shop.
      wait = const Duration(seconds: 30);
      final notBefore = store.licenseRefreshNotBefore;
      if (notBefore != null) {
        final backoff = notBefore.difference(DateTime.now());
        if (backoff > wait) wait = backoff;
      }
    }
    _expiry = Timer(wait, () async {
      await refreshEntitlements(store, force: true);
      _scheduledFor = 0;
      _check();
    });
  }
}

/// Reports the entitlement gate to the core now, with connectCurrent
/// resolved for the store's selected engine. EntitlementSync does
/// this on every change, but asynchronously: a Psiphon connect right
/// after a mode switch must not race it and meet a core that still
/// thinks the previous engine's gate is the current one.
Future<void> reportConnectCurrent(
  CoreController core,
  XrayProfileStore store,
) async {
  var connectCurrent = false;
  try {
    checkConnectGate(store, store.mode);
    connectCurrent = true;
  } on Object {
    connectCurrent = false;
  }
  final base = store.webEntitlements;
  await core.call(
    (api) => api.reportEntitlements({
      ...base.open,
      'connectCurrent': connectCurrent,
    }, base.validUntil),
  );
}

/// The Decoy222 variant to try for [profile], or null for a normal
/// connect: single selected eligible license config only (never a
/// policy group or chain), switched on, on a supported platform.
/// An unsupported platform connects normally with a notice, never
/// silently pretending the decoy is on.
String? _decoyVariant(XrayProfileStore store, XrayProfile profile) {
  if (!store.decoy222Enabled(profile)) return null;
  if (store.activePolicyGroup != null || store.activeChain != null) {
    return null;
  }
  final platform = currentDecoy222Platform();
  if (!platform.supported) {
    store.noteDecoy222State(active: false, notice: 'unsupported');
    return null;
  }
  return store.decoy222VariantFor(profile);
}

Future<void> _warnWindowsAdmin(XrayProfileStore store) async {
  if (!Platform.isWindows) return;
  final admin = await windowsIsAdmin();
  if (admin != true) {
    store.noteDecoy222State(notice: 'windows-admin');
  }
}

/// One Android Xray connect attempt with [link]; throws on failure
/// after stopping whatever started, so a fallback attempt begins
/// from a fully stopped, fail-closed state.
Future<void> _androidAttempt(
  XrayProfileStore store,
  String link,
  String optionsJson,
) async {
  if (store.xrayOn) {
    await XrayAndroid.stop();
    if (!await store.settleAndroidState(false)) {
      throw const CoreApiException(
        0,
        'Could not stop the previous connection. Please try again.',
      );
    }
  }
  final error = await XrayAndroid.start(link, options: optionsJson);
  if (error != null) {
    await XrayAndroid.stop();
    await store.settleAndroidState(false);
  }
  if (error == 'vpn_denied') {
    throw const VpnNotAllowed();
  } else if (error != null) {
    throw CoreApiException(0, error);
  }
  if (!await store.settleAndroidState(true)) {
    await XrayAndroid.stop();
    await store.settleAndroidState(false);
    throw const CoreApiException(
      0,
      'Connection failed: the engine did not start. Please try again.',
    );
  }
}

/// One desktop Xray connect attempt; on failure the proxy is turned
/// off before throwing, so traffic never goes direct between the
/// Decoy222 attempt and its one normal-config fallback.
Future<void> _desktopAttempt(
  CoreController core,
  XrayProfileStore store,
  String link,
  Map<String, Object?> options,
) async {
  if (engineOn(core, store)) await core.setOn(false);
  try {
    final desired = await core.call(
      (api) => api.setEngine('xray', link: link, options: options),
    );
    await core.setOn(true);
    if (!await _waitEngineApplied(core, desired, requireRunning: true)) {
      throw const CoreApiException(
        0,
        'Connection failed: the selected config did not start. '
        'Please try again.',
      );
    }
  } on Object {
    try {
      await core.setOn(false);
    } on Object {
      // The fallback/disconnect path retries turning it off.
    }
    rethrow;
  }
}

Future<void> _setEngineOnNow(
  CoreController core,
  XrayProfileStore store,
  bool on,
) async {
  if (on) checkConnectGate(store, store.mode);
  if (store.mode == EngineMode.aether) {
    if (!on) {
      await core.setOn(false);
      return;
    }
    await reportConnectCurrent(core, store);
    // A running proxy on another engine (or a restart) stops first,
    // so the new engine is what actually connects.
    if (core.status?.proxyOn ?? false) await core.setOn(false);
    final desired = await core.call((api) => api.setEngine('aether'));
    if (Platform.isAndroid) {
      // The VPN service gates and remembers the engine by name, so
      // tile/widget reconnect and native expiry speak Psiphon too.
      await AndroidCore.setOn(true, engine: 'aether');
    } else {
      await core.setOn(true);
    }
    final wait = _AetherWait();
    _aetherWait = wait;
    final applied = await _waitEngineApplied(
      core,
      desired,
      requireRunning: false,
      longWait: true,
      cancelWait: wait,
    );
    if (identical(_aetherWait, wait)) _aetherWait = null;
    if (!applied) {
      throw const CoreApiException(
        0,
        'Connection failed: the selected engine did not start. '
        'Please try again.',
      );
    }
    return;
  }
  if (store.mode == EngineMode.mozilla) {
    if (on && Platform.isAndroid) {
      // Name Mozilla in the core and in the VPN service: either one
      // still holding Psiphon would restart it instead.
      final desired = await core.call((api) => api.setEngine('mozilla'));
      await AndroidCore.setOn(true, engine: 'mozilla');
      if (!await _waitEngineApplied(core, desired, requireRunning: false)) {
        throw const CoreApiException(
          0,
          'Connection failed: the selected engine did not start. '
          'Please try again.',
        );
      }
      return;
    }
    if (on && !Platform.isAndroid) {
      // A stopped mode switch only changed the app's mode; the core
      // may still hold Xray. Name Mozilla and prove it applied.
      final desired = await core.call((api) => api.setEngine('mozilla'));
      await core.setOn(true);
      if (!await _waitEngineApplied(core, desired, requireRunning: false)) {
        throw const CoreApiException(
          0,
          'Connection failed: the selected engine did not start. '
          'Please try again.',
        );
      }
      return;
    }
    await core.setOn(on);
    return;
  }
  final profile = store.selected;
  if (on && profile == null) {
    throw const CoreApiException(0, 'no-profile');
  }
  if (!on) {
    store.noteDecoy222State(active: false, fellBack: false, notice: '');
    if (Platform.isAndroid) {
      await XrayAndroid.stop();
      if (!await store.settleAndroidState(false)) {
        throw const CoreApiException(
          0,
          'Disconnect failed: the engine did not stop. Please try again.',
        );
      }
    } else {
      await core.setOn(false);
    }
    return;
  }
  final variant = _decoyVariant(store, profile!);
  if (variant != null) await _warnWindowsAdmin(store);
  // Decoy222 first when switched on, then exactly one fallback to
  // the original normal config. Never a direct no-VPN connection.
  final attempts = <({String link, bool decoy})>[
    if (variant != null) (link: variant, decoy: true),
    (link: profile.link, decoy: false),
  ];
  Object? lastError;
  for (var i = 0; i < attempts.length; i++) {
    final attempt = attempts[i];
    try {
      if (Platform.isAndroid) {
        await _androidAttempt(
          store,
          attempt.link,
          jsonEncode(store.engineOptionsFor(decoy: attempt.decoy)),
        );
      } else {
        await _desktopAttempt(
          core,
          store,
          attempt.link,
          store.engineOptionsFor(decoy: attempt.decoy),
        );
      }
      store.noteDecoy222State(
        active: attempt.decoy,
        fellBack: variant != null && !attempt.decoy,
        notice: variant != null && !attempt.decoy
            ? 'fallback'
            : store.decoy222Notice,
      );
      return;
    } on Object catch (e) {
      lastError = e;
      if (attempt.decoy) {
        store.noteDecoy222State(active: false, notice: 'fallback');
      }
      // A denied VPN permission will not heal on the fallback.
      if (e is VpnNotAllowed) rethrow;
    }
  }
  store.noteDecoy222State(active: false, fellBack: false);
  throw lastError ?? const CoreApiException(0, 'Connection failed.');
}

/// Waits until the core reports the desired engine identity applied
/// (and, for Xray, running; for Aether, the session probe passed).
/// False on timeout/cancel/failure: the caller fails clearly
/// instead of showing connected on whatever engine happens to be
/// up. The Aether wait follows the operation deadline the core
/// publishes (candidate + rollback caps + cleanup), never a fixed
/// shorter guess, and fails fast when the session errors.
Future<bool> _waitEngineApplied(
  CoreController core,
  XrayEngineInfo desired, {
  required bool requireRunning,
  bool longWait = false,
  _AetherWait? cancelWait,
}) async {
  final started = DateTime.now();
  var bound = longWait
      ? const Duration(seconds: 330)
      : requireRunning
      ? const Duration(seconds: 35)
      : const Duration(seconds: 15);
  while (true) {
    if (cancelWait?.cancelled ?? false) return false;
    await core.refresh();
    final status = core.status;
    final engine = status?.engine;
    if (longWait && (status?.aetherDeadlineAtMs ?? 0) > 0) {
      // Coordinated deadline + grace for the terminal publish.
      final until = DateTime.fromMillisecondsSinceEpoch(
        status!.aetherDeadlineAtMs,
      ).add(const Duration(seconds: 30));
      final remaining = until.difference(started);
      if (remaining > bound) bound = remaining;
    }
    if (requireRunning && (engine?.probeError.isNotEmpty ?? false)) {
      throw CoreApiException(
        0,
        'Connection failed: ${engine!.probeError}. Please try another config.',
      );
    }
    final aetherConnected =
        !longWait ||
        (status?.aetherPhase.isEmpty ?? true) ||
        status?.aetherPhase == 'connected';
    if ((status?.proxyOn ?? false) &&
        engine != null &&
        engine.mode == desired.mode &&
        engine.appliedMatches(desired) &&
        aetherConnected &&
        (!requireRunning || (engine.running && engine.probeOk))) {
      return true;
    }
    // Fail fast: the desired engine was applied and the core/session
    // already gave up (probe failed, cancelled, engine died).
    if (longWait &&
        engine != null &&
        engine.mode == desired.mode &&
        engine.appliedMatches(desired) &&
        (status?.state.phase == Phase.error ||
            status?.aetherPhase == 'error' ||
            (status?.aetherPhase == 'stopped' &&
                (status?.aetherErrorCode.isNotEmpty ?? false)) ||
            (status?.connectFailure.isNotEmpty ?? false))) {
      return false;
    }
    if (DateTime.now().difference(started) >= bound) return false;
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}

/// Switches the mode through the same state machine, so it can
/// never race a power tap or a config switch. A running (or
/// connecting) connection moves to the other engine; a stopped one
/// only changes which engine the power button drives.
Future<void> switchEngineMode(
  CoreController core,
  XrayProfileStore store,
  EngineMode next,
) {
  if (store.mode == next) return Future.value();
  connectionPhase(core, store);
  if (connectionMachine.busy &&
      store.mode == EngineMode.aether &&
      next != EngineMode.aether) {
    _cancelAetherConnect(core);
  }
  final wasOn = connectionMachine.desiredOn;
  return connectionMachine.run('mode:${next.name}', wasOn, () async {
    await _switchEngineModeNow(core, store, next, wasOn: wasOn);
  });
}

Future<void> _switchEngineModeNow(
  CoreController core,
  XrayProfileStore store,
  EngineMode next, {
  required bool wasOn,
}) async {
  if (store.mode == next) return;
  final previous = store.mode;
  if (next == EngineMode.xray && store.selected == null) {
    throw const CoreApiException(0, 'no-profile');
  }
  // Moving a live connection needs access to the destination
  // engine, exactly like pressing power there (audit necessary 1).
  if (wasOn) checkConnectGate(store, next);
  // The mode changes first, so the switch the user tapped moves at
  // once even while the connection is still moving; a failure
  // rolls it back instead of leaving the UI in the new mode with
  // the connection (or its error) in the old one (important 1).
  store.setMode(next);
  try {
    if (Platform.isAndroid) {
      if (wasOn && previous == EngineMode.xray) {
        await XrayAndroid.stop();
        if (!await store.settleAndroidState(false)) {
          throw const CoreApiException(
            0,
            'Could not stop the previous connection. Please try again.',
          );
        }
      } else if (wasOn) {
        await core.setOn(false);
      }
      // Already inside the machine's operation: run the transition
      // directly instead of queueing behind ourselves.
      if (wasOn) await _setEngineOnNow(core, store, true);
      return;
    }
    // Desktop, stopped: only the mode choice changes. The core is
    // told the engine on the next connect, so a core that is still
    // starting cannot fail (or half-apply) a plain mode switch.
    if (!wasOn) return;
    // The computer's core keeps the engine in its config: tell it, and a
    // running proxy restarts on the other engine by itself. Wait for
    // the applied identity to prove the other engine is what runs;
    // a bare refresh used to report connected on the old engine.
    if (next == EngineMode.xray) {
      // Through the same Decoy222/fallback-aware connect path as
      // the power button, from a fully stopped proxy.
      await core.setOn(false);
      await _setEngineOnNow(core, store, true);
      return;
    }
    if (next == EngineMode.aether) await reportConnectCurrent(core, store);
    final desired = switch (next) {
      EngineMode.xray => throw StateError('unreachable'),
      EngineMode.aether => await core.call((api) => api.setEngine('aether')),
      EngineMode.mozilla => await core.call((api) => api.setEngine('mozilla')),
    };
    final wait = next == EngineMode.aether ? _AetherWait() : null;
    if (wait != null) _aetherWait = wait;
    final applied = await _waitEngineApplied(
      core,
      desired,
      requireRunning: next == EngineMode.xray,
      longWait: next == EngineMode.aether,
      cancelWait: wait,
    );
    if (identical(_aetherWait, wait)) _aetherWait = null;
    if (!applied) {
      throw const CoreApiException(
        0,
        'Connection failed: the selected engine did not start. '
        'Please try again.',
      );
    }
  } on Exception {
    store.setMode(previous);
    rethrow;
  }
}

/// Applies a newly selected profile to a running (or still
/// connecting) BlueGate connection, as a restart through the
/// machine: picking a config mid-connect lands on the new config
/// instead of being dropped because the engine was not "on" yet.
Future<void> applySelectedProfile(
  CoreController core,
  XrayProfileStore store,
) async {
  if (store.mode != EngineMode.xray) return;
  connectionPhase(core, store);
  if (!connectionMachine.desiredOn) return;
  await setEngineOn(core, store, true, restart: true);
}

/// Re-applies the Xray settings to a running BlueGate connection
/// (routing/DNS/sniffing/mux changed in the profiles page).
Future<void> applyXraySettings(
  CoreController core,
  XrayProfileStore store,
) async {
  if (store.mode != EngineMode.xray) return;
  connectionPhase(core, store);
  if (!connectionMachine.desiredOn) return;
  await setEngineOn(core, store, true, restart: true, key: 'restart:settings');
}

/// What a live BlueGate connection is actually running: the
/// selected link plus the active group/chain members. Compared
/// before/after a delete or subscription update so the engine is
/// re-applied exactly when what it runs changed — never left on a
/// deleted config, never restarted for an unrelated change
/// (audit necessary 2, important 2).
String selectionSignature(XrayProfileStore store) => [
  store.selected?.link ?? '',
  if (store.activeChain != null)
    for (final p in store.activeChain!) 'chain:${p.link}',
  if (store.activeChain == null && store.activePolicyGroup != null)
    for (final p in store.activePolicyGroup!.members) 'group:${p.link}',
].join('\n');

/// Re-applies (or stops) a live connection when [before] no
/// longer matches what is selected now.
Future<void> reapplyIfSelectionChanged(
  CoreController core,
  XrayProfileStore store,
  String before,
) async {
  if (store.mode != EngineMode.xray) return;
  connectionPhase(core, store);
  if (!connectionMachine.desiredOn) return;
  if (selectionSignature(store) == before) return;
  if (store.selected == null) {
    await setEngineOn(core, store, false);
    return;
  }
  await applySelectedProfile(core, store);
}

/// Tests every profile's delay (the Test all shortcut): results
/// land on the cards through the store, like the profiles page.
Future<void> testAllProfiles(CoreController core, XrayProfileStore store) {
  return pingProfilesBatch(
    store.profiles,
    (profile) => profileDelay(core, profile),
    onStart: (profile) => store.noteTesting(profile.id),
    onResult: (profile, ms) => store.noteDelay(profile.id, ms),
  );
}

/// A profile's real delay in milliseconds; -1 when it cannot connect.
/// Ping always measures the normal config, never the Decoy222
/// variant, so the number is never claimed as a decoy delay.
Future<int> profileDelay(CoreController core, XrayProfile profile) async {
  try {
    final delay = Platform.isAndroid
        ? XrayAndroid.delay(profile.link)
        : core.call((api) => api.xrayDelay(link: profile.link));
    // PattNG-style measure: 1s TCP pre-check plus two requests with
    // 12s each; this guard only frees the batch worker if a
    // channel/core call ever hangs past that.
    return await delay.timeout(const Duration(seconds: 30));
  } on Exception {
    return -1;
  }
}

/// How many profiles ping at once in a test-all. Each test opens
/// its own throwaway engine instance; eight keeps a phone and the
/// network from contending enough to inflate the numbers. A broken
/// profile frees its slot after its two failed attempts.
const pingAllConcurrency = 8;

/// Pings every profile in [profiles] with [measure], at most
/// [concurrency] at a time. Identical links are measured once and
/// the result lands on every profile holding the link, as soon as
/// it is known. [cancelled] is checked before each new test starts:
/// once true, no further tests start (ones already running finish
/// but their results are dropped, reported through [onDrop] so
/// their "testing" marks are cleared, audit important 4).
Future<void> pingProfilesBatch(
  List<XrayProfile> profiles,
  Future<int> Function(XrayProfile) measure, {
  int concurrency = pingAllConcurrency,
  bool Function()? cancelled,
  required void Function(XrayProfile profile, int ms) onResult,
  void Function(XrayProfile profile)? onStart,
  void Function(XrayProfile profile)? onDrop,
}) async {
  final byLink = <String, List<XrayProfile>>{};
  for (final profile in profiles) {
    byLink.putIfAbsent(profile.link, () => []).add(profile);
  }
  final queue = byLink.values.toList();
  Future<void> worker() async {
    while (queue.isNotEmpty) {
      if (cancelled?.call() ?? false) return;
      final group = queue.removeAt(0);
      for (final profile in group) {
        onStart?.call(profile);
      }
      int ms;
      try {
        ms = await measure(group.first);
      } on Exception {
        ms = -1;
      }
      if (cancelled?.call() ?? false) {
        for (final profile in group) {
          onDrop?.call(profile);
        }
        return;
      }
      for (final profile in group) {
        onResult(profile, ms);
      }
    }
  }

  final workers = concurrency < queue.length ? concurrency : queue.length;
  await Future.wait([for (var i = 0; i < workers; i++) worker()]);
}

bool _hasUsableLicenseConfigs(LicenseResult result) {
  for (final link in result.configs) {
    try {
      parseProfileLink(link);
      return true;
    } on FormatException {
      // Keep looking; one usable config is enough.
    }
  }
  return false;
}

/// A shop answer with no usable config is not a successful
/// sign-in (audit necessary 3) — unless the shop metadata says
/// this license intentionally carries no BlueGate configs
/// (access-only plan, BlueGate access off, configsExpected=false).
/// Checked before anything is applied, so a broken volume/trial
/// answer leaves the old state intact and still reads upstream.
void _requireUsableLicenseConfigs(LicenseResult result) {
  if (_hasUsableLicenseConfigs(result)) return;
  if (result.info.configsNotExpected) return;
  throw const LicenseException(LicenseErrorKind.upstream);
}

bool _planAccessAllows(LicenseResult result, String key) {
  final signed = result.entitlements?.accesses ?? const {};
  if (signed.isNotEmpty) return signed[key] == true;
  return result.info.accesses.isEmpty || result.info.accesses[key] == true;
}

bool _zeroConfigModeAllowed(
  XrayProfileStore store,
  LicenseResult result,
  EngineMode mode,
) {
  return switch (mode) {
    EngineMode.mozilla =>
      _planAccessAllows(result, 'mozilla') && store.canMozilla,
    EngineMode.aether =>
      _planAccessAllows(result, 'psiphon') && psiphonAllowed(store),
    EngineMode.xray =>
      _planAccessAllows(result, 'personal') &&
          store.selected != null &&
          store.selected!.subscriptionId !=
              XrayProfileStore.licenseSubscriptionId &&
          (store.can(Entitlement.connectPersonal) ||
              store.can(Entitlement.personalProfiles)),
  };
}

EngineMode? _allowedZeroConfigMode(
  XrayProfileStore store,
  LicenseResult result,
) {
  for (final mode in [EngineMode.mozilla, EngineMode.aether, EngineMode.xray]) {
    if (mode == EngineMode.xray) {
      // Personal-only may land in Xray before a profile exists so
      // the user can add one; connecting still passes the gate.
      if (_planAccessAllows(result, 'personal') &&
          (store.can(Entitlement.connectPersonal) ||
              store.can(Entitlement.personalProfiles))) {
        return mode;
      }
    } else if (_zeroConfigModeAllowed(store, result, mode)) {
      return mode;
    }
  }
  return null;
}

/// Land after a license answer is saved. Config-bearing licenses
/// go to BlueGate as before. Zero-config licenses never force
/// Xray/BlueGate: they land in the first allowed Mozilla, Psiphon
/// or personal mode (refresh/switch may preserve a current mode
/// that is still allowed), preserving personal profiles.
Future<void> _landAfterLicense(
  CoreController core,
  XrayProfileStore store,
  LicenseResult result, {
  bool preserveAllowedMode = false,
  bool selectionChanged = false,
}) async {
  if (_hasUsableLicenseConfigs(result)) {
    await switchEngineMode(core, store, EngineMode.xray);
    return;
  }
  connectionPhase(core, store);
  final wasOn = connectionMachine.desiredOn;
  if (preserveAllowedMode &&
      store.mode != EngineMode.xray &&
      _zeroConfigModeAllowed(store, result, store.mode)) {
    if (wasOn && store.mode == EngineMode.xray && selectionChanged) {
      await applySelectedProfile(core, store);
    } else if (wasOn && !currentConnectionAllowed(core, store)) {
      await enforceEntitlements(core, store);
    }
    return;
  }
  final target = _allowedZeroConfigMode(store, result);
  if (target == null) {
    if (wasOn) await setEngineOn(core, store, false);
    store.setMode(EngineMode.mozilla);
    return;
  }
  if (target == store.mode) {
    if (wasOn && target == EngineMode.xray) {
      if (store.selected == null || !store.can(Entitlement.connectPersonal)) {
        await setEngineOn(core, store, false);
        if (store.selected == null) store.setMode(EngineMode.xray);
      } else if (selectionChanged) {
        await applySelectedProfile(core, store);
      }
    } else if (wasOn && !currentConnectionAllowed(core, store)) {
      await enforceEntitlements(core, store);
    }
    return;
  }
  if (target == EngineMode.xray &&
      (store.selected == null || !store.can(Entitlement.connectPersonal))) {
    if (wasOn) await setEngineOn(core, store, false);
    store.setMode(EngineMode.xray);
    return;
  }
  await switchEngineMode(core, store, target);
}

/// Security package 3: an upgrade demand from any shop call locks
/// every gate at once and disconnects a live connection, token
/// and personal data preserved. Other errors pass through.
Future<void> _noteUpgradeDemand(
  CoreController core,
  XrayProfileStore store,
  LicenseException e,
) async {
  if (e.kind != LicenseErrorKind.upgradeRequired) return;
  store.markUpgradeRequired(minAppVersion: e.minAppVersion);
  await enforceEntitlements(core, store);
  await store.flushSaves();
}

/// Activates a BlueGate license code: the shop's configs become the
/// managed BlueGate group, the first is selected, and the mode
/// switches to BlueGate (a running connection moves with it).
/// Throws [LicenseException] with the shop's reason.
Future<void> activateLicense(
  CoreController core,
  XrayProfileStore store,
  String code, {
  LicenseClient? client,
}) async {
  try {
    final result = await (client ?? LicenseClient()).activate(
      code: code,
      deviceId: store.ensureDeviceId(),
    );
    _requireUsableLicenseConfigs(result);
    store.applyLicense(result, selectFirst: true);
    // The token must be on disk before anything else: closing the
    // app right after signing in must not lose the login.
    await store.flushSaves();
    // A switch failure is reported, not swallowed (important 1);
    // the license itself is already saved above.
    await _landAfterLicense(core, store, result);
  } on LicenseException catch (e) {
    await _noteUpgradeDemand(core, store, e);
    rethrow;
  }
}

/// Completes an approved Telegram app-login: the poll's token
/// fetches the configs, the license lands like a code activation,
/// and the mode switches to BlueGate.
Future<void> completeTelegramLogin(
  CoreController core,
  XrayProfileStore store,
  AppLoginPoll poll, {
  LicenseClient? client,
}) async {
  final token = poll.token;
  if (token == null) {
    throw const LicenseException(LicenseErrorKind.server);
  }
  try {
    await _completeTelegramLogin(core, store, poll, token, client: client);
  } on LicenseException catch (e) {
    await _noteUpgradeDemand(core, store, e);
    rethrow;
  }
}

Future<void> _completeTelegramLogin(
  CoreController core,
  XrayProfileStore store,
  AppLoginPoll poll,
  String token, {
  LicenseClient? client,
}) async {
  // The approved poll is one-time: a transient failure fetching
  // configs (returning from Telegram, network still settling)
  // must not lose the sign-in, so retry before giving up.
  LicenseResult fetched;
  var attempt = 0;
  while (true) {
    try {
      fetched = await (client ?? LicenseClient()).configs(
        token,
        deviceId: store.ensureDeviceId(),
      );
      break;
    } on LicenseException catch (e) {
      attempt++;
      // A just-issued token can briefly be invisible to the
      // configs call (KV propagation), so unauthorized right
      // after approval is retried too.
      final transient =
          e.isTransient || e.kind == LicenseErrorKind.unauthorized;
      if (!transient || attempt >= 5) rethrow;
      await Future<void>.delayed(Duration(milliseconds: 500 * attempt));
    }
  }
  final result = LicenseResult(
    token: token,
    info: fetched.info.withMetadataFrom(poll.info),
    configs: fetched.configs,
    entitlements: fetched.entitlements ?? poll.entitlements,
    licenses: fetched.licenses.isNotEmpty ? fetched.licenses : poll.licenses,
    aetherCatalog: fetched.aetherCatalog ?? poll.aetherCatalog,
    devices: fetched.devices.isNotEmpty ? fetched.devices : poll.devices,
  );
  _requireUsableLicenseConfigs(result);
  store.applyLicense(result, selectFirst: true);
  await store.flushSaves();
  await _landAfterLicense(core, store, result);
}

/// Switches this device to another active license on the account:
/// new token, its configs, its entitlements. One switch at a time;
/// a failure leaves the previous license in place (package 2).
bool _switchingLicense = false;
bool get switchingLicense => _switchingLicense;

Future<void> switchLicenseTo(
  CoreController core,
  XrayProfileStore store,
  String licenseId, {
  LicenseClient? client,
}) async {
  if (_switchingLicense) return;
  final token = store.licenseToken;
  if (token == null) {
    throw const LicenseException(LicenseErrorKind.unauthorized);
  }
  _switchingLicense = true;
  // Snapshot for rollback if applying the new license fails midway.
  final oldProfiles = List.of(store.profiles);
  final oldSubs = List.of(store.subscriptions);
  final oldSelected = store.selectedId;
  final oldGroup = store.selectedGroupId;
  final oldChain = store.selectedChainId;
  final oldInfo = store.licenseInfo;
  final oldActive = store.licenseActive;
  final oldError = store.licenseError;
  final oldEntitlements = store.entitlementState;
  final oldLicenses = store.licenses;
  final oldDevices = store.licenseDevices;
  final oldCatalog = store.aetherCatalog;
  final oldCatalogSelected = store.aetherCatalogSelectedId;
  final oldCatalogOverrides = store.aetherCatalogOverrides;
  final oldCatalogInitialized = store.aetherCatalogInitialized;
  final oldUpgradeMin = store.licenseUpgradeMinVersion;
  final oldUpgradeFor = store.licenseUpgradeForVersion;
  final oldMode = store.mode;
  var serverSwitched = false;
  var switchAttempted = false;
  try {
    final c = client ?? LicenseClient();
    switchAttempted = true;
    final switched = await c
        .switchLicense(
          token,
          licenseId: licenseId,
          deviceId: store.ensureDeviceId(),
        )
        .timeout(const Duration(seconds: 30));
    serverSwitched = true;
    final result = await c
        .configs(switched.token!, deviceId: store.ensureDeviceId())
        .timeout(const Duration(seconds: 30));
    final wasOn = engineOn(core, store);
    final merged = LicenseResult(
      token: switched.token,
      info: result.info.withMetadataFrom(switched.info),
      configs: result.configs,
      entitlements: result.entitlements ?? switched.entitlements,
      licenses: result.licenses.isNotEmpty
          ? result.licenses
          : switched.licenses,
      aetherCatalog: result.aetherCatalog ?? switched.aetherCatalog,
      devices: result.devices.isNotEmpty ? result.devices : switched.devices,
    );
    _requireUsableLicenseConfigs(merged);
    final selectionChanged = store.applyLicense(merged, selectFirst: true);
    await store.flushSaves();
    if (_hasUsableLicenseConfigs(merged)) {
      if (wasOn) await applySelectedProfile(core, store);
    } else {
      await _landAfterLicense(
        core,
        store,
        merged,
        preserveAllowedMode: true,
        selectionChanged: selectionChanged,
      );
    }
  } catch (e) {
    store.profiles
      ..clear()
      ..addAll(oldProfiles);
    store.subscriptions
      ..clear()
      ..addAll(oldSubs);
    store.selectedId = oldSelected;
    store.selectedGroupId = oldGroup;
    store.selectedChainId = oldChain;
    store.licenseToken = token;
    store.licenseInfo = oldInfo;
    store.licenseActive = oldActive;
    store.licenseError = oldError;
    // If the shop already switched, the old token/entitlement may
    // be revoked server-side; do not resurrect its gates offline.
    // Security package 5: the same when the switch call itself
    // failed ambiguously (timeout/network/unreadable answer): the
    // shop may have committed before the answer was lost, so the
    // old gates stay closed until a refresh proves which license
    // this device is on. A definitive shop refusal (busy, rate
    // limited, entitlement error) restores the old state.
    final mayHaveSwitched =
        serverSwitched ||
        (switchAttempted &&
            (e is TimeoutException ||
                (e is LicenseException &&
                    (e.kind == LicenseErrorKind.network ||
                        e.kind == LicenseErrorKind.server ||
                        e.kind == LicenseErrorKind.unknown))));
    store.entitlementState = mayHaveSwitched ? null : oldEntitlements;
    store.licenses = oldLicenses;
    store.licenseDevices = oldDevices;
    store.aetherCatalog = oldCatalog;
    store.aetherCatalogSelectedId = oldCatalogSelected;
    store.aetherCatalogOverrides = oldCatalogOverrides;
    store.aetherCatalogInitialized = oldCatalogInitialized;
    store.licenseUpgradeMinVersion = oldUpgradeMin;
    store.licenseUpgradeForVersion = oldUpgradeFor;
    store.mode = oldMode;
    store.noteRestored();
    // Security package 3: an upgrade demand is app-wide, so the
    // rollback must not resurrect the old gates; likewise a
    // cutoff learned after the shop already switched clears the
    // managed configs/catalog instead of restoring them.
    if (e is LicenseException && e.kind == LicenseErrorKind.upgradeRequired) {
      await _noteUpgradeDemand(core, store, e);
    } else if (serverSwitched &&
        e is LicenseException &&
        e.kind.isEntitlement) {
      store.markLicenseInactive(e.kind, minAppVersion: e.minAppVersion);
      await enforceEntitlements(core, store);
      await store.flushSaves();
    } else if (mayHaveSwitched) {
      // Persist the cleared gates: an in-memory-only rollback
      // would resurrect the stale entitlement from disk if the
      // process died before the next save.
      try {
        await store.flushSaves();
      } catch (_) {
        // The original switch failure is the one to report.
      }
    }
    rethrow;
  } finally {
    _switchingLicense = false;
  }
}

/// Refreshes the license configs from the shop (app start, manual
/// refresh). Entitlement errors mark the license inactive and keep
/// the last configs; transient failures change nothing. A changed
/// selected profile is re-applied to a live connection.
/// Returns the failure kind, or null on success (or when there is
/// nothing to refresh), so a manual refresh can report a network
/// failure instead of claiming the license refreshed (audit
/// minor 2).
Future<LicenseErrorKind?> refreshLicense(
  CoreController core,
  XrayProfileStore store, {
  LicenseClient? client,
  bool force = false,
  DateTime? now,
}) async {
  final token = store.licenseToken;
  if (token == null) return null;
  final at = now ?? DateTime.now();
  // Automatic refreshes back off after transient failures (30s
  // doubling to 30min) so a down shop is not hammered on every page
  // open; a manual refresh (force) always goes through.
  if (!force &&
      store.licenseRefreshNotBefore != null &&
      at.isBefore(store.licenseRefreshNotBefore!)) {
    return null;
  }
  // The user's auto-refresh interval: automatic refreshes wait
  // until it has passed since the last successful one; a manual
  // refresh (force) always goes through.
  if (!force && !store.licenseRefreshDue(at)) return null;
  try {
    final result = await (client ?? LicenseClient()).configs(
      token,
      deviceId: store.ensureDeviceId(),
    );
    // Signed out or switched license while this was in flight:
    // the answer belongs to the old token and must not resurrect
    // it (audit necessary 4).
    if (store.licenseToken != token) return null;
    _requireUsableLicenseConfigs(result);
    store.licenseRefreshFailures = 0;
    store.licenseRefreshNotBefore = null;
    final changed = store.applyLicense(result);
    if (_hasUsableLicenseConfigs(result)) {
      if (changed) await applySelectedProfile(core, store);
    } else {
      await _landAfterLicense(
        core,
        store,
        result,
        preserveAllowedMode: true,
        selectionChanged: changed,
      );
    }
    if (store.licenseAutoTest) {
      unawaited(
        pingProfilesBatch(
          store.profiles
              .where(
                (p) =>
                    p.subscriptionId == XrayProfileStore.licenseSubscriptionId,
              )
              .toList(),
          (profile) => profileDelay(core, profile),
          onStart: (profile) => store.noteTesting(profile.id),
          onResult: (profile, ms) => store.noteDelay(profile.id, ms),
        ),
      );
    }
  } on LicenseException catch (e) {
    if (store.licenseToken != token) return null;
    if (e.kind.isEntitlement) {
      store.markLicenseInactive(e.kind, minAppVersion: e.minAppVersion);
      await enforceEntitlements(core, store);
      await store.flushSaves();
      if (e.kind == LicenseErrorKind.upgradeRequired) {
        // The shop will keep rejecting this build; automatic
        // refreshes wait an hour (manual force still goes, and an
        // updated build starts with no backoff). The lock and its
        // message are already persisted above.
        store.licenseRefreshNotBefore = at.add(const Duration(hours: 1));
      }
    } else {
      store.licenseRefreshFailures++;
      final shift = store.licenseRefreshFailures - 1;
      final seconds = shift >= 6 ? 1800 : 30 << shift;
      store.licenseRefreshNotBefore = at.add(Duration(seconds: seconds));
    }
    return e.kind;
  }
  return null;
}

/// Entitlement-only refresh (audit finding 8): admin entitlement
/// changes apply within [XrayProfileStore.entitlementRefreshInterval]
/// of the app being opened/resumed or the account/profile pages
/// opening, independent of the config auto-refresh interval.
/// Transient failures back off like [refreshLicense]; entitlement
/// errors close the gates, data preserved.
Future<void> refreshEntitlements(
  XrayProfileStore store, {
  LicenseClient? client,
  DateTime? now,
  bool force = false,
}) async {
  final token = store.licenseToken;
  if (token == null) return;
  final at = now ?? DateTime.now();
  if (!force &&
      store.licenseRefreshNotBefore != null &&
      at.isBefore(store.licenseRefreshNotBefore!)) {
    return;
  }
  if (!force && !store.entitlementRefreshDue(at)) return;
  try {
    final result = await (client ?? LicenseClient()).entitlements(
      token,
      deviceId: store.ensureDeviceId(),
    );
    if (store.licenseToken != token) return;
    store.licenseRefreshFailures = 0;
    store.licenseRefreshNotBefore = null;
    store.applyEntitlements(result);
  } on LicenseException catch (e) {
    if (store.licenseToken != token) return;
    if (e.kind.isEntitlement) {
      // The enforcer watcher disconnects the live connection on
      // this store change; managed configs/catalog clear here.
      store.markLicenseInactive(e.kind, minAppVersion: e.minAppVersion);
      await store.flushSaves();
      if (e.kind == LicenseErrorKind.upgradeRequired) {
        store.licenseRefreshNotBefore = at.add(const Duration(hours: 1));
      }
    } else {
      store.licenseRefreshFailures++;
      final shift = store.licenseRefreshFailures - 1;
      final seconds = shift >= 6 ? 1800 : 30 << shift;
      store.licenseRefreshNotBefore = at.add(Duration(seconds: seconds));
    }
  }
}

bool _autoUpdateRunning = false;

/// While the app stays open, re-checks every quarter hour whether
/// a subscription update or license refresh has come due under
/// the user's interval (6 hours by default). The due checks make
/// this a no-op until an interval has actually passed, and the
/// off settings are honoured by those same checks.
Timer startAutoRefreshTimer(CoreController core, XrayProfileStore store) {
  return Timer.periodic(const Duration(minutes: 15), (_) {
    unawaited(refreshEntitlements(store));
    unawaited(refreshLicense(core, store));
    unawaited(autoUpdateSubscriptionsAndTest(core, store));
  });
}

/// Auto-updates due personal subscriptions, then pings the
/// profiles of any that asked for a test after update. Used on
/// app start and when the profiles page opens.
Future<void> autoUpdateSubscriptionsAndTest(
  CoreController core,
  XrayProfileStore store,
) async {
  if (_autoUpdateRunning) return;
  _autoUpdateRunning = true;
  try {
    await _autoUpdateSubscriptionsAndTest(core, store);
  } finally {
    _autoUpdateRunning = false;
  }
}

Future<void> _autoUpdateSubscriptionsAndTest(
  CoreController core,
  XrayProfileStore store,
) async {
  final before = selectionSignature(store);
  final updated = await store.autoUpdateSubscriptions();
  // A due update that changed the live config re-applies it; an
  // unrelated one leaves the connection alone (important 2).
  if (updated.isNotEmpty) {
    await reapplyIfSelectionChanged(core, store, before);
  }
  for (final sub in updated) {
    if (!sub.autoTest) continue;
    await pingProfilesBatch(
      store.profiles.where((p) => p.subscriptionId == sub.id).toList(),
      (profile) => profileDelay(core, profile),
      onStart: (profile) => store.noteTesting(profile.id),
      onResult: (profile, ms) => store.noteDelay(profile.id, ms),
    );
  }
}

/// Package 3 device management against the current license:
/// refresh the active-device list, or remove an old device.
/// The shop refuses removing the current device.
Future<void> refreshLicenseDevices(
  XrayProfileStore store, {
  LicenseClient? client,
}) async {
  final token = store.licenseToken;
  if (token == null) return;
  try {
    final result = await (client ?? LicenseClient()).devices(
      token: token,
      currentDeviceId: store.deviceId,
    );
    if (store.licenseToken != token) return;
    store.applyLicenseDevices(
      result.devices,
      deviceCount: result.deviceCount,
      deviceCap: result.deviceCap,
    );
    await store.flushSaves();
  } on LicenseException catch (e) {
    _noteDeviceCallCutoff(store, token, e);
    rethrow;
  }
}

/// A cutoff/upgrade learned from a device call closes the gates
/// and clears managed configs/catalog like a refresh would; the
/// enforcer watcher disconnects the live connection. Token and
/// personal data are preserved.
void _noteDeviceCallCutoff(
  XrayProfileStore store,
  String token,
  LicenseException e,
) {
  if (store.licenseToken != token || !e.kind.isEntitlement) return;
  store.markLicenseInactive(e.kind, minAppVersion: e.minAppVersion);
}

Future<void> removeLicenseDevice(
  XrayProfileStore store,
  String deviceId, {
  LicenseClient? client,
}) async {
  final token = store.licenseToken;
  if (token == null) {
    throw const LicenseException(LicenseErrorKind.unauthorized);
  }
  try {
    final result = await (client ?? LicenseClient()).removeDevice(
      deviceId,
      token: token,
      currentDeviceId: store.deviceId,
    );
    if (store.licenseToken != token) return;
    store.applyLicenseDevices(
      result.devices,
      deviceCount: result.deviceCount,
      deviceCap: result.deviceCap,
    );
    await store.flushSaves();
  } on LicenseException catch (e) {
    _noteDeviceCallCutoff(store, token, e);
    rethrow;
  }
}

/// Deactivates this device: best-effort at the shop, then the
/// license and its profiles are forgotten here. A live BlueGate
/// connection on a license profile is stopped first.
Future<void> deactivateLicense(
  CoreController core,
  XrayProfileStore store, {
  LicenseClient? client,
}) async {
  final token = store.licenseToken;
  // Signing out closes every gate: Mozilla and personal Xray stop
  // too, not only a live license-profile connection.
  if (_connectionRunning(core, store)) {
    if (Platform.isAndroid) {
      await XrayAndroid.stop();
    }
    try {
      await core.setOn(false);
    } on Object {
      // Best effort; watcher retries while running.
    }
    if (!Platform.isAndroid) {
      try {
        await core.setSystemProxy('clear');
      } on Object {
        // Best effort; watcher retries while running.
      }
    }
  }
  if (token != null) {
    try {
      await (client ?? LicenseClient()).deactivate(token);
    } on Exception {
      // Best effort: forgetting locally still frees the user here;
      // the slot can be removed from the bot or panel.
    }
  }
  store.clearLicense();
  await enforceEntitlements(core, store);
  await store.flushSaves();
}
