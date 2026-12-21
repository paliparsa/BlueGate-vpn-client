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
import 'psiphon_page.dart';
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

enum _Page {
  overview,
  servers,
  profiles,
  psiphon,
  accounts,
  settings,
  logs,
  about,
}

class _ShellState extends State<Shell> {
  _Page _page = _Page.overview;

  /// The profiles store; an in-memory one when none was loaded (tests).
  late final XrayProfileStore _profiles = widget.profiles ?? XrayProfileStore();

  /// The one shared Psiphon state, passed to mobile, desktop,
  /// overview and the Psiphon settings page.
  late final PsiphonController _psiphon = PsiphonController(
    core: widget.core,
    store: _profiles,
  );

  /// The settings section the home page opened (Connection), until another
  /// page is chosen.
  SettingsSection? _settingsOpening;

  @override
  void initState() {
    super.initState();
    AndroidCore.homeRequests.addListener(_openHome);
    AndroidCore.shortcutActions.addListener(_shortcutAction);
  }

  /// A shortcut confirmation is already on screen: further
  /// shortcut intents are dropped, not queued behind it.
  bool _shortcutConfirming = false;

  /// An Android app-shortcut tap (connect/disconnect/test), run
  /// through the same engine paths as the power button. The
  /// activity is exported, so another app can forge the shortcut
  /// extra: nothing runs until the user confirms in the app
  /// (security package 5). A real launcher shortcut costs one
  /// extra tap; a forged one can do nothing on its own.
  Future<void> _shortcutAction() async {
    final action = AndroidCore.shortcutActions.value;
    if (action == null) return;
    AndroidCore.shortcutActions.value = null;
    if (_shortcutConfirming) return;
    final l = AppLocalizations.of(context);
    final label = switch (action) {
      'connect' => l.psiphonConnect,
      'disconnect' => l.psiphonDisconnect,
      'test' => l.testAllProfiles,
      _ => null,
    };
    if (label == null) return;
    _shortcutConfirming = true;
    final bool? confirmed;
    try {
      confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('$label?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(label),
            ),
          ],
        ),
      );
    } finally {
      _shortcutConfirming = false;
    }
    if (confirmed != true || !mounted) return;
    switch (action) {
      case 'connect':
        _runShortcut(() async {
          // Like the home power button: reconcile the Psiphon
          // catalog selection before connecting onto it.
          if (_profiles.mode == EngineMode.aether) {
            connectionPhase(widget.core, _profiles);
            if (!connectionMachine.desiredOn) {
              final failure = await _psiphon.prepareConnect(
                AppLocalizations.of(context),
              );
              if (failure != null) {
                if (mounted) showError(context, failure);
                return;
              }
            }
          }
          await setEngineOn(widget.core, _profiles, true);
        });
      case 'disconnect':
        _runShortcut(() => setEngineOn(widget.core, _profiles, false));
      case 'test':
        _runShortcut(() => testAllProfiles(widget.core, _profiles));
    }
  }

  void _runShortcut(Future<void> Function() action) {
    runShowingErrors(context, action);
  }

  void _toggleConnection() {
    _runShortcut(() async {
      if (_profiles.mode == EngineMode.aether) {
        connectionPhase(widget.core, _profiles);
        if (!connectionMachine.desiredOn) {
          final failure = await _psiphon.prepareConnect(
            AppLocalizations.of(context),
          );
          if (failure != null) {
            if (mounted) showError(context, failure);
            return;
          }
        }
      }
      await toggleEngine(widget.core, _profiles);
    });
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
    AndroidCore.shortcutActions.removeListener(_shortcutAction);
    _psiphon.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    // Desktop shortcuts (package 9): toggle the connection, test all.
    bindings: {
      const SingleActivator(
        LogicalKeyboardKey.keyO,
        control: true,
        shift: true,
      ): _toggleConnection,
      const SingleActivator(
        LogicalKeyboardKey.keyT,
        control: true,
        shift: true,
      ): () =>
          _runShortcut(() => testAllProfiles(widget.core, _profiles)),
    },
    child: Focus(
      autofocus: true,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          widget.core,
          _profiles,
          connectionMachine,
        ]),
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
          // No forced sign-in gate (v1.37): the app opens, gated
          // areas stay locked, and home shows the sign-in banner.
          // No Psiphon destination: it is a home capsule with
          // country/settings boxes; _Page.psiphon stays as the
          // hidden internal settings page the settings box opens.
          final pages = [
            _Page.overview,
            _Page.servers,
            _Page.profiles,
            _Page.accounts,
            _Page.settings,
            _Page.logs,
            _Page.about,
          ];
          // _page may be the hidden Psiphon settings page, which is
          // deliberately not a sidebar destination in [pages].
          final page = _page;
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
                _Page.psiphon => (
                  const Icon(Icons.shield_outlined),
                  const Icon(Icons.shield_rounded),
                  l.navPsiphon,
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
              if (core.unavailable != null && status != null)
                const _LostBanner(),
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
                              psiphon: _psiphon,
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
                                _settingsOpening =
                                    SettingsSection.upstreamProxy;
                              }),
                              onOpenPsiphonSettings: () =>
                                  setState(() => _page = _Page.psiphon),
                            ),
                            _Page.servers => ServersPage(
                              core: core,
                              settings: widget.settings,
                              store: _profiles,
                            ),
                            _Page.profiles => ProfilesPage(
                              core: core,
                              store: _profiles,
                            ),
                            _Page.psiphon => PsiphonPage(
                              core: core,
                              store: _profiles,
                              controller: _psiphon,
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
                              onOpenLogs: () =>
                                  setState(() => _page = _Page.logs),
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
            xrayMode: _profiles.mode != EngineMode.mozilla,
            xrayOn: xrayState.on,
            xrayConnecting: xrayState.connecting,
            xrayDisconnecting: xrayState.disconnecting,
          );
          final statusLabel = capsule.label;
          final statusKind = capsule.kind;
          if (phoneLayout) {
            return MobileShell(
              core: core,
              settings: widget.settings,
              profiles: _profiles,
              psiphon: _psiphon,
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
                  _DesktopSidebar(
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
      ),
    ),
  );
}

/// The computer layout's sidebar, in the BlueGateShop style: logo and
/// name over a status capsule, destinations as pill rows (the selected
/// one black with white contents on light, white with black on dark),
/// and the traffic card pinned at the bottom. The destinations scroll
/// in a short window rather than running under the traffic card.
/// Everything is directional, so it mirrors in right-to-left languages.
class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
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
      key: const ValueKey('desktop-sidebar'),
      decoration: BoxDecoration(
        color: scheme.brightness == Brightness.dark
            ? BgColors.black
            : scheme.surfaceContainerLow,
        border: BorderDirectional(
          end: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: SizedBox(
        width: 232,
        child: SafeArea(
          left: !rtl,
          right: rtl,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  BgSpacing.xl,
                  BgSpacing.xl,
                  BgSpacing.lg,
                  BgSpacing.lg,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const AppLogo(size: 36),
                        const SizedBox(width: BgSpacing.md),
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: BgSpacing.md),
                    BgStatusCapsule(label: statusLabel, kind: statusKind),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: BgSpacing.xl),
                child: Divider(height: 1),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    BgSpacing.md,
                    BgSpacing.md,
                    BgSpacing.md,
                    BgSpacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const SizedBox(height: BgSpacing.xs),
                        _SidebarItem(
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
                padding: const EdgeInsetsDirectional.fromSTEB(
                  BgSpacing.md,
                  BgSpacing.sm,
                  BgSpacing.md,
                  BgSpacing.lg,
                ),
                child: _TrafficPanel(traffic: traffic),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One sidebar destination: a pill row, focusable and activatable from
/// the keyboard or a remote like the rail destination it replaces, so
/// the focus ring lands on the whole pill.
class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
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
      fontSize: 15.5,
      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
      color: foreground,
    );
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: BgMotion.of(context, BgMotion.fast),
        decoration: ShapeDecoration(
          color: selected ? scheme.primary : Colors.transparent,
          shape: const StadiumBorder(),
        ),
        child: Material(
          type: MaterialType.transparency,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            customBorder: const StadiumBorder(),
            hoverColor: selected
                ? Colors.transparent
                : scheme.surfaceContainerHigh,
            focusColor: scheme.primary.withValues(alpha: 0.08),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  BgSpacing.lg,
                  10,
                  14,
                  10,
                ),
                child: Row(
                  children: [
                    IconTheme(
                      data: IconThemeData(size: 24, color: foreground),
                      child: selected ? selectedIcon : icon,
                    ),
                    const SizedBox(width: BgSpacing.md),
                    Expanded(
                      child: AnimatedDefaultTextStyle(
                        duration: BgMotion.of(context, BgMotion.fast),
                        style: labelStyle,
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The sidebar's traffic, in one neutral card: the speed now, over a
/// line of the last minute's, then the total since the core started;
/// download in the strong neutral, upload in the muted one, each named
/// with its arrow.
class _TrafficPanel extends StatefulWidget {
  const _TrafficPanel({required this.traffic});

  final Traffic? traffic;

  @override
  State<_TrafficPanel> createState() => _TrafficPanelState();
}

class _TrafficPanelState extends State<_TrafficPanel> {
  /// The speeds kept for the line, oldest first: about a minute at the
  /// status's pace.
  static const samples = 30;

  final _down = <int>[];
  final _up = <int>[];

  @override
  void initState() {
    super.initState();
    _note(widget.traffic);
  }

  @override
  void didUpdateWidget(_TrafficPanel old) {
    super.didUpdateWidget(old);
    // A new status brings new figures; a rebuild for anything else does not.
    if (!identical(old.traffic, widget.traffic)) _note(widget.traffic);
  }

  void _note(Traffic? t) {
    if (t == null) return;
    _down.add(t.downRate);
    _up.add(t.upRate);
    if (_down.length > samples) {
      _down.removeAt(0);
      _up.removeAt(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final t = widget.traffic;
    // Download is the strong neutral, upload the muted one; the arrows
    // and labels tell them apart, not hue.
    final down = theme.colorScheme.onSurface;
    final up = theme.colorScheme.onSurfaceVariant;
    final title = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w600,
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(
        BgSpacing.lg,
        BgSpacing.md,
        BgSpacing.lg,
        BgSpacing.lg,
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.liveTraffic, style: title),
          const SizedBox(height: 8),
          SizedBox(
            height: 32,
            width: double.infinity,
            child: CustomPaint(
              painter: _SpeedLine(
                down: List.of(_down),
                up: List.of(_up),
                samples: samples,
                downColor: down,
                upColor: up,
                baseline: theme.colorScheme.outlineVariant.withValues(
                  alpha: 0.6,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          _TrafficFigure(
            icon: Icons.arrow_downward_rounded,
            label: l.usageDown,
            color: down,
            text: formatRate(t?.downRate ?? 0),
          ),
          const SizedBox(height: 4),
          _TrafficFigure(
            icon: Icons.arrow_upward_rounded,
            label: l.usageUp,
            color: up,
            text: formatRate(t?.upRate ?? 0),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Divider(height: 1),
          ),
          Text(l.totalTraffic, style: title),
          const SizedBox(height: 6),
          _TrafficFigure(
            icon: Icons.arrow_downward_rounded,
            label: l.usageDown,
            color: down,
            text: formatBytes(t?.down ?? 0),
          ),
          const SizedBox(height: 4),
          _TrafficFigure(
            icon: Icons.arrow_upward_rounded,
            label: l.usageUp,
            color: up,
            text: formatBytes(t?.up ?? 0),
          ),
        ],
      ),
    );
  }
}

/// A figure under its name, download or upload, with its arrow in the
/// neutral tone of its line in the chart.
class _TrafficFigure extends StatelessWidget {
  const _TrafficFigure({
    required this.icon,
    required this.label,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final String label;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 6),
        // The figure always shows whole; a long name gives way.
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

/// The last minute's speeds: download as a soft filled curve, upload as a
/// thin line over it, newest on the right, both on one scale.
class _SpeedLine extends CustomPainter {
  _SpeedLine({
    required this.down,
    required this.up,
    required this.samples,
    required this.downColor,
    required this.upColor,
    required this.baseline,
  });

  final List<int> down;
  final List<int> up;
  final int samples;
  final Color downColor;
  final Color upColor;
  final Color baseline;

  @override
  void paint(Canvas canvas, Size size) {
    final floor = size.height - 0.5;
    canvas.drawLine(
      Offset(0, floor),
      Offset(size.width, floor),
      Paint()
        ..color = baseline
        ..strokeWidth = 1,
    );
    var top = 0;
    for (final v in [...down, ...up]) {
      if (v > top) top = v;
    }
    if (down.length < 2 || top == 0) return;
    final step = size.width / (samples - 1);
    List<Offset> points(List<int> values) => [
      for (var i = 0; i < values.length; i++)
        Offset(
          size.width - step * (values.length - 1 - i),
          floor - (size.height - 3) * values[i] / top,
        ),
    ];
    // Through the midpoints, so the line bends rather than breaks.
    Path curve(List<Offset> pts) {
      final path = Path()..moveTo(pts.first.dx, pts.first.dy);
      for (var i = 1; i < pts.length; i++) {
        final mid = (pts[i - 1] + pts[i]) / 2;
        path.quadraticBezierTo(pts[i - 1].dx, pts[i - 1].dy, mid.dx, mid.dy);
      }
      return path..lineTo(pts.last.dx, pts.last.dy);
    }

    final downPts = points(down);
    final downLine = curve(downPts);
    final area = Path.from(downLine)
      ..lineTo(downPts.last.dx, floor)
      ..lineTo(downPts.first.dx, floor)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            downColor.withValues(alpha: 0.25),
            downColor.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      downLine,
      stroke
        ..color = downColor
        ..strokeWidth = 1.6,
    );
    canvas.drawPath(
      curve(points(up)),
      stroke
        ..color = upColor.withValues(alpha: 0.85)
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(_SpeedLine old) =>
      old.downColor != downColor ||
      old.upColor != upColor ||
      old.baseline != baseline ||
      !_same(old.down, down) ||
      !_same(old.up, up);

  static bool _same(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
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
