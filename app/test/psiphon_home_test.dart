import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bluegate_vpn/app_settings.dart';
import 'package:bluegate_vpn/core/core_api.dart';
import 'package:bluegate_vpn/core/core_controller.dart';
import 'package:bluegate_vpn/core/license.dart';
import 'package:bluegate_vpn/core/models.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:bluegate_vpn/l10n/app_localizations.dart';
import 'package:bluegate_vpn/ui/app.dart';
import 'package:bluegate_vpn/ui/mobile_shell.dart';
import 'package:bluegate_vpn/ui/overview_page.dart';
import 'package:bluegate_vpn/ui/psiphon_page.dart';

/// An in-memory core for the home Psiphon capsule and boxes
/// (package 2, v1.80.0): core status, Aether status/settings,
/// engine selection and power. Nothing else is called.
class FakeHomeApi implements CoreApi {
  bool on = false;
  String engineMode = 'mozilla';
  int generation = 1;
  Map<String, Object?> aetherSettings = {
    'schemaVersion': 2,
    'route': 'warp-psiphon',
    'protocol': 'masque',
    'psiphonRegion': 'RO',
  };
  String phase = 'stopped';
  List<String> availableRegions = const [];
  String actualRegion = '';
  int saves = 0;
  int powerCalls = 0;
  bool failAetherStatus = false;

  AetherStatus get _aether => AetherStatus.fromJson({
    'phase': phase,
    'route': aetherSettings['route'],
    'protocol': aetherSettings['protocol'],
    'requested_region': aetherSettings['psiphonRegion'],
    'available_regions': availableRegions,
    'actual_region': actualRegion,
    'error_code': '',
    'settings': aetherSettings,
    'actions': const {},
  });

  @override
  Future<CoreStatus> status() async => CoreStatus.fromJson({
    'state': {'phase': on ? 'running' : 'off', 'message': ''},
    'system_proxy': 'clear',
    'system_proxy_supported': true,
    'engine': {
      'mode': engineMode,
      'running': on,
      'desired_generation': generation,
      'applied_generation': generation,
      'desired_identity': '$engineMode-$generation',
      'applied_identity': '$engineMode-$generation',
      'probe_ok': on,
    },
    'aether': {'phase': phase, 'actual_region': actualRegion},
    'accounts': {'total': 1},
    'version': '9.9',
  });

  @override
  Future<AccountList> accounts() async =>
      AccountList.fromJson({'accounts': const []});

  @override
  Future<AetherStatus> aetherStatus() async {
    if (failAetherStatus) {
      throw const CoreApiException(0, 'connection_failed: nope');
    }
    return _aether;
  }

  @override
  Future<AetherStatus> saveAetherSettings(AetherSettings next) async {
    saves++;
    aetherSettings = next.toJson();
    return _aether;
  }

  @override
  Future<XrayEngineInfo> setEngine(
    String mode, {
    String link = '',
    Map<String, Object?> options = const {},
  }) async {
    engineMode = mode;
    generation++;
    return XrayEngineInfo.fromJson({
      'mode': mode,
      'running': on,
      'desired_generation': generation,
      'applied_generation': generation,
      'desired_identity': '$mode-$generation',
      'applied_identity': '$mode-$generation',
      'probe_ok': on,
    });
  }

  @override
  Future<void> setPower(bool on) async {
    powerCalls++;
    this.on = on;
    if (engineMode == 'aether') {
      phase = on ? 'connected' : 'stopped';
      actualRegion = on ? 'RO' : '';
    }
  }

  @override
  Future<void> reportEntitlements(
    Map<String, bool> open,
    int validUntil,
  ) async {}

  @override
  CoreEndpoint get endpoint =>
      CoreEndpoint(Uri.parse('http://127.0.0.1:9'), 'test');

  @override
  void close() {}

  @override
  Future<Uint8List?> flag(String code) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

XrayProfileStore homeStore({
  EngineMode mode = EngineMode.mozilla,
  bool psiphon = true,
}) {
  final s = XrayProfileStore()..mode = mode;
  s.licenseToken = 'token';
  s.licenseActive = true;
  s.entitlementState = EntitlementState(
    kind: 'paid',
    status: 'active',
    open: {
      for (final e in Entitlement.values)
        e: e == Entitlement.connectPsiphon ? psiphon : true,
    },
    validUntil: DateTime.now()
        .add(const Duration(days: 1))
        .millisecondsSinceEpoch,
  );
  return s;
}

late PsiphonController homeController;

Future<CoreController> pumpHome(
  WidgetTester tester,
  XrayProfileStore s,
  FakeHomeApi api, {
  bool phone = true,
  Size size = const Size(500, 1100),
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final core = CoreController(
    () async => api,
    pollInterval: const Duration(hours: 1),
  );
  core.start();
  homeController = PsiphonController(core: core, store: s);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: VpnApp.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: OverviewPage(
          core: core,
          settings: AppSettings(),
          profiles: s,
          psiphon: homeController,
          phone: phone,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump();
  return core;
}

Future<void> unpumpHome(WidgetTester tester, CoreController core) async {
  await tester.pumpWidget(const SizedBox());
  homeController.dispose();
  core.dispose();
}

void main() {
  testWidgets('three capsules; selecting Psiphon disconnected only selects', (
    tester,
  ) async {
    final s = homeStore();
    final api = FakeHomeApi();
    final core = await pumpHome(tester, s, api);
    expect(find.text('Mozilla'), findsOneWidget);
    expect(find.text('BlueGate'), findsOneWidget);
    expect(find.text('Psiphon'), findsOneWidget);
    // No Psiphon boxes outside Psiphon mode.
    expect(find.text('Psiphon settings'), findsNothing);

    await tester.tap(find.text('Psiphon'));
    await tester.pump();
    await tester.pump();
    await tester.pump();
    expect(s.mode, EngineMode.aether);
    // Selecting never auto-connects.
    expect(api.on, isFalse);
    expect(api.powerCalls, 0);
    // The two lower boxes show: country and settings.
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('Romania'), findsOneWidget);
    expect(find.text('Psiphon settings'), findsOneWidget);
    expect(find.text('WARP -> Psiphon'), findsOneWidget);
    expect(find.text('MASQUE'), findsOneWidget);
    await unpumpHome(tester, core);
  });

  testWidgets('power connects Psiphon; country box shows actual exit', (
    tester,
  ) async {
    final s = homeStore(mode: EngineMode.aether);
    final api = FakeHomeApi()
      ..engineMode = 'aether'
      ..availableRegions = ['DE', 'RO'];
    final core = await pumpHome(tester, s, api);
    expect(find.text('Romania'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('power-disc')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    await tester.pump();
    expect(api.on, isTrue);
    expect(find.text('Connected to Romania'), findsOneWidget);
    await unpumpHome(tester, core);
  });

  testWidgets('connected actual region is shown, not the requested one', (
    tester,
  ) async {
    final s = homeStore(mode: EngineMode.aether);
    final api = FakeHomeApi()
      ..on = true
      ..engineMode = 'aether'
      ..phase = 'connected'
      ..actualRegion = 'DE'
      ..availableRegions = ['DE', 'RO'];
    final core = await pumpHome(tester, s, api);
    // Selected stays Romania; the exit line names Germany.
    expect(find.text('Romania'), findsOneWidget);
    expect(find.text('Connected to Germany'), findsOneWidget);
    expect(find.text('Connected to Romania'), findsNothing);
    await unpumpHome(tester, core);
  });

  testWidgets('automatic + actual; unknown actual guesses nothing', (
    tester,
  ) async {
    final s = homeStore(mode: EngineMode.aether);
    final api = FakeHomeApi()
      ..on = true
      ..engineMode = 'aether'
      ..phase = 'connected'
      ..actualRegion = 'NL'
      ..aetherSettings = {
        'schemaVersion': 2,
        'route': 'warp-psiphon',
        'protocol': 'masque',
        'psiphonRegion': 'auto',
      };
    final core = await pumpHome(tester, s, api);
    expect(find.text('Automatic'), findsOneWidget);
    expect(find.text('Connected to Netherlands'), findsOneWidget);

    api.actualRegion = '';
    await homeController.refresh();
    await tester.pump();
    expect(find.text('Connected'), findsWidgets);
    expect(find.textContaining('Connected to'), findsNothing);
    await unpumpHome(tester, core);
  });

  testWidgets('country box opens the country list; choosing saves', (
    tester,
  ) async {
    final s = homeStore(mode: EngineMode.aether);
    final api = FakeHomeApi()
      ..engineMode = 'aether'
      ..availableRegions = ['DE', 'NL', 'RO'];
    final core = await pumpHome(tester, s, api);
    await tester.tap(find.text('Romania'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Automatic'), findsWidgets);
    expect(find.text('Germany'), findsOneWidget);
    await tester.tap(find.text('Netherlands'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(api.aetherSettings['psiphonRegion'], 'NL');
    expect(find.text('Netherlands'), findsOneWidget);
    await unpumpHome(tester, core);
  });

  testWidgets('WARP-only route disables the country box with a reason', (
    tester,
  ) async {
    final s = homeStore(mode: EngineMode.aether);
    final api = FakeHomeApi()
      ..engineMode = 'aether'
      ..aetherSettings = {
        'schemaVersion': 2,
        'route': 'warp',
        'protocol': 'masque',
        'psiphonRegion': 'RO',
      };
    final core = await pumpHome(tester, s, api);
    expect(find.text('Not used on the WARP-only route.'), findsOneWidget);
    await tester.tap(find.text('Romania'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    // Still home: the disabled box opened nothing.
    expect(find.text('Psiphon settings'), findsOneWidget);
    expect(find.text('Locations'), findsNothing);
    await unpumpHome(tester, core);
  });

  testWidgets('locked: country disabled, settings locked, power blocked', (
    tester,
  ) async {
    final s = homeStore(mode: EngineMode.aether, psiphon: false);
    final api = FakeHomeApi()..engineMode = 'aether';
    final core = await pumpHome(tester, s, api);
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('Psiphon settings'), findsWidgets);

    // Power does not connect.
    await tester.tap(find.byKey(const ValueKey('power-disc')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(api.on, isFalse);
    expect(api.powerCalls, 0);
    expect(find.text('Sign in to use this feature.'), findsWidgets);

    // The settings box opens the locked card.
    await tester.tap(find.text('Psiphon settings').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Sign in to use this feature.'), findsWidgets);
    await unpumpHome(tester, core);
  });

  testWidgets('prepare failure blocks power and shows on home', (tester) async {
    final s = homeStore(mode: EngineMode.aether);
    final api = FakeHomeApi()
      ..engineMode = 'aether'
      ..failAetherStatus = true;
    final core = await pumpHome(tester, s, api);
    await tester.tap(find.byKey(const ValueKey('power-disc')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(api.on, isFalse);
    expect(api.powerCalls, 0);
    expect(
      find.text('Something went wrong. Please try again.'),
      findsOneWidget,
    );
    await unpumpHome(tester, core);
  });

  testWidgets('desktop home: capsule and boxes, no sidebar Psiphon', (
    tester,
  ) async {
    final s = homeStore(mode: EngineMode.aether);
    final api = FakeHomeApi()..engineMode = 'aether';
    final core = await pumpHome(
      tester,
      s,
      api,
      phone: false,
      size: const Size(1100, 900),
    );
    expect(find.text('Psiphon'), findsOneWidget);
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('Psiphon settings'), findsOneWidget);
    await unpumpHome(tester, core);
  });

  testWidgets('mobile shell: only Home and Settings tabs', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = const Size(500, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = homeStore();
    final api = FakeHomeApi();
    final core = CoreController(
      () async => api,
      pollInterval: const Duration(hours: 1),
    );
    core.start();
    homeController = PsiphonController(core: core, store: s);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: VpnApp.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MobileShell(
          core: core,
          settings: AppSettings(),
          profiles: s,
          psiphon: homeController,
          banner: null,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.destinations, hasLength(2));
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    // The Psiphon capsule is on home; there is no Psiphon tab label
    // in the bar (the capsule is the only 'Psiphon' text).
    expect(find.text('Psiphon'), findsOneWidget);
    await unpumpHome(tester, core);
  });

  testWidgets('desktop shell: no sidebar Psiphon; settings box opens page', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = homeStore(mode: EngineMode.aether);
    final api = FakeHomeApi()..engineMode = 'aether';
    final core = CoreController(
      () async => api,
      pollInterval: const Duration(hours: 1),
    );
    core.start();
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: VpnApp.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Shell(core: core, settings: AppSettings(), profiles: s),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();
    // Sidebar destinations, and Psiphon only as the home capsule.
    expect(find.byKey(const ValueKey('desktop-sidebar')), findsOneWidget);
    expect(find.text('Psiphon'), findsOneWidget);
    expect(find.text('Psiphon settings'), findsOneWidget);

    await tester.ensureVisible(find.text('Psiphon settings'));
    await tester.pump();
    await tester.tap(find.text('Psiphon settings'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    // Hidden internal settings page; sidebar still there, no
    // Psiphon destination appeared.
    expect(find.text('Psiphon settings'), findsOneWidget);
    expect(find.text('Route'), findsOneWidget);
    expect(find.text('Connect'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    core.dispose();
  });
}
