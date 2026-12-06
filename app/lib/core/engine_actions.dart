import 'dart:io';

import 'android_core.dart';
import 'core_api.dart';
import 'core_controller.dart';
import 'license.dart';
import 'xray_android.dart';
import 'xray_profiles.dart';

/// Driving the two engines from the UI: the home power button and the
/// Mozilla/BlueGate mode switch, on the computer (through the core's
/// API) and on Android (through the VPN service's channel).

/// Whether the connection is on in the store's current mode.
bool engineOn(CoreController core, XrayProfileStore store) {
  if (store.mode == EngineMode.mozilla) return core.status?.proxyOn ?? false;
  if (Platform.isAndroid) return store.xrayOn;
  final status = core.status;
  return (status?.proxyOn ?? false) && (status?.engine.isXray ?? false);
}

/// Turns the current mode's engine on or off. Throws with a readable
/// message when it cannot (no profile chosen, VPN not allowed, the
/// core refused the link).
Future<void> setEngineOn(
  CoreController core,
  XrayProfileStore store,
  bool on,
) async {
  if (store.mode == EngineMode.mozilla) {
    await core.setOn(on);
    return;
  }
  final profile = store.selected;
  if (on && profile == null) {
    throw const CoreApiException(0, 'no-profile');
  }
  if (Platform.isAndroid) {
    if (on) {
      final error = await XrayAndroid.start(
        profile!.link,
        options: store.engineOptionsJson,
      );
      if (error == 'vpn_denied') {
        throw const VpnNotAllowed();
      } else if (error != null) {
        throw CoreApiException(0, error);
      }
    } else {
      await XrayAndroid.stop();
    }
    await store.refreshAndroidState();
    return;
  }
  if (on) {
    await core.call(
      (api) => api.setEngine(
        'xray',
        link: profile!.link,
        options: store.engineOptions,
      ),
    );
    await core.setOn(true);
  } else {
    await core.setOn(false);
  }
}

/// Switches the mode. A running connection moves to the other engine;
/// a stopped one only changes which engine the power button drives.
Future<void> switchEngineMode(
  CoreController core,
  XrayProfileStore store,
  EngineMode next,
) async {
  if (store.mode == next) return;
  final wasOn = engineOn(core, store);
  if (next == EngineMode.xray && store.selected == null) {
    throw const CoreApiException(0, 'no-profile');
  }
  if (Platform.isAndroid) {
    if (wasOn && store.mode == EngineMode.xray) {
      await XrayAndroid.stop();
      await store.refreshAndroidState();
    } else if (wasOn) {
      await core.setOn(false);
    }
    store.setMode(next);
    if (wasOn) await setEngineOn(core, store, true);
    return;
  }
  // The computer's core keeps the engine in its config: tell it, and a
  // running proxy restarts on the other engine by itself.
  if (next == EngineMode.xray) {
    await core.call(
      (api) => api.setEngine(
        'xray',
        link: store.selected!.link,
        options: store.engineOptions,
      ),
    );
  } else {
    await core.call((api) => api.setEngine('mozilla'));
  }
  store.setMode(next);
  await core.refresh();
}

/// Applies a newly selected profile to a running BlueGate connection.
Future<void> applySelectedProfile(
  CoreController core,
  XrayProfileStore store,
) async {
  if (store.mode != EngineMode.xray || !engineOn(core, store)) return;
  await setEngineOn(core, store, true);
}

/// Re-applies the Xray settings to a running BlueGate connection
/// (routing/DNS/sniffing/mux changed in the profiles page).
Future<void> applyXraySettings(
  CoreController core,
  XrayProfileStore store,
) async {
  if (store.mode != EngineMode.xray || !engineOn(core, store)) return;
  await setEngineOn(core, store, true);
}

/// A profile's real delay in milliseconds; -1 when it cannot connect.
Future<int> profileDelay(CoreController core, XrayProfile profile) async {
  if (Platform.isAndroid) return XrayAndroid.delay(profile.link);
  try {
    return await core.call((api) => api.xrayDelay(link: profile.link));
  } on Exception {
    return -1;
  }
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
  final result = await (client ?? LicenseClient()).activate(
    code: code,
    deviceId: store.ensureDeviceId(),
  );
  store.applyLicense(result, selectFirst: true);
  if (store.selected == null) {
    throw const LicenseException(LicenseErrorKind.unknown);
  }
  try {
    await switchEngineMode(core, store, EngineMode.xray);
  } on Exception {
    // The core may be unreachable (desktop still starting); the mode
    // choice itself still holds for the next connect.
    store.setMode(EngineMode.xray);
  }
}

/// Refreshes the license configs from the shop (app start, manual
/// refresh). Entitlement errors mark the license inactive and keep
/// the last configs; transient failures change nothing. A changed
/// selected profile is re-applied to a live connection.
Future<void> refreshLicense(
  CoreController core,
  XrayProfileStore store, {
  LicenseClient? client,
  bool force = false,
  DateTime? now,
}) async {
  final token = store.licenseToken;
  if (token == null) return;
  final at = now ?? DateTime.now();
  // Automatic refreshes back off after transient failures (30s
  // doubling to 30min) so a down shop is not hammered on every page
  // open; a manual refresh (force) always goes through.
  if (!force &&
      store.licenseRefreshNotBefore != null &&
      at.isBefore(store.licenseRefreshNotBefore!)) {
    return;
  }
  try {
    final result = await (client ?? LicenseClient()).configs(token);
    store.licenseRefreshFailures = 0;
    store.licenseRefreshNotBefore = null;
    final changed = store.applyLicense(result);
    if (changed) await applySelectedProfile(core, store);
  } on LicenseException catch (e) {
    if (e.kind.isEntitlement) {
      store.markLicenseInactive(e.kind);
    } else {
      store.licenseRefreshFailures++;
      final shift = store.licenseRefreshFailures - 1;
      final seconds = shift >= 6 ? 1800 : 30 << shift;
      store.licenseRefreshNotBefore = at.add(Duration(seconds: seconds));
    }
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
  final onLicenseProfile =
      store.selected?.subscriptionId == XrayProfileStore.licenseSubscriptionId;
  if (onLicenseProfile && engineOn(core, store)) {
    await setEngineOn(core, store, false);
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
}
