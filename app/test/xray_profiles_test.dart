import 'dart:convert';
import 'dart:io';

import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:bluegate_vpn/l10n/app_localizations.dart';
import 'package:bluegate_vpn/ui/app.dart';
import 'package:bluegate_vpn/ui/profiles_page.dart';
import 'package:bluegate_vpn/core/core_controller.dart';
import 'package:bluegate_vpn/core/core_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const vless =
    'vless://11111111-2222-3333-4444-555555555555@example.com:443'
    '?security=tls&type=ws#My%20Server';
const trojan = 'trojan://secret@trojan.example.org:8443#Trojan%20One';
final vmess =
    'vmess://${base64.encode(utf8.encode(jsonEncode({'v': '2', 'ps': 'VMess One', 'add': 'vm.example.net', 'port': '443', 'id': '11111111-2222-3333-4444-555555555555', 'aid': '0', 'net': 'tcp'})))}';
final ss =
    'ss://${base64Url.encode(utf8.encode('aes-256-gcm:secret'))}@ss.example.com:8388#SS%20One';
final ssLegacy =
    'ss://${base64.encode(utf8.encode('aes-128-gcm:pw@legacy.example.com:1080'))}#Legacy';

void main() {
  group('parseProfileLink', () {
    test('reads name, protocol, and server of every scheme', () {
      expect(parseProfileLink(vless).name, 'My Server');
      expect(parseProfileLink(vless).protocol, 'vless');
      expect(parseProfileLink(vless).server, 'example.com:443');
      expect(parseProfileLink(trojan).name, 'Trojan One');
      expect(parseProfileLink(vmess).name, 'VMess One');
      expect(parseProfileLink(vmess).server, 'vm.example.net:443');
      expect(parseProfileLink(ss).name, 'SS One');
      expect(parseProfileLink(ss).server, 'ss.example.com:8388');
      expect(parseProfileLink(ssLegacy).server, 'legacy.example.com:1080');
    });

    test('rejects unusable links', () {
      for (final bad in [
        'https://example.com',
        'vless://example.com:443',
        'vless://uuid@:443',
        'trojan://secret@example.com:99999',
        'vmess://not-base64!!',
        'ss://@example.com:8388',
        'hello',
      ]) {
        expect(() => parseProfileLink(bad), throwsFormatException, reason: bad);
      }
    });
  });

  group('decodeSubscriptionBody', () {
    test('plain lines, comments, and bad lines', () {
      final decoded = decodeSubscriptionBody(
        '# comment\n$vless\nnot a link\n\n$trojan\n',
      );
      expect(decoded.links, [vless, trojan]);
      expect(decoded.bad, 1);
    });

    test('base64 body', () {
      final body = base64.encode(utf8.encode('$vless\n$ss'));
      final decoded = decodeSubscriptionBody(body);
      expect(decoded.links, [vless, ss]);
      expect(decoded.bad, 0);
    });
  });

  group('XrayProfileStore', () {
    test('add, select, delete, and persistence', () async {
      final dir = await Directory.systemTemp.createTemp('bg-profiles');
      addTearDown(() => dir.delete(recursive: true));
      final store = await XrayProfileStore.load(dir.path);
      final result = store.addLinks('$vless\nbad line\n$trojan');
      expect(result.added, 2);
      expect(result.bad, 1);
      expect(store.selected?.name, 'Trojan One');

      store.select(store.profiles.first.id);
      store.setMode(EngineMode.xray);
      // Let the queued save land.
      final saved = File('${dir.path}/xray-profiles.json');
      for (var i = 0; i < 100 && !saved.existsSync(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      expect(saved.existsSync(), isTrue);

      final again = await XrayProfileStore.load(dir.path);
      expect(again.profiles.length, 2);
      expect(again.selected?.name, 'My Server');
      expect(again.mode, EngineMode.xray);

      again.deleteProfile(again.selected!.id);
      expect(again.selected?.name, 'Trojan One');
    });

    test('subscription update replaces profiles, keeps selection', () async {
      var body = '$vless\n$trojan';
      final store = XrayProfileStore(fetcher: (_) async => body);
      final sub = await store.addSubscription('Sub', 'https://example.com/s');
      expect(store.countOf(sub.id), 2);
      final chosen = store.profiles.firstWhere((p) => p.link == trojan);
      store.select(chosen.id);

      body = '$trojan\n$ss';
      final result = await store.updateSubscription(sub.id);
      expect(result.added, 2);
      expect(store.profiles.map((p) => p.link), [trojan, ss]);
      expect(store.selected?.link, trojan);

      store.deleteSubscription(sub.id);
      expect(store.profiles, isEmpty);
      expect(store.selected, isNull);
    });

    test('non-https subscription is refused and not kept', () async {
      final store = XrayProfileStore(fetcher: (_) async => vless);
      await expectLater(
        store.addSubscription('Sub', 'http://example.com/s'),
        throwsFormatException,
      );
      expect(store.subscriptions, isEmpty);
    });
  });

  testWidgets('profiles page: select a row and add a profile', (tester) async {
    final store = XrayProfileStore()..addLinks('$vless\n$trojan');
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
    expect(find.text('My Server'), findsOneWidget);
    expect(find.text('Trojan One'), findsOneWidget);

    await tester.tap(find.text('My Server'));
    await tester.pumpAndSettle();
    expect(store.selected?.name, 'My Server');

    await tester.tap(find.text('Add profile').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, ss);
    await tester.tap(find.text('Add profile').last);
    await tester.pumpAndSettle();
    expect(find.text('SS One'), findsOneWidget);
    expect(store.profiles.length, 3);
  });

  group('xray settings (package 6)', () {
    test('remote DNS validation mirrors the core', () {
      for (final good in [
        '',
        '1.1.1.1',
        'dns.google',
        'https://dns.google/dns-query',
      ]) {
        expect(isValidRemoteDns(good), isTrue, reason: good);
      }
      for (final bad in [
        'not a host!',
        'http://dns.example',
        'https://',
        '-bad-.example',
      ]) {
        expect(isValidRemoteDns(bad), isFalse, reason: bad);
      }
    });

    test('settings persist and shape the engine options', () async {
      final dir = await Directory.systemTemp.createTemp('bg-settings');
      addTearDown(() => dir.delete(recursive: true));
      final store = await XrayProfileStore.load(dir.path);
      store.setRouting(XrayRouting.bypassCnIr);
      store.setRemoteDns('9.9.9.9');
      store.setSniffing(false);
      store.setMux(true);
      store.setSort(ProfileSort.delay);
      store.setSubAutoUpdateHours(12);
      expect(store.engineOptions, {
        'routing': 'bypass-cn-ir',
        'remote_dns': '9.9.9.9',
        'sniffing': false,
        'mux': true,
      });
      for (var i = 0; i < 50; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
        final f = File('${dir.path}/xray-profiles.json');
        if (await f.exists() &&
            (await f.readAsString()).contains('bypass-cn-ir')) {
          break;
        }
      }
      final again = await XrayProfileStore.load(dir.path);
      expect(again.routing, XrayRouting.bypassCnIr);
      expect(again.remoteDns, '9.9.9.9');
      expect(again.sniffing, isFalse);
      expect(again.mux, isTrue);
      expect(again.sort, ProfileSort.delay);
      expect(again.subAutoUpdateHours, 12);
    });

    test('sort by name and by delay, failures last', () {
      final store = XrayProfileStore();
      store.addLinks('$vless\n$trojan\n$ss');
      store.setSort(ProfileSort.name);
      expect(store.sorted(store.profiles).map((p) => p.name), [
        'My Server',
        'SS One',
        'Trojan One',
      ]);
      final byName = {for (final p in store.profiles) p.name: p};
      store.noteDelay(byName['Trojan One']!.id, 50);
      store.noteDelay(byName['My Server']!.id, -1);
      store.setSort(ProfileSort.delay);
      expect(store.sorted(store.profiles).map((p) => p.name), [
        'Trojan One',
        'My Server',
        'SS One',
      ]);
    });

    test('subscription auto-update only when due', () async {
      var fetches = 0;
      final store = XrayProfileStore(
        fetcher: (url) async {
          fetches++;
          return vless;
        },
      );
      await store.addSubscription('Sub', 'https://example.com/sub');
      expect(fetches, 1);
      // Off: never due.
      expect(await store.autoUpdateSubscriptions(), 0);
      store.setSubAutoUpdateHours(6);
      final now = DateTime.now();
      // Just updated: not due yet.
      expect(await store.autoUpdateSubscriptions(now: now), 0);
      // Seven hours on: due.
      expect(
        await store.autoUpdateSubscriptions(
          now: now.add(const Duration(hours: 7)),
        ),
        1,
      );
      expect(fetches, 2);
    });
  });
}
