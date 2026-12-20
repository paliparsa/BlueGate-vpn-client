import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bluegate_vpn/core/aether.dart';
import 'package:bluegate_vpn/l10n/app_localizations.dart';
import 'package:bluegate_vpn/ui/app.dart';
import 'package:bluegate_vpn/ui/psiphon_page.dart';
import 'package:bluegate_vpn/ui/psiphon_pencil_page.dart';

/// A complete schema-v2 settings map for [protocol], with the
/// default preset in place, as the core would store it.
AetherSettings settingsFor(
  String protocol, {
  Map<String, Object?> common = const {},
  Map<String, Object?> proto = const {},
  Map<String, Object?> psiphon = const {},
}) {
  final base = aetherResetAll(
    AetherSettings({
      'schemaVersion': 2,
      'route': 'warp-psiphon',
      'protocol': protocol,
      'psiphonRegion': 'RO',
    }),
  );
  return base.copyWith(
    common: {...base.common, ...common},
    psiphon: {...base.psiphon, ...psiphon},
    protocolSettings: {...base.protocolSettings(protocol), ...proto},
  );
}

class SaveLog {
  final List<AetherSettings> saved = [];
  PsiphonPencilSaveOutcome outcome = const PsiphonPencilSaveOutcome();

  Future<PsiphonPencilSaveOutcome> call(AetherSettings next) async {
    saved.add(next);
    return outcome;
  }
}

Future<SaveLog> pumpPencil(
  WidgetTester tester,
  AetherSettings settings, {
  SaveLog? log,
  Locale locale = const Locale('en'),
}) async {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  tester.view.physicalSize = const Size(600, 4200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final saveLog = log ?? SaveLog();
  await tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      locale: locale,
      localizationsDelegates: VpnApp.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: FilledButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (context) => PsiphonPencilPage(
                    settings: settings,
                    protocolLabel: psiphonProtocolLabel(settings.protocol),
                    onSave: saveLog.call,
                  ),
                ),
              ),
              child: const Text('open pencil'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.tap(find.text('open pencil'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  return saveLog;
}

Finder field(String name) => find.byKey(ValueKey('pencil-$name'));

Future<void> tapSave(WidgetTester tester) async {
  await tester.ensureVisible(field('save'));
  await tester.pump();
  await tester.tap(field('save'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump();
}

Future<void> chooseDropdown(
  WidgetTester tester,
  String name,
  String option,
) async {
  await tester.ensureVisible(field(name));
  await tester.pump();
  await tester.tap(field(name));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(find.text(option).last);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  group('pencil contract', () {
    test('protocol keys: gool-classic stores under goolClassic', () {
      final settings = settingsFor(
        'gool-classic',
        proto: {'outerEndpoint': '1.2.3.4:443'},
      );
      expect(settings.protocolSettings()['outerEndpoint'], '1.2.3.4:443');
      expect(settings.json.containsKey('goolClassic'), isTrue);
      expect(settings.json.containsKey('gool-classic'), isFalse);
    });

    test('defaults and resets mirror the core', () {
      final custom = settingsFor(
        'masque',
        common: {'scan': 'turbo', 'exitLoc': 'DE'},
        proto: {'endpoint': '1.2.3.4:443', 'transport': 'h3'},
        psiphon: {'connection': 'cdn', 'readyTimeoutSeconds': 60},
      );
      // Reset protocol: MASQUE endpoint clears to automatic.
      final resetProto = aetherResetProtocol(custom, 'masque');
      expect(resetProto.protocolSettings('masque')['endpoint'], '');
      expect(resetProto.protocolSettings('masque')['transport'], 'h2');
      expect(resetProto.common['scan'], 'turbo');
      // Reset all: preset endpoint back, route/protocol/region kept.
      final resetAll = aetherResetAll(custom);
      expect(
        resetAll.protocolSettings('masque')['endpoint'],
        aetherDefaultMasqueEndpoint,
      );
      expect(resetAll.common['scan'], 'balanced');
      expect(resetAll.common['exitLoc'], 'auto');
      expect(resetAll.psiphon['connection'], 'direct');
      expect(resetAll.psiphon['cdnSets'], ['cloudflare']);
      expect(resetAll.psiphon['readyTimeoutSeconds'], 180);
      expect(resetAll.route, 'warp-psiphon');
      expect(resetAll.protocol, 'masque');
      expect(resetAll.psiphonRegion, 'RO');
    });

    test('validators mirror the core bounds', () {
      expect(aetherValidEndpoint(''), isTrue);
      expect(aetherValidEndpoint('162.159.198.60:500'), isTrue);
      expect(aetherValidEndpoint('[2001:db8::1]:443'), isTrue);
      expect(aetherValidEndpoint('2001:db8::1:443'), isFalse);
      expect(aetherValidEndpoint('example.com:443'), isFalse);
      expect(aetherValidEndpoint('1.2.3.4:0'), isFalse);
      expect(aetherValidEndpoint('1.2.3.4:65536'), isFalse);
      expect(aetherValidSni('auto'), isTrue);
      expect(aetherValidSni('www.cloudflare.com'), isTrue);
      expect(aetherValidSni('example.com'), isTrue);
      expect(aetherValidSni('localhost'), isFalse);
      expect(aetherValidSni('-bad.example.com'), isFalse);
      expect(aetherValidIp('1.1.1.1'), isTrue);
      expect(aetherValidIp('::1'), isTrue);
      expect(aetherValidIp('999.1.1.1'), isFalse);
      expect(aetherValidNat64List('DE, NL'), isTrue);
      expect(aetherValidNat64List('DEU'), isFalse);
      expect(aetherValidNat64List(''), isFalse);
    });

    test('core Normalize errors read in the user words', () async {
      final l = await AppLocalizations.delegate.load(const Locale('en'));
      expect(
        psiphonErrorText(l, 'aether config: common.dns lists more than 4'),
        l.psiphonPencilErrorDns,
      );
      expect(
        psiphonErrorText(l, 'aether config: masque.endpoint is not IP:port'),
        l.psiphonPencilErrorEndpoint,
      );
      expect(
        psiphonErrorText(
          l,
          'aether config: gool outer and inner endpoints must differ',
        ),
        l.psiphonPencilErrorEndpointsDiffer,
      );
      expect(
        psiphonErrorText(l, 'aether config: psiphon.cdnSets lists "x" twice'),
        l.psiphonPencilErrorCdnSets,
      );
      expect(
        psiphonErrorText(l, 'aether config: route "x" is not one of'),
        l.psiphonErrorInvalidSettings,
      );
      expect(
        psiphonErrorText(l, 'connection_probe_failed: nope'),
        l.psiphonErrorProbe,
      );
    });
  });

  group('pencil fields per protocol', () {
    testWidgets('masque: h2 fields, opener only on h3', (tester) async {
      await pumpPencil(tester, settingsFor('masque'));
      expect(field('scan'), findsOneWidget);
      expect(field('obfuscation'), findsOneWidget);
      expect(field('ipVersion'), findsOneWidget);
      expect(field('dns'), findsOneWidget);
      expect(field('quickReconnect'), findsOneWidget);
      expect(field('reconnectDelay'), findsOneWidget);
      expect(field('transport'), findsOneWidget);
      expect(field('endpoint'), findsOneWidget);
      // The preset endpoint is visible and editable in the pencil.
      expect(find.text(aetherDefaultMasqueEndpoint), findsOneWidget);
      expect(field('outerEndpoint'), findsNothing);
      expect(field('sni'), findsOneWidget);
      expect(field('fragment'), findsOneWidget);
      expect(field('ech'), findsOneWidget);
      expect(field('opener'), findsNothing);
      expect(field('keepalive'), findsNothing);
      expect(field('nat64'), findsNothing);
      expect(field('connection'), findsOneWidget);
      // Direct: CDN sets are not shown.
      expect(field('cdn-cloudflare'), findsNothing);
      expect(field('readyTimeout'), findsOneWidget);

      await chooseDropdown(tester, 'transport', 'HTTP/3 (QUIC)');
      expect(field('fragment'), findsNothing);
      expect(field('opener'), findsOneWidget);
    });

    testWidgets('wg: udp fixed, keepalive, no MASQUE fields', (tester) async {
      await pumpPencil(tester, settingsFor('wg'));
      expect(find.text('UDP'), findsOneWidget);
      final transport = tester.widget<DropdownButtonFormField<String>>(
        field('transport'),
      );
      expect(transport.onChanged, isNull);
      expect(field('endpoint'), findsOneWidget);
      expect(field('outerEndpoint'), findsNothing);
      expect(field('sni'), findsNothing);
      expect(field('fragment'), findsNothing);
      expect(field('ech'), findsNothing);
      expect(field('opener'), findsNothing);
      expect(field('keepalive'), findsOneWidget);
      expect(field('nat64'), findsNothing);
    });

    testWidgets('gool-classic: outer/inner, udp, keepalive', (tester) async {
      final log = await pumpPencil(tester, settingsFor('gool-classic'));
      expect(find.text('UDP'), findsOneWidget);
      expect(field('endpoint'), findsNothing);
      expect(field('outerEndpoint'), findsOneWidget);
      expect(field('innerEndpoint'), findsOneWidget);
      expect(field('sni'), findsNothing);
      expect(field('keepalive'), findsOneWidget);
      expect(field('nat64'), findsNothing);

      await tester.enterText(field('outerEndpoint'), '1.2.3.4:443');
      await tester.enterText(field('innerEndpoint'), '5.6.7.8:443');
      await tapSave(tester);
      expect(log.saved, hasLength(1));
      final saved = log.saved.single;
      expect(saved.json.containsKey('gool-classic'), isFalse);
      expect(
        saved.protocolSettings('gool-classic')['outerEndpoint'],
        '1.2.3.4:443',
      );
      expect(
        saved.protocolSettings('gool-classic')['innerEndpoint'],
        '5.6.7.8:443',
      );
      // Other protocols' sections survive untouched.
      expect(
        saved.protocolSettings('masque')['endpoint'],
        aetherDefaultMasqueEndpoint,
      );
    });

    testWidgets('mim: masque layer over outer/inner, keepalive', (
      tester,
    ) async {
      await pumpPencil(tester, settingsFor('mim'));
      expect(field('transport'), findsOneWidget);
      expect(field('endpoint'), findsNothing);
      expect(field('outerEndpoint'), findsOneWidget);
      expect(field('innerEndpoint'), findsOneWidget);
      expect(field('sni'), findsOneWidget);
      expect(field('fragment'), findsOneWidget);
      expect(field('ech'), findsOneWidget);
      expect(field('keepalive'), findsOneWidget);
      expect(field('nat64'), findsNothing);
    });

    testWidgets('gool: NAT64 with country list', (tester) async {
      final log = await pumpPencil(tester, settingsFor('gool'));
      expect(field('outerEndpoint'), findsOneWidget);
      expect(field('keepalive'), findsOneWidget);
      expect(field('nat64'), findsOneWidget);
      expect(field('nat64Custom'), findsNothing);
      await chooseDropdown(tester, 'nat64', 'Country list');
      expect(field('nat64Custom'), findsOneWidget);
      await tester.enterText(field('nat64Custom'), 'de, nl');
      await tapSave(tester);
      expect(log.saved.single.protocolSettings('gool')['nat64'], 'DE,NL');
    });
  });

  group('pencil validation', () {
    testWidgets('dns, endpoint, sni and numbers block the save', (
      tester,
    ) async {
      final log = await pumpPencil(tester, settingsFor('masque'));
      await tester.enterText(field('dns'), '1.1.1.1, not-an-ip');
      await tapSave(tester);
      expect(log.saved, isEmpty);
      expect(
        find.text('Enter up to 4 valid DNS IP addresses.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));

      await tester.enterText(field('dns'), '1.1.1.1, 8.8.8.8');
      await tester.enterText(field('endpoint'), 'example.com:443');
      await tapSave(tester);
      expect(log.saved, isEmpty);
      expect(
        find.text('Enter an endpoint as IP:port, or leave it empty.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));

      await tester.enterText(field('endpoint'), '');
      await tester.enterText(field('sni'), 'localhost');
      await tapSave(tester);
      expect(log.saved, isEmpty);
      expect(
        find.text('Enter a preset or a valid hostname for SNI.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));

      await tester.enterText(field('sni'), 'auto');
      await tester.enterText(field('reconnectDelay'), '999');
      await tapSave(tester);
      expect(log.saved, isEmpty);
      expect(
        find.text('Reconnect delay must be 0 to 120 seconds.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));

      await tester.enterText(field('reconnectDelay'), '5');
      await tester.enterText(field('readyTimeout'), '5');
      await tapSave(tester);
      expect(log.saved, isEmpty);
      expect(
        find.text('Ready timeout must be 10 to 600 seconds.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));

      await tester.enterText(field('readyTimeout'), '180');
      await tapSave(tester);
      expect(log.saved, hasLength(1));
      final saved = log.saved.single;
      expect(saved.common['dns'], ['1.1.1.1', '8.8.8.8']);
      expect(saved.common['reconnectDelaySeconds'], 5);
      expect(saved.protocolSettings('masque')['endpoint'], '');
    });

    testWidgets('fragment size/delay bounds on h2', (tester) async {
      final log = await pumpPencil(tester, settingsFor('masque'));
      await tester.ensureVisible(field('fragment'));
      await tester.tap(field('fragment'));
      await tester.pump();
      expect(field('fragmentSize'), findsOneWidget);
      await tester.enterText(field('fragmentSize'), '999');
      await tapSave(tester);
      expect(log.saved, isEmpty);
      expect(find.text('Fragment size must be 0 to 512.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.enterText(field('fragmentSize'), '100');
      await tester.enterText(field('fragmentDelay'), '2000');
      await tapSave(tester);
      expect(log.saved, isEmpty);
      expect(find.text('Fragment delay must be 0 to 1000 ms.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.enterText(field('fragmentDelay'), '50');
      await tapSave(tester);
      final proto = log.saved.single.protocolSettings('masque');
      expect(proto['fragment'], isTrue);
      expect(proto['fragmentSize'], 100);
      expect(proto['fragmentDelayMs'], 50);
    });

    testWidgets('outer and inner must differ; keepalive bounds', (
      tester,
    ) async {
      final log = await pumpPencil(tester, settingsFor('wg'));
      await tester.enterText(field('keepalive'), '999');
      await tapSave(tester);
      expect(log.saved, isEmpty);
      expect(find.text('Keepalive must be 0 to 120 seconds.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));

      final log2 = await pumpPencil(tester, settingsFor('mim'));
      await tester.enterText(field('outerEndpoint'), '1.2.3.4:443');
      await tester.enterText(field('innerEndpoint'), '1.2.3.4:443');
      await tapSave(tester);
      expect(log2.saved, isEmpty);
      expect(
        find.text('Outer and inner endpoints must be different.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('cdn needs at least one set on auto/cdn only', (tester) async {
      final log = await pumpPencil(
        tester,
        settingsFor('masque', psiphon: {'connection': 'cdn'}),
      );
      expect(field('cdn-cloudflare'), findsOneWidget);
      expect(field('cdn-google'), findsOneWidget);
      await tester.ensureVisible(field('cdn-cloudflare'));
      await tester.tap(field('cdn-cloudflare'));
      await tester.pump();
      await tapSave(tester);
      expect(log.saved, isEmpty);
      expect(find.text('Choose at least one CDN set.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.ensureVisible(field('cdn-fastly'));
      await tester.tap(field('cdn-fastly'));
      await tester.pump();
      await tapSave(tester);
      expect(log.saved.single.psiphon['cdnSets'], ['fastly']);
      expect(log.saved.single.psiphon['connection'], 'cdn');
    });
  });

  group('pencil reset and save outcomes', () {
    testWidgets('reset current protocol, then reset all', (tester) async {
      final log = await pumpPencil(
        tester,
        settingsFor(
          'masque',
          common: {'scan': 'turbo'},
          proto: {'endpoint': '1.2.3.4:443'},
        ),
      );
      await tester.ensureVisible(field('resetProtocol'));
      await tester.tap(field('resetProtocol'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Reset MASQUE'), findsWidgets);
      await tester.tap(find.text('Reset').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      // Endpoint cleared to automatic; common edits stay.
      expect(find.text('1.2.3.4:443'), findsNothing);
      await tapSave(tester);
      var saved = log.saved.single;
      expect(saved.protocolSettings('masque')['endpoint'], '');
      expect(saved.common['scan'], 'turbo');

      final log2 = await pumpPencil(
        tester,
        settingsFor(
          'masque',
          common: {'scan': 'turbo', 'exitLoc': 'DE'},
          proto: {'endpoint': '1.2.3.4:443'},
          psiphon: {'connection': 'cdn', 'readyTimeoutSeconds': 60},
        ),
      );
      await tester.ensureVisible(field('resetAll'));
      await tester.tap(field('resetAll'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.text('Reset').last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tapSave(tester);
      saved = log2.saved.single;
      expect(saved.common['scan'], 'balanced');
      expect(saved.common['exitLoc'], 'auto');
      expect(
        saved.protocolSettings('masque')['endpoint'],
        aetherDefaultMasqueEndpoint,
      );
      expect(saved.psiphon['connection'], 'direct');
      expect(saved.psiphon['readyTimeoutSeconds'], 180);
      expect(saved.psiphonRegion, 'RO');
    });

    testWidgets('disconnected save just saves and closes', (tester) async {
      final log = await pumpPencil(tester, settingsFor('masque'));
      await tapSave(tester);
      expect(log.saved, hasLength(1));
      expect(find.byType(PsiphonPencilPage), findsNothing);
      expect(find.text('Advanced settings saved.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('connected save says it was applied and probed', (
      tester,
    ) async {
      final log = SaveLog()
        ..outcome = const PsiphonPencilSaveOutcome(live: true);
      await pumpPencil(tester, settingsFor('masque'), log: log);
      await tapSave(tester);
      expect(find.byType(PsiphonPencilPage), findsNothing);
      expect(
        find.text(
          'Saved and applied. The new settings carried traffic, so they stay.',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('connected error says previous settings still run', (
      tester,
    ) async {
      final log = SaveLog()
        ..outcome = const PsiphonPencilSaveOutcome(
          error: 'The connection did not carry traffic.',
          live: true,
        );
      await pumpPencil(tester, settingsFor('masque'), log: log);
      await tapSave(tester);
      // The page stays open with the honest rollback message.
      expect(find.byType(PsiphonPencilPage), findsOneWidget);
      expect(
        find.text(
          'The connection did not carry traffic. '
          'Your previous settings are still in use.',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('exit country choice uses the country list design', (
      tester,
    ) async {
      final log = await pumpPencil(tester, settingsFor('masque'));
      await tester.tap(find.text('Automatic').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('WARP exit country'), findsWidgets);
      await tester.enterText(
        find.byKey(const ValueKey('exit-country-search')),
        'Germ',
      );
      await tester.pump();
      await tester.tap(find.text('Germany'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Germany'), findsOneWidget);
      await tapSave(tester);
      expect(log.saved.single.common['exitLoc'], 'DE');
    });
  });
}
