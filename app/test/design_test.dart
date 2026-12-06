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
}
