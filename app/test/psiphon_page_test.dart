import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bluegate_vpn/core/core_api.dart';
import 'package:bluegate_vpn/core/core_controller.dart';
import 'package:bluegate_vpn/core/engine_actions.dart';
import 'package:bluegate_vpn/core/license.dart';
import 'package:bluegate_vpn/core/models.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:bluegate_vpn/l10n/app_localizations.dart';
import 'package:bluegate_vpn/ui/app.dart';
import 'package:bluegate_vpn/ui/entitlement_gate.dart';
import 'package:bluegate_vpn/ui/psiphon_page.dart';

/// An in-memory core for the Psiphon tab: status, Aether status and
/// aetherSettings, engine selection, and power. Nothing else is called.
class FakeAetherApi implements CoreApi {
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
  String errorCode = '';
  int saves = 0;
  int renewals = 0;
  int scans = 0;
  int cancels = 0;
  String? appliedEndpoint;
  Map<String, Object?> actions = const {};
  Map<String, bool>? reportedOpen;

  AetherStatus get _aether => AetherStatus.fromJson({
    'phase': phase,
    'route': aetherSettings['route'],
    'protocol': aetherSettings['protocol'],
    'requested_region': aetherSettings['psiphonRegion'],
    'available_regions': availableRegions,
    'actual_region': actualRegion,
    'error_code': errorCode,
    'settings': aetherSettings,
    'actions': actions,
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
    'accounts': {'total': 0},
    'version': '9.9',
  });

  @override
  Future<AccountList> accounts() async =>
      AccountList.fromJson({'accounts': const []});

  @override
  Future<AetherStatus> aetherStatus() async => _aether;

  @override
  Future<AetherStatus> saveAetherSettings(AetherSettings next) async {
    saves++;
    aetherSettings = next.toJson();
    return _aether;
  }

  @override
  Future<AetherStatus> renewWarpKey({required bool confirm}) async {
    renewals++;
    actions = {
      'renew_warp_key': {'state': 'done'},
    };
    return _aether;
  }

  @override
  Future<AetherStatus> scanEndpoints({
    AetherSettings? settings,
    String slot = '',
    int limit = 12,
    int timeoutSeconds = 12,
  }) async {
    scans++;
    actions = {
      'scan_endpoints': {
        'state': 'done',
        'done': 2,
        'total': 2,
        'results': [
          {
            'endpoint': '162.159.198.60:500',
            'latency_ms': 42,
            'success': true,
            'protocol': 'masque',
            'transport': 'h2',
            'ip_version': 'v4',
            'slot': slot,
          },
          {
            'endpoint': '162.159.198.61:500',
            'latency_ms': 0,
            'success': false,
            'protocol': 'masque',
            'transport': 'h2',
            'ip_version': 'v4',
            'slot': slot,
          },
        ],
      },
    };
    return _aether;
  }

  @override
  Future<AetherStatus> cancelAetherScan() async {
    cancels++;
    actions = {
      'scan_endpoints': {'state': 'cancelled', 'done': 1, 'total': 12},
    };
    return _aether;
  }

  @override
  Future<AetherStatus> applyScannedEndpoint(
    String slot,
    String endpoint,
  ) async {
    appliedEndpoint = endpoint;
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
  ) async {
    reportedOpen = open;
  }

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

XrayProfileStore store({bool psiphon = true, bool license = true}) {
  final s = XrayProfileStore()..mode = EngineMode.xray;
  if (license) {
    s.licenseToken = 'token';
    s.licenseActive = true;
  }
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

Future<(CoreController, FakeAetherApi)> pumpPage(
  WidgetTester tester,
  XrayProfileStore s, {
  FakeAetherApi? api,
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.view.physicalSize = const Size(500, 1100);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final fake = api ?? FakeAetherApi();
  final core = CoreController(
    () async => fake,
    pollInterval: const Duration(hours: 1),
  );
  core.start();
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: VpnApp.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: PsiphonPage(core: core, store: s),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  return (core, fake);
}

Future<void> unpump(WidgetTester tester, CoreController core) async {
  await tester.pumpWidget(const SizedBox());
  core.dispose();
}

void main() {
  test('psiphon gate needs an active license with connectPsiphon', () {
    checkConnectGate(store(), EngineMode.aether);
    expect(
      () => checkConnectGate(store(psiphon: false), EngineMode.aether),
      throwsA(isA<EntitlementLockedException>()),
    );
    expect(
      () => checkConnectGate(store(license: false), EngineMode.aether),
      throwsA(isA<EntitlementLockedException>()),
    );
    final inactive = store()..licenseActive = false;
    expect(
      () => checkConnectGate(inactive, EngineMode.aether),
      throwsA(isA<EntitlementLockedException>()),
    );
  });

  testWidgets('locked without the entitlement, aetherSettings untouched', (
    tester,
  ) async {
    final (core, api) = await pumpPage(tester, store(psiphon: false));
    expect(find.byType(LockedCard), findsOneWidget);
    expect(find.text('Connect'), findsNothing);
    expect(api.saves, 0);
    await unpump(tester, core);
  });

  testWidgets('disconnected: route, country, protocol, connect', (
    tester,
  ) async {
    final s = store();
    final (core, api) = await pumpPage(tester, s);
    expect(find.text('Disconnected'), findsWidgets);
    expect(find.text('WARP + Psiphon'), findsWidgets);
    expect(find.text('Romania'), findsWidgets);
    expect(find.text('MASQUE'), findsOneWidget);
    // The pencil opens the advanced settings for the protocol.
    final pencil = tester.widget<IconButton>(
      find.ancestor(
        of: find.byIcon(Icons.edit_outlined),
        matching: find.byType(IconButton),
      ),
    );
    expect(pencil.onPressed, isNotNull);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Advanced settings'), findsWidgets);
    expect(find.text('Scan mode'), findsOneWidget);
    // Saving disconnected just saves through the core and closes.
    // The top-bar save check, as in the profile editor.
    await tester.tap(find.byIcon(Icons.check_rounded).first);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(api.saves, 1);
    expect(api.aetherSettings['common'], isA<Map<String, Object?>>());
    expect(find.text('Advanced settings saved.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));

    await tester.tap(find.text('Connect'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
    expect(s.mode, EngineMode.aether);
    expect(api.engineMode, 'aether');
    expect(api.on, isTrue);
    expect(api.reportedOpen?['connectCurrent'], isTrue);
    expect(api.reportedOpen?['connectPsiphon'], isTrue);
    expect(find.text('Disconnect'), findsOneWidget);
    await unpump(tester, core);
  });

  testWidgets('connected: disconnect and route save switch the core', (
    tester,
  ) async {
    final s = store()..mode = EngineMode.aether;
    final api = FakeAetherApi()
      ..on = true
      ..engineMode = 'aether'
      ..phase = 'connected'
      ..actualRegion = 'RO'
      ..availableRegions = ['DE', 'RO'];
    final (core, _) = await pumpPage(tester, s, api: api);
    expect(find.text('Connected'), findsWidgets);
    expect(find.text('Actual exit: Romania'), findsWidgets);

    // Route change saves through the core (live switch + rollback).
    await tester.tap(find.text('Psiphon').last);
    await tester.pump();
    await tester.pump();
    expect(api.saves, 1);
    expect(api.aetherSettings['route'], 'psiphon');
    // Protocol selector is disabled on the Psiphon-only route.
    final chip = tester.widget<ChoiceChip>(
      find.ancestor(of: find.text('WG'), matching: find.byType(ChoiceChip)),
    );
    expect(chip.onSelected, isNull);

    await tester.tap(find.text('Disconnect'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(api.on, isFalse);
    await unpump(tester, core);
  });

  testWidgets('country page: empty before first connect, saved RO kept', (
    tester,
  ) async {
    final (core, _) = await pumpPage(tester, store());
    await tester.tap(find.text('Romania').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Automatic'), findsWidgets);
    expect(find.text('Romania'), findsOneWidget);
    expect(find.text('Not available now'), findsOneWidget);
    expect(find.text('No countries yet'), findsOneWidget);
    await unpump(tester, core);
  });

  testWidgets('country page: alphabetical, exit badge, selection saves', (
    tester,
  ) async {
    final s = store()..mode = EngineMode.aether;
    final api = FakeAetherApi()
      ..on = true
      ..engineMode = 'aether'
      ..phase = 'connected'
      ..actualRegion = 'DE'
      ..availableRegions = ['RO', 'NL', 'DE'];
    final (core, _) = await pumpPage(tester, s, api: api);
    await tester.tap(find.text('Romania').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final germany = tester.getTopLeft(find.text('Germany')).dy;
    final netherlands = tester.getTopLeft(find.text('Netherlands')).dy;
    final romania = tester.getTopLeft(find.text('Romania')).dy;
    expect(germany < netherlands && netherlands < romania, isTrue);
    expect(find.text('Exit'), findsOneWidget);

    await tester.tap(find.text('Netherlands'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(api.aetherSettings['psiphonRegion'], 'NL');
    expect(find.text('Netherlands'), findsWidgets);
    await unpump(tester, core);
  });

  testWidgets('unavailable selected country is retained', (tester) async {
    final api = FakeAetherApi()..availableRegions = ['DE', 'NL'];
    final (core, _) = await pumpPage(tester, store(), api: api);
    await tester.tap(find.text('Romania').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Romania'), findsOneWidget);
    expect(find.text('Not available now'), findsOneWidget);
    expect(find.text('No countries yet'), findsNothing);
    await unpump(tester, core);
  });

  testWidgets('actions: renew confirm, scan results, apply success only', (
    tester,
  ) async {
    final (core, api) = await pumpPage(tester, store());
    await tester.scrollUntilVisible(find.text('New WARP key'), 200);
    await tester.tap(find.text('New WARP key'));
    await tester.pump();
    expect(find.text('Get a new WARP key?'), findsOneWidget);
    await tester.tap(find.text('New WARP key').last);
    await tester.pump();
    await tester.pump();
    expect(api.renewals, 1);
    expect(find.text('New WARP key is ready.'), findsWidgets);

    await tester.tap(find.text('Start scan'));
    await tester.pump();
    await tester.pump();
    expect(api.scans, 1);
    expect(find.text('162.159.198.60:500'), findsOneWidget);
    expect(find.text('42 ms'), findsOneWidget);
    expect(find.text('Apply'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pump();
    await tester.pump();
    expect(api.appliedEndpoint, '162.159.198.60:500');
    await unpump(tester, core);
  });

  testWidgets('actions disabled while connected; scan can cancel', (
    tester,
  ) async {
    final s = store()..mode = EngineMode.aether;
    final api = FakeAetherApi()
      ..on = true
      ..engineMode = 'aether'
      ..phase = 'connected'
      ..actions = {
        'scan_endpoints': {'state': 'running', 'done': 3, 'total': 12},
      };
    final (core, _) = await pumpPage(tester, s, api: api);
    await tester.scrollUntilVisible(find.text('New WARP key'), 200);
    final renew = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('New WARP key'),
        matching: find.byType(FilledButton),
      ),
    );
    expect(renew.onPressed, isNull);
    expect(find.text('Tested 3 of 12'), findsOneWidget);
    await tester.tap(find.text('Cancel scan'));
    await tester.pump();
    await tester.pump();
    expect(api.cancels, 1);
    await unpump(tester, core);
  });
}
