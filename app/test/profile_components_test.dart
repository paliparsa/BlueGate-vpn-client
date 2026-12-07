import 'package:bluegate_vpn/core/core_api.dart';
import 'package:bluegate_vpn/core/core_controller.dart';
import 'package:bluegate_vpn/core/license.dart';
import 'package:bluegate_vpn/core/xray_profiles.dart';
import 'package:bluegate_vpn/l10n/app_localizations.dart';
import 'package:bluegate_vpn/ui/app.dart';
import 'package:bluegate_vpn/ui/profile_components.dart';
import 'package:bluegate_vpn/ui/profiles_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const vless =
    'vless://11111111-2222-3333-4444-555555555555@example.com:443'
    '?security=tls&type=ws#My%20Server';
const trojan = 'trojan://secret@trojan.example.org:8443#Trojan%20One';

void main() {
  testWidgets('segmented tabs show counts and switch on tap', (tester) async {
    var selected = 1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => BgSegmentedTabs(
              labels: const ['BlueGate', 'My profiles'],
              counts: const [3, 7],
              selected: selected,
              onChanged: (i) => setState(() => selected = i),
            ),
          ),
        ),
      ),
    );
    expect(find.text('3'), findsOneWidget);
    expect(find.text('7'), findsOneWidget);
    await tester.tap(find.text('BlueGate'));
    await tester.pumpAndSettle();
    expect(selected, 0);
  });

  testWidgets('toolbar search, sort and add actions fire', (tester) async {
    var query = '';
    var sort = -1;
    var added = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BgProfilesToolbar(
            searchHint: 'Search profiles',
            onSearch: (v) => query = v,
            testing: false,
            testLabel: 'Test all',
            stopLabel: 'Stop',
            onTestAll: () {},
            onStop: () {},
            sortLabel: 'Sort',
            sortOptions: const ['Default', 'Name', 'Delay'],
            sortSelected: 0,
            onSort: (i) => sort = i,
            addLabel: 'Add profile',
            addActions: [
              BgMenuAction(
                label: 'New profile',
                icon: Icons.add_rounded,
                onTap: () => added = true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'trojan');
    expect(query, 'trojan');
    await tester.tap(find.byIcon(Icons.sort_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delay'));
    await tester.pumpAndSettle();
    expect(sort, 2);
    await tester.tap(find.byIcon(Icons.add_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('New profile'));
    await tester.pumpAndSettle();
    expect(added, isTrue);
  });

  testWidgets('profiles page: tab switch and toolbar search filter', (
    tester,
  ) async {
    final store = XrayProfileStore()
      ..addLinks('$vless\n$trojan')
      ..entitlementState = EntitlementState(
        kind: 'paid',
        status: 'active',
        open: {for (final e in Entitlement.values) e: true},
        validUntil: DateTime.now()
            .add(const Duration(days: 3))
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
    expect(find.text('My Server'), findsOneWidget);
    expect(find.byType(BgSegmentedTabs), findsOneWidget);
    expect(find.byType(BgProfilesToolbar), findsOneWidget);

    await tester.enterText(find.byType(TextField).first, 'trojan');
    await tester.pumpAndSettle();
    expect(find.text('Trojan One'), findsOneWidget);
    expect(find.text('My Server'), findsNothing);

    await tester.enterText(find.byType(TextField).first, '');
    await tester.pumpAndSettle();
    await tester.tap(find.text('BlueGate').first);
    await tester.pumpAndSettle();
    // License storefront shows; personal configs leave the screen.
    expect(find.text('My Server'), findsNothing);
  });
}
