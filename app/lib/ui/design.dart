import 'package:material_ui/material_ui.dart';

/// BlueGate design tokens, shared with the BlueGateShop web app:
/// white and black, neutral grays, and red/green only for status.
abstract final class BgColors {
  static const black = Color(0xFF000000);
  static const white = Color(0xFFFFFFFF);

  /// Neutral grays, lightest to darkest.
  static const gray50 = Color(0xFFFAFAFA);
  static const gray100 = Color(0xFFF2F2F2);
  static const gray200 = Color(0xFFE5E5E5);
  static const gray300 = Color(0xFFD4D4D4);
  static const gray400 = Color(0xFFA3A3A3);
  static const gray500 = Color(0xFF737373);
  static const gray600 = Color(0xFF525252);
  static const gray700 = Color(0xFF404040);
  static const gray800 = Color(0xFF262626);
  static const gray900 = Color(0xFF171717);
  static const gray950 = Color(0xFF0A0A0A);

  /// Card surface on the pure-black dark background.
  static const darkCard = Color(0xFF111111);

  /// Status only: connected/good and error/danger. Each reads on both
  /// the white and the pure-black background.
  static const statusGreen = Color(0xFF1FA855);
  static const statusRed = Color(0xFFE5484D);
}

/// Corner radii: cards are generously rounded, controls are pills.
abstract final class BgRadius {
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const pill = 999.0;
}

/// Spacing scale.
abstract final class BgSpacing {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
  static const xxxl = 32.0;
}

/// The states a [BgStatusCapsule] can show. Green and red are reserved
/// for connection status; idle and busy stay neutral.
enum BgStatusKind { connected, error, idle, busy }

/// A reusable status pill: a colored dot beside its label, on a neutral
/// surface with a hairline border.
class BgStatusCapsule extends StatelessWidget {
  const BgStatusCapsule({super.key, required this.label, required this.kind});

  final String label;
  final BgStatusKind kind;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dot = switch (kind) {
      BgStatusKind.connected => BgColors.statusGreen,
      BgStatusKind.error => BgColors.statusRed,
      BgStatusKind.idle || BgStatusKind.busy => BgColors.gray500,
    };
    return Semantics(
      container: true,
      label: label,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            border: Border.all(color: scheme.outlineVariant),
            borderRadius: BorderRadius.circular(BgRadius.pill),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: BgSpacing.md,
              vertical: 6,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                  child: const SizedBox.square(dimension: 8),
                ),
                const SizedBox(width: BgSpacing.sm),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A bold section header above a group of setting rows.
class BgSectionHeader extends StatelessWidget {
  const BgSectionHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        BgSpacing.sm,
        BgSpacing.xl,
        BgSpacing.sm,
        BgSpacing.sm,
      ),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w800,
          color: theme.colorScheme.onSurface,
        ),
      ),
    );
  }
}

/// An icon in a black circle (white in dark mode), for setting rows.
class BgIconTile extends StatelessWidget {
  const BgIconTile(this.icon, {super.key, this.size = 36});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
      child: SizedBox.square(
        dimension: size,
        child: Icon(icon, size: size * 0.55, color: scheme.onPrimary),
      ),
    );
  }
}

/// The monochrome color schemes: black on white, white on pure black.
abstract final class BgTheme {
  static ColorScheme colorScheme(Brightness brightness) =>
      brightness == Brightness.dark ? darkScheme : lightScheme;

  static const lightScheme = ColorScheme(
    brightness: Brightness.light,
    primary: BgColors.black,
    onPrimary: BgColors.white,
    primaryContainer: BgColors.gray900,
    onPrimaryContainer: BgColors.white,
    secondary: BgColors.gray700,
    onSecondary: BgColors.white,
    secondaryContainer: BgColors.gray100,
    onSecondaryContainer: BgColors.black,
    tertiary: BgColors.gray600,
    onTertiary: BgColors.white,
    tertiaryContainer: BgColors.gray100,
    onTertiaryContainer: BgColors.black,
    error: BgColors.statusRed,
    onError: BgColors.white,
    errorContainer: Color(0xFFFDECEC),
    onErrorContainer: Color(0xFF7A1F22),
    surface: BgColors.white,
    onSurface: BgColors.black,
    onSurfaceVariant: BgColors.gray600,
    surfaceDim: BgColors.gray100,
    surfaceBright: BgColors.white,
    surfaceContainerLowest: BgColors.white,
    surfaceContainerLow: BgColors.gray50,
    surfaceContainer: BgColors.gray100,
    surfaceContainerHigh: BgColors.gray200,
    surfaceContainerHighest: BgColors.gray200,
    outline: BgColors.gray500,
    outlineVariant: BgColors.gray200,
    shadow: BgColors.black,
    scrim: BgColors.black,
    inverseSurface: BgColors.black,
    onInverseSurface: BgColors.white,
    inversePrimary: BgColors.white,
    surfaceTint: Colors.transparent,
  );

  static const darkScheme = ColorScheme(
    brightness: Brightness.dark,
    primary: BgColors.white,
    onPrimary: BgColors.black,
    primaryContainer: BgColors.gray800,
    onPrimaryContainer: BgColors.white,
    secondary: BgColors.gray300,
    onSecondary: BgColors.black,
    secondaryContainer: BgColors.gray900,
    onSecondaryContainer: BgColors.white,
    tertiary: BgColors.gray400,
    onTertiary: BgColors.black,
    tertiaryContainer: BgColors.gray900,
    onTertiaryContainer: BgColors.white,
    error: BgColors.statusRed,
    onError: BgColors.white,
    errorContainer: Color(0xFF3A1113),
    onErrorContainer: BgColors.gray100,
    surface: BgColors.black,
    onSurface: BgColors.white,
    onSurfaceVariant: BgColors.gray400,
    surfaceDim: BgColors.black,
    surfaceBright: BgColors.gray900,
    surfaceContainerLowest: BgColors.black,
    surfaceContainerLow: BgColors.gray950,
    surfaceContainer: BgColors.darkCard,
    surfaceContainerHigh: BgColors.gray900,
    surfaceContainerHighest: BgColors.gray800,
    outline: BgColors.gray500,
    outlineVariant: BgColors.gray800,
    shadow: BgColors.black,
    scrim: BgColors.black,
    inverseSurface: BgColors.white,
    onInverseSurface: BgColors.black,
    inversePrimary: BgColors.black,
    surfaceTint: Colors.transparent,
  );
}
