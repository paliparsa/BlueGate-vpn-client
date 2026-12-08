import 'package:bluegate_vpn/core/core_api.dart';
import 'package:bluegate_vpn/core/core_controller.dart';
import 'package:bluegate_vpn/core/engine_actions.dart';
import 'package:bluegate_vpn/core/license.dart';
import 'package:bluegate_vpn/core/profile_editor.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:bluegate_vpn/ui/core_settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const vless =
    'vless://11111111-2222-3333-4444-555555555555@example.com:443#One';

void main() {
  test('editor refuses a port above 65535 with the port error', () {
    final f = ProfileFields(
      protocol: 'vless',
      name: 'One',
      address: 'example.com',
      port: 70000,
      credential: '11111111-2222-3333-4444-555555555555',
    );
    expect(
      () => buildProfileLink(f),
      throwsA(
        isA<FormatException>().having((e) => e.message, 'message', 'port'),
      ),
    );
    f.port = 65535;
    expect(buildProfileLink(f), contains(':65535'));
  });

  test('manual license refresh reports a network failure', () async {
    final store = XrayProfileStore();
    store.applyLicense(
      const LicenseResult(
        token: 'tok-1',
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
      selectFirst: true,
    );
    final core = CoreController(
      () async => throw const CoreUnavailable(CoreProblem.starting),
    );
    final flaky = LicenseClient(
      transport: (m, u, h, body) async =>
          throw const LicenseException(LicenseErrorKind.network),
    );
    final failure = await refreshLicense(
      core,
      store,
      client: flaky,
      force: true,
    );
    expect(failure, LicenseErrorKind.network);
    expect(store.licenseActive, isTrue);
  });

  testWidgets('core settings save with an emptied disabled section', (
    tester,
  ) async {
    final store = XrayProfileStore()
      ..fragment = true
      ..fragmentMaxSplit = 7;
    var changed = 0;
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: CoreSettingsPage(store: store, onChanged: () async => changed++),
      ),
    );
    // Clear Max split, disable fragment, then save: the empty
    // disabled field used to crash int.parse.
    final maxSplit = find.widgetWithText(TextField, 'Max split');
    await tester.ensureVisible(maxSplit);
    await tester.enterText(maxSplit, '');
    tester.widget<Switch>(find.byType(Switch).first).onChanged!(false);
    await tester.pumpAndSettle();
    tester.widget<FilledButton>(find.byType(FilledButton)).onPressed!();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(changed, 1);
    expect(store.fragmentMaxSplit, 7);
  });
}
