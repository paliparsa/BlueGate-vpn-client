import 'dart:convert';
import 'dart:io';

import 'package:bluegate_vpn/app_info.dart';
import 'package:bluegate_vpn/core/core_api.dart';
import 'package:bluegate_vpn/core/core_controller.dart';
import 'package:bluegate_vpn/core/engine_actions.dart';
import 'package:bluegate_vpn/core/license.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:bluegate_vpn/l10n/app_localizations.dart';
import 'package:bluegate_vpn/ui/app.dart';
import 'package:bluegate_vpn/ui/entitlement_gate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Security package 3 (app side): the shop's upgrade_required
/// contract. Every shape fails closed with a clear message, the
/// token and personal data survive, and normal/older-shop answers
/// are unchanged. No update button, link or banner anywhere.

const managed =
    'vless://11111111-2222-3333-4444-555555555555@example.com:443'
    '?security=tls&type=ws#License%20One';
const personal =
    'vless://11111111-2222-3333-4444-555555555555@mine.example.com:443#Mine';

Map<String, Object?> okBody({Map<String, Object?> extra = const {}}) => {
  'ok': true,
  'token': 'tok-1',
  'subscription': {
    'planName': 'Pro',
    'status': 'active',
    'expiryTime': 1893456000000,
    'usedBytes': 0,
    'totalBytes': 0,
  },
  'deviceCount': 1,
  'deviceCap': 3,
  'configs': [managed],
  'configsUpdatedAt': 123,
  ...extra,
};

LicenseClient clientAnswering(
  int status,
  Object body, {
  void Function(String path)? onPath,
}) => LicenseClient(
  transport: (method, url, headers, sent) async {
    onPath?.call(url.path);
    return (status: status, body: body is String ? body : jsonEncode(body));
  },
);

EntitlementState openEntitlements() => EntitlementState(
  kind: 'paid',
  status: 'active',
  open: {for (final e in Entitlement.values) e: true},
  validUntil: DateTime.now()
      .add(const Duration(days: 1))
      .millisecondsSinceEpoch,
  accesses: const {
    'blueGate': true,
    'mozilla': true,
    'psiphon': true,
    'personal': true,
    'decoy': true,
    'catalog': true,
  },
);

LicenseResult licenseResult() => LicenseResult(
  token: 'tok-1',
  info: const LicenseInfo(
    planName: 'Pro',
    status: 'active',
    expiryTime: 0,
    usedBytes: 0,
    totalBytes: 0,
    deviceCount: 1,
    deviceCap: 3,
    configsUpdatedAt: 1,
  ),
  configs: const [managed],
  entitlements: openEntitlements(),
);

XrayProfileStore licensedStore() {
  final store = XrayProfileStore()..addLinks(personal);
  store.applyLicense(licenseResult(), selectFirst: true);
  store.aetherCatalog = AetherCatalogState(
    revision: 1,
    defaultId: 'c1',
    items: const [AetherCatalogItem(id: 'c1', remark: 'Catalog', config: {})],
    expiresAt: DateTime.now()
        .add(const Duration(days: 1))
        .millisecondsSinceEpoch,
  );
  return store;
}

CoreController deadCore() => CoreController(
  () async => throw const CoreUnavailable(CoreProblem.starting),
);

void main() {
  group('upgrade requirement parsing', () {
    test('version comparison', () {
      expect(compareAppVersions('1.87.1', '1.88.0'), lessThan(0));
      expect(compareAppVersions('1.88', '1.88.0'), 0);
      expect(compareAppVersions('2.0.0+5', '1.99.9'), greaterThan(0));
      expect(compareAppVersions('1.87.1', '1.87.1'), 0);
      expect(cleanAppVersion(' 1.88.0 '), '1.88.0');
      expect(cleanAppVersion('latest'), isNull);
      expect(cleanAppVersion('<script>'), isNull);
      expect(cleanAppVersion(188), isNull);
    });

    test('every shop shape is read', () {
      final shapes = <Map<String, Object?>>[
        {
          'ok': false,
          'error': 'upgrade_required',
          'minAppVersion': '9.0.0',
          'message': 'too old',
        },
        {'ok': false, 'code': 'upgrade_required', 'min_app_version': '9.0.0'},
        {
          'ok': false,
          'error': {
            'code': 'upgrade_required',
            'minAppVersion': '9.0.0',
            'message': 'too old',
          },
        },
        {
          'ok': false,
          'upgrade': {'minAppVersion': '9.0.0'},
          'upgradeRequired': true,
        },
        {'ok': false, 'error': 'version_too_old'},
        {'status': 'upgrade_required', 'minAppVersion': '9.0.0'},
        // Bare minimum above this build, even on an ok answer.
        {'ok': true, 'minAppVersion': '9.0.0'},
        {'ok': false, 'minAppVersion': '9.0.0'},
      ];
      for (final shape in shapes) {
        final found = upgradeRequirementFromResponse(shape);
        expect(found, isNotNull, reason: '$shape');
      }
      expect(
        upgradeRequirementFromResponse(shapes.first)?.minAppVersion,
        '9.0.0',
      );
      expect(
        upgradeRequirementFromResponse(shapes.first)?.serverMessage,
        'too old',
      );
      // HTTP 426 alone is a demand.
      expect(
        upgradeRequirementFromResponse(const {'ok': false}, status: 426),
        isNotNull,
      );
    });

    test('normal and older-shop answers are unchanged', () {
      expect(upgradeRequirementFromResponse(okBody()), isNull);
      // A minimum this build already meets changes nothing.
      expect(
        upgradeRequirementFromResponse(
          okBody(extra: {'minAppVersion': appVersion}),
        ),
        isNull,
      );
      expect(
        upgradeRequirementFromResponse(
          okBody(extra: {'minAppVersion': '1.0.0'}),
        ),
        isNull,
      );
      // A specific error wins over a bare minimum version.
      expect(
        upgradeRequirementFromResponse(const {
          'ok': false,
          'error': 'revoked',
          'minAppVersion': '9.0.0',
        }),
        isNull,
      );
      // An unusable minimum is never shown or compared.
      expect(
        upgradeRequirementFromResponse(const {
          'ok': true,
          'minAppVersion': 'latest',
        }),
        isNull,
      );
    });
  });

  group('LicenseClient upgrade contract', () {
    final demand = {
      'ok': false,
      'error': 'upgrade_required',
      'minAppVersion': '9.0.0',
      'message': 'Update the app.',
    };

    test('every license endpoint throws upgradeRequired', () async {
      final calls = <String, Future<Object?> Function(LicenseClient)>{
        '/api/license/activate': (c) =>
            c.activate(code: 'BG-ABCD-1234-EFGH-5678', deviceId: 'd1'),
        '/api/license/configs': (c) => c.configs('tok-1'),
        '/api/license/entitlements': (c) => c.entitlements('tok-1'),
        '/api/license/app-login': (c) => c.startAppLogin(deviceId: 'd1'),
        '/api/license/app-login/status': (c) => c.pollAppLogin('code-1'),
        '/api/license/switch': (c) =>
            c.switchLicense('tok-1', licenseId: 'l2', deviceId: 'd1'),
        '/api/license/devices': (c) => c.devices(token: 'tok-1'),
        '/api/license/devices/remove': (c) =>
            c.removeDevice('dev-2', token: 'tok-1'),
      };
      for (final entry in calls.entries) {
        String? path;
        final client = clientAnswering(426, demand, onPath: (p) => path = p);
        await expectLater(
          entry.value(client),
          throwsA(
            isA<LicenseException>()
                .having((e) => e.kind, 'kind', LicenseErrorKind.upgradeRequired)
                .having((e) => e.minAppVersion, 'min', '9.0.0')
                .having((e) => e.isTransient, 'transient', isFalse),
          ),
          reason: entry.key,
        );
        expect(path, entry.key);
      }
    });

    test('ok answer above the minimum fails closed, at it succeeds', () async {
      await expectLater(
        clientAnswering(
          200,
          okBody(extra: {'minAppVersion': '9.0.0'}),
        ).configs('tok-1'),
        throwsA(
          isA<LicenseException>().having(
            (e) => e.kind,
            'kind',
            LicenseErrorKind.upgradeRequired,
          ),
        ),
      );
      final ok = await clientAnswering(
        200,
        okBody(extra: {'minAppVersion': appVersion}),
      ).configs('tok-1');
      expect(ok.configs, [managed]);
      // Older shop: no field at all.
      final legacy = await clientAnswering(200, okBody()).configs('tok-1');
      expect(legacy.configs, [managed]);
    });

    test('426 without JSON and nested revoked shapes', () async {
      await expectLater(
        clientAnswering(426, 'Upgrade Required').configs('tok-1'),
        throwsA(
          isA<LicenseException>().having(
            (e) => e.kind,
            'kind',
            LicenseErrorKind.upgradeRequired,
          ),
        ),
      );
      await expectLater(
        clientAnswering(403, {
          'ok': false,
          'error': {'code': 'revoked'},
        }).configs('tok-1'),
        throwsA(
          isA<LicenseException>().having(
            (e) => e.kind,
            'kind',
            LicenseErrorKind.revoked,
          ),
        ),
      );
    });
  });

  group('store gating', () {
    test('markUpgradeRequired locks all, keeps token and personal', () {
      final store = licensedStore();
      expect(store.can(Entitlement.connectBlueGate), isTrue);
      expect(store.aetherCatalogItems, isNotEmpty);

      store.markUpgradeRequired(minAppVersion: '9.0.0');

      expect(store.upgradeRequired, isTrue);
      expect(store.licenseUpgradeMinVersion, '9.0.0');
      expect(store.licenseActive, isFalse);
      // Token, info and personal data are preserved for after the
      // update; managed configs and the catalog are cleared.
      expect(store.licenseToken, 'tok-1');
      expect(store.licenseInfo?.planName, 'Pro');
      expect(store.profiles.map((p) => p.link), [personal]);
      expect(store.aetherCatalogItems, isEmpty);
      expect(store.aetherCatalog?.items, isEmpty);
      for (final e in Entitlement.values) {
        expect(store.can(e), isFalse, reason: e.name);
      }
      expect(store.canMozilla, isFalse);
      expect(store.canDecoy, isFalse);
      expect(store.canCatalog, isFalse);
      expect(psiphonAllowed(store), isFalse);
      expect(store.accessAllowed('blueGate'), isFalse);
      for (final mode in EngineMode.values) {
        expect(
          () => checkConnectGate(store, mode),
          throwsA(
            isA<EntitlementLockedException>()
                .having(
                  (e) => e.licenseError,
                  'licenseError',
                  LicenseErrorKind.upgradeRequired,
                )
                .having((e) => e.minAppVersion, 'min', '9.0.0'),
          ),
          reason: mode.name,
        );
      }
      expect(currentConnectionAllowed(deadCore(), store), isFalse);

      // A successful refresh after updating restores everything.
      store.applyLicense(licenseResult());
      expect(store.upgradeRequired, isFalse);
      expect(store.licenseError, isNull);
      expect(store.can(Entitlement.connectBlueGate), isTrue);
      expect(store.profiles.map((p) => p.link), [personal, managed]);
    });

    test('upgrade lock persists sealed across a restart', () async {
      final dir = await Directory.systemTemp.createTemp('bg-upgrade');
      addTearDown(() => dir.delete(recursive: true));
      final store = await XrayProfileStore.load(dir.path);
      store.addLinks(personal);
      store.applyLicense(licenseResult(), selectFirst: true);
      store.markUpgradeRequired(minAppVersion: '9.0.0');
      await store.flushSaves();

      final again = await XrayProfileStore.load(dir.path);
      expect(again.licenseToken, 'tok-1');
      expect(again.licenseError, LicenseErrorKind.upgradeRequired);
      expect(again.licenseUpgradeMinVersion, '9.0.0');
      expect(again.upgradeRequired, isTrue);
      expect(again.can(Entitlement.connectBlueGate), isFalse);
      expect(again.profiles.map((p) => p.link), [personal]);
    });
  });

  group('engine actions', () {
    final demand = {
      'ok': false,
      'error': 'upgrade_required',
      'minAppVersion': '9.0.0',
    };

    test('refreshLicense locks, backs off, keeps the token', () async {
      final store = licensedStore();
      final failure = await refreshLicense(
        deadCore(),
        store,
        client: clientAnswering(426, demand),
        force: true,
      );
      expect(failure, LicenseErrorKind.upgradeRequired);
      expect(store.upgradeRequired, isTrue);
      expect(store.licenseToken, 'tok-1');
      expect(store.profiles.map((p) => p.link), [personal]);
      expect(store.can(Entitlement.connectPersonal), isFalse);
      expect(store.licenseRefreshNotBefore, isNotNull);
    });

    test('refreshEntitlements and devices lock the same way', () async {
      final store = licensedStore();
      await refreshEntitlements(
        store,
        client: clientAnswering(426, demand),
        force: true,
      );
      expect(store.upgradeRequired, isTrue);
      expect(store.profiles.map((p) => p.link), [personal]);

      final store2 = licensedStore();
      await expectLater(
        refreshLicenseDevices(store2, client: clientAnswering(426, demand)),
        throwsA(isA<LicenseException>()),
      );
      expect(store2.upgradeRequired, isTrue);
      expect(store2.licenseToken, 'tok-1');
      expect(store2.profiles.map((p) => p.link), [personal]);

      final store3 = licensedStore();
      await expectLater(
        removeLicenseDevice(
          store3,
          'dev-2',
          client: clientAnswering(403, {'ok': false, 'error': 'revoked'}),
        ),
        throwsA(isA<LicenseException>()),
      );
      expect(store3.licenseError, LicenseErrorKind.revoked);
      expect(store3.profiles.map((p) => p.link), [personal]);
      expect(store3.can(Entitlement.connectBlueGate), isFalse);
    });

    test('activate upgrade locks an existing license too', () async {
      final store = licensedStore();
      await expectLater(
        activateLicense(
          deadCore(),
          store,
          'BG-ABCD-1234-EFGH-5678',
          client: clientAnswering(426, demand),
        ),
        throwsA(isA<LicenseException>()),
      );
      expect(store.upgradeRequired, isTrue);
      expect(store.licenseToken, 'tok-1');
      expect(store.profiles.map((p) => p.link), [personal]);
    });

    test('switch upgrade does not resurrect the old gates', () async {
      final store = licensedStore();
      await expectLater(
        switchLicenseTo(
          deadCore(),
          store,
          'l2',
          client: clientAnswering(426, demand),
        ),
        throwsA(isA<LicenseException>()),
      );
      expect(store.upgradeRequired, isTrue);
      expect(store.licenseToken, 'tok-1');
      expect(store.can(Entitlement.connectBlueGate), isFalse);
      expect(store.profiles.map((p) => p.link), [personal]);
    });

    test('cutoff after the shop switched clears managed configs', () async {
      final store = licensedStore();
      final client = LicenseClient(
        transport: (method, url, headers, sent) async {
          if (url.path.endsWith('/switch')) {
            return (status: 200, body: jsonEncode(okBody()));
          }
          return (
            status: 403,
            body: jsonEncode({'ok': false, 'error': 'revoked'}),
          );
        },
      );
      await expectLater(
        switchLicenseTo(deadCore(), store, 'l2', client: client),
        throwsA(isA<LicenseException>()),
      );
      expect(store.licenseError, LicenseErrorKind.revoked);
      expect(store.licenseActive, isFalse);
      expect(store.profiles.map((p) => p.link), [personal]);
      expect(store.aetherCatalog?.items ?? const [], isEmpty);
      expect(store.can(Entitlement.connectBlueGate), isFalse);
    });
    test('ambiguous switch failure does not resurrect old gates', () async {
      // Security package 5: the switch call's answer was lost
      // (proxy 502, not the license API): the shop may already
      // have switched, so the old entitlement must not come back.
      final store = licensedStore();
      expect(store.can(Entitlement.connectBlueGate), isTrue);
      await expectLater(
        switchLicenseTo(
          deadCore(),
          store,
          'l2',
          client: clientAnswering(502, '<html>bad gateway</html>'),
        ),
        throwsA(isA<LicenseException>()),
      );
      expect(store.entitlementState, isNull);
      expect(store.can(Entitlement.connectBlueGate), isFalse);
      expect(store.licenseToken, 'tok-1');

      // A definitive shop refusal did not switch: old gates stay.
      final refused = licensedStore();
      await expectLater(
        switchLicenseTo(
          deadCore(),
          refused,
          'l2',
          client: clientAnswering(503, {'ok': false, 'error': 'busy'}),
        ),
        throwsA(isA<LicenseException>()),
      );
      expect(refused.can(Entitlement.connectBlueGate), isTrue);
    });
  });

  group('locked card message', () {
    for (final locale in [const Locale('en'), const Locale('fa')]) {
      testWidgets('clear ${locale.languageCode} text, no button', (
        tester,
      ) async {
        final store = licensedStore()
          ..markUpgradeRequired(minAppVersion: '9.0.0');
        await tester.pumpWidget(
          MaterialApp(
            locale: locale,
            localizationsDelegates: VpnApp.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: LockedCard(core: deadCore(), store: store),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final l = await AppLocalizations.delegate.load(locale);
        expect(
          find.text(l.licenseErrUpgradeRequiredMin('9.0.0')),
          findsOneWidget,
        );
        // No update button, sign-in button, renew button or link.
        expect(find.byType(FilledButton), findsNothing);
        expect(find.byType(OutlinedButton), findsNothing);
        expect(find.byType(TextButton), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
