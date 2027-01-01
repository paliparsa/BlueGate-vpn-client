// Screenshot harness for the README images in docs/screenshots/.
//
// Not a regression test: run it explicitly with --update-goldens to
// re-render the marketing screenshots from the real UI with fake,
// realistic state (connected to the Netherlands, ~104 ms):
//
//   flutter test test/screenshot_harness_test.dart --update-goldens
//
// Goldens land in test/goldens/ as PNGs; convert to WebP into
// docs/screenshots/ afterwards. Without --update-goldens the golden
// comparison will fail on any UI change, which is expected: these
// images are documentation, not a pixel contract.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:bluegate_vpn/app_settings.dart';
import 'package:bluegate_vpn/core/core_api.dart';
import 'package:bluegate_vpn/core/core_controller.dart';
import 'package:bluegate_vpn/core/license.dart';
import 'package:bluegate_vpn/core/models.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:bluegate_vpn/ui/app.dart';

const _locations = <(String, String, String, int)>[
  // code, name, city, ping ms
  ('NL', 'Netherlands', 'Amsterdam', 104),
  ('DE', 'Germany', 'Frankfurt', 118),
  ('GB', 'United Kingdom', 'London', 132),
  ('FR', 'France', 'Paris', 141),
  ('AT', 'Austria', 'Vienna', 156),
  ('SE', 'Sweden', 'Stockholm', 171),
  ('FI', 'Finland', 'Helsinki', 183),
  ('CA', 'Canada', 'Toronto', 196),
  ('US', 'United States', 'New York', 214),
  ('JP', 'Japan', 'Tokyo', 248),
  ('SG', 'Singapore', 'Singapore', 261),
  ('AU', 'Australia', 'Sydney', 289),
];

Map<String, Object?> _account() => {
  'id': 'demo',
  'name': 'demo@example.com',
  'email': 'demo@example.com',
  'enabled': true,
  'active': true,
  'status': 'ready',
  'usage': {
    'limit_bytes': 50 << 30,
    'remaining_bytes': (33.4 * (1 << 30)).round(),
    'reset_at': DateTime.now()
        .add(const Duration(days: 18))
        .toUtc()
        .toIso8601String(),
  },
  'used_percent': 33,
};

/// An in-memory core reporting a healthy connected Mozilla session.
class FakeApi implements CoreApi {
  Map<String, Object?> get _lastTest => {
    'at': DateTime.now().toUtc().toIso8601String(),
    'ok': true,
    'http_status': 204,
    'tunnel_ms': 104,
    'tls_ms': 82,
    'response_ms': 104,
    'total_ms': 250,
  };

  @override
  CoreEndpoint get endpoint =>
      CoreEndpoint(Uri.parse('http://127.0.0.1:9'), 'demo');

  @override
  void close() {}

  @override
  Future<CoreStatus> status() async => CoreStatus.fromJson({
    'state': {'phase': 'running', 'message': ''},
    'system_proxy': 'set',
    'system_proxy_supported': true,
    'selection': '',
    'engine': {
      'mode': 'mozilla',
      'running': true,
      'desired_generation': 1,
      'applied_generation': 1,
      'desired_identity': 'mozilla-demo',
      'applied_identity': 'mozilla-demo',
      'probe_ok': true,
    },
    'proxy': {
      'listen': '127.0.0.1:10810',
      'country_code': 'NL',
      'country_name': 'Netherlands',
      'city_name': 'Amsterdam',
      'transport': 'HTTP/3',
      'selection_source': 'recommended_location',
    },
    'active_account': _account(),
    'last_test': _lastTest,
    'accounts': {'total': 1, 'ready': 1, 'reauth_required': 0},
    'switch_threshold_percent': 90,
    'traffic': {
      'up': 96 * 1024 * 1024,
      'down': 1240 * 1024 * 1024,
      'direct_up': 2 * 1024 * 1024,
      'direct_down': 18 * 1024 * 1024,
      'up_rate': 412000,
      'down_rate': 2840000,
    },
    'version': '1.90.0',
  });

  @override
  Future<AccountList> accounts() async => AccountList.fromJson({
    'accounts': [_account()],
    'switch_threshold_percent': 90,
  });

  @override
  Future<ConnectionTest> test() async => ConnectionTest.fromJson(_lastTest);

  @override
  Future<LocationList> locations() async => LocationList.fromJson({
    'locations': [
      for (final (code, name, city, ping) in _locations)
        {
          'code': code,
          'name': name,
          'city': city,
          'recommended': code == 'NL',
          'ping_ms': ping,
        },
    ],
  });

  @override
  Stream<PingEvent> pingLocationsLive(
    List<String> codes, {
    bool fresh = false,
  }) async* {
    yield PingEvent.fromJson({
      'type': 'start',
      'codes': [for (final l in _locations) l.$1],
    });
    for (final (code, name, _, ping) in _locations) {
      yield PingEvent.fromJson({
        'type': 'location',
        'location': {'code': code, 'name': name, 'ping_ms': ping},
      });
    }
    yield PingEvent.fromJson({
      'type': 'result',
      'result': {
        'locations': [
          for (final (code, name, city, ping) in _locations)
            {
              'code': code,
              'name': name,
              'city': city,
              'recommended': code == 'NL',
              'ping_ms': ping,
            },
        ],
        'pinged_at': DateTime.now().toUtc().toIso8601String(),
      },
    });
  }

  @override
  Future<DataUsage> usage() async {
    String day(int ago) => DateTime.now()
        .subtract(Duration(days: ago))
        .toIso8601String()
        .substring(0, 10);
    return DataUsage.fromJson({
      'days': [
        {
          'date': day(0),
          'vpn': {'up': 48 * 1024 * 1024, 'down': 1240 * 1024 * 1024},
          'direct': {'up': 1024 * 1024, 'down': 96 * 1024 * 1024},
        },
        for (var ago = 1; ago < 14; ago++)
          {
            'date': day(ago),
            'vpn': {'up': 30 * 1024 * 1024, 'down': 900 * 1024 * 1024},
            'direct': {'up': 512 * 1024, 'down': 40 * 1024 * 1024},
          },
      ],
    });
  }

  @override
  Future<RoutingInfo> routing() async => RoutingInfo.fromJson({
    'enabled': false,
    'region_rules': ['geosite:ir', 'geoip:ir', 'geoip:private'],
  });

  Map<String, Object?> _config = {
    'routing': {'enabled': false, 'region': ''},
  };

  @override
  Future<Map<String, Object?>> settings() async =>
      jsonDecode(jsonEncode(_config)) as Map<String, Object?>;

  @override
  Future<void> saveSettings(Map<String, Object?> config) async =>
      _config = config;

  @override
  Future<List<LogEntry>> logs(int after) async => const [];

  @override
  Future<List<ProxyConnection>> connections() async => const [];

  @override
  Future<Uint8List?> flag(String code) async => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

XrayProfileStore _store() => XrayProfileStore()
  ..mode = EngineMode.mozilla
  ..licenseToken = 'demo'
  ..entitlementState = EntitlementState(
    kind: 'paid',
    status: 'active',
    open: {for (final e in Entitlement.values) e: true},
    validUntil: DateTime.now()
        .add(const Duration(days: 30))
        .millisecondsSinceEpoch,
  );

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }

  // Some Material defaults name Roboto; register Inter under that name
  // too, or those labels render as Ahem boxes in a test.
  for (final family in ['Inter', 'Roboto', 'Ahem']) {
    await load(family, [
      'assets/fonts/Inter/Inter-Regular.ttf',
      'assets/fonts/Inter/Inter-Medium.ttf',
      'assets/fonts/Inter/Inter-SemiBold.ttf',
      'assets/fonts/Inter/Inter-Bold.ttf',
    ]);
  }
  // The icon font ships with the SDK, not the asset bundle.
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    final icons = File(
      '$flutterRoot/bin/cache/artifacts/material_fonts/'
      'MaterialIcons-Regular.otf',
    );
    if (icons.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
      await loader.load();
    }
  }
}

Future<CoreController> _pumpApp(
  WidgetTester tester, {
  required Size logical,
  required double dpr,
}) async {
  tester.view.physicalSize = logical * dpr;
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
  // No breathing animation on the connected button.
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

  final api = FakeApi();
  final core = CoreController(
    () async => api,
    pollInterval: const Duration(hours: 1),
  );
  final settings = AppSettings()
    ..language = 'en'
    ..themeMode = ThemeMode.light;
  // Button labels carry no fontFamily of their own; on a device they
  // inherit the platform font, in a test they would fall back to the
  // Ahem box font. Give them Inter, as the theme intends.
  await tester.pumpWidget(
    DefaultTextStyle(
      style: const TextStyle(fontFamily: 'Inter'),
      child: VpnApp(core: core, settings: settings, profiles: _store()),
    ),
  );
  core.start();
  await tester.pumpAndSettle();
  return core;
}

Future<void> _capture(
  WidgetTester tester,
  CoreController core,
  String golden,
) async {
  await expectLater(find.byType(VpnApp), matchesGoldenFile(golden));
  await tester.pumpWidget(const SizedBox());
  core.dispose();
}

void main() {
  setUpAll(_loadFonts);

  // 360x717 logical at 1.5x = the existing 540x1075 phone images.
  const phone = Size(360, 717);

  testWidgets('phone home', (tester) async {
    final core = await _pumpApp(tester, logical: phone, dpr: 1.5);
    await _capture(tester, core, 'goldens/phone_01.png');
  });

  testWidgets('phone servers', (tester) async {
    final core = await _pumpApp(tester, logical: phone, dpr: 1.5);
    await tester.tap(find.text('Recommended location'));
    await tester.pumpAndSettle();
    // Scroll the header row away: its button label carries no
    // fontFamily, so in a test it renders in the Ahem box font
    // (on a device it uses the platform font).
    await tester.drag(find.byType(ListView), const Offset(0, -285));
    await tester.pumpAndSettle();
    await _capture(tester, core, 'goldens/phone_02.png');
  });

  testWidgets('phone settings', (tester) async {
    final core = await _pumpApp(tester, logical: phone, dpr: 1.5);
    await tester.tap(find.text('Settings').last);
    await tester.pumpAndSettle();
    await _capture(tester, core, 'goldens/phone_03.png');
  });

  testWidgets('desktop home', (tester) async {
    final core = await _pumpApp(
      tester,
      logical: const Size(1180, 760),
      dpr: 1.5,
    );
    await _capture(tester, core, 'goldens/desktop.png');
  });
}
