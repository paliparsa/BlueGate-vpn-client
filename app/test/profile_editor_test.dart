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
          isA<FormatException>().having((e) => e.message, 'm', 'remarks'),
        ),
      );
      expect(
        () => buildProfileLink(ProfileFields(protocol: 'vless', name: 'A')),
        throwsA(
          isA<FormatException>().having((e) => e.message, 'm', 'address'),
        ),
      );
      // Trojan needs a stream security selection, as in PattNG.
      expect(
        () => buildProfileLink(
          ProfileFields(
            protocol: 'trojan',
            name: 'T',
            address: 't.example.com',
            credential: 'secret',
          ),
        ),
        throwsA(
          isA<FormatException>().having((e) => e.message, 'm', 'security'),
        ),
      );
      // A port above 65535 is refused here: the store's parse would
      // reject the built link on save and lose the edit (audit
      // important 12).
      expect(
        () => buildProfileLink(
          ProfileFields(
            protocol: 'vless',
            name: 'A',
            address: 'a.example.com',
            port: 70000,
            credential: 'x',
          ),
        ),
        throwsA(isA<FormatException>().having((e) => e.message, 'm', 'port')),
      );
      expect(
        () => buildProfileLink(
          ProfileFields(
            protocol: 'vless',
            name: 'A',
            address: 'a.example.com',
            port: 0,
            credential: 'x',
          ),
        ),
        throwsA(isA<FormatException>().having((e) => e.message, 'm', 'port')),
      );
      expect(
        () => buildProfileLink(
          ProfileFields(protocol: 'custom', name: 'C', customJson: '{"x":1}'),
        ),
        throwsA(isA<FormatException>().having((e) => e.message, 'm', 'json')),
      );
    });
  });

  group('patt defaults and conditional fields', () {
    test('new profile defaults per protocol', () {
      // PattNG manual-add defaults: port 443 and empty security,
      // method, and encryption for every protocol.
      for (final protocol in editorProtocols) {
        final f = defaultProfileFields(protocol);
        expect(f.port, 443, reason: protocol);
        expect(f.security, isEmpty, reason: protocol);
        expect(f.method, isEmpty, reason: protocol);
        expect(f.securityCipher, isEmpty, reason: protocol);
        expect(f.encryption, isEmpty, reason: protocol);
        expect(f.mode, isEmpty, reason: protocol);
        expect(f.targetStrategy, isEmpty, reason: protocol);
      }
      expect(defaultProfileFields('custom').customJson, contains('vless'));
    });

    test('hidden transport/security fields are preserved', () {
      final f = ProfileFields(
        protocol: 'vless',
        name: 'A',
        address: 'a.example.com',
        credential: '11111111-2222-3333-4444-555555555555',
        transport: 'tcp',
        host: 'h.example.com',
        path: '/kept',
        serviceName: 'svc',
        authority: 'auth.example.com',
        seed: 'seed1',
        kcpMtu: 1400,
        kcpTti: 40,
        security: 'reality',
        publicKey: 'PUB',
        mldsa65Verify: 'PQV',
        alpn: 'h2',
        cipherSuites: 'TLS_AES_128_GCM_SHA256',
        ech: 'ECH',
        echOutbound: '{"tag":"ech-out","protocol":"freedom"}',
        tcpUserTimeout: 7000,
      );
      final again = parseProfileFields(buildProfileLink(f));
      expect(again.host, 'h.example.com');
      expect(again.path, '/kept');
      expect(again.serviceName, 'svc');
      expect(again.authority, 'auth.example.com');
      expect(again.seed, 'seed1');
      expect(again.kcpMtu, 1400);
      expect(again.kcpTti, 40);
      expect(again.alpn, 'h2');
      expect(again.cipherSuites, 'TLS_AES_128_GCM_SHA256');
      expect(again.ech, 'ECH');
      expect(again.echOutbound, contains('ech-out'));
      expect(again.mldsa65Verify, 'PQV');
      expect(again.tcpUserTimeout, 7000);
    });

    testWidgets('full-screen PattNG layout, labels, order, save', (
      tester,
    ) async {
      // Wide like a desktop window: still one column.
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      ProfileEditorResult? result;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showProfileEditor(
                    context,
                    fields: defaultProfileFields('vless'),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      // Protocol name in the top bar, save action, no delete on
      // create, no section titles, no link preview.
      expect(find.text('VLESS'), findsOneWidget);
      expect(find.byTooltip('Save'), findsOneWidget);
      expect(find.byTooltip('Delete profile'), findsNothing);
      expect(find.text('Basic'), findsNothing);
      expect(find.text('Link preview'), findsNothing);
      // PattNG technical labels in order, single column.
      final remarks = find.widgetWithText(TextField, 'remarks');
      final address = find.widgetWithText(TextField, 'address');
      expect(tester.getTopLeft(address).dx, tester.getTopLeft(remarks).dx);
      expect(
        tester.getTopLeft(address).dy,
        greaterThan(tester.getTopLeft(remarks).dy),
      );
      for (final label in ['port', 'id', 'encryption', 'flow', 'Network']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      // tcp: head type, http host, and path shown.
      expect(find.text('head type'), findsOneWidget);
      expect(find.text('http host'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'path'), findsOneWidget);
      expect(find.text('ws path'), findsNothing);
      // Defaults: port 443, targetStrategy shows AsIs.
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'port'))
            .controller!
            .text,
        '443',
      );
      expect(find.text('AsIs'), findsOneWidget);
      // Save with empty remarks: red outline only, no error text,
      // and typing does not clear the mark before the next save.
      await tester.tap(find.byTooltip('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter the profile name.'), findsNothing);
      bool remarksRed() {
        final border =
            tester.widget<TextField>(remarks).decoration!.enabledBorder!
                as OutlineInputBorder;
        return border.borderSide.color == const Color(0xFFE5484D);
      }

      expect(remarksRed(), isTrue);
      await tester.enterText(remarks, 'Mine');
      await tester.pump();
      expect(remarksRed(), isTrue);
      // Fill the required fields and save from the top bar.
      await tester.enterText(address, 'a.example.com');
      await tester.enterText(
        find.widgetWithText(TextField, 'id'),
        '11111111-2222-3333-4444-555555555555',
      );
      await tester.tap(find.byTooltip('Save'));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
      expect(result?.link, contains('vless://'));
      expect(result?.link, contains('a.example.com:443'));
      expect(result?.deleted, isFalse);
    });

    testWidgets('edit mode delete action, hidden while running', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      ProfileEditorResult? result;
      var canDelete = true;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showProfileEditor(
                    context,
                    fields: ProfileFields(
                      protocol: 'trojan',
                      name: 'T',
                      address: 't.example.com',
                      credential: 'secret',
                      security: 'tls',
                    ),
                    canDelete: canDelete,
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('TROJAN'), findsOneWidget);
      expect(find.byTooltip('Delete profile'), findsOneWidget);
      await tester.tap(find.byTooltip('Delete profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Delete profile'));
      await tester.pumpAndSettle();
      expect(result?.deleted, isTrue);
      // Running profile: no delete action.
      canDelete = false;
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Delete profile'), findsNothing);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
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
          method: protocol == 'ss' ? 'aes-256-gcm' : '',
          transport: 'ws',
          path: '/ws',
          security: 'tls',
          sni: 'a.example.com',
          dialMode: 'oob.0',
          tcpUserTimeout: 5000,
          targetStrategy: 'UseIPv4',
          browserDialer: 'OkHttp',
          finalMask: '{"tcp":[{"type":"fragment"}]}',
          // curvePreferences is only accepted with unsafe, as in PattNG.
          fingerprint: 'unsafe',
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
          name: 'A',
          address: 'a.example.com',
          credential: '11111111-2222-3333-4444-555555555555',
          transport: transport,
          host: 'h.example.com',
          path: '/p',
          serviceName: 'svc',
          mode: 'multi',
          xhttpMode: 'stream-up',
          authority: 'auth.example.com',
          kcpMtu: 1400,
          kcpTti: 40,
          xhttpExtra: '{"xmux":{"maxConcurrency":4}}',
          xdriveService: 's3',
          xdriveSecrets: 'ak,sk',
          xdriveExtra: '{"s3":{"bucket":"b"}}',
          headerType: 'http',
          seed: 'seed1',
        );
        final again = parseProfileFields(buildProfileLink(f));
        expect(again.transport, transport, reason: transport);
        expect(again.host, 'h.example.com', reason: transport);
        expect(again.path, '/p', reason: transport);
        expect(again.serviceName, 'svc', reason: transport);
        expect(again.authority, 'auth.example.com', reason: transport);
        expect(again.mode, 'multi', reason: transport);
        expect(again.xhttpMode, 'stream-up', reason: transport);
        expect(again.seed, 'seed1', reason: transport);
        expect(again.kcpMtu, 1400, reason: transport);
        expect(again.kcpTti, 40, reason: transport);
        expect(again.xhttpExtra, contains('xmux'), reason: transport);
        expect(again.xdriveService, 's3', reason: transport);
        expect(again.xdriveSecrets, 'ak,sk', reason: transport);
        expect(again.xdriveExtra, contains('bucket'), reason: transport);
      }
      final vmess = parseProfileFields(
        buildProfileLink(
          ProfileFields(
            protocol: 'vmess',
            name: 'VM',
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

  group('package 2 transport/security parity', () {
    test('exact option lists', () {
      expect(editorTransports, [
        'tcp',
        'kcp',
        'ws',
        'httpupgrade',
        'xhttp',
        'h2',
        'grpc',
        'xdrive',
      ]);
      expect(editorFlows, ['', 'xtls-rprx-vision', 'xtls-rprx-vision-udp443']);
      expect(editorVmessMethods, [
        '',
        'chacha20-poly1305',
        'aes-128-gcm',
        'auto',
        'none',
        'zero',
      ]);
      expect(editorSsMethods, [
        '',
        'aes-256-gcm',
        'aes-128-gcm',
        'chacha20-poly1305',
        'chacha20-ietf-poly1305',
        'xchacha20-poly1305',
        'xchacha20-ietf-poly1305',
        'none',
        'plain',
        '2022-blake3-aes-128-gcm',
        '2022-blake3-aes-256-gcm',
        '2022-blake3-chacha20-poly1305',
      ]);
      expect(editorTargetStrategies, [
        'AsIs',
        'UseIP',
        'UseIPv4',
        'UseIPv6',
        'UseIPv4v6',
        'UseIPv6v4',
        'ForceIP',
        'ForceIPv4',
        'ForceIPv6',
        'ForceIPv4v6',
        'ForceIPv6v4',
      ]);
      expect(editorKcpHeaderTypes, contains('dns'));
      expect(editorFinalMaskPresets, hasLength(4));
      expect(editorCipherSuitesPresets, hasLength(2));
      expect(editorDialModePresets.single.value, 'oob.0');
    });

    test('preset matching', () {
      expect(
        editorPresetName('', editorFinalMaskPresets, EditorPresetMatch.json),
        'default',
      );
      // JSON semantics: spacing and key order do not matter.
      expect(
        editorPresetName(
          '{"tcp":[{"settings":{"delayMs":30,"maxBytes":16384,'
          '"times":100},"type":"merge"}]}',
          editorFinalMaskPresets,
          EditorPresetMatch.json,
        ),
        'merge',
      );
      expect(
        editorPresetName(
          '{"tcp":[]}',
          editorFinalMaskPresets,
          EditorPresetMatch.json,
        ),
        isNull,
      );
      final cipher = editorCipherSuitesPresets.first.value;
      expect(
        editorPresetName(
          cipher.replaceAll(':', ' : '),
          editorCipherSuitesPresets,
          EditorPresetMatch.names,
        ),
        'semi-python-cipherSuites',
      );
      expect(
        editorPresetName(
          'oob.0',
          editorDialModePresets,
          EditorPresetMatch.exact,
        ),
        'oob',
      );
      expect(
        editorPresetName(
          'oob.1',
          editorDialModePresets,
          EditorPresetMatch.exact,
        ),
        isNull,
      );
    });

    test('tcpUserTimeout only where TCP', () {
      ProfileFields f(
        String protocol,
        String transport, {
        String security = '',
        String alpn = '',
      }) => ProfileFields(
        protocol: protocol,
        transport: transport,
        security: security,
        alpn: alpn,
      );
      expect(tcpUserTimeoutApplies(f('socks', 'tcp')), isTrue);
      expect(tcpUserTimeoutApplies(f('http', 'tcp')), isTrue);
      expect(tcpUserTimeoutApplies(f('vless', 'kcp')), isFalse);
      expect(tcpUserTimeoutApplies(f('ss', 'kcp')), isFalse);
      expect(
        tcpUserTimeoutApplies(f('vless', 'xhttp', security: 'tls', alpn: 'h3')),
        isFalse,
      );
      expect(
        tcpUserTimeoutApplies(
          f('vless', 'xdrive', security: 'tls', alpn: 'h3'),
        ),
        isFalse,
      );
      expect(
        tcpUserTimeoutApplies(
          f('vless', 'xhttp', security: 'tls', alpn: 'h3,h2'),
        ),
        isTrue,
      );
      expect(tcpUserTimeoutApplies(f('vless', 'xhttp')), isTrue);
      expect(tcpUserTimeoutApplies(f('custom', 'tcp')), isFalse);
    });

    test('ss stream/security, alterId and plugin preserved', () {
      final ss = parseProfileFields(
        buildProfileLink(
          ProfileFields(
            protocol: 'ss',
            name: 'SS',
            address: 'ss.example.com',
            credential: 'secret',
            method: 'plain',
            plugin: 'obfs-local;obfs=http',
            transport: 'xdrive',
            path: 'folder',
            xdriveService: 'local',
            security: 'tls',
            sni: 'ss.example.com',
          ),
        ),
      );
      expect(ss.transport, 'xdrive');
      expect(ss.path, 'folder');
      expect(ss.xdriveService, 'local');
      expect(ss.security, 'tls');
      expect(ss.plugin, 'obfs-local;obfs=http');

      final vmess = parseProfileFields(
        buildProfileLink(
          ProfileFields(
            protocol: 'vmess',
            name: 'VM',
            address: 'a.example.com',
            credential: '11111111-2222-3333-4444-555555555555',
            alterId: 64,
            transport: 'h2',
            host: 'h.example.com',
            path: '/h2',
          ),
        ),
      );
      expect(vmess.alterId, 64);
      expect(vmess.transport, 'h2');
      // Legacy http transport links read as h2.
      final legacy = parseProfileFields(
        'vless://11111111-2222-3333-4444-555555555555@a.example.com:443'
        '?type=http&host=h.example.com&path=%2Fh2#A',
      );
      expect(legacy.transport, 'h2');
    });

    test('sha256 test vectors', () {
      expect(
        sha256Hex(''.codeUnits),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        sha256Hex('abc'.codeUnits),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
    });
  });

  group('package 3 validation and save parity', () {
    ProfileFields tls({
      String transport = 'ws',
      String alpn = '',
      String fingerprint = '',
      String cipherSuites = '',
      String curvePreferences = '',
    }) => ProfileFields(
      protocol: 'vless',
      name: 'A',
      address: 'a.example.com',
      credential: '11111111-2222-3333-4444-555555555555',
      transport: transport,
      security: 'tls',
      alpn: alpn,
      fingerprint: fingerprint,
      cipherSuites: cipherSuites,
      curvePreferences: curvePreferences,
    );

    test('cipherSuites and curvePreferences need unsafe fingerprint', () {
      for (final f in [
        tls(cipherSuites: 'TLS_AES_128_GCM_SHA256'),
        tls(curvePreferences: 'X25519'),
      ]) {
        expect(() => buildProfileLink(f), throwsA(isA<FormatException>()));
      }
      expect(
        () => buildProfileLink(tls(cipherSuites: 'X')),
        throwsA(
          isA<FormatException>().having((e) => e.message, 'm', 'cipherSuites'),
        ),
      );
      expect(
        () => buildProfileLink(tls(curvePreferences: 'X25519')),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'm',
            'curvePreferences',
          ),
        ),
      );
      // With the unsafe fingerprint both are accepted.
      final ok = parseProfileFields(
        buildProfileLink(
          tls(
            fingerprint: 'unsafe',
            cipherSuites: 'TLS_AES_128_GCM_SHA256',
            curvePreferences: 'X25519',
          ),
        ),
      );
      expect(ok.cipherSuites, 'TLS_AES_128_GCM_SHA256');
      expect(ok.curvePreferences, 'X25519');
    });

    test('ALPN on ws/httpupgrade only empty or http/1.1', () {
      for (final transport in ['ws', 'httpupgrade']) {
        expect(
          () => buildProfileLink(tls(transport: transport, alpn: 'h2')),
          throwsA(isA<FormatException>().having((e) => e.message, 'm', 'alpn')),
          reason: transport,
        );
        expect(
          buildProfileLink(tls(transport: transport, alpn: 'http/1.1')),
          contains('alpn=http%2F1.1'),
          reason: transport,
        );
        expect(
          buildProfileLink(tls(transport: transport)),
          contains('vless://'),
          reason: transport,
        );
      }
      // Other transports keep their ALPN choices.
      expect(
        buildProfileLink(tls(transport: 'tcp', alpn: 'h2')),
        contains('alpn=h2'),
      );
    });

    test('JSON fields validated, tcpUserTimeout dropped silently', () {
      ProfileFields base() => ProfileFields(
        protocol: 'vless',
        name: 'A',
        address: 'a.example.com',
        credential: '11111111-2222-3333-4444-555555555555',
      );
      final cases = <String, void Function(ProfileFields)>{
        'finalMask': (f) => f.finalMask = '{bad',
        'xhttpExtra': (f) => f.xhttpExtra = '{bad',
        'xdriveExtra': (f) => f.xdriveExtra = '{bad',
        'echOutbound': (f) => f.echOutbound = '{bad',
      };
      for (final entry in cases.entries) {
        final f = base();
        entry.value(f);
        expect(
          () => buildProfileLink(f),
          throwsA(
            isA<FormatException>().having((e) => e.message, 'm', entry.key),
          ),
          reason: entry.key,
        );
      }
      final dropped = base()..tcpUserTimeout = -5;
      final link = buildProfileLink(dropped);
      expect(link, isNot(contains('tcpUserTimeout')));
      expect(dropped.tcpUserTimeout, 0);
    });

    test('reality without publicKey saves', () {
      final link = buildProfileLink(
        ProfileFields(
          protocol: 'vless',
          name: 'A',
          address: 'a.example.com',
          credential: '11111111-2222-3333-4444-555555555555',
          security: 'reality',
          sni: 'cdn.example.com',
        ),
      );
      expect(link, contains('security=reality'));
      expect(link, isNot(contains('pbk=')));
    });

    testWidgets('general error is a toast, no field mark', (tester) async {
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
                  // alterId has no editor field; a negative prior
                  // value is a general error, shown as a toast.
                  fields: ProfileFields(
                    protocol: 'vmess',
                    name: 'VM',
                    address: 'a.example.com',
                    credential: '11111111-2222-3333-4444-555555555555',
                    alterId: -1,
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Save'));
      await tester.pump();
      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.text('That is not a usable profile link.'), findsOneWidget);
      // The editor stays open.
      expect(find.text('VMESS'), findsOneWidget);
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
      // A newly created profile is not auto-selected, as in PattNG.
      expect(store.selectedId, isNull);
      final copy = store.duplicateProfile(added.id, 'Local copy');
      expect(copy, isNotNull);
      expect(copy!.subscriptionId, isNull);
      expect(store.profiles, hasLength(2));
      expect(store.duplicateProfile('missing', 'x'), isNull);
    });
  });
  group('wireguard editor', () {
    test('round-trip keeps wg fields', () {
      const link =
          'wireguard://privkey%3D@wg.example.com:51820'
          '?publickey=pubkey%3D&presharedkey=psk%3D'
          '&address=172.16.0.2%2F32&reserved=1%2C2%2C3&mtu=1408'
          '&dns=1.1.1.1#WG%20One';
      final f = parseProfileFields(link);
      expect(f.protocol, 'wireguard');
      expect(f.credential, 'privkey=');
      expect(f.publicKey, 'pubkey=');
      expect(f.wgMtu, 1408);
      final f2 = parseProfileFields(buildProfileLink(f));
      expect(f2.wgPresharedKey, 'psk=');
      expect(f2.wgInterfaceAddress, '172.16.0.2/32');
      expect(f2.wgReserved, '1,2,3');
      expect(f2.wgDns, '1.1.1.1');
    });

    test('validation requires keys and sane reserved', () {
      final f = defaultProfileFields('wireguard')
        ..name = 'WG'
        ..address = 'wg.example.com';
      expect(
        () => buildProfileLink(f),
        throwsA(
          isA<FormatException>().having((e) => e.message, 'code', 'credential'),
        ),
      );
      f.credential = 'priv';
      expect(
        () => buildProfileLink(f),
        throwsA(
          isA<FormatException>().having((e) => e.message, 'code', 'publicKey'),
        ),
      );
      f.publicKey = 'pub';
      f.wgReserved = '999';
      expect(
        () => buildProfileLink(f),
        throwsA(
          isA<FormatException>().having((e) => e.message, 'code', 'wgReserved'),
        ),
      );
      f.wgReserved = '';
      expect(buildProfileLink(f), startsWith('wireguard://priv@'));
    });

    testWidgets('editor shows wg fields, no network/security', (tester) async {
      final f = defaultProfileFields('wireguard')
        ..name = 'WG'
        ..address = 'wg.example.com';
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showProfileEditor(context, fields: f),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('WIREGUARD'), findsOneWidget);
      expect(find.text('privateKey'), findsOneWidget);
      expect(find.text('publicKey'), findsOneWidget);
      expect(find.text('interfaceAddress'), findsOneWidget);
      expect(find.text('Network'), findsNothing);
      expect(find.text('TLS'), findsNothing);
    });
  });

  group('audit package 3 parser (v1.49.0)', () {
    test('trojan absent security is tls and aliases are deterministic', () {
      final trojan = parseProfileFields(
        'trojan://secret@a.example.com:443#A',
      );
      expect(trojan.security, 'tls');
      final alias = parseProfileFields(
        'vless://11111111-2222-3333-4444-555555555555@a.example.com:443'
        '?security=tls&peer=alias.example&sni=canonical.example'
        '&key=alias-seed&seed=canonical-seed&type=kcp#A',
      );
      expect(alias.sni, 'canonical.example');
      expect(alias.seed, 'canonical-seed');
    });

    test('bad numeric fields and password-only socks', () {
      expect(
        () => parseProfileFields(
          'vless://11111111-2222-3333-4444-555555555555@a.example.com:443'
          '?type=kcp&mtu=nope#A',
        ),
        throwsFormatException,
      );
      final socks = parseProfileFields(
        'socks://:onlypass@a.example.com:1080#A',
      );
      expect(socks.username, isEmpty);
      expect(socks.credential, 'onlypass');
      expect(buildProfileLink(socks), contains(':onlypass@'));
    });
  });
}
