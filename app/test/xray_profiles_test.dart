import 'dart:convert';
import 'dart:io';

import 'package:bluegate_vpn/core/engine_actions.dart';
import 'package:bluegate_vpn/core/license.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:bluegate_vpn/ui/widgets.dart';
import 'package:flutter/services.dart';
import 'package:bluegate_vpn/l10n/app_localizations.dart';
import 'package:bluegate_vpn/ui/app.dart';
import 'package:bluegate_vpn/ui/profiles_page.dart';
import 'package:bluegate_vpn/ui/entitlement_gate.dart';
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

/// Package 2: personal areas are entitlement-gated; page tests run
/// with every gate open, like an active paid license.
void openAllEntitlements(XrayProfileStore store) {
  store.entitlementState = EntitlementState(
    kind: 'paid',
    status: 'active',
    open: {for (final e in Entitlement.values) e: true},
    validUntil: DateTime.now()
        .add(const Duration(days: 3))
        .millisecondsSinceEpoch,
  );
}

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
      // Wait for every queued save (add, select, mode), not just the
      // first file landing: on a slow runner the reload below could
      // otherwise read the add-only save with the old selection/mode.
      await store.flushSaves();
      expect(File('${dir.path}/xray-profiles.json').existsSync(), isTrue);

      final again = await XrayProfileStore.load(dir.path);
      expect(again.profiles.length, 2);
      expect(again.selected?.name, 'My Server');
      expect(again.mode, EngineMode.xray);

      again.deleteProfile(again.selected!.id);
      expect(again.selected?.name, 'Trojan One');
      // deleteProfile queues an async save; flush it so teardown does
      // not delete the temp dir while that write is still landing
      // (Directory not empty on slow CI runners).
      await again.flushSaves();
    });

    test('subscription update replaces profiles, keeps selection', () async {
      var body = '$vless\n$trojan';
      final store = XrayProfileStore(
        fetcher: (_) async => (body: body, headers: const <String, String>{}),
      );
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
      final store = XrayProfileStore(
        fetcher: (_) async => (body: vless, headers: const <String, String>{}),
      );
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
    openAllEntitlements(store);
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
    await tester.tap(find.bySemanticsLabel('Add profile'));
    await tester.pumpAndSettle();
    // Unified add sheet: clipboard, manual create, custom JSON.
    expect(find.text('Import from clipboard'), findsOneWidget);
    expect(find.text('New profile'), findsOneWidget);
    expect(find.text('Custom JSON profile'), findsOneWidget);
    await tester.tap(find.text('Import from clipboard'));
    await tester.pumpAndSettle();
    expect(find.text('SS One'), findsOneWidget);
    expect(store.profiles.length, 3);
  });

  testWidgets('locked personal profiles hide add and test actions', (
    tester,
  ) async {
    final store = XrayProfileStore()..addLinks(vless);
    store.licenseToken = 'token';
    store.entitlementState = EntitlementState(
      kind: 'trial',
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
          body: ProfilesPage(core: core, store: store),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('My profiles'));
    await tester.pumpAndSettle();
    expect(find.text('Sign in to use this feature.'), findsWidgets);
    expect(find.bySemanticsLabel('Add profile'), findsNothing);
    expect(find.text('My Server'), findsNothing);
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
      store.applyCoreSettings(
        fragment: true,
        fragmentPackets: '1-3',
        fragmentLength: '50-100',
        fragmentInterval: '5-10',
        fragmentMaxSplit: 3,
        mux: true,
        muxConcurrency: 8,
        muxXudpConcurrency: 16,
        muxXudpProxyUdp443: 'reject',
        sniffing: false,
        sniffDestOverride: ['tls', 'fakedns'],
        sniffRouteOnly: true,
        coreLogLevel: 'error',
        domainStrategy: 'IPOnDemand',
      );
      store.setSort(ProfileSort.delay);
      store.setSubAutoUpdateHours(12);
      store.setRoutingRules([
        XrayRoutingRule(
          name: 'Ads',
          outbound: 'block',
          domain: ['domain:ads.example'],
        ),
      ]);
      expect(store.engineOptions, {
        'routing': 'bypass-cn-ir',
        'routing_rules': [
          {
            'name': 'Ads',
            'outbound': 'block',
            'domain': ['domain:ads.example'],
          },
        ],
        'remote_dns': '9.9.9.9',
        'direct_dns': '',
        'bootstrap_dns': '',
        'dns_hosts': <String, String>{},
        'dns_query_strategy': '',
        'dns_parallel': false,
        'dns_serve_stale': false,
        'sniffing': false,
        'mux': true,
        'fragment': true,
        'fragment_packets': '1-3',
        'fragment_length': '50-100',
        'fragment_interval': '5-10',
        'fragment_max_split': 3,
        'mux_concurrency': 8,
        'mux_xudp_concurrency': 16,
        'mux_xudp_proxy_udp443': 'reject',
        'sniff_dest_override': ['tls', 'fakedns'],
        'sniff_route_only': true,
        'log_level': 'error',
        'domain_strategy': 'IPOnDemand',
        'policy_links': <String>[],
        'policy_strategy': '',
        'chain_links': <String>[],
      });
      // Flush every queued save instead of polling for the first file
      // landing: later saves could still be writing at teardown.
      await store.flushSaves();
      expect(
        await File('${dir.path}/xray-profiles.json').readAsString(),
        contains('bypass-cn-ir'),
      );
      final again = await XrayProfileStore.load(dir.path);
      expect(again.routing, XrayRouting.bypassCnIr);
      expect(again.remoteDns, '9.9.9.9');
      expect(again.sniffing, isFalse);
      expect(again.mux, isTrue);
      expect(again.fragment, isTrue);
      expect(again.fragmentPackets, '1-3');
      expect(again.fragmentLength, '50-100');
      expect(again.muxConcurrency, 8);
      expect(again.sniffDestOverride, ['tls', 'fakedns']);
      expect(again.sniffRouteOnly, isTrue);
      expect(again.coreLogLevel, 'error');
      expect(again.domainStrategy, 'IPOnDemand');
      expect(isValidFragmentPackets('tlshello'), isTrue);
      expect(isValidFragmentPackets('1-3'), isTrue);
      expect(isValidFragmentPackets('bogus'), isFalse);
      expect(isValidFragmentRange('100-200', min: 1, max: 10000), isTrue);
      expect(isValidFragmentRange('200-100', min: 1, max: 10000), isFalse);
      expect(again.sort, ProfileSort.delay);
      expect(again.subAutoUpdateHours, 12);
      expect(again.routingRules.single.name, 'Ads');
      expect(again.routingRules.single.outbound, 'block');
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

    test('manual drag order and bulk delete', () {
      final store = XrayProfileStore();
      store.addLinks('$vless\n$trojan\n$ss');
      final ids = [for (final p in store.profiles) p.id];
      store.reorderGroup([ids[2], ids[0], ids[1]]);
      expect(store.profiles.map((p) => p.name), [
        'SS One',
        'My Server',
        'Trojan One',
      ]);
      store.deleteProfiles({ids[2], ids[0]});
      expect(store.profiles.map((p) => p.name), ['Trojan One']);
    });

    test('subscription auto-update only when due', () async {
      var fetches = 0;
      final store = XrayProfileStore(
        fetcher: (request) async {
          fetches++;
          return (body: vless, headers: const <String, String>{});
        },
      );
      openAllEntitlements(store);
      await store.addSubscription('Sub', 'https://example.com/sub');
      expect(fetches, 1);
      // Default interval is 6 hours.
      expect(store.subAutoUpdateHours, 6);
      final now = DateTime.now();
      // Just updated: not due yet.
      expect(await store.autoUpdateSubscriptions(now: now), isEmpty);
      // Seven hours on: due.
      expect(
        (await store.autoUpdateSubscriptions(
          now: now.add(const Duration(hours: 7)),
        )).length,
        1,
      );
      expect(fetches, 2);
      // Off: never due, but a manual update still works.
      store.setSubAutoUpdateHours(0);
      expect(
        await store.autoUpdateSubscriptions(
          now: now.add(const Duration(days: 30)),
        ),
        isEmpty,
      );
      await store.updateSubscription(store.subscriptions.single.id);
      expect(fetches, 3);
    });
    test('auto-update is entitlement-gated (security package 5)', () async {
      var fetches = 0;
      final store = XrayProfileStore(
        fetcher: (_) async {
          fetches++;
          return (body: vless, headers: const <String, String>{});
        },
      );
      // No license: a due subscription is not fetched in the
      // background, and its data is preserved.
      await store.addSubscription('Sub', 'https://example.com/sub');
      expect(fetches, 1);
      final later = DateTime.now().add(const Duration(days: 2));
      expect(await store.autoUpdateSubscriptions(now: later), isEmpty);
      expect(fetches, 1);
      expect(store.subscriptions, hasLength(1));
      // Unlocked: the same due check updates it.
      openAllEntitlements(store);
      expect((await store.autoUpdateSubscriptions(now: later)).length, 1);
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
          return (body: vless, headers: const <String, String>{});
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

    test('a throwing measure reports -1 and the batch continues', () async {
      final results = <String, int>{};
      final profiles = [for (var i = 0; i < 5; i++) profile('p$i', 'link-$i')];
      await pingProfilesBatch(profiles, (p) async {
        if (p.id == 'p2') throw Exception('boom');
        return 10;
      }, onResult: (p, ms) => results[p.id] = ms);
      expect(results.length, 5);
      expect(results['p2'], -1);
      expect(pingAllConcurrency, 8);
    });

    test('cancel reports dropped tests so marks clear (important 4)', () async {
      var cancelled = false;
      final dropped = <String>[];
      final profiles = [for (var i = 0; i < 6; i++) profile('p$i', 'link-$i')];
      await pingProfilesBatch(
        profiles,
        (p) async {
          await Future<void>.delayed(const Duration(milliseconds: 5));
          cancelled = true;
          return 1;
        },
        concurrency: 2,
        cancelled: () => cancelled,
        onResult: (p, ms) => fail('dropped result reported'),
        onDrop: (p) => dropped.add(p.id),
      );
      expect(dropped, ['p0', 'p1']);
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

  group('audit package 2 lifecycle (v1.48.0)', () {
    test('duplicate links keep unique stable ids (important 3)', () async {
      final store = XrayProfileStore(
        fetcher: (_) async => (
          body: '$vless\n$vless\n$trojan',
          headers: const <String, String>{},
        ),
      );
      final sub = await store.addSubscription('S', 'https://example.com/s');
      final ids = store.profiles.map((p) => p.id).toList();
      expect(ids.toSet().length, 3);
      await store.updateSubscription(sub.id);
      expect(store.profiles.map((p) => p.id), ids);
      // Deleting one copy leaves the other.
      store.deleteProfile(ids.first);
      expect(store.profiles.length, 2);
      expect(store.profiles.first.id, ids[1]);
    });

    test('testing marks are counted per overlap (important 4)', () {
      final store = XrayProfileStore();
      store.noteTesting('a');
      store.noteTesting('a');
      store.clearTesting('a');
      expect(store.testing, {'a'});
      store.noteDelay('a', 42);
      expect(store.testing, isEmpty);
      expect(store.delays['a'], 42);
    });

    test('disabling a subscription moves selection off it (minor 5)', () async {
      final store = XrayProfileStore(
        fetcher: (_) async => (body: vless, headers: const <String, String>{}),
      );
      openAllEntitlements(store);
      store.addLinks(trojan);
      final sub = await store.addSubscription('S', 'https://example.com/s');
      final subProfile = store.profiles.firstWhere(
        (p) => p.subscriptionId == sub.id,
      );
      store.select(subProfile.id);
      store.updateSubscriptionSettings(sub.id, enabled: false);
      expect(store.selected?.link, trojan);
      expect(store.isSubscriptionDisabled(sub.id), isTrue);
      expect(() => checkConnectGate(store, EngineMode.xray), returnsNormally);
      store.select(subProfile.id);
      expect(
        () => checkConnectGate(store, EngineMode.xray),
        throwsA(isA<CoreApiException>()),
      );
    });

    test('selection signature tracks delete and group changes', () async {
      final store = XrayProfileStore();
      store.addLinks('$vless\n$trojan');
      final first = store.profiles.first;
      store.select(first.id);
      final before = selectionSignature(store);
      store.deleteProfile(store.profiles.last.id);
      expect(selectionSignature(store), before);
      store.deleteProfile(first.id);
      expect(selectionSignature(store), isNot(before));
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

      final subStore = XrayProfileStore(
        fetcher: (_) async => (body: vless, headers: const <String, String>{}),
      );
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
      openAllEntitlements(store);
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
      final store = XrayProfileStore(
        fetcher: (_) async => (body: trojan, headers: const <String, String>{}),
      );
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

    testWidgets('profiles page has no Mozilla switch; one sign-in '
        'on BlueGate tab', (tester) async {
      final store = XrayProfileStore()..addLinks(vless);
      await pumpProfiles(tester, store);
      await tester.pumpAndSettle();
      expect(find.text('Mozilla'), findsNothing);
      // BlueGate tab: prominent enter-license and test-configs.
      await tester.tap(find.text('BlueGate').first);
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Test all'), findsNothing);
      await tester.tap(find.text('Sign in').first);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Sign in with Telegram'), findsOneWidget);
      expect(find.text('Sign in with License Code'), findsOneWidget);
    });

    testWidgets('desktop-size layout: groups, test-all on top', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = XrayProfileStore(
        fetcher: (_) async => (body: trojan, headers: const <String, String>{}),
      );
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
      final testAllY = tester.getTopLeft(find.bySemanticsLabel('Test all')).dy;
      final groupY = tester.getTopLeft(find.text('My Sub')).dy;
      expect(testAllY, lessThan(groupY));
      // Collapsed manual group expands on desktop too.
      expect(find.text('My Server'), findsNothing);
      await tester.tap(find.text('My profiles').last);
      await tester.pumpAndSettle();
      expect(find.text('My Server'), findsOneWidget);
      expect(find.textContaining('example.com:443'), findsOneWidget);
      expect(find.text('Mozilla'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('subscription volume and expiry card is readable', (
      tester,
    ) async {
      final store = XrayProfileStore(
        fetcher: (_) async => (
          body: trojan,
          headers: const {
            'subscription-userinfo':
                'upload=1073741824; download=1073741824; '
                'total=32212254720; expire=1893456000',
          },
        ),
      );
      await store.addSubscription('My Sub', 'https://example.com/s');
      await pumpProfiles(tester, store);
      await tester.pumpAndSettle();
      expect(find.textContaining('remaining'), findsOneWidget);
      expect(find.textContaining('2.0 GB'), findsOneWidget);
      expect(find.textContaining('30.0 GB'), findsOneWidget);
      expect(find.textContaining('days left'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });
  });

  group('advanced DNS (v1.29.0)', () {
    test('hosts parse and refuse bad lines', () {
      expect(parseDnsHosts('a.example = 1.2.3.4\n\nb.example=::1'), {
        'a.example': '1.2.3.4',
        'b.example': '::1',
      });
      expect(parseDnsHosts('a.example = not-an-ip'), isNull);
      expect(parseDnsHosts('no equals'), isNull);
      expect(parseDnsHosts(''), <String, String>{});
    });

    test('engine options carry advanced DNS', () {
      final store = XrayProfileStore()
        ..setDirectDns('9.9.9.9')
        ..setBootstrapDns('8.8.8.8')
        ..setDnsHosts({'a.example': '1.2.3.4'})
        ..setDnsQueryStrategy('UseIPv4')
        ..setDnsParallel(true)
        ..setDnsServeStale(true);
      final o = store.engineOptions;
      expect(o['direct_dns'], '9.9.9.9');
      expect(o['bootstrap_dns'], '8.8.8.8');
      expect(o['dns_hosts'], {'a.example': '1.2.3.4'});
      expect(o['dns_query_strategy'], 'UseIPv4');
      expect(o['dns_parallel'], isTrue);
      expect(o['dns_serve_stale'], isTrue);
    });
  });

  group('professional subscriptions (v1.27.0)', () {
    test('user-info header parses usage and expiry', () {
      final info = SubscriptionUserInfo.parseHeader(
        'upload=100; download=200; total=1000; expire=1893456000',
      )!;
      expect(info.used, 300);
      expect(info.remaining, 700);
      expect(info.expiry!.year, 2030);
      expect(SubscriptionUserInfo.parseHeader(''), isNull);
      expect(SubscriptionUserInfo.parseHeader('junk'), isNull);
    });

    test('headers parse and blocked names refuse', () {
      expect(parseSubscriptionHeaders('X-Key: abc\n\nAccept: text/plain'), {
        'X-Key': 'abc',
        'Accept': 'text/plain',
      });
      expect(
        () => parseSubscriptionHeaders('Host: evil.example'),
        throwsFormatException,
      );
      expect(() => parseSubscriptionHeaders('no colon'), throwsFormatException);
    });

    test('override rewrites address/port per scheme, custom untouched', () {
      final v = applySubscriptionOverride(vless, 'cdn.example.net', 8443);
      expect(parseProfileLink(v).server, 'cdn.example.net:8443');
      expect(parseProfileLink(v).name, 'My Server');
      final vm = applySubscriptionOverride(vmess, '', 2053);
      expect(parseProfileLink(vm).server, 'vm.example.net:2053');
      final legacy = applySubscriptionOverride(ssLegacy, 'new.example.com', 0);
      expect(parseProfileLink(legacy).server, 'new.example.com:1080');
      const custom = 'custom://e30#Custom';
      expect(applySubscriptionOverride(custom, 'x.example', 1), custom);
    });

    test(
      'update sends own UA/headers, filters, overrides, keeps usage',
      () async {
        SubscriptionRequest? seen;
        final store = XrayProfileStore(
          fetcher: (request) async {
            seen = request;
            return (
              body: '$vless\n$trojan',
              headers: const {
                'subscription-userinfo':
                    'upload=1; download=2; total=100; expire=1893456000',
              },
            );
          },
        );
        final sub = await store.addSubscription('Sub', 'https://example.com/s');
        store.updateSubscriptionSettings(
          sub.id,
          filterRegex: 'My',
          userAgent: 'MyAgent/1.0',
          headers: const {'X-Key': 'abc'},
          overrideAddress: 'cdn.example.net',
          overridePort: 8443,
        );
        final result = await store.updateSubscription(sub.id);
        expect(seen!.userAgent, 'MyAgent/1.0');
        expect(seen!.headers, {'X-Key': 'abc'});
        expect(result.added, 1);
        expect(store.profiles.single.server, 'cdn.example.net:8443');
        final kept = store.subscriptions.single;
        expect(kept.userInfo!.used, 3);
        expect(kept.userInfo!.total, 100);
        // Settings persist.
        final dir = await Directory.systemTemp.createTemp('bg-sub-pro');
        addTearDown(() => dir.delete(recursive: true));
        final fileStore = await XrayProfileStore.load(
          dir.path,
          fetcher: (_) async =>
              (body: vless, headers: const <String, String>{}),
        );
        final s2 = await fileStore.addSubscription(
          'S',
          'https://example.com/s',
        );
        fileStore.updateSubscriptionSettings(
          s2.id,
          enabled: false,
          autoUpdateHours: 6,
          autoTest: true,
        );
        fileStore.setLicenseAutoRefreshHours(12);
        fileStore.setLicenseAutoTest(true);
        await fileStore.flushSaves();
        final again = await XrayProfileStore.load(dir.path);
        expect(again.subscriptions.single.enabled, isFalse);
        expect(again.subscriptions.single.autoUpdateHours, 6);
        expect(again.subscriptions.single.autoTest, isTrue);
        expect(again.licenseAutoRefreshHours, 12);
        expect(again.licenseAutoTest, isTrue);
      },
    );

    test('per-subscription interval and disabled gate auto-update', () async {
      var fetches = 0;
      final store = XrayProfileStore(
        fetcher: (_) async {
          fetches++;
          return (body: vless, headers: const <String, String>{});
        },
      );
      openAllEntitlements(store);
      final a = await store.addSubscription('A', 'https://a.example/s');
      final b = await store.addSubscription('B', 'https://b.example/s');
      store.setSubAutoUpdateHours(24);
      store.updateSubscriptionSettings(a.id, autoUpdateHours: 6);
      store.updateSubscriptionSettings(b.id, enabled: false);
      final now = DateTime.now();
      // 7h on: A (own 6h) is due despite the global 24h; B disabled.
      final updated = await store.autoUpdateSubscriptions(
        now: now.add(const Duration(hours: 7)),
      );
      expect(updated.map((s) => s.id), [a.id]);
      expect(fetches, 3);
      // Manual update of a disabled subscription still works.
      await store.updateSubscription(b.id);
      expect(fetches, 4);
      // Bad settings refuse and change nothing.
      expect(
        () => store.updateSubscriptionSettings(a.id, filterRegex: '['),
        throwsFormatException,
      );
      expect(store.subscriptions.first.filterRegex, '');
    });

    test('license refresh interval gates automatic refresh only', () {
      final store = XrayProfileStore();
      store.applyLicense(
        const LicenseResult(
          token: 'tok',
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
        ),
      );
      final now = DateTime.now();
      expect(store.licenseLastRefreshAt, isNotNull);
      // Default interval is 6 hours.
      expect(store.licenseAutoRefreshHours, 6);
      expect(store.licenseRefreshDue(now), isFalse);
      expect(
        store.licenseRefreshDue(now.add(const Duration(hours: 7))),
        isTrue,
      );
      // 0 = every open, -1 = off.
      store.setLicenseAutoRefreshHours(0);
      expect(store.licenseRefreshDue(now), isTrue);
      store.setLicenseAutoRefreshHours(-1);
      expect(
        store.licenseRefreshDue(now.add(const Duration(days: 30))),
        isFalse,
      );
      // The license group refuses personal-subscription settings.
      expect(
        () => store.updateSubscriptionSettings(
          XrayProfileStore.licenseSubscriptionId,
          enabled: false,
        ),
        throwsFormatException,
      );
    });

    test('6-hour defaults migrate once, custom and off preserved', () async {
      final dir = await Directory.systemTemp.createTemp('bg-auto-defaults');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/xray-profiles.json');
      // Settings as written before v1.60.0: both intervals 0.
      await file.writeAsString(
        '{"settings":{"sub_auto_update_hours":0,'
        '"license_auto_refresh_hours":0}}',
      );
      var store = await XrayProfileStore.load(dir.path);
      expect(store.subAutoUpdateHours, 6);
      expect(store.licenseAutoRefreshHours, 6);
      // Explicit off choices survive a reload.
      store.setSubAutoUpdateHours(0);
      store.setLicenseAutoRefreshHours(-1);
      await store.flushSaves();
      store = await XrayProfileStore.load(dir.path);
      expect(store.subAutoUpdateHours, 0);
      expect(store.licenseAutoRefreshHours, -1);
      // A custom interval is preserved as-is.
      store.setSubAutoUpdateHours(24);
      store.setLicenseAutoRefreshHours(12);
      await store.flushSaves();
      store = await XrayProfileStore.load(dir.path);
      expect(store.subAutoUpdateHours, 24);
      expect(store.licenseAutoRefreshHours, 12);
    });

    testWidgets('license stats do not truncate on a narrow phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = XrayProfileStore();
      store.applyLicense(
        LicenseResult(
          token: 'tok',
          info: LicenseInfo(
            planName: 'Pro',
            status: 'active',
            expiryTime: DateTime(2030, 1, 2).millisecondsSinceEpoch,
            usedBytes: 165 * 1024 * 1024,
            totalBytes: 30 * 1024 * 1024 * 1024,
            deviceCount: 1,
            deviceCap: 3,
            configsUpdatedAt: 1,
          ),
          configs: const [vless],
        ),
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
      expect(tester.takeException(), isNull);
      // Full values present, and no stat text ellipsizes.
      expect(find.textContaining('remaining'), findsOneWidget);
      expect(find.textContaining('165'), findsWidgets);
      expect(find.text('1 of 3 devices'), findsOneWidget);
      // The stat values/labels themselves never ellipsize (other
      // chrome, like the status capsule, may).
      for (final finder in [
        find.textContaining('remaining'),
        find.textContaining('165'),
        find.text('1 of 3 devices'),
        find.textContaining('Expires'),
      ]) {
        for (final element in finder.evaluate()) {
          final text = element.widget as Text;
          expect(
            text.overflow,
            isNot(TextOverflow.ellipsis),
            reason: text.data ?? '',
          );
          expect(text.maxLines, isNot(1), reason: text.data ?? '');
        }
      }
    });
  });

  group('policy groups (v1.30.0)', () {
    test('personal group drives engine options; select clears it', () {
      final store = XrayProfileStore()..addLinks('$vless\n$trojan');
      final ids = store.profiles.map((p) => p.id).toList();
      final group = store.addPolicyGroup('Auto', PolicyStrategy.leastLoad, ids);
      store.selectPolicyGroup(group.id);
      expect(store.engineOptions['policy_links'], [vless, trojan]);
      expect(store.engineOptions['policy_strategy'], 'leastLoad');
      store.select(ids.last);
      expect(store.selectedGroupId, isNull);
      expect(store.engineOptions['policy_links'], isEmpty);
      expect(
        () => store.addPolicyGroup('x', PolicyStrategy.random, [ids.first]),
        throwsFormatException,
      );
    });

    test('proxy chain order, edit, mutual exclusion (v1.33.0)', () {
      final store = XrayProfileStore()..addLinks('$vless\n$trojan');
      final ids = store.profiles.map((p) => p.id).toList();
      final chain = store.addProxyChain('Chain', [ids.last, ids.first]);
      store.selectProxyChain(chain.id);
      // Order preserved: first in, last out; policy suppressed.
      expect(store.engineOptions['chain_links'], [trojan, vless]);
      expect(store.engineOptions['policy_links'], isEmpty);
      expect(store.selectedId, ids.first);
      // Editing reorders.
      store.updateProxyChain(chain.id, 'Chain 2', ids);
      expect(store.engineOptions['chain_links'], [vless, trojan]);
      // Selecting a group clears the chain and vice versa.
      final group = store.addPolicyGroup('Auto', PolicyStrategy.random, ids);
      store.selectPolicyGroup(group.id);
      expect(store.selectedChainId, isNull);
      expect(store.engineOptions['chain_links'], isEmpty);
      store.selectProxyChain(chain.id);
      expect(store.selectedGroupId, isNull);
      // Single select clears both; <2 refused; delete clears.
      store.select(ids.first);
      expect(store.selectedChainId, isNull);
      expect(
        () => store.addProxyChain('x', [ids.first]),
        throwsFormatException,
      );
      store.selectProxyChain(chain.id);
      store.deleteProxyChain(chain.id);
      expect(store.selectedChainId, isNull);
      expect(store.proxyChains, isEmpty);
    });

    test('license auto failover uses all license configs', () {
      final store = XrayProfileStore();
      store.applyLicense(
        const LicenseResult(
          token: 'tok',
          info: LicenseInfo(
            planName: 'Pro',
            status: 'active',
            expiryTime: 0,
            usedBytes: 0,
            totalBytes: 0,
            deviceCount: 1,
            deviceCap: 3,
            configsUpdatedAt: 0,
          ),
          configs: [vless, trojan],
        ),
        selectFirst: true,
      );
      store.setLicensePolicy(enabled: true, strategy: PolicyStrategy.random);
      expect(store.engineOptions['policy_links'], [vless, trojan]);
      expect(store.engineOptions['policy_strategy'], 'random');
      // License configs stay masked.
      expect(store.profiles.first.displayServer, contains('***'));
    });

    testWidgets('BlueGate tab narrow: one sign-in, no overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      final store = XrayProfileStore()..addLinks(vless);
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
      await tester.tap(find.text('BlueGate').first);
      await tester.pumpAndSettle();
      expect(find.text('Sign in'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
    testWidgets('locked card and sign-in popup fit a narrow fa phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final core = CoreController(
        () async => throw const CoreUnavailable(CoreProblem.starting),
      );
      final store = XrayProfileStore();
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fa'),
          localizationsDelegates: VpnApp.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: LockedCard(core: core, store: store),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      // Only the two sign-in choices, no overflow.
      expect(find.byType(FilledButton), findsWidgets);
      expect(tester.takeException(), isNull);
    });
  });
  group('wireguard profiles', () {
    test('link parses and subscription carries it', () {
      const link =
          'wireguard://priv%3D@wg.example.com:51820?publickey=pub%3D#WG';
      final parsed = parseProfileLink(link);
      expect(parsed.protocol, 'wireguard');
      expect(parsed.server, 'wg.example.com:51820');
      final decoded = decodeSubscriptionBody('$link\n');
      expect(decoded.links, [link]);
      expect(decoded.bad, 0);
    });
  });

  group('profile backup', () {
    Future<XrayProfileStore> seeded() async {
      final store = XrayProfileStore(
        fetcher: (request) async =>
            (body: ss, headers: const <String, String>{}),
      );
      store.addLinks('$vless\n$trojan');
      await store.addSubscription('Sub', 'https://example.com/sub');
      final ids = [for (final p in store.profiles.take(2)) p.id];
      store.addPolicyGroup('Group', PolicyStrategy.leastPing, ids);
      store.addProxyChain('Chain', ids);
      store.setRouting(XrayRouting.bypassLan);
      store.setRemoteDns('https://dns.example/dns-query');
      // License state that must never leave the device.
      store.profiles.add(
        const XrayProfile(
          id: 'lic1',
          name: 'License',
          link: 'vless://99999999-8888-7777-6666-555555555555@lic.example:443#Lic',
          protocol: 'vless',
          server: 'lic.example:443',
          subscriptionId: XrayProfileStore.licenseSubscriptionId,
        ),
      );
      store.licenseAutoRefreshHours = 12;
      return store;
    }

    test('export excludes license, import merges and dedupes', () async {
      final source = await seeded();
      final text = source.exportBackupJson();
      expect(text, isNot(contains('lic.example')));
      expect(text, isNot(contains('license_auto_refresh_hours')));
      final backup = ProfileBackup.parse(text);
      expect(backup.profiles, hasLength(3));
      expect(backup.subscriptions, hasLength(1));
      expect(backup.groupCount, 1);
      expect(backup.chainCount, 1);
      expect(backup.invalid, 0);

      final target = XrayProfileStore();
      final done = target.importBackup(backup, applySettings: true);
      expect(done.profiles, 3);
      expect(done.subscriptions, 1);
      expect(done.groups, 1);
      expect(done.chains, 1);
      expect(target.routing, XrayRouting.bypassLan);
      expect(target.remoteDns, 'https://dns.example/dns-query');
      expect(target.licenseAutoRefreshHours, 6);
      // Group/chain members point at the imported profiles.
      expect(target.policyGroups.single.profileIds, hasLength(2));
      expect(
        target.profiles.map((p) => p.id),
        containsAll(target.proxyChains.single.profileIds),
      );
      // Importing again adds nothing.
      final again = target.importBackup(ProfileBackup.parse(text));
      expect(again.profiles, 0);
      expect(again.subscriptions, 0);
      expect(again.groups, 0);
      expect(again.chains, 0);
      expect(target.profiles, hasLength(3));
    });

    test('settings stay unless explicitly applied', () async {
      final backup = ProfileBackup.parse((await seeded()).exportBackupJson());
      final target = XrayProfileStore();
      target.importBackup(backup);
      expect(target.routing, XrayRouting.global);
      expect(target.remoteDns, '');
    });

    test('parse rejects non-backups and license entries', () {
      expect(
        () => ProfileBackup.parse('{"kind":"other"}'),
        throwsFormatException,
      );
      expect(() => ProfileBackup.parse('not json'), throwsFormatException);
      final crafted = jsonEncode({
        'kind': ProfileBackup.kind,
        'version': 1,
        'profiles': [
          {
            'id': 'x',
            'name': 'Lic',
            'link': vless,
            'subscription_id': XrayProfileStore.licenseSubscriptionId,
          },
          {'id': 'y', 'name': 'Bad', 'link': 'nonsense://'},
        ],
        'subscriptions': [
          {'id': 's', 'name': 'Ftp', 'url': 'ftp://example.com/sub'},
        ],
        'settings': <String, Object?>{},
      });
      final backup = ProfileBackup.parse(crafted);
      expect(backup.profiles, isEmpty);
      expect(backup.subscriptions, isEmpty);
      expect(backup.invalid, 3);
    });
  });
}
