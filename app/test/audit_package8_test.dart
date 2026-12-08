import 'dart:convert';
import 'dart:io';

import 'package:bluegate_vpn/core/license.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:flutter_test/flutter_test.dart';

const vless =
    'vless://11111111-2222-3333-4444-555555555555@example.com:443#One';
const wireguard =
    'wireguard://priv%3D@wg.example.com:51820?publickey=pub%3D#WG';

void main() {
  test('malformed saved file loads empty instead of crashing', () async {
    final dir = await Directory.systemTemp.createTemp('bg-audit8');
    addTearDown(() => dir.delete(recursive: true));
    await File('${dir.path}/xray-profiles.json').writeAsString(
      jsonEncode({
        'profiles': 'nope',
        'subscriptions': [
          {'id': 's', 'url': 'https://example.com/sub', 'filter_regex': 5},
        ],
        'selected_id': 42,
        'device_id': ['x'],
        'settings': {
          'routing_rules': 'x',
          'remote_dns': 7,
          'policy_groups': [
            {'id': 'g', 'name': 'G', 'profile_ids': 'x'},
          ],
          'proxy_chains': 'x',
          'selected_group_id': 3,
        },
        'license_encrypted': {
          'alg': 'AES-256-GCM',
          'wrapped_key': 1,
          'nonce': 2,
          'ciphertext': 3,
        },
      }),
    );
    final store = await XrayProfileStore.load(dir.path);
    expect(store.profiles, isEmpty);
    expect(store.subscriptions.single.filterRegex, '');
    expect(store.remoteDns, '');
    await store.flushSaves();
  });

  test('malformed backup imports nothing half-way', () {
    expect(
      () => ProfileBackup.parse(
        jsonEncode({
          'kind': ProfileBackup.kind,
          'version': 1,
          'profiles': [
            {'id': 'p', 'link': vless, 'subscription_id': 9},
            'junk',
          ],
          'subscriptions': 'x',
          'settings': {'policy_groups': 'x', 'proxy_chains': 5},
        }),
      ),
      throwsFormatException,
    );
  });

  test('backup with wrong-typed groups imports profiles cleanly', () {
    final backup = ProfileBackup.parse(
      jsonEncode({
        'kind': ProfileBackup.kind,
        'version': 1,
        'profiles': [
          {'id': 'p', 'link': vless, 'subscription_id': 9},
        ],
        'subscriptions': [],
        'settings': {'policy_groups': 'x', 'proxy_chains': 5},
      }),
    );
    expect(backup.groupCount, 0);
    expect(backup.chainCount, 0);
    final store = XrayProfileStore();
    final done = store.importBackup(backup, applySettings: true);
    expect(done.profiles, 1);
    expect(done.groups, 0);
  });

  test('malformed shop answers are server errors, not TypeErrors', () async {
    LicenseClient client(String body) => LicenseClient(
      transport: (m, u, h, b) async => (status: 200, body: body),
    );
    await expectLater(
      client('{"ok":true,"token":123,"configs":"x"}')
          .activate(code: 'abcd1234efgh5678', deviceId: 'd'),
      throwsA(isA<LicenseException>()),
    );
    await expectLater(
      client('{"ok":true,"code":123,"deepLink":5}')
          .startAppLogin(deviceId: 'd'),
      throwsA(isA<LicenseException>()),
    );
    final poll = await client('{"status":"approved","token":123,"error":5}')
        .pollAppLogin('c');
    expect(poll.token, isNull);
    await expectLater(
      client('{"ok":false,"error":123}')
          .activate(code: 'abcd1234efgh5678', deviceId: 'd'),
      throwsA(isA<LicenseException>()),
    );
  });

  test('unauthenticated HTTP profile is a profile, not subscription', () {
    expect(
      classifyClipboardImport('http://proxy.example.com:8080#Mine').kind,
      ClipboardImportKind.profiles,
    );
    expect(
      classifyClipboardImport('https://example.com:2096/sub/abc').kind,
      ClipboardImportKind.subscription,
    );
    expect(
      classifyClipboardImport('https://example.com/sub').kind,
      ClipboardImportKind.subscription,
    );
  });

  test('wireguard gate sees uppercase, base64 and subscriptions', () async {
    final store = XrayProfileStore(
      fetcher: (_) async =>
          (body: '$wireguard\n$vless', headers: const <String, String>{}),
    );
    // No license: wireGuard entitlement is locked.
    expect(store.addLinks(wireguard.toUpperCase()).added, 0);
    final blob = base64.encode(utf8.encode(wireguard));
    expect((await store.importText(blob)).added, 0);
    final sub = await store.importText('https://example.com/sub');
    expect(sub.added, 1);
    expect(store.profiles.single.protocol, 'vless');
  });
}
