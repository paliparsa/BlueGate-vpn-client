import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'app_settings.dart';
import 'core/android_core.dart';
import 'core/core_api.dart';
import 'core/core_controller.dart';
import 'core/updates.dart';
import 'core/core_process.dart';
import 'core/engine_actions.dart';
import 'core/entitlement_sync.dart';
import 'core/ports.dart';
import 'core/tun_service.dart';
import 'core/xray_profiles.dart';
import 'desktop/desktop_integration.dart';
import 'ui/app.dart';

/// The desktop app starts the core as its child process (`-app`) and stops
/// it on quit. Arguments: `--data-dir=<path>` (default: see
/// [CoreLocator.dataDir]) and `--core=<path>` (default:
/// [CoreProcess.executableFrom], `core\bluegate-vpn-core.exe` beside the app).
Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isAndroid) return runAndroid();
  final dataDir = CoreLocator.dataDir(args);
  final settings = await AppSettings.load(dataDir);
  final profiles = await XrayProfileStore.load(dataDir);
  final process = CoreProcess(
    executable: CoreProcess.executableFrom(args),
    dataDir: dataDir,
  );
  final core = CoreController(
    process.connect,
    moveStoppedCore: (port) async {
      final listen = await CoreLocator.dashboardListen(dataDir);
      await CoreLocator.setDashboardListen(dataDir, withPort(listen, port));
      process.retryNow();
    },
    retryStoppedCore: () async => process.retryNow(),
    // The TUN mode's service, beside the core.
    tunService: Platform.isWindows || Platform.isLinux || Platform.isMacOS
        ? TunService.besideCore(process.executable)
        : null,
  )..start();
  // The web dashboard in the core stays locked until this reports a
  // valid sign-in's entitlements (v1.57.0).
  EntitlementSync(core, profiles).start();
  EntitlementEnforcer(core, profiles).start();
  // Fresh license configs/entitlement on start, in the background.
  unawaited(refreshLicense(core, profiles));
  unawaited(refreshEntitlements(profiles));
  unawaited(autoUpdateSubscriptionsAndTest(core, profiles));
  startAutoRefreshTimer(core, profiles);
  // Back in front: the core tries again at once, not after a wait.
  AppLifecycleListener(
    onResume: () {
      core.retryNow();
      unawaited(refreshLicense(core, profiles));
      unawaited(autoUpdateSubscriptionsAndTest(core, profiles));
      unawaited(refreshEntitlements(profiles));
      // The BlueGate engine may have been started/stopped while the
      // app was away (notification, system): read its real state.
      unawaited(profiles.refreshAndroidState());
    },
    onShow: () => core.onScreen = true,
    onHide: () => core.onScreen = false,
  );
  final navigatorKey = GlobalKey<NavigatorState>();
  // Before the desktop's: a version installed at the start goes first.
  Updates.start(core, settings, args: args);
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    DesktopIntegration(
      core: core,
      profiles: profiles,
      settings: settings,
      process: process,
      navigatorKey: navigatorKey,
      beforeQuit: profiles.flushSaves,
      // --hidden: a new version that its update started in the tray.
      startHidden:
          (args.contains('--autostart') || args.contains('--hidden')) &&
          !args.contains('--show'),
      autostarted: args.contains('--autostart'),
      manageAutostart: !args.any((a) => a.startsWith('--data-dir=')),
    ).start();
  }
  runApp(
    VpnApp(
      core: core,
      settings: settings,
      profiles: profiles,
      navigatorKey: navigatorKey,
    ),
  );
}

/// Android: the core runs in this app's process, in a foreground service
/// that keeps the proxy up while the UI is closed.
Future<void> runAndroid() async {
  WidgetsFlutterBinding.ensureInitialized();
  AndroidCore.listenForHomeRequests();
  // Edge to edge: the home page's hero colors the status bar.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: Colors.transparent,
    ),
  );
  final dataDir = await AndroidCore.dataDir();
  final settings = await AppSettings.load(dataDir);
  final profiles = await XrayProfileStore.load(dataDir);
  await AndroidCore.loadMode();
  await AndroidCore.prepareFirstRunRouting(
    settings,
    systemCountry:
        WidgetsBinding.instance.platformDispatcher.locale.countryCode,
  );
  final core = CoreController(
    AndroidCore(dataDir).connect,
    turnOn: AndroidCore.setOn,
  )..start();
  EntitlementSync(core, profiles).start();
  EntitlementEnforcer(core, profiles).start();
  unawaited(refreshLicense(core, profiles));
  unawaited(refreshEntitlements(profiles));
  unawaited(autoUpdateSubscriptionsAndTest(core, profiles));
  startAutoRefreshTimer(core, profiles);
  AppLifecycleListener(
    onResume: () {
      core.retryNow();
      unawaited(refreshLicense(core, profiles));
      unawaited(autoUpdateSubscriptionsAndTest(core, profiles));
      unawaited(refreshEntitlements(profiles));
      // The BlueGate engine may have been started/stopped while the
      // app was away (notification, system): read its real state.
      unawaited(profiles.refreshAndroidState());
    },
    onShow: () => core.onScreen = true,
    onHide: () => core.onScreen = false,
  );
  Updates.start(core, settings);
  runApp(VpnApp(core: core, settings: settings, profiles: profiles));
}
