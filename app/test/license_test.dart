import 'dart:async';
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
import 'package:bluegate_vpn/ui/backup.dart';
import 'package:bluegate_vpn/ui/profile_components.dart';
import 'package:bluegate_vpn/ui/profiles_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const vless =
    'vless://11111111-2222-3333-4444-555555555555@example.com:443'
    '?security=tls&type=ws#License%20One';
const trojan = 'trojan://secret@trojan.example.org:8443#License%20Two';
const manual =
    'vless://11111111-2222-3333-4444-555555555555@mine.example.com:443#Mine';

Map<String, Object?> okBody({
  String? token = 'tok-1',
  List<String> configs = const [vless, trojan],
}) => {
  'ok': true,
  'token': ?token,
  'device': {'id': 'd1', 'name': 'pc', 'platform': 'linux'},
  'subscription': {
    'planName': 'Pro 100GB',
    'status': 'active',
    'expiryTime': 1893456000000,
    'usedBytes': 1024,
    'totalBytes': 107374182400,
  },
  'deviceCount': 1,
  'deviceCap': 3,
  'configs': configs,
  'configsUpdatedAt': 123,
};

void main() {
  test('appVersion default matches pubspec (never 0.0.0)', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final v = RegExp(
      r'^version:\s*(\d+\.\d+\.\d+)',
      multiLine: true,
    ).firstMatch(pubspec)!.group(1);
    expect(appVersion, v);
  });

  group('license code formatting', () {
    test('groups, uppercases, and accepts paste forms', () {
      expect(
        formatLicenseCode('bg-abcd-1234-efgh-5678'),
        'BG-ABCD-1234-EFGH-5678',
      );
      expect(formatLicenseCode('ABCD1234EFGH5678'), 'BG-ABCD-1234-EFGH-5678');
      expect(
        formatLicenseCode(' bg abcd 1234 efgh 5678 '),
        'BG-ABCD-1234-EFGH-5678',
      );
      expect(formatLicenseCode('bgab'), 'BG-AB');
      expect(isValidLicenseCode('BG-ABCD-1234-EFGH-5678'), isTrue);
      expect(isValidLicenseCode('BG-ABCD-1234'), isFalse);
      // Crockford excludes I, L, O, U.
      expect(isValidLicenseCode('BG-ABCI-1234-EFGH-5678'), isFalse);
    });
  });

  group('LicenseClient', () {
    test('activate sends the contract and parses the answer', () async {
      late String method;
      late Uri url;
      late Map<String, String> headers;
      late Map<String, Object?> sent;
      final client = LicenseClient(
        transport: (m, u, h, body) async {
          method = m;
          url = u;
          headers = h;
          sent = jsonDecode(body!) as Map<String, Object?>;
          return (status: 200, body: jsonEncode(okBody()));
        },
      );
      final result = await client.activate(
        code: 'abcd1234efgh5678',
        deviceId: 'bg-device-1',
      );
      expect(method, 'POST');
      expect(url.toString(), '$kBlueGateShopBaseUrl/api/license/activate');
      expect(headers['Content-Type'], 'application/json');
      expect(sent['code'], 'BG-ABCD-1234-EFGH-5678');
      expect(sent['deviceId'], 'bg-device-1');
      expect(sent['platform'], Platform.operatingSystem);
      expect(sent['deviceName'], isNot('localhost'));
      expect((sent['deviceName'] as String).isNotEmpty, isTrue);
      expect(sent['appVersion'], appVersion);
      expect(appVersion, isNot('0.0.0'));
      expect(result.token, 'tok-1');
      expect(result.info.planName, 'Pro 100GB');
      expect(result.info.deviceCap, 3);
      expect(result.configs, [vless, trojan]);
    });

    test('device name never localhost (v1.42.0)', () {
      expect(
        LicenseClient.cleanDeviceName('localhost', 'android'),
        'Android device',
      );
      expect(
        LicenseClient.cleanDeviceName('Galaxy S24', 'android'),
        'Galaxy S24',
      );
      expect(LicenseClient.cleanDeviceName(null, 'windows'), 'Windows PC');
      expect(
        LicenseClient.cleanDeviceName('DESKTOP-ABC', 'windows'),
        'DESKTOP-ABC',
      );
    });

    test('configs and deactivate send the bearer token', () async {
      final seen = <String>[];
      final client = LicenseClient(
        transport: (m, u, h, body) async {
          seen.add('$m ${u.path} ${h['Authorization']}');
          return (
            status: 200,
            body: jsonEncode(
              u.path.endsWith('deactivate')
                  ? {'ok': true, 'deviceCount': 0, 'deviceCap': 3}
                  : okBody(token: null),
            ),
          );
        },
      );
      await client.configs('tok-9');
      final after = await client.deactivate('tok-9');
      expect(seen, [
        'POST /api/license/configs Bearer tok-9',
        'POST /api/license/deactivate Bearer tok-9',
      ]);
      expect(after.deviceCount, 0);
    });

    test('server errors map to kinds', () async {
      const cases = {
        'invalid_code': LicenseErrorKind.invalidCode,
        'revoked': LicenseErrorKind.revoked,
        'expired': LicenseErrorKind.expired,
        'depleted': LicenseErrorKind.depleted,
        'disabled': LicenseErrorKind.disabled,
        'device_limit': LicenseErrorKind.deviceLimit,
        'rate_limited': LicenseErrorKind.rateLimited,
        'upstream_unavailable': LicenseErrorKind.upstream,
        'busy': LicenseErrorKind.busy,
        'provider': LicenseErrorKind.upstream,
        'internal': LicenseErrorKind.upstream,
        'unauthorized': LicenseErrorKind.unauthorized,
        'deleted': LicenseErrorKind.unauthorized,
        'not_found': LicenseErrorKind.unauthorized,
        'whatever': LicenseErrorKind.unauthorized, // token + 403
      };
      for (final entry in cases.entries) {
        final client = LicenseClient(
          transport: (m, u, h, body) async => (
            status: 403,
            body: jsonEncode({'ok': false, 'error': entry.key}),
          ),
        );
        await expectLater(
          client.configs('t'),
          throwsA(
            isA<LicenseException>().having((e) => e.kind, 'kind', entry.value),
          ),
          reason: entry.key,
        );
      }
    });
    test('non-API answers are server errors, never a bad code', () async {
      final cases = <(int, String), LicenseErrorKind>{
        // Shop not deployed there / landing page HTML.
        (404, '<html>not found</html>'): LicenseErrorKind.server,
        (200, '<html>BlueGateShop</html>'): LicenseErrorKind.server,
        (502, 'Bad Gateway'): LicenseErrorKind.server,
        (404, '{"ok":false}'): LicenseErrorKind.server,
        (500, '{"ok":false,"error":"boom"}'): LicenseErrorKind.server,
        (429, '{"ok":false}'): LicenseErrorKind.rateLimited,
      };
      for (final entry in cases.entries) {
        final client = LicenseClient(
          transport: (m, u, h, body) async =>
              (status: entry.key.$1, body: entry.key.$2),
        );
        await expectLater(
          client.activate(code: 'BG-ABCD-1234-EFGH-5678', deviceId: 'd1'),
          throwsA(
            isA<LicenseException>().having((e) => e.kind, 'kind', entry.value),
          ),
          reason: '${entry.key}',
        );
      }
      // An ok answer without the token is a server problem too.
      final noToken = LicenseClient(
        transport: (m, u, h, body) async =>
            (status: 200, body: jsonEncode(okBody(token: null))),
      );
      await expectLater(
        noToken.activate(code: 'BG-ABCD-1234-EFGH-5678', deviceId: 'd1'),
        throwsA(
          isA<LicenseException>().having(
            (e) => e.kind,
            'kind',
            LicenseErrorKind.server,
          ),
        ),
      );
    });
  });

  group('license in the profile store', () {
    LicenseResult result(List<String> configs, {String? token = 'tok-1'}) =>
        LicenseResult(
          token: token,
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
          configs: configs,
        );

    test('apply replaces the managed group and guards it', () {
      final store = XrayProfileStore()..addLinks(manual);
      store.applyLicense(result([vless, trojan]), selectFirst: true);
      expect(store.hasLicense, isTrue);
      expect(store.licenseActive, isTrue);
      expect(store.selected?.link, vless);
      expect(store.countOf(XrayProfileStore.licenseSubscriptionId), 2);

      // Managed: no hand delete of profile or group.
      final licenseProfile = store.profiles.firstWhere(
        (p) => p.subscriptionId == XrayProfileStore.licenseSubscriptionId,
      );
      store.deleteProfile(licenseProfile.id);
      store.deleteSubscription(XrayProfileStore.licenseSubscriptionId);
      expect(store.profiles.length, 3);

      // Sync replaces wholesale; selection follows its link.
      store.select(store.profiles.firstWhere((p) => p.link == trojan).id);
      final changed = store.applyLicense(result([trojan], token: null));
      expect(changed, isFalse);
      expect(store.selected?.link, trojan);
      expect(store.profiles.map((p) => p.link), [manual, trojan]);

      // Selected vanished: falls to the first license profile.
      final changed2 = store.applyLicense(result([vless], token: null));
      expect(changed2, isTrue);
      expect(store.selected?.link, vless);

      store.markLicenseInactive(LicenseErrorKind.expired);
      expect(store.licenseActive, isFalse);
      // Package 3 cutoff: managed configs cleared, personal kept.
      expect(store.profiles.map((p) => p.link), [manual]);

      store.clearLicense();
      expect(store.hasLicense, isFalse);
      expect(store.profiles.map((p) => p.link), [manual]);
    });

    test('duplicate license configs keep unique ids (important 3)', () {
      final store = XrayProfileStore();
      store.applyLicense(result([vless, vless]), selectFirst: true);
      final ids = store.profiles.map((p) => p.id).toList();
      expect(ids.toSet().length, 2);
      store.applyLicense(result([vless, vless], token: null));
      expect(store.profiles.map((p) => p.id), ids);
    });

    test('device id, token, and info persist', () async {
      final dir = await Directory.systemTemp.createTemp('bg-license');
      addTearDown(() => dir.delete(recursive: true));
      final store = await XrayProfileStore.load(dir.path);
      final deviceId = store.ensureDeviceId();
      expect(deviceId.length, greaterThanOrEqualTo(8));
      store.applyLicense(result([vless]), selectFirst: true);
      final saved = File('${dir.path}/xray-profiles.json');
      for (var i = 0; i < 100 && !saved.existsSync(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      // The queued save after applyLicense may lag the first write.
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final again = await XrayProfileStore.load(dir.path);
      expect(again.deviceId, deviceId);
      expect(again.licenseToken, 'tok-1');
      expect(again.licenseInfo?.planName, 'Pro');
      expect(again.licenseActive, isTrue);
      expect(again.selected?.link, vless);
    });

    test('refresh entitlement error cuts off and clears managed', () async {
      final store = XrayProfileStore();
      store.applyLicense(result([vless]), selectFirst: true);
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      final client = LicenseClient(
        transport: (m, u, h, body) async =>
            (status: 403, body: jsonEncode({'ok': false, 'error': 'expired'})),
      );
      await refreshLicense(core, store, client: client, force: true);
      expect(store.licenseActive, isFalse);
      expect(store.licenseError, LicenseErrorKind.expired);
      expect(store.profiles, isEmpty);

      // A transient failure changes nothing.
      final flaky = LicenseClient(
        transport: (m, u, h, body) async =>
            throw const LicenseException(LicenseErrorKind.network),
      );
      store.applyLicense(result([vless], token: null));
      await refreshLicense(core, store, client: flaky, force: true);
      expect(store.licenseActive, isTrue);
    });

    test('deactivate forgets locally even when the shop is down', () async {
      final store = XrayProfileStore()..addLinks(manual);
      store.applyLicense(result([vless]), selectFirst: true);
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      final client = LicenseClient(
        transport: (m, u, h, body) async =>
            throw const LicenseException(LicenseErrorKind.network),
      );
      await deactivateLicense(core, store, client: client);
      expect(store.hasLicense, isFalse);
      expect(store.profiles.map((p) => p.link), [manual]);
    });

    // Audit package 1 (v1.47.0).
    test('connect gate covers both engines, mode switch included', () {
      final store = XrayProfileStore()..addLinks(manual);
      store.entitlementState = EntitlementState(
        kind: 'paid',
        status: 'active',
        open: {
          for (final e in Entitlement.values)
            e: e == Entitlement.connectPersonal,
        },
        validUntil: DateTime.now()
            .add(const Duration(days: 1))
            .millisecondsSinceEpoch,
      );
      checkConnectGate(store, EngineMode.xray);
      expect(
        () => checkConnectGate(store, EngineMode.mozilla),
        throwsA(isA<EntitlementLockedException>()),
      );
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      // Desktop status is absent, so the actual engine reads as
      // Mozilla and enforcement must not let it stay connected.
      expect(currentConnectionAllowed(core, store), isFalse);
    });

    Map<String, Object?> accessBody({
      String? token = 'tok-9',
      String trafficMode = 'access',
      Map<String, bool> accesses = const {
        'blueGate': false,
        'mozilla': true,
        'psiphon': false,
        'personal': true,
        'decoy': false,
        'catalog': false,
      },
      bool? configsExpected,
      bool psiphonEntitlement = false,
    }) {
      final body = okBody(token: token, configs: const []);
      body['subscription'] = {
        'planName': 'App access',
        'planKind': 'app',
        'trafficMode': trafficMode,
        'accesses': accesses,
        'deliveryMode': 'app',
        'status': 'active',
        'expiryTime': 1893456000000,
        'usedBytes': 0,
        'totalBytes': 0,
      };
      if (configsExpected != null) body['configsExpected'] = configsExpected;
      body['licenses'] = [
        {
          'id': 'app-1',
          'kind': 'paid',
          'planName': 'App access',
          'planKind': 'app',
          'trafficMode': trafficMode,
          'accesses': accesses,
          'deliveryMode': 'app',
          'configsExpected': configsExpected,
          'expiryTime': 1893456000000,
          'usedBytes': 0,
          'totalBytes': 0,
          'deviceCount': 1,
          'deviceCap': 3,
          'current': true,
        },
      ];
      // Real signed entitlement fixtures: tok-9 (trial, Psiphon
      // absent/closed) and bgt_test-device-token (paid, Psiphon open).
      body.addAll({
        'kind': psiphonEntitlement ? 'paid' : 'trial',
        'licenseStatus': 'active',
        'entitlements': {
          for (final e in Entitlement.values)
            e.name:
                (e != Entitlement.backup || psiphonEntitlement) &&
                (e != Entitlement.connectPsiphon || psiphonEntitlement) &&
                (e != Entitlement.connectDecoy || psiphonEntitlement) &&
                (e != Entitlement.connectCatalog || psiphonEntitlement),
        },
        'entitlementToken': psiphonEntitlement
            ? 'eyJ2IjoyLCJzdWJJZCI6InMxIiwidXNlcklkIjoidTEiLCJraW5kIjoicGFpZCIsInN0YXR1cyI6ImFjdGl2ZSIsImVudGl0bGVtZW50cyI6eyJwZXJzb25hbFByb2ZpbGVzIjp0cnVlLCJhZGRBY2NvdW50Ijp0cnVlLCJjb25uZWN0Qmx1ZUdhdGUiOnRydWUsImNvbm5lY3RQZXJzb25hbCI6dHJ1ZSwicGVyc29uYWxTdWJzY3JpcHRpb25zIjp0cnVlLCJ3aXJlR3VhcmQiOnRydWUsImdyb3Vwc0NoYWlucyI6dHJ1ZSwicm91dGluZ0Ruc0NvcmUiOnRydWUsImJhY2t1cCI6dHJ1ZSwiY29ubmVjdFBzaXBob24iOnRydWUsImNvbm5lY3RNb3ppbGxhIjp0cnVlLCJjb25uZWN0RGVjb3kiOnRydWUsImNvbm5lY3RDYXRhbG9nIjp0cnVlfSwidXNhZ2VDb21wbGV0ZSI6dHJ1ZSwidXNhZ2VVbmNlcnRhaW4iOmZhbHNlLCJkZXZpY2VJZCI6ImRldjEiLCJpYXQiOjE3MDAwMDAwMDAwMDAsImV4cCI6MTg5MzQ1NjAwMDAwMH0.MKZsJ8wzuIN8DM8dsEc1QAqrvnCMUOZNx9RGwawUSMg'
            : 'eyJ2IjoyLCJzdWJJZCI6InMxIiwidXNlcklkIjoidTEiLCJraW5kIjoidHJpYWwiLCJzdGF0dXMiOiJhY3RpdmUiLCJlbnRpdGxlbWVudHMiOnsicGVyc29uYWxQcm9maWxlcyI6dHJ1ZSwiYWRkQWNjb3VudCI6dHJ1ZSwiY29ubmVjdEJsdWVHYXRlIjp0cnVlLCJjb25uZWN0UGVyc29uYWwiOnRydWUsInBlcnNvbmFsU3Vic2NyaXB0aW9ucyI6dHJ1ZSwid2lyZUd1YXJkIjp0cnVlLCJncm91cHNDaGFpbnMiOnRydWUsInJvdXRpbmdEbnNDb3JlIjp0cnVlLCJiYWNrdXAiOmZhbHNlLCJjb25uZWN0UHNpcGhvbiI6ZmFsc2UsImNvbm5lY3RNb3ppbGxhIjp0cnVlLCJjb25uZWN0RGVjb3kiOmZhbHNlLCJjb25uZWN0Q2F0YWxvZyI6ZmFsc2V9LCJ1c2FnZUNvbXBsZXRlIjp0cnVlLCJ1c2FnZVVuY2VydGFpbiI6ZmFsc2UsImRldmljZUlkIjoiZDEiLCJpYXQiOjE3MDAwMDAwMDAwMDAsImV4cCI6MTg5MzQ1NjAwMDAwMH0.yMaRTZZ-Ru2Ddt1V5tTJJoYeO5wXfdR8KYdefz1E1ik',
        'entitlementValidUntil': 1893456000000,
      });
      return body;
    }

    test('access-only code sign-in lands in Mozilla, personal kept', () async {
      final store = XrayProfileStore()..addLinks(manual);
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      final client = LicenseClient(
        transport: (m, u, h, body) async =>
            (status: 200, body: jsonEncode(accessBody())),
      );
      await activateLicense(
        core,
        store,
        'BG-ABCD-1234-EFGH-5678',
        client: client,
      );
      expect(store.hasLicense, isTrue);
      expect(store.licenseActive, isTrue);
      expect(store.mode, EngineMode.mozilla);
      expect(store.profiles.map((p) => p.link), [manual]);
      expect(store.selected?.link, manual);
      expect(store.licenseInfo?.planKind, 'app');
      expect(store.licenseInfo?.trafficMode, 'access');
      expect(store.licenseInfo?.accesses['blueGate'], isFalse);
      expect(store.licenseInfo?.deliveryMode, 'app');
      expect(store.licenseInfo?.configsNotExpected, isTrue);
      expect(store.licenses.single.configsNotExpected, isTrue);
      final restored = LicenseInfo.fromJson(store.licenseInfo!.toJson())!;
      expect(restored.trafficMode, 'access');
      expect(restored.accesses['mozilla'], isTrue);
      expect(restored.configsNotExpected, isTrue);
    });

    test('access-only Telegram sign-in lands in Psiphon', () async {
      final store = XrayProfileStore();
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      final client = LicenseClient(
        transport: (m, u, h, body) async => (
          status: 200,
          body: jsonEncode(
            accessBody(
              token: null,
              accesses: const {
                'blueGate': false,
                'mozilla': false,
                'psiphon': true,
                'personal': false,
                'decoy': false,
                'catalog': true,
              },
              psiphonEntitlement: true,
            ),
          ),
        ),
      );
      await completeTelegramLogin(
        core,
        store,
        const AppLoginPoll(status: 'approved', token: 'bgt_test-device-token'),
        client: client,
      );
      expect(store.hasLicense, isTrue);
      expect(store.mode, EngineMode.aether);
      expect(store.profiles, isEmpty);
      expect(store.selected, isNull);
    });

    test('BlueGate-disabled fixed plan lands on personal profile', () async {
      final store = XrayProfileStore()..addLinks(manual);
      store.setMode(EngineMode.mozilla);
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      final client = LicenseClient(
        transport: (m, u, h, body) async => (
          status: 200,
          body: jsonEncode(
            accessBody(
              trafficMode: 'fixed',
              configsExpected: false,
              accesses: const {
                'blueGate': false,
                'mozilla': false,
                'psiphon': false,
                'personal': true,
                'decoy': false,
                'catalog': false,
              },
            ),
          ),
        ),
      );
      await activateLicense(
        core,
        store,
        'BG-ABCD-1234-EFGH-5678',
        client: client,
      );
      expect(store.mode, EngineMode.xray);
      expect(store.selected?.link, manual);
      expect(store.licenseInfo?.configsExpected, isFalse);
    });

    test(
      'refresh to access-only clears managed, broken volume keeps state',
      () async {
        final store = XrayProfileStore()..addLinks(manual);
        store.applyLicense(result([vless], token: 'tok-9'), selectFirst: true);
        final core = CoreController(
          () async => throw const CoreUnavailable(CoreProblem.starting),
        );
        final accessClient = LicenseClient(
          transport: (m, u, h, body) async =>
              (status: 200, body: jsonEncode(accessBody(token: null))),
        );
        expect(
          await refreshLicense(core, store, client: accessClient, force: true),
          isNull,
        );
        expect(store.profiles.map((p) => p.link), [manual]);
        expect(store.selected?.link, manual);
        expect(store.mode, EngineMode.mozilla);
        expect(store.licenseInfo?.trafficMode, 'access');

        final brokenClient = LicenseClient(
          transport: (m, u, h, body) async => (
            status: 200,
            body: jsonEncode(
              accessBody(
                token: null,
                trafficMode: 'fixed',
                configsExpected: true,
                accesses: const {
                  'blueGate': true,
                  'mozilla': true,
                  'psiphon': false,
                  'personal': true,
                  'decoy': false,
                  'catalog': false,
                },
              ),
            ),
          ),
        );
        expect(
          await refreshLicense(core, store, client: brokenClient, force: true),
          LicenseErrorKind.upstream,
        );
        expect(store.profiles.map((p) => p.link), [manual]);
        expect(store.licenseInfo?.trafficMode, 'access');
        expect(store.mode, EngineMode.mozilla);
      },
    );

    test('switch to access-only works, broken switch rolls back', () async {
      final store = XrayProfileStore()..addLinks(manual);
      store.applyLicense(
        result([vless], token: 'old-token'),
        selectFirst: true,
      );
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      final accessClient = LicenseClient(
        transport: (m, u, h, body) async => (
          status: 200,
          body: jsonEncode(
            accessBody(token: u.path.endsWith('switch') ? 'tok-9' : null),
          ),
        ),
      );
      await switchLicenseTo(core, store, 'app-1', client: accessClient);
      expect(store.licenseToken, 'tok-9');
      expect(store.mode, EngineMode.mozilla);
      expect(store.profiles.map((p) => p.link), [manual]);
      expect(store.selected?.link, manual);

      final brokenClient = LicenseClient(
        transport: (m, u, h, body) async => (
          status: 200,
          body: jsonEncode(
            accessBody(
              token: u.path.endsWith('switch') ? 'new-token' : null,
              trafficMode: 'unlimited',
              accesses: const {
                'blueGate': true,
                'mozilla': true,
                'psiphon': false,
                'personal': true,
                'decoy': false,
                'catalog': false,
              },
            ),
          ),
        ),
      );
      await expectLater(
        switchLicenseTo(core, store, 'volume-1', client: brokenClient),
        throwsA(
          isA<LicenseException>().having(
            (e) => e.kind,
            'kind',
            LicenseErrorKind.upstream,
          ),
        ),
      );
      expect(store.licenseToken, 'tok-9');
      expect(store.mode, EngineMode.mozilla);
      expect(store.profiles.map((p) => p.link), [manual]);
      expect(store.licenseInfo?.trafficMode, 'access');
    });

    // Package 3: per-plan access enforcement + devices + cutoff.
    EntitlementState accessState(Map<String, bool> accesses) =>
        EntitlementState(
          kind: 'paid',
          status: 'active',
          open: {for (final e in Entitlement.values) e: true},
          validUntil: DateTime.now()
              .add(const Duration(days: 1))
              .millisecondsSinceEpoch,
          accesses: accesses,
        );

    test('signed access snapshot parses, persists, tamper locks', () {
      const token =
          'eyJ2IjoyLCJzdWJJZCI6InMxIiwidXNlcklkIjoidTEiLCJraW5kIjoicGFpZCIsInN0YXR1cyI6ImFjdGl2ZSIsImVudGl0bGVtZW50cyI6eyJwZXJzb25hbFByb2ZpbGVzIjp0cnVlLCJhZGRBY2NvdW50Ijp0cnVlLCJjb25uZWN0Qmx1ZUdhdGUiOnRydWUsImNvbm5lY3RQZXJzb25hbCI6dHJ1ZSwicGVyc29uYWxTdWJzY3JpcHRpb25zIjp0cnVlLCJ3aXJlR3VhcmQiOnRydWUsImdyb3Vwc0NoYWlucyI6dHJ1ZSwicm91dGluZ0Ruc0NvcmUiOnRydWUsImJhY2t1cCI6dHJ1ZSwiY29ubmVjdFBzaXBob24iOnRydWV9LCJhY2Nlc3NTbmFwc2hvdCI6eyJwbGFuS2luZCI6ImFwcCIsInRyYWZmaWNNb2RlIjoiYWNjZXNzIiwiYWNjZXNzZXMiOnsiYmx1ZUdhdGUiOmZhbHNlLCJtb3ppbGxhIjp0cnVlLCJwc2lwaG9uIjpmYWxzZSwicGVyc29uYWwiOnRydWUsImRlY295IjpmYWxzZSwiY2F0YWxvZyI6ZmFsc2V9LCJjb25maWdzRXhwZWN0ZWQiOmZhbHNlLCJleHBpcnlUaW1lIjoxODkzNDU2MDAwMDAwLCJ0b3RhbEJ5dGVzIjowLCJ1c2VkQnl0ZXMiOjAsImRldmljZUNhcCI6MiwiZGV2aWNlQ291bnQiOjF9LCJkZXZpY2VJZCI6ImQxIiwiaWF0IjoxNzAwMDAwMDAwMDAwLCJleHAiOjE4OTM0NTYwMDAwMDB9.cRzidVcvhvQWYl_I5pKgwst_e5nAf0W9UEZYzqwoK7o';
      Map<String, Object?> body(Map<String, bool> accesses) => {
        'kind': 'paid',
        'licenseStatus': 'active',
        'entitlements': {for (final e in Entitlement.values) e.name: true},
        'entitlementToken': token,
        'entitlementValidUntil': 1893456000000,
        'accessSnapshot': {
          'planKind': 'app',
          'trafficMode': 'access',
          'accesses': accesses,
          'configsExpected': false,
          'expiryTime': 1893456000000,
          'deviceCap': 2,
          'deviceCount': 1,
        },
      };
      const signed = {
        'blueGate': false,
        'mozilla': true,
        'psiphon': false,
        'personal': true,
        'decoy': false,
        'catalog': false,
      };
      final state = EntitlementState.fromResponse(
        body(signed),
        deviceToken: 'tok-access',
      )!;
      expect(state.signatureValid, isTrue);
      expect(state.accesses, signed);
      expect(state.planKind, 'app');
      expect(state.configsNotExpected, isTrue);
      expect(state.deviceCap, 2);
      final restored = EntitlementState.fromJson(
        state.toJson(),
        deviceToken: 'tok-access',
      )!;
      expect(restored.signatureValid, isTrue);
      expect(restored.accesses, signed);
      // Flipping a signed access in the answer/storage locks all.
      final tampered = EntitlementState.fromResponse(
        body({...signed, 'psiphon': true}),
        deviceToken: 'tok-access',
      )!;
      expect(tampered.signatureValid, isFalse);
      expect(tampered.allows(Entitlement.addAccount), isFalse);
    });

    test('shop v3 snapshot: fixed depleted cuts BlueGate/Decoy only', () {
      const token =
          'eyJ2IjozLCJzdWJJZCI6InMxIiwidXNlcklkIjoidTEiLCJraW5kIjoicGFpZCIsInN0YXR1cyI6ImRlcGxldGVkIiwicmVhc29uIjoiZGVwbGV0ZWQiLCJlbnRpdGxlbWVudHMiOnsicGVyc29uYWxQcm9maWxlcyI6dHJ1ZSwiYWRkQWNjb3VudCI6dHJ1ZSwiY29ubmVjdFBlcnNvbmFsIjp0cnVlLCJwZXJzb25hbFN1YnNjcmlwdGlvbnMiOnRydWUsIndpcmVHdWFyZCI6dHJ1ZSwiZ3JvdXBzQ2hhaW5zIjp0cnVlLCJyb3V0aW5nRG5zQ29yZSI6dHJ1ZSwiYmFja3VwIjp0cnVlLCJjb25uZWN0UHNpcGhvbiI6dHJ1ZSwiY29ubmVjdE1vemlsbGEiOnRydWUsImNvbm5lY3RCbHVlR2F0ZSI6ZmFsc2UsImNvbm5lY3REZWNveSI6ZmFsc2UsImNvbm5lY3RDYXRhbG9nIjpmYWxzZX0sImFjY2Vzc1NuYXBzaG90Ijp7InZlcnNpb24iOjEsInN0YXR1cyI6ImRlcGxldGVkIiwicmVhc29uIjoiZGVwbGV0ZWQiLCJwbGFuTmFtZSI6IkZpeGVkIiwicGxhbktpbmQiOiJhcHAiLCJraW5kIjoicGFpZCIsInRyYWZmaWNNb2RlIjoiZml4ZWQiLCJkZWxpdmVyeU1vZGUiOiJhcHAiLCJjYXRhbG9nQXVkaWVuY2UiOiJwYWlkIiwiY29uZmlnc0V4cGVjdGVkIjpmYWxzZSwicHVyY2hhc2VkQ29uZmlnc0V4cGVjdGVkIjp0cnVlLCJkdXJhdGlvbkRheXMiOjMwLCJleHBpcnlUaW1lIjoxODkzNDU2MDAwMDAwLCJyZW1haW5pbmdNcyI6MTAwMCwidXNlZEJ5dGVzIjoxMDAsInRvdGFsQnl0ZXMiOjEwMCwicmVtYWluaW5nQnl0ZXMiOjAsImRldmljZUNhcCI6MiwiZGV2aWNlQ291bnQiOjEsImRldmljZXMiOltdLCJhY2Nlc3NlcyI6eyJibHVlR2F0ZSI6dHJ1ZSwibW96aWxsYSI6dHJ1ZSwicHNpcGhvbiI6dHJ1ZSwicGVyc29uYWwiOnRydWUsImRlY295Ijp0cnVlLCJjYXRhbG9nIjp0cnVlfSwiZWZmZWN0aXZlQWNjZXNzZXMiOnsiYmx1ZUdhdGUiOmZhbHNlLCJtb3ppbGxhIjp0cnVlLCJwc2lwaG9uIjp0cnVlLCJwZXJzb25hbCI6dHJ1ZSwiZGVjb3kiOmZhbHNlLCJjYXRhbG9nIjpmYWxzZX19LCJkZXZpY2VJZCI6ImQxIiwiaWF0IjoxNzAwMDAwMDAwMDAwLCJleHAiOjE4OTM0NTYwMDAwMDB9.FR9rhHHRZ3PswS6HIBjBaj5z-HGyu7Lsyu_8XfkvHCQ';
      final state = EntitlementState.fromResponse({
        'kind': 'paid',
        'licenseStatus': 'depleted',
        'statusReason': 'depleted',
        'entitlements': {
          for (final e in Entitlement.values)
            e.name:
                e != Entitlement.connectBlueGate &&
                e != Entitlement.connectDecoy &&
                e != Entitlement.connectCatalog,
        },
        'entitlementToken': token,
        'entitlementValidUntil': 1893456000000,
        'accesses': const {
          'blueGate': false,
          'mozilla': true,
          'psiphon': true,
          'personal': true,
          'decoy': false,
          'catalog': false,
        },
      }, deviceToken: 'tok-v3')!;
      expect(state.signatureValid, isTrue);
      expect(state.isActive, isTrue);
      expect(state.reason, 'depleted');
      expect(state.deliveryMode, 'app');
      expect(state.catalogAudience, 'paid');
      expect(state.durationDays, 30);
      expect(state.remainingBytes, 0);
      expect(state.configsNotExpected, isTrue);
      expect(state.allows(Entitlement.connectMozilla), isTrue);
      expect(state.allows(Entitlement.connectBlueGate), isFalse);
      expect(state.allows(Entitlement.connectDecoy), isFalse);
      expect(state.allows(Entitlement.connectCatalog), isFalse);
      expect(state.allows(Entitlement.connectPsiphon), isTrue);
    });

    test('security pkg1: Mozilla gate, legacy gates, stale clear', () {
      final store = XrayProfileStore()..addLinks(manual);
      store.licenseToken = 'tok';
      store.licenseActive = true;
      store.entitlementState = EntitlementState(
        kind: 'paid',
        status: 'active',
        open: {
          for (final e in Entitlement.values)
            e: e != Entitlement.connectMozilla,
        },
        validUntil: DateTime.now()
            .add(const Duration(days: 1))
            .millisecondsSinceEpoch,
      );
      expect(store.can(Entitlement.addAccount), isTrue);
      expect(store.canMozilla, isFalse);
      expect(
        () => checkConnectGate(store, EngineMode.mozilla),
        throwsA(isA<EntitlementLockedException>()),
      );
      // An answer with no signed entitlements clears stale gates.
      store.applyLicense(result([vless], token: 'tok-new'));
      expect(store.entitlementState, isNull);
      expect(store.can(Entitlement.connectBlueGate), isFalse);
      expect(store.accessAllowed('mozilla'), isFalse);
    });

    test('access combos gate every area; signed legacy accesses stay open', () {
      final store = XrayProfileStore()..addLinks(manual);
      store.licenseToken = 'tok';
      store.licenseActive = true;
      // Legacy volume/bundled/trial: no accesses stated.
      store.entitlementState = accessState(const {});
      expect(store.can(Entitlement.connectBlueGate), isTrue);
      expect(store.canMozilla, isTrue);
      expect(store.canDecoy, isTrue);
      expect(store.canCatalog, isTrue);
      checkConnectGate(store, EngineMode.mozilla);
      checkConnectGate(store, EngineMode.aether);
      checkConnectGate(store, EngineMode.xray);

      // Mozilla+personal only.
      store.entitlementState = accessState(const {
        'blueGate': false,
        'mozilla': true,
        'psiphon': false,
        'personal': true,
        'decoy': false,
        'catalog': false,
      });
      expect(store.can(Entitlement.connectBlueGate), isFalse);
      expect(store.can(Entitlement.connectPsiphon), isFalse);
      expect(store.can(Entitlement.personalProfiles), isTrue);
      expect(store.canMozilla, isTrue);
      expect(store.canDecoy, isFalse);
      expect(store.canCatalog, isFalse);
      checkConnectGate(store, EngineMode.mozilla);
      checkConnectGate(store, EngineMode.xray); // personal selected
      expect(
        () => checkConnectGate(store, EngineMode.aether),
        throwsA(isA<EntitlementLockedException>()),
      );

      // Psiphon+catalog only: Mozilla/personal/BlueGate locked.
      store.entitlementState = accessState(const {
        'blueGate': false,
        'mozilla': false,
        'psiphon': true,
        'personal': false,
        'decoy': false,
        'catalog': true,
      });
      expect(store.canMozilla, isFalse);
      expect(store.canCatalog, isTrue);
      expect(store.can(Entitlement.personalProfiles), isFalse);
      expect(
        () => checkConnectGate(store, EngineMode.mozilla),
        throwsA(isA<EntitlementLockedException>()),
      );
      expect(
        () => checkConnectGate(store, EngineMode.xray),
        throwsA(isA<EntitlementLockedException>()),
      );
      checkConnectGate(store, EngineMode.aether);
    });

    test('expiry/depleted cutoff clears managed, renewal restores', () {
      final store = XrayProfileStore()..addLinks(manual);
      store.applyLicense(result([vless], token: 'tok-9'), selectFirst: true);
      store.entitlementState = accessState(const {});
      expect(store.can(Entitlement.connectBlueGate), isTrue);
      // Locally exhausted finite volume closes gates offline too.
      store.licenseInfo = LicenseInfo(
        planName: 'Fixed',
        status: 'active',
        expiryTime: 1893456000000,
        usedBytes: 100,
        totalBytes: 100,
        deviceCount: 1,
        deviceCap: 3,
        configsUpdatedAt: 0,
      );
      expect(store.can(Entitlement.connectBlueGate), isFalse);
      expect(store.canMozilla, isFalse);
      // Revoked refresh: managed+catalog cleared, personal kept.
      store.markLicenseInactive(LicenseErrorKind.revoked);
      expect(store.profiles.map((p) => p.link), [manual]);
      expect(store.selected?.link, manual);
      expect(store.aetherCatalogItems, isEmpty);
      // Renewal answer restores configs and gates.
      store.applyLicense(result([vless], token: null), selectFirst: true);
      store.entitlementState = accessState(const {});
      expect(store.licenseActive, isTrue);
      expect(store.selected?.link, vless);
      expect(store.can(Entitlement.connectBlueGate), isTrue);
    });

    test('device list/remove and device_limit removal path', () async {
      final seen = <String>[];
      final client = LicenseClient(
        transport: (m, u, h, body) async {
          seen.add(u.path);
          final sent = jsonDecode(body!) as Map<String, Object?>;
          if (u.path.endsWith('/activate')) {
            return (
              status: 409,
              body: jsonEncode({
                'ok': false,
                'error': 'device_limit',
                'deviceCount': 2,
                'deviceCap': 2,
                'devices': [
                  {'id': 'old-1', 'name': 'Old phone', 'platform': 'android'},
                  {'id': 'old-2', 'name': 'Old PC', 'platform': 'windows'},
                ],
              }),
            );
          }
          if (u.path.endsWith('/devices/remove')) {
            expect(sent['deviceId'], 'old-1');
            expect(sent['code'], 'BG-ABCD-1234-EFGH-5678');
            return (
              status: 200,
              body: jsonEncode({
                'ok': true,
                'deviceCount': 1,
                'deviceCap': 2,
                'devices': [
                  {'id': 'old-2', 'name': 'Old PC', 'platform': 'windows'},
                ],
              }),
            );
          }
          return (
            status: 200,
            body: jsonEncode({
              'ok': true,
              'deviceCount': 1,
              'deviceCap': 2,
              'devices': [
                {
                  'id': 'me',
                  'name': 'This PC',
                  'platform': 'linux',
                  'current': true,
                },
              ],
            }),
          );
        },
      );
      await expectLater(
        client.activate(code: 'BG-ABCD-1234-EFGH-5678', deviceId: 'me'),
        throwsA(
          isA<LicenseException>()
              .having((e) => e.kind, 'kind', LicenseErrorKind.deviceLimit)
              .having((e) => e.devices.length, 'devices', 2)
              .having((e) => e.deviceCap, 'cap', 2),
        ),
      );
      final removed = await client.removeDevice(
        'old-1',
        code: 'BG-ABCD-1234-EFGH-5678',
        currentDeviceId: 'me',
      );
      expect(removed.devices.single.id, 'old-2');
      expect(removed.deviceCount, 1);

      final store = XrayProfileStore();
      store.applyLicense(result([vless]), selectFirst: true);
      await refreshLicenseDevices(store, client: client);
      expect(store.licenseDevices.single.current, isTrue);
      expect(store.licenseInfo?.deviceCap, 2);
      expect(seen, contains('/api/license/devices'));
    });

    test('catalog and decoy stay locked without plan access', () {
      final store = XrayProfileStore();
      store.licenseToken = 'tok';
      store.licenseActive = true;
      store.entitlementState = accessState(const {
        'blueGate': true,
        'mozilla': true,
        'psiphon': true,
        'personal': true,
        'decoy': false,
        'catalog': false,
      });
      store.aetherCatalog = AetherCatalogState(
        revision: 1,
        defaultId: 'c1',
        items: const [AetherCatalogItem(id: 'c1', remark: 'One', config: {})],
        expiresAt: DateTime.now()
            .add(const Duration(days: 1))
            .millisecondsSinceEpoch,
      );
      expect(store.aetherCatalogItems, isEmpty);
      expect(store.selectedAetherCatalogItem, isNull);
      store.selectAetherCatalogItem('c1');
      expect(store.aetherCatalogSelectedId, isNull);
    });

    test('activation with no usable config is not a sign-in', () async {
      final store = XrayProfileStore()..addLinks(manual);
      store.setMode(EngineMode.mozilla);
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      final client = LicenseClient(
        transport: (m, u, h, body) async =>
            (status: 200, body: jsonEncode(okBody(configs: const []))),
      );
      await expectLater(
        activateLicense(core, store, 'BG-ABCD-1234-EFGH-5678', client: client),
        throwsA(
          isA<LicenseException>().having(
            (e) => e.kind,
            'kind',
            LicenseErrorKind.upstream,
          ),
        ),
      );
      expect(store.hasLicense, isFalse);
      expect(store.mode, EngineMode.mozilla);
      // Same for an approved Telegram login with zero configs.
      await expectLater(
        completeTelegramLogin(
          core,
          store,
          const AppLoginPoll(status: 'approved', token: 'tok-1'),
          client: client,
        ),
        throwsA(isA<LicenseException>()),
      );
      expect(store.hasLicense, isFalse);
      expect(store.mode, EngineMode.mozilla);
    });

    test('approved telegram login survives a transient config fetch', () async {
      final store = XrayProfileStore();
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      var calls = 0;
      final client = LicenseClient(
        transport: (m, u, h, body) async {
          calls++;
          if (calls == 1) {
            throw const LicenseException(LicenseErrorKind.network);
          }
          return (status: 200, body: jsonEncode(okBody()));
        },
      );
      await completeTelegramLogin(
        core,
        store,
        const AppLoginPoll(status: 'approved', token: 'tok-1'),
        client: client,
      );
      expect(calls, 2);
      expect(store.hasLicense, isTrue);
    });

    test('approved telegram login survives briefly invisible token', () async {
      final store = XrayProfileStore();
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      var calls = 0;
      final client = LicenseClient(
        transport: (m, u, h, body) async {
          calls++;
          if (calls <= 2) {
            return (
              status: 401,
              body: jsonEncode({'ok': false, 'error': 'unauthorized'}),
            );
          }
          return (status: 200, body: jsonEncode(okBody()));
        },
      );
      await completeTelegramLogin(
        core,
        store,
        const AppLoginPoll(status: 'approved', token: 'tok-1'),
        client: client,
      );
      expect(calls, 3);
      expect(store.hasLicense, isTrue);
    });

    test('refresh answering after sign-out does not resurrect it', () async {
      final store = XrayProfileStore();
      store.applyLicense(result([vless]), selectFirst: true);
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      final answer = Completer<({int status, String body})>();
      final client = LicenseClient(transport: (m, u, h, body) => answer.future);
      final refreshing = refreshLicense(
        core,
        store,
        client: client,
        force: true,
      );
      store.clearLicense();
      answer.complete((status: 200, body: jsonEncode(okBody())));
      await refreshing;
      expect(store.hasLicense, isFalse);
      expect(store.profiles, isEmpty);
    });

    test('stopped mode switch needs no core and lands', () async {
      final store = XrayProfileStore()..addLinks(manual);
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      await switchEngineMode(core, store, EngineMode.mozilla);
      expect(store.mode, EngineMode.mozilla);
    });
  });

  testWidgets('license configs live in their own BlueGate tab, no copy menu', (
    tester,
  ) async {
    final store = XrayProfileStore()..addLinks(manual);
    store.applyLicense(
      LicenseResult(
        token: 'tok-1',
        info: LicenseInfo(
          planName: 'Pro 100GB',
          status: 'active',
          expiryTime: 0,
          usedBytes: 0,
          totalBytes: 0,
          deviceCount: 1,
          deviceCap: 3,
          configsUpdatedAt: 1,
        ),
        configs: [vless],
        entitlements: EntitlementState(
          kind: 'paid',
          status: 'active',
          open: {for (final e in Entitlement.values) e: true},
          validUntil: DateTime.now()
              .add(const Duration(days: 1))
              .millisecondsSinceEpoch,
        ),
      ),
      selectFirst: true,
    );
    final core = CoreController(
      () async => throw const CoreUnavailable(CoreProblem.starting),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: VpnApp.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: ProfilesPage(core: core, store: store),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // BlueGate tab first when a license exists: card + license config,
    // manual profile not mixed in, no overflow/copy menu on the row.
    expect(find.text('Pro 100GB'), findsOneWidget);
    expect(find.textContaining('Unlimited'), findsNothing);
    // The card grew (auto-refresh controls): scroll the config in.
    await tester.drag(find.byType(ListView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(find.text('License One'), findsOneWidget);
    // The license config address is masked: first/last two host
    // characters only, never the full host.
    expect(find.textContaining('ex***om:443'), findsOneWidget);
    expect(find.textContaining('example.com'), findsNothing);
    expect(find.text('Mine'), findsNothing);
    expect(find.byType(BgProfileMenu), findsNothing);
    expect(find.text('Copy link'), findsNothing);

    // My profiles tab: the manual group starts collapsed (the
    // selected profile is a license one); tapping its header opens
    // it, with the full address and menu.
    await tester.tap(find.text('My profiles').first);
    await tester.pumpAndSettle();
    expect(find.text('Mine'), findsNothing);
    await tester.tap(find.text('My profiles').last);
    await tester.pumpAndSettle();
    expect(find.text('Mine'), findsOneWidget);
    expect(find.textContaining('mine.example.com:443'), findsOneWidget);
    expect(find.text('License One'), findsNothing);
    expect(find.byType(BgProfileMenu), findsOneWidget);
  });

  group('license info stats', () {
    test('daysLeft, expired, quota fraction and remaining', () {
      final now = DateTime(2026, 12, 7);
      LicenseInfo info(int expiry, int used, int total) => LicenseInfo(
        planName: 'P',
        status: 'active',
        expiryTime: expiry,
        usedBytes: used,
        totalBytes: total,
        deviceCount: 1,
        deviceCap: 3,
        configsUpdatedAt: 0,
      );
      final future = info(
        now.add(const Duration(hours: 36)).millisecondsSinceEpoch,
        25,
        100,
      );
      expect(future.daysLeft(now), 2);
      expect(future.expired(now), isFalse);
      expect(future.quotaFraction, 0.25);
      expect(future.remainingBytes, 75);
      final past = info(
        now.subtract(const Duration(days: 1)).millisecondsSinceEpoch,
        150,
        100,
      );
      expect(past.daysLeft(now), 0);
      expect(past.expired(now), isTrue);
      expect(past.quotaFraction, 1);
      expect(past.remainingBytes, 0);
      final unlimited = info(0, 10, 0);
      expect(unlimited.daysLeft(now), isNull);
      expect(unlimited.quotaFraction, isNull);
      expect(unlimited.remainingBytes, isNull);
    });
  });

  group('app login and entitlements (v1.36.0)', () {
    Map<String, Object?> entitlementBody({bool backup = true}) => {
      'kind': 'trial',
      'licenseStatus': 'active',
      'entitlements': {
        for (final e in Entitlement.values)
          e.name: e.name != 'backup' || backup,
      },
      // Real v2 signature for device token 'tok-9' (backup closed).
      'entitlementToken': 'eyJ2IjoyLCJzdWJJZCI6InMxIiwidXNlcklkIjoidTEiLCJraW5kIjoidHJpYWwiLCJzdGF0dXMiOiJhY3RpdmUiLCJlbnRpdGxlbWVudHMiOnsicGVyc29uYWxQcm9maWxlcyI6dHJ1ZSwiYWRkQWNjb3VudCI6dHJ1ZSwiY29ubmVjdEJsdWVHYXRlIjp0cnVlLCJjb25uZWN0UGVyc29uYWwiOnRydWUsInBlcnNvbmFsU3Vic2NyaXB0aW9ucyI6dHJ1ZSwid2lyZUd1YXJkIjp0cnVlLCJncm91cHNDaGFpbnMiOnRydWUsInJvdXRpbmdEbnNDb3JlIjp0cnVlLCJiYWNrdXAiOmZhbHNlfSwidXNhZ2VDb21wbGV0ZSI6dHJ1ZSwidXNhZ2VVbmNlcnRhaW4iOmZhbHNlLCJkZXZpY2VJZCI6ImQxIiwiaWF0IjoxNzAwMDAwMDAwMDAwLCJleHAiOjE4OTM0NTYwMDAwMDB9.agexVtrplwlQ2tS_KY-G35rat6xR1ADPRRQebGpPaTA',
      'entitlementValidUntil': 1893456000000,
      'licenses': [
        {
          'id': 'aaa',
          'kind': 'trial',
          'planName': 'Trial',
          'expiryTime': 1893456000000,
          'usedBytes': 10,
          'totalBytes': 100,
          'deviceCount': 1,
          'deviceCap': 3,
          'current': true,
        },
        {
          'id': 'bbb',
          'kind': 'paid',
          'planName': 'Pro',
          'expiryTime': 1893456000000,
          'usedBytes': 0,
          'totalBytes': 0,
          'deviceCount': 2,
          'deviceCap': 3,
          'current': false,
        },
      ],
    };

    test('poll approved carries token, entitlements, licenses', () async {
      final client = LicenseClient(
        transport: (m, u, h, body) async => (
          status: 200,
          body: jsonEncode({
            'ok': true,
            'status': 'approved',
            'token': 'tok-9',
            'createdTrial': true,
            'subscription': {
              'planName': 'Trial',
              'status': 'active',
              'expiryTime': 1893456000000,
              'usedBytes': 10,
              'totalBytes': 100,
            },
            'deviceCount': 1,
            'deviceCap': 3,
            ...entitlementBody(backup: false),
          }),
        ),
      );
      final poll = await client.pollAppLogin('code-1');
      expect(poll.isApproved, isTrue);
      expect(poll.createdTrial, isTrue);
      expect(poll.entitlements!.isTrial, isTrue);
      expect(poll.entitlements!.allows(Entitlement.personalProfiles), isTrue);
      expect(poll.entitlements!.allows(Entitlement.backup), isFalse);
      // The signed fixture predates connectPsiphon: absent means closed,
      // without invalidating the older entitlements.
      expect(poll.entitlements!.allows(Entitlement.connectPsiphon), isFalse);
      expect(poll.licenses, hasLength(2));
      expect(poll.licenses.last.current, isFalse);
    });

    test('poll rejected and trial-used are outcomes, not throws', () async {
      for (final (status, error) in [
        ('rejected', 'rejected'),
        ('failed', 'trial_used'),
        ('expired', 'expired'),
      ]) {
        final client = LicenseClient(
          transport: (m, u, h, body) async => (
            status: 200,
            body: jsonEncode({'ok': false, 'status': status, 'error': error}),
          ),
        );
        final poll = await client.pollAppLogin('code-1');
        expect(poll.status, status);
        expect(poll.error, isNotNull);
      }
    });

    test(
      'poll busy/provider failures are transient, retryAfter kept',
      () async {
        for (final error in ['busy', 'provider', 'rate_limited']) {
          final client = LicenseClient(
            transport: (m, u, h, body) async => (
              status: 200,
              body: jsonEncode({
                'ok': false,
                'status': 'failed',
                'error': error,
                'retryAfterMs': 1500,
              }),
            ),
          );
          final poll = await client.pollAppLogin('code-1');
          expect(poll.isTransientFailure, isTrue, reason: error);
          expect(poll.retryAfter, const Duration(milliseconds: 1500));
        }
        final pending = LicenseClient(
          transport: (m, u, h, body) async => (
            status: 200,
            body: jsonEncode({
              'ok': true,
              'status': 'pending',
              'retryAfterMs': 1000,
            }),
          ),
        );
        final poll = await pending.pollAppLogin('code-1');
        expect(poll.isPending, isTrue);
        expect(poll.retryAfter, const Duration(seconds: 1));
      },
    );

    test('starting telegram login retries transient failures', () async {
      var calls = 0;
      final waits = <Duration>[];
      final client = LicenseClient(
        delay: (d) async => waits.add(d),
        transport: (m, u, h, body) async {
          calls++;
          if (calls == 1) {
            return (
              status: 429,
              body: jsonEncode({
                'ok': false,
                'error': 'rate_limited',
                'retryAfterMs': 3000,
              }),
            );
          }
          if (calls == 2) {
            throw const LicenseException(LicenseErrorKind.network);
          }
          return (
            status: 200,
            body: jsonEncode({
              'ok': true,
              'code': 'code-2',
              'deepLink': 'https://t.me/bluegateshop_bot?start=app_code-2',
              'expiresAt': 1893456000000,
            }),
          );
        },
      );
      final start = await client.startAppLogin(deviceId: 'd1');
      expect(start.code, 'code-2');
      expect(calls, 3);
      expect(waits, [const Duration(seconds: 3), const Duration(seconds: 2)]);
    });

    test(
      'store gates: none and unsigned token locked, offline expiry locks',
      () {
        final store = XrayProfileStore();
        expect(store.can(Entitlement.personalProfiles), isFalse);
        // A legacy token with no entitlement state and no stamped
        // grace deadline is locked, never open forever (finding 2).
        store.licenseToken = 'legacy';
        for (final e in Entitlement.values) {
          expect(store.can(e), isFalse, reason: e.name);
        }
        expect(store.hasLicense, isTrue); // data/token preserved
        store.entitlementState = EntitlementState(
          kind: 'paid',
          status: 'active',
          open: {for (final e in Entitlement.values) e: true},
          validUntil: DateTime.now()
              .subtract(const Duration(minutes: 1))
              .millisecondsSinceEpoch,
        );
        expect(store.can(Entitlement.personalProfiles), isFalse);
        store.markLicenseInactive(LicenseErrorKind.revoked);
        expect(store.can(Entitlement.connectBlueGate), isFalse);
      },
    );

    test('web dashboard report: locked without sign-in (v1.57.0)', () {
      final store = XrayProfileStore();
      // No sign-in: the core is told everything is closed.
      expect(store.webEntitlements.open.values, everyElement(isFalse));
      expect(store.webEntitlements.validUntil, 0);
      final until = DateTime.now()
          .add(const Duration(hours: 1))
          .millisecondsSinceEpoch;
      store.licenseToken = 'tok';
      store.entitlementState = EntitlementState(
        kind: 'paid',
        status: 'active',
        open: {Entitlement.connectBlueGate: true},
        validUntil: until,
      );
      expect(store.webEntitlements.open['connectBlueGate'], isTrue);
      expect(store.webEntitlements.open['backup'], isFalse);
      expect(store.webEntitlements.validUntil, until);
    });
  });

  group('unsigned legacy license stays locked (security C4)', () {
    LicenseResult legacyResult() => LicenseResult(
      token: 'tok-legacy',
      info: LicenseInfo(
        planName: 'Pro',
        status: 'active',
        expiryTime: 1893456000000,
        usedBytes: 0,
        totalBytes: 100,
        deviceCount: 1,
        deviceCap: 3,
        configsUpdatedAt: 1,
      ),
      configs: const [vless],
    );

    test('plaintext license on disk is never trusted', () async {
      final dir = await Directory.systemTemp.createTemp('bg-legacy');
      addTearDown(() => dir.delete(recursive: true));
      File('${dir.path}/xray-profiles.json').writeAsStringSync(
        jsonEncode({
          'version': 2,
          'device_id': 'bg-device-legacy',
          'profiles': [
            {
              'id': 'mine',
              'name': 'Mine',
              'link': manual,
              'protocol': 'vless',
              'server': 'mine.example.com',
            },
          ],
          'license': {
            'device_id': 'bg-device-legacy',
            'token': 'forged',
            'active': true,
            'legacy_grace_until': DateTime.now()
                .add(const Duration(days: 365))
                .millisecondsSinceEpoch,
          },
        }),
      );
      final store = await XrayProfileStore.load(dir.path);
      expect(store.hasLicense, isFalse);
      expect(store.deviceId, 'bg-device-legacy');
      for (final e in Entitlement.values) {
        expect(store.can(e), isFalse, reason: e.name);
      }
      expect(store.profiles.map((p) => p.link), contains(manual));
      final saved = File('${dir.path}/xray-profiles.json').readAsStringSync();
      expect(saved, isNot(contains('forged')));
      expect(saved, isNot(contains('legacy_grace_until')));
    });

    test('refresh without entitlements does not unlock', () {
      final store = XrayProfileStore()..addLinks(manual);
      store.applyLicense(legacyResult(), selectFirst: true);
      store.applyLicense(legacyResult());
      for (final e in Entitlement.values) {
        expect(store.can(e), isFalse, reason: e.name);
      }
      expect(store.hasLicense, isTrue);
      store.applyEntitlements(
        LicenseResult(
          info: legacyResult().info,
          configs: const [],
          entitlements: EntitlementState(
            kind: 'paid',
            status: 'active',
            open: {for (final e in Entitlement.values) e: true},
            validUntil: DateTime.now()
                .add(const Duration(hours: 72))
                .millisecondsSinceEpoch,
          ),
        ),
      );
      expect(store.can(Entitlement.personalProfiles), isTrue);
    });
  });

  group('trial funnel storefront', () {
    Future<List<String>> pumpProfiles(
      WidgetTester tester,
      XrayProfileStore store,
    ) async {
      final opened = <String>[];
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: VpnApp.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ProfilesPage(
              core: core,
              store: store,
              openExternal: (url) async {
                opened.add(url);
                return true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return opened;
    }

    LicenseResult result({
      required int expiryTime,
      int used = 0,
      int total = 100,
    }) => LicenseResult(
      token: 'tok-1',
      info: LicenseInfo(
        planName: 'Pro',
        status: 'active',
        expiryTime: expiryTime,
        usedBytes: used,
        totalBytes: total,
        deviceCount: 1,
        deviceCap: 3,
        configsUpdatedAt: 1,
      ),
      configs: const [vless],
    );

    testWidgets('no license: one sign-in, popup, buy', (tester) async {
      final store = XrayProfileStore()..openBlueGateTabOnce = true;
      final opened = await pumpProfiles(tester, store);
      expect(find.text('Configs update automatically'), findsNothing);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Buy subscription'), findsOneWidget);
      await tester.ensureVisible(find.text('Sign in').first);
      await tester.tap(find.text('Sign in').first);
      await tester.pumpAndSettle();
      expect(find.text('Sign in with Telegram'), findsOneWidget);
      expect(find.text('Sign in with License Code'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Buy subscription'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buy subscription'));
      await tester.pumpAndSettle();
      expect(opened, [blueGateBuyUrl]);
      expect(blueGateTrialUrl, '$kBlueGateBotUrl?start=trial');
      expect(blueGateBuyUrl, '$kBlueGateBotUrl?start=buy');
    });

    testWidgets('license card once: no unlimited, test all only', (
      tester,
    ) async {
      final store = XrayProfileStore();
      store.applyLicense(
        result(
          expiryTime: DateTime.now()
              .add(const Duration(days: 30))
              .millisecondsSinceEpoch,
          total: 0,
        ),
        selectFirst: true,
      );
      await pumpProfiles(tester, store);
      expect(find.text('Pro'), findsOneWidget);
      expect(find.textContaining('Unlimited'), findsNothing);
      expect(find.text('Test all'), findsOneWidget);
      expect(find.text('Best config'), findsNothing);
      expect(find.text('Health test'), findsNothing);
      expect(find.text('Sign in'), findsNothing);
    });

    testWidgets('expiring soon: renewal banner and renew button', (
      tester,
    ) async {
      final store = XrayProfileStore();
      store.applyLicense(
        result(
          expiryTime: DateTime.now()
              .add(const Duration(days: 2))
              .millisecondsSinceEpoch,
        ),
        selectFirst: true,
      );
      final opened = await pumpProfiles(tester, store);
      expect(
        find.text(
          'Your subscription is ending soon. Renew now to stay connected.',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('2 days left'), findsOneWidget);
      expect(find.text('1 of 3 devices'), findsOneWidget);
      await tester.ensureVisible(find.text('Renew'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Renew'));
      await tester.pumpAndSettle();
      expect(opened, [blueGateBuyUrl]);
    });

    testWidgets('expired: clear message, prominent buy, no copy menu', (
      tester,
    ) async {
      final store = XrayProfileStore();
      store.applyLicense(
        result(
          expiryTime: DateTime.now()
              .subtract(const Duration(days: 1))
              .millisecondsSinceEpoch,
        ),
        selectFirst: true,
      );
      store.markLicenseInactive(LicenseErrorKind.expired);
      final opened = await pumpProfiles(tester, store);
      expect(find.text('Subscription expired'), findsOneWidget);
      expect(find.text('Buy subscription'), findsOneWidget);
      expect(find.textContaining('0 days left'), findsOneWidget);
      expect(find.byType(BgProfileMenu), findsNothing);
      await tester.ensureVisible(find.text('Buy subscription'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buy subscription'));
      await tester.pumpAndSettle();
      expect(opened, [blueGateBuyUrl]);
    });
  });
  group('entitlement signature + clock (audit findings 5, 8)', () {
    const deviceToken = 'bgt_test-device-token';
    const signedToken =
        'eyJ2IjoyLCJzdWJJZCI6InMxIiwidXNlcklkIjoidTEiLCJraW5kIjoicGFpZCIsInN0YXR1cyI6ImFjdGl2ZSIsImVudGl0bGVtZW50cyI6eyJwZXJzb25hbFByb2ZpbGVzIjp0cnVlLCJhZGRBY2NvdW50Ijp0cnVlLCJjb25uZWN0Qmx1ZUdhdGUiOnRydWUsImNvbm5lY3RQZXJzb25hbCI6dHJ1ZSwicGVyc29uYWxTdWJzY3JpcHRpb25zIjp0cnVlLCJ3aXJlR3VhcmQiOnRydWUsImdyb3Vwc0NoYWlucyI6dHJ1ZSwicm91dGluZ0Ruc0NvcmUiOnRydWUsImJhY2t1cCI6dHJ1ZX0sInVzYWdlQ29tcGxldGUiOnRydWUsInVzYWdlVW5jZXJ0YWluIjpmYWxzZSwiZGV2aWNlSWQiOiJkZXYxIiwiaWF0IjoxNzAwMDAwMDAwMDAwLCJleHAiOjE4OTM0NTYwMDAwMDB9.fLmCxgf6zVZc4ANMDW4Eh7EfV1BlDgmCwCM6_tcurqg';
    Map<String, Object?> stored() => {
      'kind': 'paid',
      'status': 'active',
      'open': {for (final e in Entitlement.values) e.name: true},
      'valid_until': 1893456000000,
      'token': signedToken,
      'issued_at': 1700000000000,
      'received_at': 1700000000000,
      'last_seen_at': 1700000000000,
    };

    test('valid signature opens, tampered fields lock', () {
      final ok = EntitlementState.fromJson(stored(), deviceToken: deviceToken)!;
      expect(ok.signatureValid, isTrue);
      expect(ok.allows(Entitlement.personalProfiles, DateTime(2025)), isTrue);
      expect(ok.allows(Entitlement.connectPsiphon, DateTime(2025)), isFalse);
      final tampered = stored()..['valid_until'] = 1993456000000;
      final bad = EntitlementState.fromJson(
        tampered,
        deviceToken: deviceToken,
      )!;
      expect(bad.signatureValid, isFalse);
      expect(bad.allows(Entitlement.personalProfiles, DateTime(2025)), isFalse);
      final wrongKey = EntitlementState.fromJson(
        stored(),
        deviceToken: 'other',
      )!;
      expect(wrongKey.signatureValid, isFalse);
    });

    test('new signed connectPsiphon true/false is honored', () {
      const psiphonOpen =
          'eyJ2IjoyLCJzdWJJZCI6InMxIiwidXNlcklkIjoidTEiLCJraW5kIjoicGFpZCIsInN0YXR1cyI6ImFjdGl2ZSIsImVudGl0bGVtZW50cyI6eyJwZXJzb25hbFByb2ZpbGVzIjp0cnVlLCJhZGRBY2NvdW50Ijp0cnVlLCJjb25uZWN0Qmx1ZUdhdGUiOnRydWUsImNvbm5lY3RQZXJzb25hbCI6dHJ1ZSwicGVyc29uYWxTdWJzY3JpcHRpb25zIjp0cnVlLCJ3aXJlR3VhcmQiOnRydWUsImdyb3Vwc0NoYWlucyI6dHJ1ZSwicm91dGluZ0Ruc0NvcmUiOnRydWUsImJhY2t1cCI6dHJ1ZSwiY29ubmVjdFBzaXBob24iOnRydWV9LCJ1c2FnZUNvbXBsZXRlIjp0cnVlLCJ1c2FnZVVuY2VydGFpbiI6ZmFsc2UsImRldmljZUlkIjoiZGV2MSIsImlhdCI6MTcwMDAwMDAwMDAwMCwiZXhwIjoxODkzNDU2MDAwMDAwfQ.SdqB1DtDiB6q4lrCTq6-DDFy7D_c1y1mNHl5GUojOcg';
      const psiphonClosed =
          'eyJ2IjoyLCJzdWJJZCI6InMxIiwidXNlcklkIjoidTEiLCJraW5kIjoicGFpZCIsInN0YXR1cyI6ImFjdGl2ZSIsImVudGl0bGVtZW50cyI6eyJwZXJzb25hbFByb2ZpbGVzIjp0cnVlLCJhZGRBY2NvdW50Ijp0cnVlLCJjb25uZWN0Qmx1ZUdhdGUiOnRydWUsImNvbm5lY3RQZXJzb25hbCI6dHJ1ZSwicGVyc29uYWxTdWJzY3JpcHRpb25zIjp0cnVlLCJ3aXJlR3VhcmQiOnRydWUsImdyb3Vwc0NoYWlucyI6dHJ1ZSwicm91dGluZ0Ruc0NvcmUiOnRydWUsImJhY2t1cCI6dHJ1ZSwiY29ubmVjdFBzaXBob24iOmZhbHNlfSwidXNhZ2VDb21wbGV0ZSI6dHJ1ZSwidXNhZ2VVbmNlcnRhaW4iOmZhbHNlLCJkZXZpY2VJZCI6ImRldjEiLCJpYXQiOjE3MDAwMDAwMDAwMDAsImV4cCI6MTg5MzQ1NjAwMDAwMH0.gU5Tuvupuul4rb7lNAXVAZtni6thEqX1-PXPIY4sZjQ';
      final openState = EntitlementState.fromJson(
        stored()..['token'] = psiphonOpen,
        deviceToken: deviceToken,
      )!;
      expect(openState.signatureValid, isTrue);
      expect(
        openState.allows(Entitlement.connectPsiphon, DateTime(2025)),
        isTrue,
      );
      final closedStored = stored()..['token'] = psiphonClosed;
      (closedStored['open'] as Map<String, bool>)['connectPsiphon'] = false;
      final closedState = EntitlementState.fromJson(
        closedStored,
        deviceToken: deviceToken,
      )!;
      expect(closedState.signatureValid, isTrue);
      expect(
        closedState.allows(Entitlement.connectPsiphon, DateTime(2025)),
        isFalse,
      );
      // Flipping a signed entitlement in storage still locks.
      final tamperedStored = stored()..['token'] = psiphonClosed;
      final tampered = EntitlementState.fromJson(
        tamperedStored,
        deviceToken: deviceToken,
      )!;
      expect(tampered.signatureValid, isFalse);
    });

    test('rolled-back clock cannot extend past high-water mark', () {
      final state = EntitlementState.fromJson(
        stored(),
        deviceToken: deviceToken,
      )!.observedAt(DateTime.fromMillisecondsSinceEpoch(1893456000001));
      // Wall clock rolled back years: still locked by lastSeenAt.
      expect(
        state.allows(Entitlement.personalProfiles, DateTime(2024)),
        isFalse,
      );
    });

    test(
      'entitlement refresh due after 15 minutes regardless of config interval',
      () {
        final store = XrayProfileStore()
          ..licenseToken = deviceToken
          ..licenseAutoRefreshHours = 24
          ..entitlementState = EntitlementState.fromJson(
            stored(),
            deviceToken: deviceToken,
          );
        final received = DateTime.fromMillisecondsSinceEpoch(1700000000000);
        expect(
          store.entitlementRefreshDue(
            received.add(const Duration(minutes: 14)),
          ),
          isFalse,
        );
        expect(
          store.entitlementRefreshDue(
            received.add(const Duration(minutes: 16)),
          ),
          isTrue,
        );
        // Config refresh still waits for its own interval once a
        // config refresh timestamp exists.
        store.subscriptions.add(
          XraySubscription(
            id: XrayProfileStore.licenseSubscriptionId,
            name: 'BlueGate',
            url: '',
            updatedAt: received,
            managed: true,
          ),
        );
        expect(
          store.licenseRefreshDue(received.add(const Duration(minutes: 16))),
          isFalse,
        );
      },
    );

    test('license summary keeps usage completeness', () {
      final s = LicenseSummary.fromJson({
        'id': 'x',
        'kind': 'paid',
        'planName': 'P',
        'expiryTime': 1,
        'usedBytes': 5,
        'totalBytes': 10,
        'deviceCount': 1,
        'deviceCap': 3,
        'current': true,
        'usageComplete': false,
        'usageUncertain': true,
      })!;
      expect(s.usageComplete, isFalse);
      expect(s.usageUncertain, isTrue);
      expect(LicenseSummary.fromJson(s.toJson())!.usageUncertain, isTrue);
    });
  });

  testWidgets('accounts backup menu is gated by entitlement', (tester) async {
    final store = XrayProfileStore();
    store.entitlementState = EntitlementState(
      kind: 'paid',
      status: 'active',
      open: {for (final e in Entitlement.values) e: false},
      validUntil: DateTime.now()
          .add(const Duration(days: 1))
          .millisecondsSinceEpoch,
    );
    final core = CoreController(
      () async => throw const CoreUnavailable(CoreProblem.starting),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: VpnApp.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BackupMenuButton(core: core, store: store),
        ),
      ),
    );
    await tester.tap(find.byType(PopupMenuButton<bool>));
    await tester.pumpAndSettle();
    final items = tester
        .widgetList<PopupMenuItem<bool>>(find.byType(PopupMenuItem<bool>))
        .toList();
    expect(items.length, 2);
    expect(items.every((i) => !i.enabled), isTrue);
  });
}
