import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../app_settings.dart';
import '../core/android_core.dart';
import '../core/core_controller.dart';
import '../core/engine_actions.dart';
import '../core/xray_profiles.dart';
import '../l10n/app_localizations.dart';
import 'about_page.dart';
import 'format.dart';
import 'announcement_panel.dart';
import 'accounts_page.dart';
import 'design.dart';
import 'logs_page.dart';
import 'overview_page.dart';
import 'profiles_page.dart';
import 'reset_settings.dart';
import 'servers_page.dart';
import 'settings_page.dart';
import 'widgets.dart';

/// The phone layout: two tabs, Home and Settings, as phone apps have. The
/// rest (accounts, servers, each group of settings, logs, about) opens as a
/// page of its own with the system's back button.
class MobileShell extends StatefulWidget {
  const MobileShell({
    super.key,
    required this.core,
    required this.settings,
    required this.profiles,
    required this.banner,
    this.noCore,
  });

  final CoreController core;
  final AppSettings settings;
  final XrayProfileStore profiles;

  /// Shown above the page when the core stopped answering.
  final Widget? banner;

  /// Shown in place of the pages until the core first answers.
  final Widget? noCore;

  @override
  State<MobileShell> createState() => _MobileShellState();
}

class _MobileShellState extends State<MobileShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    AndroidCore.homeRequests.addListener(_openHome);
  }

  void _openHome() => setState(() => _tab = 0);

  @override
  void dispose() {
    AndroidCore.homeRequests.removeListener(_openHome);
    super.dispose();
  }

  /// Opens [page] under a top bar named [title]; it follows the core.
  void _push(String title, Widget Function() page) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => ListenableBuilder(
          listenable: widget.core,
          builder: (context, _) => Scaffold(
            appBar: AppBar(
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AppLogo(size: 26),
                  const SizedBox(width: BgSpacing.sm),
                  Flexible(child: Text(title, overflow: TextOverflow.ellipsis)),
                ],
              ),
            ),
            body: SafeArea(
              top: false,
              child: OwnTopBar(child: _readable(page())),
            ),
          ),
        ),
      ),
    );
  }

  /// [page] no wider than a line can be read on a tablet; the home page
  /// keeps the whole width for its colors and limits its own content.
  static Widget _readable(Widget page) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 720),
      child: page,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final core = widget.core;
    final settings = widget.settings;
    void openServers() =>
        _push(l.navServers, () => ServersPage(core: core, settings: settings));
    void openProfiles() => _push(
      l.navProfiles,
      () => ProfilesPage(core: core, store: widget.profiles),
    );
    void openAccounts() => _push(
      l.navAccounts,
      () => AccountsPage(
        core: core,
        settings: settings,
        store: widget.profiles,
        onOpenProfiles: openProfiles,
      ),
    );
    void openConnection() => _push(
      l.sectionConnection,
      () => SettingsPage(
        core: core,
        settings: settings,
        section: SettingsSection.connection,
      ),
    );
    void openUpstreamProxy() => _push(
      l.upstreamProxy,
      () => SettingsPage(
        core: core,
        settings: settings,
        section: SettingsSection.upstreamProxy,
      ),
    );
    final page =
        widget.noCore ??
        (_tab == 0
            ? OverviewPage(
                core: core,
                settings: settings,
                profiles: widget.profiles,
                onOpenServers: openServers,
                onOpenProfiles: openProfiles,
                onOpenAccounts: openAccounts,
                onOpenConnection: openConnection,
                onOpenUpstreamProxy: openUpstreamProxy,
                phone: true,
              )
            : _readable(
                _SettingsList(
                  onOpenServers: openServers,
                  onOpenProfiles: openProfiles,
                  onOpenAccounts: openAccounts,
                  push: _push,
                  core: core,
                  settings: settings,
                  profiles: widget.profiles,
                ),
              ));
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(() => _tab = 0);
      },
      child: Scaffold(
        body: SafeArea(
          // The home page's hero reaches under the status bar.
          top: _tab != 0 || widget.noCore != null || widget.banner != null,
          child: AnnouncementOverlay(
            settings: settings,
            onOpenUpdates: () =>
                _push(l.checkUpdates, () => AboutPage(core: core)),
            child: Column(
              children: [
                ?widget.banner,
                Expanded(
                  child: AnimatedSwitcher(
                    duration: BgMotion.of(context, BgMotion.page),
                    transitionBuilder: BgMotion.fadeRise,
                    child: KeyedSubtree(
                      key: ValueKey(widget.noCore != null ? 'no-core' : _tab),
                      child: page,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        bottomNavigationBar: _themed(
          context,
          // The dark home page has its own night colors.
          home:
              _tab == 0 &&
              widget.noCore == null &&
              Theme.of(context).brightness == Brightness.dark,
          child: _FloatingNav(
            tab: _tab,
            onTab: (i) => setState(() => _tab = i),
            onOpenProfiles: openProfiles,
            onOpenServers: openServers,
          ),
        ),
      ),
    );
  }

  /// The home page's midnight theme around [child] while home shows.
  Widget _themed(
    BuildContext context, {
    required bool home,
    required Widget child,
  }) => home
      ? Theme(data: midnightTheme(Theme.of(context)), child: child)
      : child;
}

/// The Settings tab: what the app manages, the groups of settings, and the
/// app's own pages.
class _SettingsList extends StatefulWidget {
  const _SettingsList({
    required this.onOpenServers,
    required this.onOpenProfiles,
    required this.onOpenAccounts,
    required this.push,
    required this.core,
    required this.settings,
    required this.profiles,
  });

  final XrayProfileStore profiles;
  final VoidCallback onOpenServers;
  final VoidCallback onOpenProfiles;
  final VoidCallback onOpenAccounts;
  final void Function(String title, Widget Function() page) push;
  final CoreController core;
  final AppSettings settings;

  @override
  State<_SettingsList> createState() => _SettingsListState();
}

class _SettingsListState extends State<_SettingsList> {
  /// What was typed, folded for matching; empty shows the whole list.
  String _query = '';
  final _search = TextEditingController();

  /// On a TV the remote passes the search by: the field opens the keyboard
  /// as soon as it has the focus, and the keyboard then holds the remote.
  /// Its search icon, a button there, opens it.
  final _searchFocus = FocusNode(
    skipTraversal: Platform.isAndroid && AndroidCore.isTv,
  );

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final core = widget.core;
    final settings = widget.settings;
    final push = widget.push;
    final onOpenServers = widget.onOpenServers;
    final onOpenProfiles = widget.onOpenProfiles;
    final onOpenAccounts = widget.onOpenAccounts;
    bool matches(String name) =>
        _query.isEmpty || foldForSearch(name).contains(_query);
    // A group keeps only the rows whose name matches, and goes away itself
    // when none of them does.
    Widget? group(String title, List<(String, Widget)> tiles) {
      final kept = [
        for (final (name, tile) in tiles)
          if (matches(name)) tile,
      ];
      return kept.isEmpty ? null : SettingsGroup(title: title, tiles: kept);
    }

    Widget tile(IconData icon, String title, VoidCallback onTap) => ListTile(
      leading: BgIconTile(icon),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      // Mirrors itself in right-to-left languages.
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
      onTap: onTap,
    );
    void open(SettingsSection section, String name) => push(
      name,
      () => SettingsPage(core: core, settings: settings, section: section),
    );
    (String, Widget) section(
      SettingsSection section,
      IconData icon,
      String name,
    ) => (name, tile(icon, name, () => open(section, name)));
    (String, Widget) row(IconData icon, String name, VoidCallback onTap) =>
        (name, tile(icon, name, onTap));
    // The sections this list opens: TUN is not among them, and the app's
    // port and web dashboard are a computer's.
    final offered = {
      SettingsSection.general,
      SettingsSection.connection,
      SettingsSection.routing,
      SettingsSection.dns,
      SettingsSection.usage,
      SettingsSection.warp,
      SettingsSection.relay,
      SettingsSection.fragment,
      SettingsSection.upstreamProxy,
      if (!Platform.isAndroid) SettingsSection.advanced,
    };
    // The sections' own settings, when something was typed: each one under
    // the section that holds it, so one tap opens it.
    final hits = _query.isEmpty
        ? const <(SettingsSection, String)>[]
        : [
            for (final entry in settingsIndex(l))
              if (foldForSearch(entry.$2).contains(_query) &&
                  offered.contains(entry.$1) &&
                  settingOnThisPlatform(l, entry.$2))
                entry,
          ];
    final groups = [
      ?group(l.sectionGeneral, [
        // Language and theme first, what someone looks for before anything
        // else, with which country and account; then how the traffic goes,
        // what helps when Mozilla is blocked, and the app itself.
        section(SettingsSection.general, Icons.tune_rounded, l.sectionGeneral),
        row(Icons.public_rounded, l.navServers, onOpenServers),
        row(Icons.list_alt_rounded, l.navProfiles, onOpenProfiles),
        row(Icons.people_outline_rounded, l.navAccounts, onOpenAccounts),
      ]),
      ?group(l.groupNetwork, [
        section(
          SettingsSection.connection,
          Icons.vpn_lock_outlined,
          l.sectionConnection,
        ),
        section(
          SettingsSection.routing,
          Icons.alt_route_rounded,
          l.sectionRouting,
        ),
        section(SettingsSection.dns, Icons.dns_rounded, l.sectionDns),
      ]),
      ?group(l.sectionBypass, [
        section(SettingsSection.warp, Icons.cloud_outlined, l.warp),
        section(SettingsSection.relay, Icons.cloud_sync_outlined, l.apiRelay),
        section(
          SettingsSection.fragment,
          Icons.content_cut_rounded,
          l.tlsFragment,
        ),
        section(
          SettingsSection.upstreamProxy,
          Icons.lan_outlined,
          l.upstreamProxy,
        ),
      ]),
      ?group(l.groupApp, [
        section(SettingsSection.usage, Icons.data_usage_rounded, l.dataUsage),
        row(
          Icons.receipt_long_outlined,
          l.navLogs,
          () => push(l.navLogs, () => LogsPage(core: core)),
        ),
        row(
          Icons.info_outline_rounded,
          l.navAbout,
          () => push(l.navAbout, () => AboutPage(core: core)),
        ),
        // The app's port and the web dashboard: computers only (a narrow
        // window shows this layout too); last of all.
        if (!Platform.isAndroid)
          section(
            SettingsSection.advanced,
            Icons.build_outlined,
            l.sectionAdvanced,
          ),
        // The way back for someone whose changes broke the connection.
        (l.resetSettings, ResetSettingsTile(core: core)),
      ]),
    ];
    return ListView(
      padding: pagePadding(context),
      children: [
        // The shell header: title and the connection status capsule.
        Row(
          children: [
            const AppLogo(size: 30),
            const SizedBox(width: BgSpacing.md),
            Expanded(child: PageTitle(l.settingsTitle)),
            if (core.status case final status?)
              Builder(
                builder: (context) {
                  final xrayState = xrayEngineState(core, widget.profiles);
                  final capsule = statusCapsuleOf(
                    l,
                    status,
                    core.lastTest,
                    phoneLayout: true,
                    xrayMode: widget.profiles.mode == EngineMode.xray,
                    xrayOn: xrayState.on,
                    xrayConnecting: xrayState.connecting,
                  );
                  return BgStatusCapsule(
                    label: capsule.label,
                    kind: capsule.kind,
                  );
                },
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: TextField(
            controller: _search,
            focusNode: _searchFocus,
            onChanged: (v) => setState(() => _query = foldForSearch(v)),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              isDense: true,
              hintText: l.search,
              prefixIcon: _searchFocus.skipTraversal
                  ? IconButton(
                      tooltip: l.search,
                      icon: const Icon(Icons.search_rounded),
                      onPressed: _searchFocus.requestFocus,
                    )
                  : const Icon(Icons.search_rounded),
              suffixIcon: _search.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .deleteButtonTooltip,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => setState(() {
                        _search.clear();
                        _query = '';
                      }),
                    ),
            ),
          ),
        ),
        if (groups.isEmpty && hits.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 32),
            child: Text(
              l.settingsNoMatch,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ...groups,
        if (hits.isNotEmpty)
          SettingsGroup(
            title: l.settingsTitle,
            tiles: [
              for (final (section, name) in hits)
                ListTile(
                  leading: const BgIconTile(Icons.tune_rounded),
                  title: Text(
                    name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    settingsSectionName(l, section),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right_rounded,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  onTap: () => open(section, settingsSectionName(l, section)),
                ),
            ],
          ),
      ],
    );
  }
}

/// The phone layout's floating capsule navigation, detached from the
/// screen edges in the BlueGateShop style: Home and Settings are tabs,
/// Profiles and Servers open as pages. The selected tab is a black
/// pill (white on dark); everything else stays neutral.
class _FloatingNav extends StatelessWidget {
  const _FloatingNav({
    required this.tab,
    required this.onTab,
    required this.onOpenProfiles,
    required this.onOpenServers,
  });

  final int tab;
  final ValueChanged<int> onTab;
  final VoidCallback onOpenProfiles;
  final VoidCallback onOpenServers;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          BgSpacing.lg,
          BgSpacing.sm,
          BgSpacing.lg,
          BgSpacing.md,
        ),
        child: DecoratedBox(
          key: const ValueKey('mobile-nav'),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            border: Border.all(color: scheme.outlineVariant),
            borderRadius: BorderRadius.circular(BgRadius.pill),
          ),
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                _FloatingNavItem(
                  icon: Icons.home_outlined,
                  selectedIcon: Icons.home_rounded,
                  label: l.navHome,
                  selected: tab == 0,
                  onTap: () => onTab(0),
                ),
                _FloatingNavItem(
                  icon: Icons.list_alt_outlined,
                  selectedIcon: Icons.list_alt_rounded,
                  label: l.navProfiles,
                  selected: false,
                  onTap: onOpenProfiles,
                ),
                _FloatingNavItem(
                  icon: Icons.public_outlined,
                  selectedIcon: Icons.public_rounded,
                  label: l.navServers,
                  selected: false,
                  onTap: onOpenServers,
                ),
                _FloatingNavItem(
                  icon: Icons.settings_outlined,
                  selectedIcon: Icons.settings_rounded,
                  label: l.navSettings,
                  selected: tab == 1,
                  onTap: () => onTab(1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FloatingNavItem extends StatelessWidget {
  const _FloatingNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final foreground = selected ? scheme.onPrimary : scheme.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        container: true,
        button: true,
        selected: selected,
        label: label,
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
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      selected ? selectedIcon : icon,
                      size: 22,
                      color: foreground,
                    ),
                    const SizedBox(height: 3),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 11,
                        fontWeight: selected
                            ? FontWeight.w700
                            : FontWeight.w600,
                        color: foreground,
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
