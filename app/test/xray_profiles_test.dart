import 'dart:convert';
import 'dart:io';

import 'package:bluegate_vpn/core/engine_actions.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:bluegate_vpn/ui/widgets.dart';
import 'package:flutter/services.dart';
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

    test('non-http(s) subscription is refused and not kept', () async {
      final store = XrayProfileStore(fetcher: (_) async => vless);
      await expectLater(
        store.addSubscription('Sub', 'ftp://example.com/s'),
        throwsFormatException,
      );
      expect(store.subscriptions, isEmpty);
      // Plain http subscription links (many panels issue them) work.
      final sub = await store.addSubscription('Sub', 'http://example.com/s');
      expect(store.countOf(sub.id), 1);
    });
  });

  testWidgets('profiles page: select a row and import from clipboard', (
    tester,
  ) async {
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

    expect(find.text('Add profile'), findsNothing);
    expect(find.text('Add subscription'), findsNothing);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => call.method == 'Clipboard.getData'
          ? <String, Object?>{'text': ss}
          : null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await tester.tap(find.byTooltip('Add profile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import from clipboard'));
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

  group('clipboard import (v1.14.2)', () {
    test('classifies subscription, links, base64, empty, junk', () {
      expect(
        classifyClipboardImport('https://example.com/sub?token=1').kind,
        ClipboardImportKind.subscription,
      );
      expect(
        classifyClipboardImport('http://example.com/sub').kind,
        ClipboardImportKind.subscription,
      );
      final links = classifyClipboardImport('$vless\n$trojan');
      expect(links.kind, ClipboardImportKind.profiles);
      expect(links.links, [vless, trojan]);
      final blob = classifyClipboardImport(
        base64.encode(utf8.encode('$vless\n$ss')),
      );
      expect(blob.kind, ClipboardImportKind.profiles);
      expect(blob.links, [vless, ss]);
      expect(classifyClipboardImport('  ').kind, ClipboardImportKind.empty);
      expect(classifyClipboardImport(null).kind, ClipboardImportKind.empty);
      expect(
        classifyClipboardImport('hello world').kind,
        ClipboardImportKind.incompatible,
      );
    });

    test('import dedupes and reports skipped', () async {
      final store = XrayProfileStore()..addLinks(vless);
      final result = await store.importText('$vless\n$trojan\n$trojan');
      expect(result.added, 1);
      expect(result.skipped, 2);
      expect(store.profiles.length, 2);
      await expectLater(store.importText(''), throwsFormatException);
      await expectLater(store.importText('junk'), throwsFormatException);
    });

    test('importing a held subscription URL refreshes it', () async {
      var fetches = 0;
      final store = XrayProfileStore(
        fetcher: (_) async {
          fetches++;
          return vless;
        },
      );
      final first = await store.importText('https://example.com/sub');
      expect(first.added, 1);
      final second = await store.importText('https://example.com/sub');
      expect(second.added, 1);
      expect(store.subscriptions.length, 1);
      expect(fetches, 2);
    });
  });

  group('ping-all batch (v1.14.2)', () {
    XrayProfile profile(String id, String link) => XrayProfile(
      id: id,
      name: id,
      link: link,
      protocol: 'vless',
      server: 'example.com:443',
    );

    test('dedupes links, caps concurrency, reports as results land', () async {
      var running = 0, peak = 0, measures = 0;
      final results = <String, int>{};
      final profiles = [
        for (var i = 0; i < 30; i++) profile('p$i', 'link-${i % 20}'),
      ];
      await pingProfilesBatch(
        profiles,
        (p) async {
          measures++;
          running++;
          if (running > peak) peak = running;
          await Future<void>.delayed(const Duration(milliseconds: 5));
          running--;
          return 42;
        },
        concurrency: 6,
        onResult: (p, ms) => results[p.id] = ms,
      );
      expect(measures, 20);
      expect(peak, lessThanOrEqualTo(6));
      expect(results.length, 30);
      expect(results.values.every((ms) => ms == 42), isTrue);
    });

    test('cancel stops new tests and drops late results', () async {
      var cancelled = false, measures = 0;
      final results = <String>[];
      final profiles = [for (var i = 0; i < 10; i++) profile('p$i', 'link-$i')];
      await pingProfilesBatch(
        profiles,
        (p) async {
          measures++;
          await Future<void>.delayed(const Duration(milliseconds: 5));
          cancelled = true;
          return 1;
        },
        concurrency: 2,
        cancelled: () => cancelled,
        onResult: (p, ms) => results.add(p.id),
      );
      expect(measures, 2);
      expect(results, isEmpty);
    });
  });

  group('BlueGate-first and status (v1.14.2)', () {
    test('new installs default to BlueGate; saved mode is kept', () async {
      expect(XrayProfileStore().mode, EngineMode.xray);
      final dir = await Directory.systemTemp.createTemp('bg-mode');
      addTearDown(() => dir.delete(recursive: true));
      final fresh = await XrayProfileStore.load(dir.path);
      expect(fresh.mode, EngineMode.xray);
      fresh.setMode(EngineMode.mozilla);
      await fresh.flushSaves();
      final again = await XrayProfileStore.load(dir.path);
      expect(again.mode, EngineMode.mozilla);
    });

    test('capsule speaks for Xray in BlueGate mode', () {
      final l = lookupAppLocalizations(const Locale('en'));
      final on = statusCapsuleOf(
        l,
        null,
        null,
        phoneLayout: true,
        xrayMode: true,
        xrayOn: true,
      );
      expect(on.label, l.stateConnected);
      final connecting = statusCapsuleOf(
        l,
        null,
        null,
        phoneLayout: true,
        xrayMode: true,
        xrayConnecting: true,
      );
      expect(connecting.label, l.stateConnecting);
      final off = statusCapsuleOf(
        l,
        null,
        null,
        phoneLayout: true,
        xrayMode: true,
      );
      expect(off.label, l.stateOff);
    });
  });

  group('v1.14.3', () {
    test('maskServerAddress keeps first/last two host characters', () {
      expect(maskServerAddress('example.com:443'), 'ex***om:443');
      expect(maskServerAddress('a.example.org:8443'), 'a.***rg:8443');
      expect(maskServerAddress('1.2.3.4:443'), '1.***.4:443');
      expect(maskServerAddress('ab.co:443'), '***:443');
      expect(maskServerAddress('[2001:db8::1]:443'), '20***:1:443');
      // Only license profiles display masked; manual keep full.
      const manualProfile = XrayProfile(
        id: 'm',
        name: 'M',
        link: vless,
        protocol: 'vless',
        server: 'example.com:443',
      );
      const licenseProfile = XrayProfile(
        id: 'l',
        name: 'L',
        link: vless,
        protocol: 'vless',
        server: 'example.com:443',
        subscriptionId: XrayProfileStore.licenseSubscriptionId,
      );
      expect(manualProfile.displayServer, 'example.com:443');
      expect(licenseProfile.displayServer, 'ex***om:443');
    });

    test('editManualProfile validates, persists, refuses managed', () async {
      final dir = await Directory.systemTemp.createTemp('bg-edit');
      addTearDown(() => dir.delete(recursive: true));
      final store = await XrayProfileStore.load(dir.path);
      store.addLinks(vless);
      final id = store.profiles.single.id;
      store.editManualProfile(id, link: trojan, name: 'Renamed');
      expect(store.profiles.single.name, 'Renamed');
      expect(store.profiles.single.link, trojan);
      expect(store.profiles.single.server, 'trojan.example.org:8443');
      expect(
        () => store.editManualProfile(id, link: 'not a link'),
        throwsFormatException,
      );
      expect(store.profiles.single.link, trojan);
      await store.flushSaves();
      final again = await XrayProfileStore.load(dir.path);
      expect(again.profiles.single.name, 'Renamed');
      expect(again.profiles.single.link, trojan);

      final subStore = XrayProfileStore(fetcher: (_) async => vless);
      final sub = await subStore.addSubscription(
        'Sub',
        'https://example.com/s',
      );
      expect(subStore.countOf(sub.id), 1);
      expect(
        () => subStore.editManualProfile(
          subStore.profiles.single.id,
          link: trojan,
        ),
        throwsFormatException,
      );
    });

    Future<void> pumpProfiles(WidgetTester tester, XrayProfileStore store) {
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      return tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: VpnApp.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ProfilesPage(core: core, store: store),
          ),
        ),
      );
    }

    testWidgets('personal groups collapse; header tap expands', (tester) async {
      final store = XrayProfileStore(fetcher: (_) async => trojan);
      store.addLinks(vless);
      await store.addSubscription('My Sub', 'https://example.com/s');
      // Select the subscription profile: its group starts open, the
      // manual group stays collapsed.
      store.select(
        store.profiles.firstWhere((p) => p.subscriptionId != null).id,
      );
      await pumpProfiles(tester, store);
      await tester.pumpAndSettle();
      expect(find.text('Trojan One'), findsOneWidget);
      expect(find.text('My Server'), findsNothing);
      await tester.tap(find.text('My profiles').last);
      await tester.pumpAndSettle();
      expect(find.text('My Server'), findsOneWidget);
    });

    testWidgets('profiles header Mozilla switch really switches mode', (
      tester,
    ) async {
      final store = XrayProfileStore()..addLinks(vless);
      expect(store.mode, EngineMode.xray);
      await pumpProfiles(tester, store);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mozilla'));
      await tester.pumpAndSettle();
      expect(store.mode, EngineMode.mozilla);
      // 'BlueGate' is both the tab and the engine switch; the switch
      // is the last one.
      await tester.tap(find.text('BlueGate').last);
      await tester.pumpAndSettle();
      expect(store.mode, EngineMode.xray);
    });

    testWidgets('desktop-size layout: groups, switch, test-all on top', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = XrayProfileStore(fetcher: (_) async => trojan);
      store.addLinks(vless);
      await store.addSubscription('My Sub', 'https://example.com/s');
      store.select(
        store.profiles.firstWhere((p) => p.subscriptionId != null).id,
      );
      await pumpProfiles(tester, store);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Test-all sits in the top toolbar, above the groups. The
      // toolbar icon button carries a semantics label, not a Tooltip.
      final testAllY = tester
          .getTopLeft(find.bySemanticsLabel('Test all'))
          .dy;
      final groupY = tester.getTopLeft(find.text('My Sub')).dy;
      expect(testAllY, lessThan(groupY));
      // Collapsed manual group expands on desktop too.
      expect(find.text('My Server'), findsNothing);
      await tester.tap(find.text('My profiles').last);
      await tester.pumpAndSettle();
      expect(find.text('My Server'), findsOneWidget);
      expect(find.textContaining('example.com:443'), findsOneWidget);
      // Mode switch works at desktop size.
      await tester.tap(find.text('Mozilla'));
      await tester.pumpAndSettle();
      expect(store.mode, EngineMode.mozilla);
      expect(tester.takeException(), isNull);
    });

    testWidgets('edit a manual profile from its menu', (tester) async {
      final store = XrayProfileStore()..addLinks(vless);
      await pumpProfiles(tester, store);
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit profile'));
      await tester.pumpAndSettle();
      // The full field editor opens; an empty address is refused.
      expect(find.widgetWithText(TextField, 'Address'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Address'),
        '',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Enter the server address.'), findsOneWidget);
      expect(store.profiles.single.link, vless);
      await tester.enterText(
        find.widgetWithText(TextField, 'Address'),
        'edited.example.com',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Edited');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(store.profiles.single.name, 'Edited');
      expect(store.profiles.single.server, contains('edited.example.com'));
    });
  });
}
