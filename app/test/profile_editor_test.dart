import 'package:bluegate_vpn/core/profile_editor.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:bluegate_vpn/l10n/app_localizations.dart';
import 'package:bluegate_vpn/ui/profile_editor_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

  group('patt defaults and conditional fields', () {
    test('new profile defaults per protocol', () {
      expect(defaultProfileFields('socks').port, 1080);
      expect(defaultProfileFields('http').port, 8080);
      expect(defaultProfileFields('vless').port, 443);
      expect(defaultProfileFields('trojan').security, 'tls');
      expect(defaultProfileFields('vless').security, 'none');
      expect(defaultProfileFields('ss').method, 'aes-256-gcm');
      expect(defaultProfileFields('custom').customJson, contains('vless'));
    });

    test('only transport/security fields are written', () {
      final f = ProfileFields(
        protocol: 'vless',
        address: 'a.example.com',
        credential: '11111111-2222-3333-4444-555555555555',
        transport: 'tcp',
        host: 'h.example.com',
        path: '/should-not-appear',
        serviceName: 'nope',
        seed: 'nope',
        security: 'reality',
        publicKey: 'PUB',
        alpn: 'h2',
        cipherSuites: 'TLS_AES_128_GCM_SHA256',
        ech: 'ECH',
      );
      final link = buildProfileLink(f);
      expect(link, isNot(contains('should-not-appear')));
      expect(link, isNot(contains('serviceName')));
      expect(link, isNot(contains('seed=')));
      expect(link, isNot(contains('alpn')));
      expect(link, isNot(contains('cipherSuites')));
      expect(link, contains('pbk=PUB'));
      final again = parseProfileFields(link);
      expect(again.host, 'h.example.com');
      expect(again.alpn, isEmpty);
    });

    testWidgets('editor sections, conditionals, per-field error', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final fields = defaultProfileFields('vless');
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showProfileEditor(
                  context,
                  fields: fields,
                  title: 'New profile',
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      // Order: Basic -> Protocol -> Network -> Security.
      final basicY = tester.getTopLeft(find.text('Basic')).dy;
      final protocolY = tester.getTopLeft(find.text('Protocol')).dy;
      expect(protocolY, greaterThan(basicY));
      // tcp: header type shown, path/service name hidden.
      expect(find.text('Header type'), findsOneWidget);
      expect(find.text('Path'), findsNothing);
      expect(find.text('Service name'), findsNothing);
      // Save with empty address: error under the address field.
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter the server address.'), findsOneWidget);
    });

    testWidgets('link preview and unsaved-changes warning', (tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showProfileEditor(
                  context,
                  fields: defaultProfileFields('vless'),
                  title: 'New profile',
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      // Preview waits for the required fields.
      expect(find.text('Link preview'), findsOneWidget);
      expect(
        find.text('Complete the required fields to preview the link.'),
        findsOneWidget,
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Address'),
        'a.example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'UUID'),
        '11111111-2222-3333-4444-555555555555',
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('vless://'), findsOneWidget);
      expect(find.textContaining('a.example.com:443'), findsOneWidget);
      // Closing with changes asks first; keep editing stays.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Unsaved changes'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('Link preview'), findsOneWidget);
      // Discard really closes the editor.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('Link preview'), findsNothing);
      expect(find.text('open'), findsOneWidget);
    });
  });

  group('advanced fields round-trip', () {
    test('all protocols and transports keep advanced fields', () {
      for (final protocol in ['vless', 'trojan', 'ss', 'socks', 'http']) {
        final f = ProfileFields(
          protocol: protocol,
          name: 'A',
          address: 'a.example.com',
          port: 443,
          credential: protocol == 'vless'
              ? '11111111-2222-3333-4444-555555555555'
              : 'secret',
          username: 'user',
          transport: 'ws',
          path: '/ws',
          security: 'tls',
          sni: 'a.example.com',
          dialMode: 'oob.0',
          tcpUserTimeout: 5000,
          targetStrategy: 'UseIPv4',
          browserDialer: 'OkHttp',
          finalMask: '{"tcp":[{"type":"fragment"}]}',
          curvePreferences: 'X25519',
          sessionResumption: true,
          verifyPeerCertByName: 'a.example.com',
          pinnedCA256: 'abc123',
        );
        final again = parseProfileFields(buildProfileLink(f));
        expect(again.dialMode, 'oob.0', reason: protocol);
        expect(again.tcpUserTimeout, 5000, reason: protocol);
        expect(again.targetStrategy, 'UseIPv4', reason: protocol);
        expect(again.finalMask, contains('fragment'), reason: protocol);
        if (protocol == 'vless' || protocol == 'trojan') {
          expect(again.browserDialer, 'OkHttp', reason: protocol);
          expect(again.curvePreferences, 'X25519', reason: protocol);
          expect(again.sessionResumption, isTrue, reason: protocol);
          expect(again.verifyPeerCertByName, 'a.example.com');
          expect(again.pinnedCA256, 'abc123');
        }
      }
      for (final transport in editorTransports) {
        final f = ProfileFields(
          protocol: 'vless',
          address: 'a.example.com',
          credential: '11111111-2222-3333-4444-555555555555',
          transport: transport,
          host: 'h.example.com',
          path: '/p',
          serviceName: 'svc',
          mode: transport == 'grpc' ? 'multi' : 'stream-up',
          headerType: 'http',
          seed: 'seed1',
        );
        final again = parseProfileFields(buildProfileLink(f));
        expect(again.transport, transport, reason: transport);
        if (transport == 'grpc') expect(again.serviceName, 'svc');
        if (transport == 'kcp') expect(again.seed, 'seed1');
        if (transport == 'ws') expect(again.path, '/p');
      }
      final vmess = parseProfileFields(
        buildProfileLink(
          ProfileFields(
            protocol: 'vmess',
            address: 'a.example.com',
            credential: '11111111-2222-3333-4444-555555555555',
            security: 'tls',
            dialMode: 'oob.0',
            targetStrategy: 'UseIP',
            sessionResumption: true,
          ),
        ),
      );
      expect(vmess.dialMode, 'oob.0');
      expect(vmess.targetStrategy, 'UseIP');
      expect(vmess.sessionResumption, isTrue);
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
