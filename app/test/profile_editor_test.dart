import 'package:bluegate_vpn/core/profile_editor.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('editor round-trip', () {
    test('vless reality keeps fields and unknown params', () {
      const link =
          'vless://11111111-2222-3333-4444-555555555555@example.com:443'
          '?type=tcp&security=reality&sni=cdn.example.com&fp=chrome'
          '&pbk=PUBKEY&sid=ab12&spx=%2F&flow=xtls-rprx-vision&custom=keep'
          '#My%20Server';
      final f = parseProfileFields(link);
      expect(f.name, 'My Server');
      expect(f.publicKey, 'PUBKEY');
      f.address = 'other.example.com';
      final rebuilt = buildProfileLink(f);
      final again = parseProfileFields(rebuilt);
      expect(again.address, 'other.example.com');
      expect(again.flow, 'xtls-rprx-vision');
      expect(again.extra['custom'], 'keep');
      expect(parseProfileLink(rebuilt).protocol, 'vless');
    });

    test('vmess ws tls', () {
      final f = ProfileFields(
        protocol: 'vmess',
        name: 'VM',
        address: 'vm.example.com',
        port: 8443,
        credential: '11111111-2222-3333-4444-555555555555',
        alterId: 0,
        transport: 'ws',
        host: 'cdn.example.com',
        path: '/ws',
        security: 'tls',
        sni: 'vm.example.com',
      );
      final again = parseProfileFields(buildProfileLink(f));
      expect(again.transport, 'ws');
      expect(again.host, 'cdn.example.com');
      expect(again.security, 'tls');
      expect(again.port, 8443);
    });

    test('trojan and ss', () {
      final trojan = parseProfileFields(
        buildProfileLink(
          ProfileFields(
            protocol: 'trojan',
            name: 'T',
            address: 't.example.com',
            port: 443,
            credential: 'secret',
            security: 'tls',
            sni: 't.example.com',
            allowInsecure: true,
            ech: 'ECHDATA',
          ),
        ),
      );
      expect(trojan.credential, 'secret');
      expect(trojan.allowInsecure, isTrue);
      expect(trojan.ech, 'ECHDATA');

      final ss = parseProfileFields(
        buildProfileLink(
          ProfileFields(
            protocol: 'ss',
            name: 'SS',
            address: 'ss.example.com',
            port: 8388,
            method: 'aes-256-gcm',
            credential: 'p@ss',
            plugin: 'obfs-local;obfs=http',
          ),
        ),
      );
      expect(ss.method, 'aes-256-gcm');
      expect(ss.credential, 'p@ss');
      expect(ss.plugin, 'obfs-local;obfs=http');
    });

    test('socks and http with auth', () {
      for (final protocol in ['socks', 'http']) {
        final link = buildProfileLink(
          ProfileFields(
            protocol: protocol,
            name: 'P',
            address: '127.0.0.1',
            port: 1080,
            username: 'user',
            credential: 'pass',
          ),
        );
        final parsed = parseProfileLink(link);
        expect(parsed.protocol, protocol);
        expect(parsed.server, '127.0.0.1:1080');
        final fields = parseProfileFields(link);
        expect(fields.username, 'user');
        expect(fields.credential, 'pass');
      }
    });

    test('custom json profile', () {
      final link = buildProfileLink(
        ProfileFields(
          protocol: 'custom',
          name: 'Mine',
          customJson:
              '{"protocol":"socks","settings":{"servers":'
              '[{"address":"1.2.3.4","port":1080}]}}',
        ),
      );
      final parsed = parseProfileLink(link);
      expect(parsed.protocol, 'custom');
      expect(parsed.server, '1.2.3.4:1080');
      expect(parseProfileFields(link).customJson, contains('"socks"'));
    });

    test('validation error codes', () {
      expect(
        () => buildProfileLink(ProfileFields(protocol: 'vless')),
        throwsA(
          isA<FormatException>().having((e) => e.message, 'm', 'address'),
        ),
      );
      expect(
        () => buildProfileLink(
          ProfileFields(
            protocol: 'vless',
            address: 'a.example.com',
            port: 70000,
            credential: 'x',
          ),
        ),
        throwsA(isA<FormatException>().having((e) => e.message, 'm', 'port')),
      );
      expect(
        () => buildProfileLink(
          ProfileFields(protocol: 'custom', customJson: '{"x":1}'),
        ),
        throwsA(isA<FormatException>().having((e) => e.message, 'm', 'json')),
      );
    });
  });

  group('store create and duplicate', () {
    test('addManualProfile and duplicateProfile', () {
      final store = XrayProfileStore();
      final added = store.addManualProfile(
        'socks://127.0.0.1:1080#Local',
        name: 'Local',
      );
      expect(store.profiles, hasLength(1));
      final copy = store.duplicateProfile(added.id, 'Local copy');
      expect(copy, isNotNull);
      expect(copy!.subscriptionId, isNull);
      expect(store.profiles, hasLength(2));
      expect(store.duplicateProfile('missing', 'x'), isNull);
    });
  });
}
