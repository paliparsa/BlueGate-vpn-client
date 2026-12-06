import 'package:bluegate_vpn/ui/design.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('light scheme is black on white', () {
    final scheme = BgTheme.colorScheme(Brightness.light);
    expect(scheme.surface, BgColors.white);
    expect(scheme.onSurface, BgColors.black);
    expect(scheme.primary, BgColors.black);
    expect(scheme.onPrimary, BgColors.white);
  });

  test('dark scheme is white on pure black', () {
    final scheme = BgTheme.colorScheme(Brightness.dark);
    expect(scheme.surface, BgColors.black);
    expect(scheme.onSurface, BgColors.white);
    expect(scheme.primary, BgColors.white);
    expect(scheme.onPrimary, BgColors.black);
  });

  test('status colors are the only hues', () {
    expect(BgTheme.lightScheme.error, BgColors.statusRed);
    expect(BgTheme.darkScheme.error, BgColors.statusRed);
    for (final scheme in [BgTheme.lightScheme, BgTheme.darkScheme]) {
      for (final color in [
        scheme.primary,
        scheme.secondary,
        scheme.tertiary,
        scheme.surface,
        scheme.onSurface,
        scheme.onSurfaceVariant,
        scheme.outline,
        scheme.outlineVariant,
      ]) {
        expect(color.r, color.g);
        expect(color.g, color.b);
      }
    }
  });

  testWidgets('status capsule dot is green, red, or gray by kind', (
    tester,
  ) async {
    for (final (kind, color) in [
      (BgStatusKind.connected, BgColors.statusGreen),
      (BgStatusKind.error, BgColors.statusRed),
      (BgStatusKind.idle, BgColors.gray500),
      (BgStatusKind.busy, BgColors.gray500),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BgStatusCapsule(label: 'Status', kind: kind),
          ),
        ),
      );
      expect(find.text('Status'), findsOneWidget);
      final dots = tester
          .widgetList<AnimatedContainer>(find.byType(AnimatedContainer))
          .map((box) => box.decoration)
          .whereType<BoxDecoration>()
          .where((decoration) => decoration.shape == BoxShape.circle);
      expect(dots.single.color, color);
    }
  });

  testWidgets('empty state shows title, subtitle, and pill action', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BgEmptyState(
            icon: Icons.dns_outlined,
            title: 'Nothing here',
            subtitle: 'Try again later',
            actionLabel: 'Retry',
            onAction: () => tapped++,
          ),
        ),
      ),
    );
    expect(find.text('Nothing here'), findsOneWidget);
    expect(find.text('Try again later'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(tapped, 1);
  });

  testWidgets('motion durations vanish with animations disabled', (
    tester,
  ) async {
    late Duration reduced;
    late Duration normal;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            normal = BgMotion.of(context, BgMotion.page);
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: Builder(
                builder: (context) {
                  reduced = BgMotion.of(context, BgMotion.page);
                  return const SizedBox.shrink();
                },
              ),
            );
          },
        ),
      ),
    );
    expect(normal, BgMotion.page);
    expect(reduced, Duration.zero);
  });
}
