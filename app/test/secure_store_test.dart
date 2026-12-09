import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:bluegate_vpn/core/core_api.dart';
import 'package:bluegate_vpn/core/core_controller.dart';
import 'package:bluegate_vpn/core/engine_actions.dart';
import 'package:bluegate_vpn/core/license.dart';
import 'package:bluegate_vpn/core/secure_store.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:flutter_test/flutter_test.dart';

const vless =
    'vless://11111111-2222-3333-4444-555555555555@example.com:443'
    '?security=tls#License%20One';
const manual =
    'vless://11111111-2222-3333-4444-555555555555@mine.example.com:443#Mine';

LicenseResult result() => const LicenseResult(
  token: 'tok-secret-1',
  info: LicenseInfo(
    planName: 'Pro',
    status: 'active',
    expiryTime: 0,
    usedBytes: 0,
    totalBytes: 0,
    deviceCount: 1,
    deviceCap: 3,
    configsUpdatedAt: 1,
  ),
  configs: [vless],
);

/// Key wrapper whose unwrap fails the first [failures] times, like
/// a platform key channel that is not registered yet at startup.
class _FlakyWrapper implements LicenseKeyWrapper {
  _FlakyWrapper(this.failures);
  int failures;
  Uint8List? _key;

  @override
  Future<String> wrap(Uint8List key) async {
    _key = key;
    return 'flaky';
  }

  @override
  Future<Uint8List> unwrap(String wrapped) async {
    if (failures > 0) {
      failures--;
      throw StateError('channel not ready');
    }
    return _key!;
  }
}

/// Wrapper that really Base64-encodes the key, like the platform
/// channels do, instead of handing the bytes back directly.
class _Base64Wrapper implements LicenseKeyWrapper {
  @override
  Future<String> wrap(Uint8List key) async => base64.encode(key);

  @override
  Future<Uint8List> unwrap(String wrapped) async =>
      base64.decode(repairLicenseBase64Padding(wrapped));
}

/// Old Windows behavior: the final Base64 character was dropped.
/// For a 32-byte key that character is padding, so Dart repair can
/// recover the stored blob.
class _LegacyTruncatingWrapper extends _Base64Wrapper {
  @override
  Future<String> wrap(Uint8List key) async {
    final encoded = await super.wrap(key);
    return encoded.substring(0, encoded.length - 1);
  }
}

class _SwitchableWrapper extends _Base64Wrapper {
  bool bad = false;

  @override
  Future<Uint8List> unwrap(String wrapped) async {
    if (bad) return Uint8List(32);
    return super.unwrap(wrapped);
  }
}

void main() {
  group('AES-256-GCM', () {
    test('NIST vector', () {
      final sealed = aesGcmEncrypt(
        Uint8List(32),
        Uint8List(12),
        Uint8List(16),
        const [],
      );
      expect(
        sealed.map((b) => b.toRadixString(16).padLeft(2, '0')).join(),
        'cea7403d4d606b6e074ec5d3baf39d18'
        'd0d1c8a799996bf0265b98b5d48ab919',
      );
    });

    test('roundtrip and tamper detection', () {
      final key = Uint8List.fromList(List.generate(32, (i) => i));
      final nonce = Uint8List.fromList(List.generate(12, (i) => i + 1));
      final sealed = aesGcmEncrypt(
        key,
        nonce,
        utf8.encode('license configs'),
        utf8.encode('aad'),
      );
      expect(
        utf8.decode(aesGcmDecrypt(key, nonce, sealed, utf8.encode('aad'))),
        'license configs',
      );
      final tampered = Uint8List.fromList(sealed)..[0] ^= 1;
      expect(
        () => aesGcmDecrypt(key, nonce, tampered, utf8.encode('aad')),
        throwsFormatException,
      );
      expect(
        () => aesGcmDecrypt(key, nonce, sealed, utf8.encode('other')),
        throwsFormatException,
      );
    });
  });

  group('license at rest', () {
    test('no plaintext token or license link on disk', () async {
      final dir = await Directory.systemTemp.createTemp('bg-sealed');
      addTearDown(() => dir.delete(recursive: true));
      final store = await XrayProfileStore.load(dir.path);
      store.addLinks(manual);
      store.ensureDeviceId();
      store.applyLicense(result(), selectFirst: true);
      await store.flushSaves();
      final onDisk = await File('${dir.path}/xray-profiles.json')
          .readAsString();
      expect(onDisk, isNot(contains('tok-secret-1')));
      expect(onDisk, isNot(contains(vless)));
      // A sealed empty section may remain; no plaintext token or link.
      // Manual profiles stay readable by design.
      expect(onDisk, contains(manual));

      final again = await XrayProfileStore.load(dir.path);
      expect(again.licenseToken, 'tok-secret-1');
      expect(again.selected?.link, vless);
      expect(again.profiles.map((p) => p.link), containsAll([manual, vless]));
    });

    test('plaintext license is not trusted and is cleared on load', () async {
      final dir = await Directory.systemTemp.createTemp('bg-migrate');
      addTearDown(() => dir.delete(recursive: true));
      await File('${dir.path}/xray-profiles.json').writeAsString(
        jsonEncode({
          'mode': 'xray',
          'selected_id': 'lic1',
          'profiles': [
            {
              'id': 'lic1',
              'name': 'License One',
              'link': vless,
              'protocol': 'vless',
              'server': 'example.com:443',
              'subscription_id': 'license',
            },
          ],
          'subscriptions': [
            {'id': 'license', 'name': 'BlueGate', 'url': '', 'managed': true},
          ],
          'license': {
            'device_id': 'bg-device-1',
            'token': 'tok-plain',
            'info': result().info.toJson(),
            'active': true,
          },
        }),
      );
      final store = await XrayProfileStore.load(dir.path);
      expect(store.licenseToken, isNull);
      expect(store.selected?.link, isNot(vless));
      final onDisk = await File('${dir.path}/xray-profiles.json')
          .readAsString();
      expect(onDisk, isNot(contains('tok-plain')));
      expect(onDisk, isNot(contains(vless)));
      // A sealed empty section may remain; no plaintext token or link.
    });

    test('tampered blob is kept verbatim, not dropped or plaintext', () async {
      final dir = await Directory.systemTemp.createTemp('bg-tamper');
      addTearDown(() => dir.delete(recursive: true));
      final store = await XrayProfileStore.load(dir.path);
      store.applyLicense(result(), selectFirst: true);
      await store.flushSaves();
      final file = File('${dir.path}/xray-profiles.json');
      final j = jsonDecode(await file.readAsString()) as Map<String, Object?>;
      final sealed = j['license_encrypted'] as Map<String, Object?>;
      final cipher = base64.decode(sealed['ciphertext'] as String)..[0] ^= 1;
      sealed['ciphertext'] = base64.encode(cipher);
      await file.writeAsString(jsonEncode(j));

      final again = await XrayProfileStore.load(dir.path);
      expect(again.licenseLocked, isTrue);
      expect(again.hasLicense, isFalse);
      again.addLinks(manual);
      await again.flushSaves();
      final after = await file.readAsString();
      expect(after, contains(sealed['ciphertext'] as String));
      expect(after, isNot(contains('tok-secret-1')));
    });
  });

  test('login survives restart when key channel starts late', () async {
    final dir = await Directory.systemTemp.createTemp('bg-restart');
    addTearDown(() => dir.delete(recursive: true));
    final wrapper = _FlakyWrapper(0);
    final store = await XrayProfileStore.load(dir.path, keyWrapper: wrapper);
    store.applyLicense(result(), selectFirst: true);
    await store.flushSaves();
    // Reopen: unwrap fails twice before the channel is ready.
    wrapper.failures = 2;
    final again = await XrayProfileStore.load(dir.path, keyWrapper: wrapper);
    expect(again.hasLicense, isTrue);
    expect(again.licenseToken, 'tok-secret-1');
    expect(again.selected?.link, vless);
  });

  test('device id survives logout and reopen', () async {
    final dir = await Directory.systemTemp.createTemp('bg-device');
    addTearDown(() => dir.delete(recursive: true));
    final store = await XrayProfileStore.load(dir.path);
    final id = store.ensureDeviceId();
    store.applyLicense(result(), selectFirst: true);
    await store.flushSaves();
    store.clearLicense();
    await store.flushSaves();
    final again = await XrayProfileStore.load(dir.path);
    expect(again.hasLicense, isFalse);
    expect(again.ensureDeviceId(), id);
  });

  test('legacy truncated Base64 padding is repaired', () {
    expect(repairLicenseBase64Padding('abc'), 'abc=');
    expect(repairLicenseBase64Padding('ab'), 'ab==');
    expect(repairLicenseBase64Padding('abcd'), 'abcd');
    expect(repairLicenseBase64Padding('abc='), 'abc=');
    expect(
      repairLicenseBase64Padding('secret-service:abc'),
      'secret-service:abc',
    );
    expect(repairLicenseBase64Padding('file:v1'), 'file:v1');
  });

  test(
    'legacy Windows wrapped key survives restart and is normalized',
    () async {
      final dir = await Directory.systemTemp.createTemp('bg-legacy-wrap');
      addTearDown(() => dir.delete(recursive: true));
      final wrapper = _LegacyTruncatingWrapper();
      final store = await XrayProfileStore.load(dir.path, keyWrapper: wrapper);
      store.applyLicense(result(), selectFirst: true);
      await store.flushSaves();
      final file = File('${dir.path}/xray-profiles.json');
      var json = jsonDecode(await file.readAsString()) as Map<String, Object?>;
      var sealed = json['license_encrypted'] as Map<String, Object?>;
      expect((sealed['wrapped_key'] as String).length % 4, 3);

      final again = await XrayProfileStore.load(dir.path, keyWrapper: wrapper);
      expect(again.hasLicense, isTrue);
      expect(again.licenseToken, 'tok-secret-1');
      again.addLinks(manual);
      await again.flushSaves();
      json = jsonDecode(await file.readAsString()) as Map<String, Object?>;
      sealed = json['license_encrypted'] as Map<String, Object?>;
      expect((sealed['wrapped_key'] as String).length % 4, 0);
    },
  );

  test('unverifiable wrapped key is not reported as saved', () async {
    final dir = await Directory.systemTemp.createTemp('bg-bad-wrap');
    addTearDown(() => dir.delete(recursive: true));
    final wrapper = _SwitchableWrapper()..bad = true;
    final store = await XrayProfileStore.load(dir.path, keyWrapper: wrapper);
    store.applyLicense(result(), selectFirst: true);
    await expectLater(store.flushSaves(), throwsStateError);
    final onDisk = await File('${dir.path}/xray-profiles.json').readAsString();
    expect(onDisk, isNot(contains('tok-secret-1')));
    // A sealed empty section may remain; no plaintext token or link.
  });

  test('failed seal keeps previous license and save chain alive', () async {
    final dir = await Directory.systemTemp.createTemp('bg-seal-chain');
    addTearDown(() => dir.delete(recursive: true));
    final wrapper = _SwitchableWrapper();
    final store = await XrayProfileStore.load(dir.path, keyWrapper: wrapper);
    store.applyLicense(result(), selectFirst: true);
    await store.flushSaves();
    final file = File('${dir.path}/xray-profiles.json');
    final before =
        jsonDecode(await file.readAsString()) as Map<String, Object?>;
    final beforeSealed = before['license_encrypted'];

    wrapper.bad = true;
    store.addLinks(manual);
    await expectLater(store.flushSaves(), throwsStateError);
    final during =
        jsonDecode(await file.readAsString()) as Map<String, Object?>;
    expect(during['license_encrypted'], beforeSealed);

    wrapper.bad = false;
    store.addLinks(
      'vless://11111111-2222-3333-4444-555555555555@other.example.com:443#Other',
    );
    await store.flushSaves();
    final again = await XrayProfileStore.load(dir.path, keyWrapper: wrapper);
    expect(again.licenseToken, 'tok-secret-1');
    expect(again.profiles.map((p) => p.link), contains(manual));
  });

  test('refresh backoff gates automatic refresh only', () async {
    final store = XrayProfileStore();
    // Every-open refresh, so the 6-hour default interval does not
    // gate the first call: this test is about the failure backoff.
    store.licenseAutoRefreshHours = 0;
    store.applyLicense(result(), selectFirst: true);
    var calls = 0;
    final client = LicenseClient(
      transport: (m, u, h, body) async {
        calls++;
        throw const LicenseException(LicenseErrorKind.network);
      },
    );
    final core = CoreController(
      () async => throw const CoreUnavailable(CoreProblem.starting),
    );
    final t0 = DateTime(2026, 12, 6, 12);
    await refreshLicense(core, store, client: client, now: t0);
    expect(calls, 1);
    expect(store.licenseRefreshFailures, 1);
    // Automatic refresh inside the window: no call.
    await refreshLicense(
      core,
      store,
      client: client,
      now: t0.add(const Duration(seconds: 10)),
    );
    expect(calls, 1);
    // Manual refresh ignores backoff.
    await refreshLicense(
      core,
      store,
      client: client,
      force: true,
      now: t0.add(const Duration(seconds: 10)),
    );
    expect(calls, 2);
    expect(store.licenseRefreshFailures, 2);
  });
}
