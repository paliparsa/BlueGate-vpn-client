import 'dart:io';

import 'package:bluegate_vpn/core/config_health.dart';
import 'package:bluegate_vpn/core/server_country.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:flutter_test/flutter_test.dart';

XrayProfile profile({
  String id = 'p1',
  String name = 'Server',
  String server = '203.0.113.7:443',
  String? subscriptionId,
}) => XrayProfile(
  id: id,
  name: name,
  link: 'vless://x',
  protocol: 'vless',
  server: server,
  subscriptionId: subscriptionId,
);

void main() {
  group('server country (package 4, v1.46.0)', () {
    test('flag emoji in the remark is the country', () {
      expect(countryFromFlagEmoji('🇳🇴 | bg_1_abc'), 'NO');
      expect(countryFromFlagEmoji('🇩🇪 Frankfurt'), 'DE');
      expect(countryFromFlagEmoji('Frankfurt 1'), isNull);
      expect(countryFromFlagEmoji(''), isNull);
    });

    test('unknown codes are not countries', () {
      expect(validCountryCode('no'), 'NO');
      expect(validCountryCode('XX'), isNull);
      expect(validCountryCode('T1'), isNull);
      expect(validCountryCode('NOR'), isNull);
      expect(validCountryCode(null), isNull);
    });

    test('host extraction and hashed cache key hide the address', () {
      expect(serverHostOf('example.com:443'), 'example.com');
      expect(serverHostOf('[2001:db8::1]:443'), '2001:db8::1');
      final key = serverCountryKey('secret.example.com:443');
      expect(key, hasLength(64));
      expect(key, isNot(contains('secret')));
      expect(key, serverCountryKey('SECRET.example.com:8443'));
    });

    test('lookup resolves then asks about the IP', () async {
      final code = await lookupServerCountry(
        'example.com',
        resolve: (_) async => [InternetAddress('203.0.113.7')],
        fetchCountry: (ip) async => ip == '203.0.113.7' ? 'NO\n' : null,
      );
      expect(code, 'NO');
    });

    test('lookup failure and loopback stay unknown', () async {
      expect(
        await lookupServerCountry(
          'example.com',
          resolve: (_) async => throw const SocketException('dns'),
          fetchCountry: (_) async => 'NO',
        ),
        isNull,
      );
      expect(
        await lookupServerCountry(
          '127.0.0.1',
          fetchCountry: (_) async => 'NO',
        ),
        isNull,
      );
    });

    test('store: remark, health cache, and no license lookup', () async {
      final store = XrayProfileStore();
      final license = profile(
        name: '🇳🇴 | bg_1_abc',
        subscriptionId: XrayProfileStore.licenseSubscriptionId,
      );
      expect(store.countryFor(license), 'NO');

      final personal = profile();
      store.profiles = [personal];
      store.selectedId = personal.id;
      expect(store.countryFor(personal), isNull);
      store.noteHealth(personal.id, const ConfigHealth(ok: true, country: 'DE'));
      expect(store.countryFor(personal), 'DE');
      // Cached under the hash, persisted through settings.
      expect(store.settingsJson['server_countries'], isNotEmpty);
      expect(
        store.settingsJson.toString(),
        isNot(contains('203.0.113.7')),
      );

      // A license profile without a remark flag is never looked
      // up over the network: its address stays unshared.
      final bare = profile(
        id: 'p2',
        name: 'BlueGate',
        server: '198.51.100.9:443',
        subscriptionId: XrayProfileStore.licenseSubscriptionId,
      );
      store.profiles = [bare];
      store.selectedId = bare.id;
      await store.ensureCountryForSelected();
      expect(store.countryFor(bare), isNull);
    });
  });
}
