import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bluegate_vpn/core/core_api.dart';
import 'package:bluegate_vpn/core/core_controller.dart';
import 'package:bluegate_vpn/core/license.dart';
import 'package:bluegate_vpn/core/models.dart';
import 'package:bluegate_vpn/core/profile_editor.dart' show sha256Hex;
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:bluegate_vpn/l10n/app_localizations.dart';
import 'package:bluegate_vpn/ui/app.dart';
import 'package:bluegate_vpn/ui/psiphon_page.dart';
import 'package:bluegate_vpn/ui/psiphon_pencil_page.dart';

/// The admin Aether catalog (1.78.0): signed delivery parsing,
/// store cache/selection/overrides, and the Psiphon tab selector.
/// The fixture token below was produced by the shop's exact
/// signing recipe (HKDF info 'aether-catalog-signing:v1', items
/// hash over JSON.stringify({revision, defaultId, items})) for
/// device token 'bgt_test-device-token', with a Persian + emoji
/// remark, so the cross-language hash contract is pinned.
const deviceToken = 'bgt_test-device-token';
const fixtureToken =
    'eyJ2IjoxLCJ0eXBlIjoiYWV0aGVyLWNhdGFsb2ciLCJzdWJJZCI6InMxIiwidXNlcklkIjoidTEiLCJraW5kIjoicGFpZCIsImRldmljZUlkIjoiZGV2MSIsInJldmlzaW9uIjo3LCJkZWZhdWx0SWQiOiJjYXQtYSIsIml0ZW1zSGFzaCI6IjgyNzRmYzI5OTNjMTAxYTQ1ZDQ3MDZkMmJjODg5NDYzMmJkMjA3ZmJiOThmN2FjYTBkOWFiNGUyNDM1ODEyOWEiLCJpYXQiOjE4OTM0NTI0MDAwMDAsImV4cCI6MTg5MzQ1NjAwMDAwMH0.Tilnj8Qq-IkILrkxUgtyXCRJIhWI1vGtrp2XL54viXQ';

Map<String, Object?> protoSettings(bool masque, String endpoint) => {
  'transport': masque ? 'h2' : 'udp',
  'endpoint': endpoint,
  'outerEndpoint': '',
  'innerEndpoint': '',
  'sni': masque ? 'auto' : '',
  'fragment': false,
  'fragmentSize': 0,
  'fragmentDelayMs': 0,
  'ech': 'off',
  'opener': 'auto',
  'keepaliveSeconds': 0,
  'nat64': 'auto',
};

/// A schema-v2 config in the shop's exact key order.
Map<String, Object?> catalogConfig(
  String route,
  String protocol,
  String region,
  String endpoint,
) {
  final config = <String, Object?>{
    'schemaVersion': 2,
    'route': route,
    'protocol': protocol,
    'psiphonRegion': region,
    'common': {
      'scan': 'balanced',
      'obfuscation': 'auto',
      'ipVersion': 'v4',
      'dns': <String>[],
      'exitLoc': 'auto',
      'quickReconnect': true,
      'reconnectDelaySeconds': 0,
    },
    'psiphon': {
      'connection': 'direct',
      'cdnSets': ['cloudflare'],
      'readyTimeoutSeconds': 180,
    },
    'masque': protoSettings(true, ''),
    'wg': protoSettings(false, ''),
    'goolClassic': protoSettings(false, ''),
    'mim': protoSettings(true, ''),
    'gool': protoSettings(true, ''),
  };
  (config[aetherProtocolKey(protocol)] as Map<String, Object?>)['endpoint'] =
      endpoint;
  return config;
}

List<Map<String, Object?>> fixtureItems() => [
  {
    'id': 'cat-a',
    'remark': 'کانفیگ سریع 🚀',
    'config': catalogConfig('warp-psiphon', 'masque', 'DE', '203.0.113.7:500'),
  },
  {
    'id': 'cat-b',
    'remark': 'Backup WG',
    'config': catalogConfig('warp', 'wg', 'auto', '198.51.100.9:2408'),
  },
];

Map<String, Object?> fixtureResponse() => {
  'kind': 'paid',
  'aetherCatalog': {
    'revision': 7,
    'defaultId': 'cat-a',
    'items': fixtureItems(),
    'token': fixtureToken,
    'expiresAt': 1893456000000,
  },
};

// --- Dart mirror of the shop signer, for dynamic cases. ---
List<int> _hex(String hex) => [
  for (var i = 0; i + 1 < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
];
List<int> _sha(List<int> b) => _hex(sha256Hex(b));
List<int> _hmac(List<int> key, List<int> message) {
  final k = key.length > 64 ? _sha(key) : key;
  final padded = [...k, ...List.filled(64 - k.length, 0)];
  final inner = _sha([for (final b in padded) b ^ 0x36, ...message]);
  return _sha([for (final b in padded) b ^ 0x5c, ...inner]);
}

String signCatalog({
  required int revision,
  required String? defaultId,
  required List<Map<String, Object?>> items,
  required int iat,
  required int exp,
  String kind = 'paid',
  String info = 'aether-catalog-signing:v1',
  String token = deviceToken,
}) {
  final itemsHash = sha256Hex(
    utf8.encode(
      jsonEncode({
        'revision': revision,
        'defaultId': defaultId,
        'items': items,
      }),
    ),
  );
  final payload = {
    'v': 1,
    'type': 'aether-catalog',
    'subId': 's1',
    'userId': 'u1',
    'kind': kind,
    'deviceId': 'dev1',
    'revision': revision,
    'defaultId': defaultId,
    'itemsHash': itemsHash,
    'iat': iat,
    'exp': exp,
  };
  String b64(List<int> b) => base64Url.encode(b).replaceAll('=', '');
  final body = b64(utf8.encode(jsonEncode(payload)));
  final tokenHash = _hex(
    sha256Hex(utf8.encode('bluegate-license-token:v1:$token')),
  );
  final prk = _hmac(utf8.encode('bluegate-license'), tokenHash);
  final key = _hmac(prk, [...utf8.encode(info), 1]);
  return '$body.${b64(_hmac(key, utf8.encode(body)))}';
}

/// A signed catalog state as the shop would deliver it now.
AetherCatalogState signedCatalog({
  int revision = 8,
  String? defaultId = 'cat-a',
  List<Map<String, Object?>>? items,
  String kind = 'paid',
  Duration window = const Duration(hours: 72),
}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  final list = items ?? fixtureItems();
  final exp = now + window.inMilliseconds;
  return AetherCatalogState.fromResponse({
    'kind': kind,
    'aetherCatalog': {
      'revision': revision,
      'defaultId': defaultId,
      'items': list,
      'token': signCatalog(
        revision: revision,
        defaultId: defaultId,
        items: list,
        iat: now,
        exp: exp,
        kind: kind,
      ),
      'expiresAt': exp,
    },
  }, deviceToken: deviceToken)!;
}

XrayProfileStore catalogStore() {
  final s = XrayProfileStore()..mode = EngineMode.xray;
  s.licenseToken = deviceToken;
  s.licenseActive = true;
  s.entitlementState = EntitlementState(
    kind: 'paid',
    status: 'active',
    open: {for (final e in Entitlement.values) e: true},
    validUntil: DateTime.now()
        .add(const Duration(days: 1))
        .millisecondsSinceEpoch,
  );
  return s;
}

void main() {
  group('catalog signature (shop contract)', () {
    test('shop-signed fixture verifies, remark and default intact', () {
      final state = AetherCatalogState.fromResponse(
        fixtureResponse(),
        deviceToken: deviceToken,
      )!;
      expect(state.signatureValid, isTrue);
      expect(state.trusted(), isTrue);
      expect(state.revision, 7);
      expect(state.defaultItem?.id, 'cat-a');
      expect(state.items.first.remark, 'کانفیگ سریع 🚀');
      expect(state.items.first.baseSettings.psiphonRegion, 'DE');
    });

    test('tampered endpoint, remark, revision or default untrusts', () {
      Map<String, Object?> tampered(void Function(Map) edit) {
        final j = jsonDecode(jsonEncode(fixtureResponse())) as Map;
        edit(j);
        return j.cast<String, Object?>();
      }

      final byEndpoint = tampered((j) {
        final items = (j['aetherCatalog'] as Map)['items'] as List;
        ((items[0] as Map)['config'] as Map)['masque']['endpoint'] =
            '192.0.2.1:500';
      });
      expect(
        AetherCatalogState.fromResponse(
          byEndpoint,
          deviceToken: deviceToken,
        )!.trusted(),
        isFalse,
      );
      final byRemark = tampered((j) {
        (((j['aetherCatalog'] as Map)['items'] as List)[0] as Map)['remark'] =
            'Evil';
      });
      expect(
        AetherCatalogState.fromResponse(
          byRemark,
          deviceToken: deviceToken,
        )!.trusted(),
        isFalse,
      );
      final byRevision = tampered((j) {
        (j['aetherCatalog'] as Map)['revision'] = 99;
      });
      expect(
        AetherCatalogState.fromResponse(
          byRevision,
          deviceToken: deviceToken,
        )!.trusted(),
        isFalse,
      );
      final byDefault = tampered((j) {
        (j['aetherCatalog'] as Map)['defaultId'] = 'cat-b';
      });
      expect(
        AetherCatalogState.fromResponse(
          byDefault,
          deviceToken: deviceToken,
        )!.trusted(),
        isFalse,
      );
    });

    test('wrong device token, kind mismatch, replayed domain fail', () {
      expect(
        AetherCatalogState.fromResponse(
          fixtureResponse(),
          deviceToken: 'other-token',
        )!.trusted(),
        isFalse,
      );
      final trial = fixtureResponse()..['kind'] = 'trial';
      expect(
        AetherCatalogState.fromResponse(
          trial,
          deviceToken: deviceToken,
        )!.trusted(),
        isFalse,
      );
      // A token signed under the entitlement domain never verifies
      // as a catalog token.
      final now = DateTime.now().millisecondsSinceEpoch;
      final replay = AetherCatalogState.fromResponse({
        'kind': 'paid',
        'aetherCatalog': {
          'revision': 8,
          'defaultId': 'cat-a',
          'items': fixtureItems(),
          'token': signCatalog(
            revision: 8,
            defaultId: 'cat-a',
            items: fixtureItems(),
            iat: now,
            exp: now + 3600000,
            info: 'entitlement-signing:v2',
          ),
          'expiresAt': now + 3600000,
        },
      }, deviceToken: deviceToken)!;
      expect(replay.trusted(), isFalse);
    });

    test('expired window and over-long window are untrusted', () {
      final expired = signedCatalog(window: const Duration(hours: -1));
      expect(expired.trusted(), isFalse);
      final tooLong = signedCatalog(window: const Duration(days: 30));
      expect(tooLong.trusted(), isFalse);
      // Clock rollback cannot revive an expired catalog.
      final state = signedCatalog(window: const Duration(hours: 1));
      final seen = state.observedAt(
        DateTime.now().add(const Duration(hours: 2)),
      );
      expect(seen.trusted(DateTime.now()), isFalse);
    });

    test('empty delivery clears, absent delivery is null', () {
      final empty = AetherCatalogState.fromResponse({
        'kind': 'paid',
        'aetherCatalog': {
          'revision': 9,
          'defaultId': null,
          'items': <Object?>[],
          'token': null,
          'expiresAt': 0,
        },
      }, deviceToken: deviceToken)!;
      expect(empty.isEmpty, isTrue);
      expect(empty.trusted(), isFalse);
      expect(
        AetherCatalogState.fromResponse({
          'kind': 'paid',
        }, deviceToken: deviceToken),
        isNull,
      );
    });

    test('stored catalog re-verifies; stored tamper untrusts', () {
      final state = signedCatalog();
      final restored = AetherCatalogState.fromJson(
        jsonDecode(jsonEncode(state.toJson())),
        deviceToken: deviceToken,
      )!;
      expect(restored.trusted(), isTrue);
      expect(restored.items.first.remark, state.items.first.remark);
      final tamperedJson = jsonDecode(jsonEncode(state.toJson())) as Map;
      (((tamperedJson['items'] as List)[0] as Map)['config']
              as Map)['masque']['endpoint'] =
          '192.0.2.1:500';
      final tampered = AetherCatalogState.fromJson(
        tamperedJson.cast<String, Object?>(),
        deviceToken: deviceToken,
      )!;
      expect(tampered.trusted(), isFalse);
    });
  });

  group('store catalog cache, selection, overrides', () {
    test('first delivery auto-selects the admin default', () {
      final s = catalogStore();
      s.applyAetherCatalog(signedCatalog());
      expect(s.aetherCatalogSelectedId, 'cat-a');
      expect(s.selectedAetherCatalogItem?.remark, 'کانفیگ سریع 🚀');
    });

    test('deleted pick falls back to default, then first', () {
      final s = catalogStore();
      s.applyAetherCatalog(signedCatalog());
      s.selectAetherCatalogItem('cat-b');
      // cat-b deleted; default cat-a remains.
      s.applyAetherCatalog(
        signedCatalog(revision: 9, items: [fixtureItems().first]),
      );
      expect(s.aetherCatalogSelectedId, 'cat-a');
      // Default also gone: first remaining item.
      final onlyB = signedCatalog(
        revision: 10,
        defaultId: 'gone',
        items: [fixtureItems().last],
      );
      s.applyAetherCatalog(onlyB);
      expect(s.selectedAetherCatalogItem?.id, 'cat-b');
    });

    test('empty and untrusted deliveries clear items, keep overrides', () {
      final s = catalogStore();
      expect(s.entitlementState?.signatureValid, isTrue, reason: '${s.entitlementState?.open} ${s.canCatalog}');
      s.applyAetherCatalog(signedCatalog());
      expect(s.canCatalog, isTrue, reason: '${s.aetherCatalog?.trusted()} ${s.aetherCatalogItems}');
      final item = s.selectedAetherCatalogItem!;
      s.saveAetherCatalogOverride(
        item,
        item.baseSettings.copyWith(route: 'psiphon'),
      );
      expect(s.aetherCatalogOverrides, isNotEmpty);
      s.applyAetherCatalog(
        AetherCatalogState.fromResponse({
          'kind': 'paid',
          'aetherCatalog': {
            'revision': 11,
            'defaultId': null,
            'items': <Object?>[],
            'token': null,
            'expiresAt': 0,
          },
        }, deviceToken: deviceToken),
      );
      expect(s.aetherCatalogItems, isEmpty);
      expect(s.selectedAetherCatalogItem, isNull);
      expect(s.aetherCatalogOverrides, isNotEmpty);
      // A trusted return restores selection and override.
      s.applyAetherCatalog(signedCatalog(revision: 12));
      expect(s.selectedAetherCatalogItem?.id, 'cat-a');
      expect(
        s.aetherCatalogEffectiveSettings(s.selectedAetherCatalogItem!).route,
        'psiphon',
      );
    });

    test('override is a diff: admin base updates still land', () {
      final s = catalogStore();
      s.applyAetherCatalog(signedCatalog());
      final item = s.selectedAetherCatalogItem!;
      // User changes only the country.
      s.saveAetherCatalogOverride(
        item,
        item.baseSettings.copyWith(psiphonRegion: 'NL'),
      );
      expect(s.aetherCatalogOverride('cat-a'), {'psiphonRegion': 'NL'});
      // Admin moves the endpoint and region; user country wins,
      // admin endpoint lands.
      final updated = fixtureItems();
      final config = updated.first['config'] as Map<String, Object?>;
      config['psiphonRegion'] = 'FR';
      (config['masque'] as Map<String, Object?>)['endpoint'] =
          '203.0.113.99:500';
      s.applyAetherCatalog(signedCatalog(revision: 9, items: updated));
      final effective = s.aetherCatalogEffectiveSettings(
        s.selectedAetherCatalogItem!,
      );
      expect(effective.psiphonRegion, 'NL');
      expect(effective.protocolSettings()['endpoint'], '203.0.113.99:500');
      // Reset to base clears the override.
      s.saveAetherCatalogOverride(
        s.selectedAetherCatalogItem!,
        s.selectedAetherCatalogItem!.baseSettings,
      );
      expect(s.aetherCatalogOverride('cat-a'), isNull);
    });

    test('license switch without catalog clears cache; logout all', () {
      final s = catalogStore();
      s.applyAetherCatalog(signedCatalog());
      s.markAetherCatalogInitialized();
      final result = LicenseResult(
        token: 'new-token',
        info: const LicenseInfo(
          planName: '',
          status: 'active',
          expiryTime: 0,
          usedBytes: 0,
          totalBytes: 0,
          deviceCount: 1,
          deviceCap: 3,
          configsUpdatedAt: 0,
        ),
        configs: const [],
      );
      final signed = s.entitlementState;
      s.applyLicense(result);
      expect(s.aetherCatalogItems, isEmpty);
      // Same-token signed refresh without a catalog keeps cache.
      s.entitlementState = signed;
      s.licenseActive = true;
      s.applyAetherCatalog(signedCatalog());
      s.applyEntitlements(
        LicenseResult(
          info: result.info,
          configs: const [],
          entitlements: s.entitlementState,
        ),
      );
      expect(s.aetherCatalogItems, isNotEmpty);
      s.markLicenseInactive(LicenseErrorKind.revoked);
      expect(s.aetherCatalogItems, isEmpty);
      s.applyAetherCatalog(signedCatalog());
      s.clearLicense();
      expect(s.aetherCatalog, isNull);
      expect(s.aetherCatalogSelectedId, isNull);
      expect(s.aetherCatalogOverrides, isEmpty);
      expect(s.aetherCatalogInitialized, isFalse);
    });

    test('backup export never carries catalog remark or endpoint', () {
      final s = catalogStore();
      s.applyAetherCatalog(signedCatalog());
      final backup = s.exportBackupJson();
      expect(backup.contains('کانفیگ سریع'), isFalse);
      expect(backup.contains('203.0.113.7'), isFalse);
      expect(backup.contains('cat-a'), isFalse);
      expect(backup.contains('aether'), isFalse);
    });

    test('catalog survives sealed persistence, tamper does not', () async {
      final dir = await Directory.systemTemp.createTemp('bg-catalog-');
      addTearDown(() => dir.delete(recursive: true));
      final s = await XrayProfileStore.load(dir.path);
      s.licenseToken = deviceToken;
      s.licenseActive = true;
      // Real signed paid fixture for bgt_test-device-token, so the
      // entitlement (and catalog gate) survives the sealed reload.
      s.entitlementState = EntitlementState.fromResponse({
        'kind': 'paid',
        'licenseStatus': 'active',
        'entitlements': {for (final e in Entitlement.values) e.name: true},
        'entitlementToken': 'eyJ2IjoyLCJzdWJJZCI6InMxIiwidXNlcklkIjoidTEiLCJraW5kIjoicGFpZCIsInN0YXR1cyI6ImFjdGl2ZSIsImVudGl0bGVtZW50cyI6eyJwZXJzb25hbFByb2ZpbGVzIjp0cnVlLCJhZGRBY2NvdW50Ijp0cnVlLCJjb25uZWN0Qmx1ZUdhdGUiOnRydWUsImNvbm5lY3RQZXJzb25hbCI6dHJ1ZSwicGVyc29uYWxTdWJzY3JpcHRpb25zIjp0cnVlLCJ3aXJlR3VhcmQiOnRydWUsImdyb3Vwc0NoYWlucyI6dHJ1ZSwicm91dGluZ0Ruc0NvcmUiOnRydWUsImJhY2t1cCI6dHJ1ZSwiY29ubmVjdFBzaXBob24iOnRydWUsImNvbm5lY3RNb3ppbGxhIjp0cnVlLCJjb25uZWN0RGVjb3kiOnRydWUsImNvbm5lY3RDYXRhbG9nIjp0cnVlfSwidXNhZ2VDb21wbGV0ZSI6dHJ1ZSwidXNhZ2VVbmNlcnRhaW4iOmZhbHNlLCJkZXZpY2VJZCI6ImRldjEiLCJpYXQiOjE3MDAwMDAwMDAwMDAsImV4cCI6MTg5MzQ1NjAwMDAwMH0.MKZsJ8wzuIN8DM8dsEc1QAqrvnCMUOZNx9RGwawUSMg',
        'entitlementValidUntil': 1893456000000,
      }, deviceToken: deviceToken);
      s.applyAetherCatalog(signedCatalog());
      final item = s.selectedAetherCatalogItem!;
      s.saveAetherCatalogOverride(
        item,
        item.baseSettings.copyWith(psiphonRegion: 'NL'),
      );
      s.markAetherCatalogInitialized();
      await s.flushSaves();
      // The readable file must not leak the endpoint or remark.
      final raw = await File('${dir.path}/xray-profiles.json').readAsString();
      expect(raw.contains('203.0.113.7'), isFalse);
      expect(raw.contains('کانفیگ سریع'), isFalse);
      final again = await XrayProfileStore.load(dir.path);
      expect(again.selectedAetherCatalogItem?.id, 'cat-a');
      expect(again.aetherCatalogOverride('cat-a'), {'psiphonRegion': 'NL'});
      expect(again.aetherCatalogInitialized, isTrue);
    });
  });

  group('psiphon tab catalog selector', () {
    testWidgets('remarks only, select applies base plus override', (
      tester,
    ) async {
      final s = catalogStore();
      s.applyAetherCatalog(signedCatalog());
      s.markAetherCatalogInitialized();
      final api = FakeCatalogApi();
      final core = await pumpCatalogPage(tester, s, api);
      // First reconcile applies the default base (preset untouched).
      expect(api.aetherSettings['psiphonRegion'], 'DE');
      expect(find.text('کانفیگ سریع 🚀'), findsWidgets);
      expect(find.text('Backup WG'), findsOneWidget);
      expect(find.textContaining('203.0.113.7'), findsNothing);
      expect(find.textContaining('198.51.100.9'), findsNothing);
      expect(find.text('Config'), findsOneWidget);

      // Route edit records an override for cat-a.
      await tester.tap(find.text('Psiphon').last);
      await tester.pump();
      await tester.pump();
      expect(api.aetherSettings['route'], 'psiphon');
      expect(s.aetherCatalogOverride('cat-a'), {'route': 'psiphon'});

      // Selecting Backup WG applies its base.
      await tester.tap(find.text('Backup WG'));
      await tester.pump();
      await tester.pump();
      expect(s.aetherCatalogSelectedId, 'cat-b');
      expect(api.aetherSettings['route'], 'warp');
      expect(api.aetherSettings['protocol'], 'wg');

      // Reselecting cat-a restores base + the route override.
      await tester.tap(find.textContaining('کانفیگ سریع'));
      await tester.pump();
      await tester.pump();
      expect(api.aetherSettings['route'], 'psiphon');
      expect(api.aetherSettings['psiphonRegion'], 'DE');
      await unpumpCatalog(tester, core);
    });

    testWidgets('deleted selected falls back and applies default', (
      tester,
    ) async {
      final s = catalogStore();
      s.applyAetherCatalog(signedCatalog());
      s.markAetherCatalogInitialized();
      s.selectAetherCatalogItem('cat-b');
      final api = FakeCatalogApi();
      final core = await pumpCatalogPage(tester, s, api);
      expect(api.aetherSettings['protocol'], 'wg');
      // Admin deletes cat-b; the tab falls back to the default.
      s.applyAetherCatalog(
        signedCatalog(revision: 9, items: [fixtureItems().first]),
      );
      await tester.pump();
      await tester.pump();
      await tester.pump();
      expect(s.aetherCatalogSelectedId, 'cat-a');
      expect(api.aetherSettings['protocol'], 'masque');
      expect(find.text('Backup WG'), findsNothing);
      await unpumpCatalog(tester, core);
    });

    testWidgets('empty catalog: no selector, settings kept', (tester) async {
      final s = catalogStore();
      final api = FakeCatalogApi();
      final core = await pumpCatalogPage(tester, s, api);
      expect(find.text('Config'), findsNothing);
      expect(api.saves, 0);
      expect(api.aetherSettings['psiphonRegion'], 'RO');
      await unpumpCatalog(tester, core);
    });

    testWidgets('pencil reset-all returns admin base, clears override', (
      tester,
    ) async {
      final s = catalogStore();
      s.applyAetherCatalog(signedCatalog());
      s.markAetherCatalogInitialized();
      final item = s.selectedAetherCatalogItem!;
      s.saveAetherCatalogOverride(
        item,
        item.baseSettings.copyWith(route: 'psiphon', psiphonRegion: 'NL'),
      );
      final api = FakeCatalogApi();
      final core = await pumpCatalogPage(tester, s, api);
      expect(api.aetherSettings['psiphonRegion'], 'NL');
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('کانفیگ سریع 🚀'), findsWidgets);
      // The catalog endpoint is locked/hidden in the pencil.
      expect(find.textContaining('203.0.113.7'), findsNothing);
      final pencilScroll = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byType(PsiphonPencilPage),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      pencilScroll.position.jumpTo(pencilScroll.position.maxScrollExtent);
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('pencil-resetAll')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.textContaining('go back to the provided config'),
        findsOneWidget,
      );
      await tester.tap(find.text('Reset').last);
      await tester.pump();
      pencilScroll.position.jumpTo(pencilScroll.position.maxScrollExtent);
      await tester.pump();
      await tester.tap(find.byIcon(Icons.check_rounded).first);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(s.aetherCatalogOverride('cat-a'), isNull);
      expect(api.aetherSettings['route'], 'warp-psiphon');
      expect(api.aetherSettings['psiphonRegion'], 'DE');
      await tester.pump(const Duration(seconds: 5));
      await unpumpCatalog(tester, core);
    });

    testWidgets('prepareConnect reconcile failure blocks connecting', (
      tester,
    ) async {
      final s = catalogStore();
      s.applyAetherCatalog(signedCatalog());
      s.markAetherCatalogInitialized();
      // Core holds the preset (RO); the catalog config says DE, so
      // reconcile must save, and the save fails.
      final api = FakeCatalogApi()..failSaves = true;
      final core = await pumpCatalogPage(tester, s, api);
      final l = AppLocalizations.of(tester.element(find.byType(PsiphonPage)));
      final failure = await catalogController.prepareConnect(l);
      expect(failure, isNotNull);
      expect(catalogController.error, failure);
      expect(api.saves, greaterThan(0));
      expect(api.on, isFalse);
      await unpumpCatalog(tester, core);
    });

    testWidgets('scan found endpoint becomes override; reset restores base', (
      tester,
    ) async {
      final s = catalogStore();
      s.applyAetherCatalog(signedCatalog());
      s.markAetherCatalogInitialized();
      // The core auto-saved the found endpoint into the stored
      // settings (cat-a base endpoint is 203.0.113.7:500).
      final api = FakeCatalogApi()
        ..aetherSettings = catalogConfig(
          'warp-psiphon',
          'masque',
          'DE',
          '162.159.197.2:443',
        )
        ..actions = {
          'scan_endpoints': {
            'state': 'found',
            'endpoint': '162.159.197.2:443',
            'started_at': 4242,
            'elapsed_ms': 65000,
          },
        };
      final core = await pumpCatalogPage(tester, s, api);
      final item = s.selectedAetherCatalogItem!;
      // Recorded as the override; reconcile did not overwrite it.
      expect(api.saves, 0);
      expect(s.aetherCatalogOverride('cat-a'), isNotEmpty);
      expect(
        s.aetherCatalogEffectiveSettings(item).protocolSettings()['endpoint'],
        '162.159.197.2:443',
      );
      // Reset to the admin original: override clears, and a later
      // refresh does not re-record the old scan.
      final l = AppLocalizations.of(tester.element(find.byType(PsiphonPage)));
      final failure = await catalogController.saveCatalogAware(
        l,
        item.baseSettings,
      );
      expect(failure, isNull);
      expect(s.aetherCatalogOverride('cat-a'), isNull);
      await catalogController.refresh();
      await tester.pump();
      expect(s.aetherCatalogOverride('cat-a'), isNull);
      expect(
        s.aetherCatalogEffectiveSettings(item).protocolSettings()['endpoint'],
        '203.0.113.7:500',
      );
      await unpumpCatalog(tester, core);
    });

    testWidgets('first catalog captures custom settings as override', (
      tester,
    ) async {
      final s = catalogStore();
      s.applyAetherCatalog(signedCatalog());
      // Not initialized, and the core holds custom settings.
      final api = FakeCatalogApi()
        ..aetherSettings = {
          'schemaVersion': 2,
          'route': 'warp',
          'protocol': 'wg',
          'psiphonRegion': 'NL',
        };
      final core = await pumpCatalogPage(tester, s, api);
      expect(api.saves, 0);
      expect(s.aetherCatalogInitialized, isTrue);
      expect(s.aetherCatalogOverride('cat-a'), isNotEmpty);
      expect(
        s.aetherCatalogEffectiveSettings(s.selectedAetherCatalogItem!).route,
        'warp',
      );
      await unpumpCatalog(tester, core);
    });
  });
}

/// Minimal in-memory core for the catalog tab tests.
class FakeCatalogApi implements CoreApi {
  bool on = false;
  String engineMode = 'mozilla';
  int generation = 1;
  int saves = 0;
  bool failSaves = false;
  Map<String, Object?> actions = {};
  Map<String, Object?> aetherSettings = {
    'schemaVersion': 2,
    'route': 'warp-psiphon',
    'protocol': 'masque',
    'psiphonRegion': 'RO',
  };

  AetherStatus get _aether => AetherStatus.fromJson({
    'phase': 'stopped',
    'route': aetherSettings['route'],
    'protocol': aetherSettings['protocol'],
    'requested_region': aetherSettings['psiphonRegion'],
    'available_regions': const <String>[],
    'actual_region': '',
    'error_code': '',
    'settings': aetherSettings,
    'actions': actions,
  });

  @override
  Future<CoreStatus> status() async => CoreStatus.fromJson({
    'state': {'phase': 'off', 'message': ''},
    'system_proxy': 'clear',
    'system_proxy_supported': true,
    'engine': {
      'mode': engineMode,
      'running': false,
      'desired_generation': generation,
      'applied_generation': generation,
      'desired_identity': '$engineMode-$generation',
      'applied_identity': '$engineMode-$generation',
      'probe_ok': false,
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
    if (failSaves) {
      throw const CoreApiException(0, 'connection_failed: nope');
    }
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
      'running': false,
      'desired_generation': generation,
      'applied_generation': generation,
      'desired_identity': '$mode-$generation',
      'applied_identity': '$mode-$generation',
      'probe_ok': false,
    });
  }

  @override
  Future<void> setPower(bool on) async => this.on = on;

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

late PsiphonController catalogController;

Future<CoreController> pumpCatalogPage(
  WidgetTester tester,
  XrayProfileStore s,
  FakeCatalogApi api,
) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.view.physicalSize = const Size(500, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final core = CoreController(
    () async => api,
    pollInterval: const Duration(hours: 1),
  );
  core.start();
  catalogController = PsiphonController(core: core, store: s);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: VpnApp.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: PsiphonPage(core: core, store: s, controller: catalogController),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump();
  return core;
}

Future<void> unpumpCatalog(WidgetTester tester, CoreController core) async {
  await tester.pumpWidget(const SizedBox());
  catalogController.dispose();
  core.dispose();
}
