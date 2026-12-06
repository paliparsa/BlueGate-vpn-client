import 'dart:io';

import 'android_core.dart';
import 'core_api.dart';
import 'core_controller.dart';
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
      final error = await XrayAndroid.start(profile!.link);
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
    await core.call((api) => api.setEngine('xray', link: profile!.link));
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
    await core.call((api) => api.setEngine('xray', link: store.selected!.link));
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

/// A profile's real delay in milliseconds; -1 when it cannot connect.
Future<int> profileDelay(CoreController core, XrayProfile profile) async {
  if (Platform.isAndroid) return XrayAndroid.delay(profile.link);
  try {
    return await core.call((api) => api.xrayDelay(link: profile.link));
  } on Exception {
    return -1;
  }
}
