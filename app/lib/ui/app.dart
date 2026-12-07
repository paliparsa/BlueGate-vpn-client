import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_settings.dart';
import '../core/android_core.dart';
import '../core/core_api.dart';
import '../core/core_controller.dart';
import '../core/engine_actions.dart';
import '../core/models.dart';
import '../core/xray_profiles.dart';
import '../l10n/app_localizations.dart';
import 'about_page.dart';
import 'accounts_page.dart';
import 'announcement_panel.dart';
import 'design.dart';
import 'focus_ring.dart';
import 'format.dart';
import 'logs_page.dart';
import 'mobile_shell.dart';
import 'overview_page.dart';
import 'profiles_page.dart';
import 'port_dialog.dart';
import 'servers_page.dart';
import 'settings_page.dart';
import 'welcome_page.dart';
import 'widgets.dart';

ThemeData _theme(Brightness brightness, Locale locale) {
  final scheme = BgTheme.colorScheme(brightness);
  final dark = brightness == Brightness.dark;
  // Bundled Inter for English, Vazirmatn for Persian and Arabic, and the
  // platform's typography for the remaining languages.
  final font = languageFont(locale.languageCode);
  final onSurface = scheme.onSurface;
  final muted = scheme.onSurfaceVariant;
  final border = scheme.outlineVariant;
  final pill = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(BgRadius.pill),
  );
  final theme = ThemeData(
    colorScheme: scheme,
    fontFamily: font,
    scaffoldBackgroundColor: dark ? BgColors.black : BgColors.white,
    iconTheme: IconThemeData(color: onSurface),
    // One header voice across the shell: page titles, pushed-page bars,
    // and the sidebar all draw from these styles (font merged in above).
    textTheme: const TextTheme(
      headlineSmall: TextStyle(
        fontSize: 24,
        height: 1.25,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
      titleLarge: TextStyle(
        fontSize: 22,
        height: 1.27,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
      ),
      titleMedium: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      titleSmall: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      labelLarge: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? BgColors.black : BgColors.white,
      foregroundColor: onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      toolbarHeight: 64,
      titleSpacing: BgSpacing.xl,
      iconTheme: IconThemeData(color: onSurface),
      actionsIconTheme: IconThemeData(color: onSurface),
      titleTextStyle: TextStyle(
        fontFamily: font,
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.2,
        color: onSurface,
      ),
      shape: Border(bottom: BorderSide(color: border)),
    ),
    badgeTheme: const BadgeThemeData(
      backgroundColor: BgColors.statusRed,
      textColor: BgColors.white,
      textStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: dark ? BgColors.darkCard : BgColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BgRadius.lg),
        side: BorderSide(color: border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        disabledBackgroundColor: scheme.surfaceContainerHigh,
        disabledForegroundColor: muted,
        shape: pill,
        padding: const EdgeInsets.symmetric(
          horizontal: BgSpacing.xl,
          vertical: BgSpacing.md,
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: onSurface,
        disabledForegroundColor: muted,
        side: BorderSide(color: scheme.outline),
        shape: pill,
        padding: const EdgeInsets.symmetric(
          horizontal: BgSpacing.xl,
          vertical: BgSpacing.md,
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: onSurface,
        disabledForegroundColor: muted,
        shape: pill,
        textStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? scheme.onPrimary : muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.primary
            : scheme.surfaceContainerHigh,
      ),
      trackOutlineColor: WidgetStateProperty.all(border),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? scheme.primary
            : Colors.transparent,
      ),
      checkColor: WidgetStateProperty.all(scheme.onPrimary),
      side: BorderSide(color: scheme.outline),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BgRadius.xs),
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.selected) ? scheme.primary : muted,
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: scheme.primary,
      inactiveTrackColor: scheme.surfaceContainerHigh,
      thumbColor: scheme.primary,
      overlayColor: scheme.primary.withValues(alpha: 0.12),
      valueIndicatorColor: scheme.primary,
      valueIndicatorTextStyle: TextStyle(color: scheme.onPrimary),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLow,
      hintStyle: TextStyle(color: muted),
      labelStyle: TextStyle(color: muted),
      floatingLabelStyle: TextStyle(color: onSurface),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: onSurface, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: BgColors.statusRed),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: BgColors.statusRed, width: 1.5),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: scheme.surfaceContainerLow,
      selectedColor: scheme.primary,
      disabledColor: scheme.surfaceContainerHigh,
      labelStyle: TextStyle(color: onSurface),
      secondaryLabelStyle: TextStyle(color: scheme.onPrimary),
      side: BorderSide(color: border),
      shape: pill,
      showCheckmark: false,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: dark ? BgColors.darkCard : BgColors.white,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BgRadius.lg),
        side: BorderSide(color: border),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: dark ? BgColors.darkCard : BgColors.white,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(BgRadius.xl)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: scheme.inverseSurface,
      contentTextStyle: TextStyle(color: scheme.onInverseSurface),
      actionTextColor: scheme.onInverseSurface,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BgRadius.md),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? BgColors.black : BgColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      // The selected tab's pill is black on light, white on dark, with
      // the icon knocked out in the opposite color.
      indicatorColor: scheme.primary,
      indicatorShape: const StadiumBorder(),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          size: 24,
          color: states.contains(WidgetState.selected)
              ? scheme.onPrimary
              : muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: font,
          fontSize: 13,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w600,
          color: states.contains(WidgetState.selected) ? onSurface : muted,
        ),
      ),
    ),
    listTileTheme: ListTileThemeData(
      iconColor: onSurface,
      textColor: onSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BgRadius.md),
      ),
    ),
    dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: onSurface,
      linearTrackColor: scheme.surfaceContainerHigh,
      circularTrackColor: scheme.surfaceContainerHigh,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: scheme.primary,
      foregroundColor: scheme.onPrimary,
      shape: pill,
    ),
  );
  return theme.copyWith(
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: dark ? BgColors.black : BgColors.white,
      indicatorColor: scheme.primary,
      indicatorShape: const StadiumBorder(),
      // NavigationRail replaces DefaultTextStyle, so retain the resolved
      // platform font instead of letting a null family choose a fallback.
      selectedLabelTextStyle: theme.textTheme.labelLarge!.copyWith(
        fontSize: 15.5,
        fontWeight: FontWeight.w700,
        color: onSurface,
      ),
      unselectedLabelTextStyle: theme.textTheme.labelLarge!.copyWith(
        fontSize: 15.5,
        fontWeight: FontWeight.w600,
        color: muted,
      ),
      selectedIconTheme: IconThemeData(size: 24, color: scheme.onPrimary),
      unselectedIconTheme: IconThemeData(size: 24, color: muted),
    ),
  );
}

class VpnApp extends StatelessWidget {
  const VpnApp({
    super.key,
    required this.core,
    required this.settings,
    this.profiles,
    this.navigatorKey,
  });

  final CoreController core;
  final AppSettings settings;
  final XrayProfileStore? profiles;
  final GlobalKey<NavigatorState>? navigatorKey;

  static const localizationsDelegates = [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ];

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) => MaterialApp(
      navigatorKey: navigatorKey,
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      locale: settings.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localeListResolutionCallback: (locales, _) =>
          AppSettings.localeOf(AppSettings.languageForList(locales)),
      localizationsDelegates: localizationsDelegates,
      // The theme depends on the resolved language for its font.
      builder: (context, child) {
        final locale = Localizations.localeOf(context);
        final dark = switch (settings.themeMode) {
          ThemeMode.dark => true,
          ThemeMode.light => false,
          ThemeMode.system =>
            MediaQuery.platformBrightnessOf(context) == Brightness.dark,
        };
        return Theme(
          data: _theme(dark ? Brightness.dark : Brightness.light, locale),
          // A clear ring around what a remote or the keyboard chose.
          child: FocusRing(
            atStart: Platform.isAndroid && AndroidCore.isTv,
            child: Platform.isAndroid && AndroidCore.isTv
                ? Shortcuts(shortcuts: _tvArrows, child: child!)
                : child!,
          ),
        );
      },
      home: Shell(core: core, settings: settings, profiles: profiles),
    ),
  );
}

/// On a TV the remote's up and down leave a text field too. Flutter keeps
/// them inside a field for its cursor, and a remote has no other way out:
/// the settings' search and the sign-in's email field held it. Left and
/// right still move the cursor.
const _tvArrows = <ShortcutActivator, Intent>{
  SingleActivator(LogicalKeyboardKey.arrowUp): DirectionalFocusIntent(
    TraversalDirection.up,
    ignoreTextFields: false,
  ),
  SingleActivator(LogicalKeyboardKey.arrowDown): DirectionalFocusIntent(
    TraversalDirection.down,
    ignoreTextFields: false,
  ),
};

class Shell extends StatefulWidget {
  const Shell({
    super.key,
    required this.core,
    required this.settings,
    this.profiles,
  });

  final CoreController core;
  final AppSettings settings;
  final XrayProfileStore? profiles;

  @override
  State<Shell> createState() => _ShellState();
}

enum _Page { overview, servers, profiles, accounts, settings, logs, about }

class _ShellState extends State<Shell> {
  _Page _page = _Page.overview;

  /// The profiles store; an in-memory one when none was loaded (tests).
  late final XrayProfileStore _profiles = widget.profiles ?? XrayProfileStore();

  /// The settings section the home page opened (Connection), until another
  /// page is chosen.
  SettingsSection? _settingsOpening;

  @override
  void initState() {
    super.initState();
    AndroidCore.homeRequests.addListener(_openHome);
  }

  void _openHome() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() {
      _page = _Page.overview;
      _settingsOpening = null;
    });
  }

  @override
  void dispose() {
    AndroidCore.homeRequests.removeListener(_openHome);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.core,
    builder: (context, _) {
      final l = AppLocalizations.of(context);
      final core = widget.core;
      final status = core.status;
      final needsAttention = (core.accounts?.accounts ?? const [])
          .where((a) => a.enabled && a.needsSignIn)
          .length;
      if (widget.settings.firstRun && status != null) {
        return WelcomePage(core: core, settings: widget.settings);
      }
      final pages = [
        _Page.overview,
        _Page.servers,
        _Page.profiles,
        _Page.accounts,
        _Page.settings,
        _Page.logs,
        _Page.about,
      ];
      final page = pages.contains(_page) ? _page : _Page.overview;
      Widget accountsIcon(IconData icon) => Badge(
        isLabelVisible: needsAttention > 0,
        label: Text('$needsAttention'),
        child: Icon(icon),
      );
      // Each page's icons and name, for the side menu and the bottom bar.
      final items = [
        for (final page in pages)
          switch (page) {
            _Page.overview => (
              const Icon(Icons.dashboard_outlined),
              const Icon(Icons.dashboard_rounded),
              l.navOverview,
            ),
            _Page.servers => (
              const Icon(Icons.public_outlined),
              const Icon(Icons.public_rounded),
              l.navServers,
            ),
            _Page.profiles => (
              const Icon(Icons.list_alt_outlined),
              const Icon(Icons.list_alt_rounded),
              l.navProfiles,
            ),
            _Page.accounts => (
              accountsIcon(Icons.people_outline_rounded),
              accountsIcon(Icons.people_rounded),
              l.navAccounts,
            ),
            _Page.settings => (
              const Icon(Icons.settings_outlined),
              const Icon(Icons.settings_rounded),
              l.navSettings,
            ),
            _Page.logs => (
              const Icon(Icons.receipt_long_outlined),
              const Icon(Icons.receipt_long_rounded),
              l.navLogs,
            ),
            _Page.about => (
              const Icon(Icons.info_outline_rounded),
              const Icon(Icons.info_rounded),
              l.navAbout,
            ),
          },
      ];
      final content = Column(
        children: [
          if (core.unavailable != null && status != null) const _LostBanner(),
          Expanded(
            child: AnimatedSwitcher(
              duration: BgMotion.of(context, BgMotion.page),
              transitionBuilder: BgMotion.fadeRise,
              child: KeyedSubtree(
                key: ValueKey(status == null ? 'no-core' : page),
                child: status == null
                    ? _NoCore(core: core)
                    : switch (page) {
                        // Its cards open the pages beside it.
                        _Page.overview => OverviewPage(
                          core: core,
                          settings: widget.settings,
                          profiles: _profiles,
                          onOpenServers: () =>
                              setState(() => _page = _Page.servers),
                          onOpenProfiles: () =>
                              setState(() => _page = _Page.profiles),
                          onOpenAccounts: () =>
                              setState(() => _page = _Page.accounts),
                          onOpenConnection: () => setState(() {
                            _page = _Page.settings;
                            _settingsOpening = SettingsSection.connection;
                          }),
                          onOpenUpstreamProxy: () => setState(() {
                            _page = _Page.settings;
                            _settingsOpening = SettingsSection.upstreamProxy;
                          }),
                        ),
                        _Page.servers => ServersPage(
                          core: core,
                          settings: widget.settings,
                        ),
                        _Page.profiles => ProfilesPage(
                          core: core,
                          store: _profiles,
                        ),
                        _Page.accounts => AccountsPage(
                          core: core,
                          settings: widget.settings,
                          store: _profiles,
                          onOpenProfiles: () =>
                              setState(() => _page = _Page.profiles),
                        ),
                        _Page.settings => SettingsPage(
                          key: ValueKey(_settingsOpening),
                          core: core,
                          settings: widget.settings,
                          opening: _settingsOpening,
                          onOpenLogs: () => setState(() => _page = _Page.logs),
                        ),
                        _Page.logs => LogsPage(
                          core: core,
                          settings: widget.settings,
                        ),
                        _Page.about => AboutPage(core: core),
                      },
              ),
            ),
          ),
        ],
      );
      void select(int i) => setState(() {
        _page = pages[i];
        _settingsOpening = null;
      });
      // Android (a phone, or a tablet in either orientation) and a narrow
      // window: the phone layout, Home and Settings. The computer layout
      // offers computer-only choices, such as Windows' system proxy.
      final phoneLayout =
          Platform.isAndroid || MediaQuery.sizeOf(context).width < 640;
      // The sidebar's status capsule, worded as the home page's headline
      // (Connecting until a test confirms); disconnected and error read
      // red, busy and unknown gray.
      final xrayState = xrayEngineState(core, _profiles);
      final capsule = statusCapsuleOf(
        l,
        status,
        core.lastTest,
        phoneLayout: phoneLayout,
        xrayMode: _profiles.mode == EngineMode.xray,
        xrayOn: xrayState.on,
        xrayConnecting: xrayState.connecting,
      );
      final statusLabel = capsule.label;
      final statusKind = capsule.kind;
      if (phoneLayout) {
        return MobileShell(
          core: core,
          settings: widget.settings,
          profiles: _profiles,
          banner: core.unavailable != null && status != null
              ? const _LostBanner()
              : null,
          noCore: status == null ? _NoCore(core: core) : null,
        );
      }
      return Scaffold(
        body: AnnouncementOverlay(
          settings: widget.settings,
          onOpenUpdates: () => setState(() => _page = _Page.about),
          child: Row(
            children: [
              _DesktopRail(
                title: l.appTitle,
                statusLabel: statusLabel,
                statusKind: statusKind,
                items: items,
                selectedIndex: pages.indexOf(page),
                onDestinationSelected: select,
                traffic: status?.traffic,
              ),
              // A maximized window: the pages stay as wide as reads well; the
              // home page, centered by itself, keeps its colors to the edges.
              Expanded(
                child: page == _Page.overview || status == null
                    ? content
                    : Align(
                        alignment: Alignment.topCenter,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1000),
                          child: content,
                        ),
                      ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// The computer layout's narrow icon rail, in the BlueGateShop style:
/// logo and a status dot capsule on top, destinations as icon-over-label
/// pills (the selected one black with white contents on light, white
/// with black on dark), and a compact traffic card pinned at the
/// bottom. The destinations scroll in a short window rather than
/// running under the traffic card. Everything is directional, so it
/// mirrors in right-to-left languages.
class _DesktopRail extends StatelessWidget {
  const _DesktopRail({
    required this.title,
    required this.statusLabel,
    required this.statusKind,
    required this.items,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.traffic,
  });

  final String title;
  final String statusLabel;
  final BgStatusKind statusKind;

  /// Each destination's icon, selected icon, and label.
  final List<(Widget, Widget, String)> items;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Traffic? traffic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return DecoratedBox(
      key: const ValueKey('desktop-rail'),
      decoration: BoxDecoration(
        color: scheme.brightness == Brightness.dark
            ? BgColors.black
            : scheme.surfaceContainerLow,
        border: BorderDirectional(
          end: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: SizedBox(
        width: 92,
        child: SafeArea(
          left: !rtl,
          right: rtl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  BgSpacing.sm,
                  BgSpacing.lg,
                  BgSpacing.sm,
                  BgSpacing.md,
                ),
                child: Column(
                  children: [
                    Tooltip(message: title, child: const AppLogo(size: 40)),
                    const SizedBox(height: BgSpacing.md),
                    _RailStatusCapsule(label: statusLabel, kind: statusKind),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BgSpacing.sm,
                    vertical: BgSpacing.xs,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const SizedBox(height: BgSpacing.xs),
                        _RailItem(
                          icon: items[i].$1,
                          selectedIcon: items[i].$2,
                          label: items[i].$3,
                          selected: i == selectedIndex,
                          onTap: () => onDestinationSelected(i),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  BgSpacing.sm,
                  BgSpacing.sm,
                  BgSpacing.sm,
                  BgSpacing.md,
                ),
                child: _RailTraffic(traffic: traffic),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The rail's status: a dot in a pill, named for screen readers and on
/// hover, since the label itself does not fit the rail.
class _RailStatusCapsule extends StatelessWidget {
  const _RailStatusCapsule({required this.label, required this.kind});

  final String label;
  final BgStatusKind kind;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dot = switch (kind) {
      BgStatusKind.connected => BgColors.statusGreen,
      BgStatusKind.error => BgColors.statusRed,
      BgStatusKind.idle || BgStatusKind.busy => BgColors.gray500,
    };
    return Semantics(
      container: true,
      label: label,
      child: Tooltip(
        message: label,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            border: Border.all(color: scheme.outlineVariant),
            borderRadius: BorderRadius.circular(BgRadius.pill),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: BgMotion.of(context, BgMotion.fast),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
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

/// One rail destination: icon over a tiny label in a pill, focusable
/// and activatable from the keyboard or a remote, so the focus ring
/// lands on the whole pill.
class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Widget icon;
  final Widget selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    final labelStyle = theme.textTheme.labelLarge!.copyWith(
      fontSize: 11,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
      color: foreground,
    );
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: label,
      child: AnimatedContainer(
        duration: BgMotion.of(context, BgMotion.fast),
        decoration: ShapeDecoration(
          color: selected ? scheme.primary : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BgRadius.lg),
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BgRadius.lg),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(BgRadius.lg),
            hoverColor: selected
                ? Colors.transparent
                : scheme.surfaceContainerHigh,
            focusColor: scheme.primary.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconTheme(
                    data: IconThemeData(size: 23, color: foreground),
                    child: selected ? selectedIcon : icon,
                  ),
                  const SizedBox(height: 4),
                  AnimatedDefaultTextStyle(
                    duration: BgMotion.of(context, BgMotion.fast),
                    style: labelStyle,
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The rail footer's traffic: current speed and totals as compact
/// arrow figures in one neutral card.
class _RailTraffic extends StatelessWidget {
  const _RailTraffic({required this.traffic});

  final Traffic? traffic;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final t = traffic;
    final title = theme.textTheme.labelSmall?.copyWith(
      fontSize: 10,
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    Widget figure(IconData icon, String label, String text, Color color) =>
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 11, color: color),
                const SizedBox(width: 2),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: title,
                  ),
                ),
              ],
            ),
            Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        );
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: BgSpacing.xs,
        vertical: BgSpacing.sm,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.brightness == Brightness.dark
            ? BgColors.darkCard
            : BgColors.white,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(BgRadius.lg),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l.liveTraffic,
            style: title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          figure(
            Icons.arrow_downward_rounded,
            l.usageDown,
            formatRate(t?.downRate ?? 0),
            theme.colorScheme.onSurface,
          ),
          figure(
            Icons.arrow_upward_rounded,
            l.usageUp,
            formatRate(t?.upRate ?? 0),
            theme.colorScheme.onSurfaceVariant,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 6),
            child: Divider(height: 1),
          ),
          Text(
            l.totalTraffic,
            style: title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          figure(
            Icons.arrow_downward_rounded,
            l.usageDown,
            formatBytes(t?.down ?? 0),
            theme.colorScheme.onSurface,
          ),
          figure(
            Icons.arrow_upward_rounded,
            l.usageUp,
            formatBytes(t?.up ?? 0),
            theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}

class _LostBanner extends StatelessWidget {
  const _LostBanner();

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: StatusColors.bad.withValues(alpha: 0.14),
    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 10),
    child: Row(
      children: [
        const Icon(Icons.link_off_rounded, size: 18, color: StatusColors.bad),
        const SizedBox(width: 10),
        Expanded(child: Text(AppLocalizations.of(context).coreLost)),
      ],
    ),
  );
}

class _NoCore extends StatelessWidget {
  const _NoCore({required this.core});

  final CoreController core;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final problem = core.unavailable;
    final portTaken =
        problem != null &&
        (problem.problem == CoreProblem.portInUse ||
            problem.problem == CoreProblem.refused);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (problem == null || problem.problem == CoreProblem.starting) ...[
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(l.startingCore, style: theme.textTheme.titleMedium),
            ] else ...[
              Icon(
                Icons.power_off_rounded,
                size: 48,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 16),
              Text(l.cantReachCore, style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                describeProblem(l, problem),
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  if (portTaken && core.moveStoppedCore != null)
                    FilledButton.icon(
                      onPressed: () async {
                        final port = await showPortDialog(
                          context,
                          taken: problem.detail,
                        );
                        if (port != null && context.mounted) {
                          await runShowingErrors(
                            context,
                            () => core.setAppPort(port),
                          );
                        }
                      },
                      icon: const Icon(Icons.settings_ethernet_rounded),
                      label: Text(l.changePort),
                    ),
                  FilledButton.tonalIcon(
                    onPressed: core.retry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(l.retry),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
