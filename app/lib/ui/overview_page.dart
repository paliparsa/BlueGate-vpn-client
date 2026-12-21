import 'dart:io';
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app_settings.dart';
import '../core/android_core.dart';
import '../core/core_controller.dart';
import '../core/engine_actions.dart';
import '../core/license.dart';
import '../core/xray_profiles.dart';
import '../core/updates.dart';
import '../core/models.dart';
import '../core/ports.dart';
import '../l10n/app_localizations.dart';
import '../platform.dart';
import 'browser_signin.dart';
import 'bypass_apps_page.dart';
import 'connection_mode.dart';
import 'design.dart';
import 'entitlement_gate.dart';
import 'format.dart';
import 'port_dialog.dart';
import 'psiphon_page.dart';
import 'widgets.dart';

/// The home page: the switch, the state, where the traffic goes, and the
/// data used; the phone's (_PhoneHome) and the computer's (_DesktopHome)
/// share the look, not the logic. Developer mode adds the details.
class OverviewPage extends StatelessWidget {
  const OverviewPage({
    super.key,
    required this.core,
    required this.settings,
    required this.profiles,
    required this.psiphon,
    this.onOpenServers,
    this.onOpenProfiles,
    this.onOpenAccounts,
    this.onOpenConnection,
    this.onOpenUpstreamProxy,
    this.onOpenPsiphonSettings,
    this.phone = false,
  });

  final CoreController core;
  final AppSettings settings;
  final XrayProfileStore profiles;

  /// The shell's one shared Psiphon state (home capsule and boxes).
  final PsiphonController psiphon;

  /// The phone layout: the hero switch and the data (_PhoneHome).
  final bool phone;

  /// Opens the server list and the accounts from the home page's cards (a
  /// page on the phone, a tab on the computer).
  final VoidCallback? onOpenServers;
  final VoidCallback? onOpenProfiles;
  final VoidCallback? onOpenAccounts;

  /// Opens the connection settings, when Mozilla's servers are blocked.
  final VoidCallback? onOpenConnection;
  final VoidCallback? onOpenUpstreamProxy;

  /// Opens the Psiphon settings (a hidden internal page on the
  /// computer); without it, a pushed page.
  final VoidCallback? onOpenPsiphonSettings;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([profiles, psiphon]),
    builder: (context, _) => _build(context),
  );

  Widget _build(BuildContext context) {
    final status = core.status!;
    final showIp = settings.showPublicIp;
    if (phone) {
      return _PhoneHome(
        core: core,
        status: status,
        showIp: showIp,
        settings: settings,
        profiles: profiles,
        psiphon: psiphon,
        onOpenServers: onOpenServers,
        onOpenProfiles: onOpenProfiles,
        onOpenAccounts: onOpenAccounts,
        onOpenConnection: onOpenConnection,
        onOpenUpstreamProxy: onOpenUpstreamProxy,
        onOpenPsiphonSettings: onOpenPsiphonSettings,
      );
    }
    return _DesktopHome(
      core: core,
      status: status,
      showIp: showIp,
      settings: settings,
      profiles: profiles,
      psiphon: psiphon,
      onOpenServers: onOpenServers,
      onOpenProfiles: onOpenProfiles,
      onOpenAccounts: onOpenAccounts,
      onOpenConnection: onOpenConnection,
      onOpenUpstreamProxy: onOpenUpstreamProxy,
      onOpenPsiphonSettings: onOpenPsiphonSettings,
    );
  }
}

/// Opens the connection settings under "Mozilla's servers are blocked":
/// HTTP/2, HTTP/3, or HTTP/1.1, one of which a network may let through.
class _ConnectionSettingsButton extends StatelessWidget {
  const _ConnectionSettingsButton({required this.onPressed, this.label});

  final VoidCallback onPressed;

  /// The button's text; "Connection settings" without it.
  final String? label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Center(
      child: TextButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.tune_rounded, size: 18),
        label: Text(label ?? AppLocalizations.of(context).connectionSettings),
      ),
    ),
  );
}

/// Under "This location isn't available for your account": switches to
/// Mozilla's recommended location (an empty `proxy.country`).
class _RecommendedLocationButton extends StatelessWidget {
  const _RecommendedLocationButton({required this.core});

  final CoreController core;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Center(
      child: TextButton.icon(
        onPressed: () => runShowingErrors(context, () => core.setLocation('')),
        icon: const Icon(Icons.public_rounded, size: 18),
        label: Text(AppLocalizations.of(context).useRecommendedLocation),
      ),
    ),
  );
}

/// A warning box when another program (another VPN or proxy) replaced the
/// system proxy the core set, so applications no longer use the VPN; the
/// button takes it back. The core never does that by itself.
class _SystemProxyTakenNote extends StatelessWidget {
  const _SystemProxyTakenNote({required this.core, required this.by});

  final CoreController core;

  /// What the system proxy points at now; empty when it was turned off.
  final String by;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ProblemBox(
            text: by.isEmpty
                ? l.systemProxyTakenOff
                : l.systemProxyTakenBy(ltr(by)),
            color: StatusColors.busy,
            icon: Icons.warning_amber_rounded,
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: () =>
                runShowingErrors(context, () => core.setSystemProxy('set')),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: Text(l.setSystemProxyAgain),
          ),
        ],
      ),
    );
  }
}

/// A warning box when the public IP is in another country than the chosen
/// one: a hint, not an error; the connection works.
class _ExitMismatchNote extends StatelessWidget {
  const _ExitMismatchNote({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: _ProblemBox(
      text: text,
      color: StatusColors.busy,
      icon: Icons.warning_amber_rounded,
    ),
  );
}

/// The widest a [_ProblemBox] grows.
const _problemBoxWidth = 460.0;

/// A home-page problem in a neutral card with a hairline border: the icon
/// carries the state color (red for an error, gray for a warning), the
/// text stays the page's own.
class _ProblemBox extends StatelessWidget {
  const _ProblemBox({
    required this.text,
    required this.color,
    required this.icon,
    this.tooltip = '',
  });

  final String text;
  final Color color;
  final IconData icon;

  /// The core's own words, on hover or a long press.
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _problemBoxWidth),
        child: Tooltip(
          message: tooltip,
          child: Container(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 9, 14, 9),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(BgRadius.md),
              border: Border.all(color: scheme.outlineVariant),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: color),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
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

/// The accounts page, from the power button without an account; the
/// sign-in form when no page is given.
void _openAccounts(
  BuildContext context,
  CoreController core,
  AppSettings settings,
  VoidCallback? onOpenAccounts, [
  XrayProfileStore? profiles,
]) {
  if (onOpenAccounts != null) {
    onOpenAccounts();
  } else if (profiles == null || profiles.can(Entitlement.addAccount)) {
    startAddAccount(context, core, settings);
  }
}

/// The core handles the initial connection while an explicit attempt is pending.
void _testAfterPowerOn(CoreController core) {
  final status = core.status;
  if (status != null && status.proxyOn && !status.connectPending) {
    unawaited(core.runTest().catchError((_) {}));
  }
}

/// The Mozilla/BlueGate choice on the home page, in the home palette.
Widget _engineSwitch(
  BuildContext context,
  _HomePalette p,
  CoreController core,
  XrayProfileStore profiles,
  PsiphonController psiphon, {
  VoidCallback? onOpenProfiles,
}) {
  final l = AppLocalizations.of(context);
  // Package 3: a mode outside the plan's accesses shows locked
  // and explains itself instead of switching/connecting.
  final planLocked = profiles.hasLicense && profiles.planAccesses.isNotEmpty;
  bool locked(EngineMode mode) =>
      planLocked &&
      switch (mode) {
        EngineMode.mozilla => !profiles.accessAllowed('mozilla'),
        EngineMode.xray =>
          !profiles.accessAllowed('blueGate') &&
              !profiles.accessAllowed('personal'),
        EngineMode.aether => !profiles.accessAllowed('psiphon'),
      };
  return _ModeSwitch(
    palette: p,
    selected: profiles.mode.name,
    onSelected: core.switchingProxy
        ? null
        : (value) async {
            final mode = EngineMode.values.byName(value);
            if (locked(mode) && mode != profiles.mode) {
              showError(context, l.accessNotInPlan);
              return;
            }
            if (mode == EngineMode.xray && profiles.selected == null) {
              // No config yet: the BlueGate storefront, not a dead end.
              profiles.openBlueGateTabOnce = true;
              if (onOpenProfiles != null) {
                onOpenProfiles();
              } else {
                showError(context, l.noProfileSelected);
              }
              return;
            }
            if (mode == EngineMode.aether) {
              // Disconnected, selecting Psiphon only selects it and
              // shows its home boxes; it never auto-connects. A
              // live connection moving onto Psiphon first
              // reconciles the catalog selection; a failure blocks
              // the switch and is shown on home.
              connectionPhase(core, profiles);
              if (connectionMachine.desiredOn) {
                final failure = await psiphon.prepareConnect(l);
                if (failure != null) return;
              } else {
                psiphon.clearError();
              }
            }
            if (!context.mounted) return;
            await runShowingErrors(
              context,
              () => switchEngineMode(core, profiles, mode),
            );
            if (mode == EngineMode.aether) unawaited(psiphon.refresh());
          },
    modes: [
      (
        value: 'mozilla',
        icon: locked(EngineMode.mozilla)
            ? Icons.lock_rounded
            : Icons.public_rounded,
        label: l.engineMozilla,
        tooltip: locked(EngineMode.mozilla) ? l.accessNotInPlan : '',
      ),
      (
        value: 'xray',
        icon: locked(EngineMode.xray)
            ? Icons.lock_rounded
            : Icons.list_alt_rounded,
        label: l.engineBlueGate,
        tooltip: locked(EngineMode.xray) ? l.accessNotInPlan : '',
      ),
      (
        value: 'aether',
        icon: locked(EngineMode.aether)
            ? Icons.lock_rounded
            : Icons.shield_outlined,
        label: l.navPsiphon,
        tooltip: locked(EngineMode.aether) ? l.accessNotInPlan : '',
      ),
    ],
  );
}

/// The power tap in BlueGate mode; no Mozilla account is needed.
void _xrayPower(
  BuildContext context,
  CoreController core,
  XrayProfileStore profiles, {
  VoidCallback? onOpenProfiles,
}) {
  connectionPhase(core, profiles);
  if (!connectionMachine.desiredOn && profiles.selected == null) {
    // No config yet: guide to the BlueGate storefront/license tab.
    profiles.openBlueGateTabOnce = true;
    if (onOpenProfiles != null) {
      onOpenProfiles();
    } else {
      showError(context, AppLocalizations.of(context).noProfileSelected);
    }
    return;
  }
  runShowingErrors(context, () => toggleEngine(core, profiles));
}

/// A config name as shown on home: shop remarks can carry a flag emoji,
/// separators and a raw internal id (bg_123_abc); none of that belongs
/// on the card. Empty after cleaning means the caller falls back.
String homeConfigName(String raw) {
  var name = raw
      .replaceAll(RegExp(r'bg_[0-9]+_[0-9a-fA-F]+'), '')
      .replaceAll(RegExp(r'[\u{1F1E6}-\u{1F1FF}]{2}', unicode: true), '')
      .replaceAll(RegExp(r'^[\s|·\-–—:]+|[\s|·\-–—:]+$'), '')
      .replaceAll(RegExp(r'\s{2,}'), ' ')
      .trim();
  return name;
}

/// Where BlueGate traffic goes: the selected profile, under its engine.
HomePlace _xrayPlace(AppLocalizations l, XrayProfileStore profiles) {
  final info = profiles.licenseInfo;
  if (!profiles.hasLicense && profiles.selected == null) {
    return HomePlace('', l.licenseHomeTrial, l.licenseHomeTrialHint);
  }
  // "Renew soon" only when it truly is: an active license inside the
  // renewal window, not merely an inactive/stale state.
  final renewal =
      profiles.hasLicense &&
      profiles.licenseActive &&
      (info?.needsRenewal() ?? false);
  final cleaned = homeConfigName(profiles.selected?.name ?? '');
  // The server's country flag (package 4, v1.46.0): from the
  // remark or the cache; a personal profile with
  // none of those is looked up once, off the build path. Unknown
  // stays a globe — never a guessed flag.
  final country = profiles.countryFor(profiles.selected);
  if (country == null && profiles.selected != null) {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => profiles.ensureCountryForSelected(),
    );
  }
  return HomePlace(
    country ?? '',
    cleaned.isNotEmpty
        ? cleaned
        : (country != null
              ? countryName(l, country)
              : (info?.planName.isNotEmpty == true
                    ? info!.planName
                    : l.engineBlueGate)),
    [
      l.engineBlueGate,
      if (profiles.selected != null &&
          profiles.decoy222EligibleProfile(profiles.selected!))
        profiles.decoy222FellBack
            ? l.sniSpoofingFallback
            : profiles.decoy222Enabled(profiles.selected!)
            ? l.sniSpoofingOn
            : l.sniSpoofingDirect,
      if (profiles.selected != null) profiles.selected!.displayServer,
      if (renewal) l.licenseHomeRenewHint,
    ].join(' · '),
  );
}

/// Where Psiphon traffic goes, as home can say it without asking
/// the core for the Aether status: the Psiphon tab names the route
/// and country; home only names the engine.
HomePlace _psiphonPlace(AppLocalizations l) =>
    HomePlace('', l.navPsiphon, l.enginePsiphon);

/// The power tap in Psiphon mode: turning on first reconciles the
/// catalog selection (an error blocks the connect and is shown on
/// home); turning off, or cancelling a connect, never waits on it.
/// A locked Psiphon never connects: prepareConnect says so and the
/// error box shows why.
Future<void> _aetherPower(
  BuildContext context,
  CoreController core,
  XrayProfileStore profiles,
  PsiphonController psiphon,
) async {
  connectionPhase(core, profiles);
  if (!connectionMachine.desiredOn) {
    final failure = await psiphon.prepareConnect(AppLocalizations.of(context));
    if (failure != null || !context.mounted) return;
  } else {
    psiphon.clearError();
  }
  await runShowingErrors(context, () => toggleEngine(core, profiles));
  // The boxes show the actual exit from the controller's status;
  // refresh it now instead of waiting for the next poll tick.
  unawaited(psiphon.refresh());
}

/// Opens the Psiphon country list (the Firefox server list's design,
/// Psiphon regions as its data) from the home country box.
Future<void> _openPsiphonCountries(
  BuildContext context,
  CoreController core,
  XrayProfileStore profiles,
  PsiphonController psiphon,
) async {
  final status = psiphon.status;
  final settings = psiphon.settings;
  if (status == null || settings == null) return;
  final l = AppLocalizations.of(context);
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context).psiphonCountry),
        ),
        body: SafeArea(
          top: false,
          child: OwnTopBar(
            child: PsiphonCountryPage(
              status: status,
              selectedRegion: settings.psiphonRegion,
              onChoose: (region) => psiphon.saveCatalogAware(
                l,
                settings.copyWith(psiphonRegion: region),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  unawaited(psiphon.refresh());
}

/// Opens the Psiphon settings page as a pushed route (the computer
/// shell instead switches to its hidden internal page).
Future<void> _openPsiphonSettingsPage(
  BuildContext context,
  CoreController core,
  XrayProfileStore profiles,
  PsiphonController psiphon,
) async {
  await Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => Scaffold(
        appBar: AppBar(
          title: Text(AppLocalizations.of(context).psiphonSettings),
        ),
        body: SafeArea(
          top: false,
          child: OwnTopBar(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 720),
                child: PsiphonPage(
                  core: core,
                  store: profiles,
                  controller: psiphon,
                  showTitle: false,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  unawaited(psiphon.refresh());
}

/// A Psiphon failure on home (a blocked connect or live switch, a
/// failed save): shown where the tap happened, dismissible, never
/// only a passing snack bar.
class _PsiphonErrorBox extends StatelessWidget {
  const _PsiphonErrorBox({required this.psiphon});

  final PsiphonController psiphon;

  @override
  Widget build(BuildContext context) {
    final error = psiphon.error;
    if (error == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 9, 6, 9),
        decoration: BoxDecoration(
          color: scheme.surfaceContainer,
          borderRadius: BorderRadius.circular(BgRadius.md),
          border: Border.all(color: scheme.outlineVariant),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              size: 18,
              color: BgColors.statusRed,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                error,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            IconButton(
              tooltip: l.dismiss,
              icon: const Icon(Icons.close_rounded, size: 18),
              onPressed: psiphon.clearError,
            ),
          ],
        ),
      ),
    );
  }
}

/// One home Psiphon box's lifecycle: mounted only in Psiphon mode,
/// it keeps the shared controller polling while it shows.
class _PsiphonBoxShell extends StatefulWidget {
  const _PsiphonBoxShell({required this.psiphon, required this.builder});

  final PsiphonController psiphon;
  final WidgetBuilder builder;

  @override
  State<_PsiphonBoxShell> createState() => _PsiphonBoxShellState();
}

class _PsiphonBoxShellState extends State<_PsiphonBoxShell> {
  @override
  void initState() {
    super.initState();
    widget.psiphon.acquire();
  }

  @override
  void dispose() {
    widget.psiphon.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.psiphon,
    builder: (context, _) => widget.builder(context),
  );
}

/// The home Psiphon country box: the selected country (or
/// Automatic), what it is doing (connecting, connected to the
/// actual exit), and a tap to the country list. On the WARP-only
/// route and under a lock it is disabled, with the reason shown.
class _PsiphonCountryBox extends StatelessWidget {
  const _PsiphonCountryBox({
    required this.core,
    required this.profiles,
    required this.psiphon,
    required this.palette,
    this.compact = false,
  });

  final CoreController core;
  final XrayProfileStore profiles;
  final PsiphonController psiphon;
  final _HomePalette palette;
  final bool compact;

  @override
  Widget build(BuildContext context) => _PsiphonBoxShell(
    psiphon: psiphon,
    builder: (context) {
      final l = AppLocalizations.of(context);
      psiphon.bindLocalizations(l);
      final theme = Theme.of(context);
      final p = palette;
      final status = psiphon.status;
      final settings = psiphon.settings;
      final locked = !psiphon.allowed;
      final route = settings?.route ?? '';
      final warpOnly = route == 'warp';
      final reverse = route == 'psiphon-warp';
      final region = settings?.psiphonRegion ?? '';
      final auto = region.isEmpty || region == 'auto';
      final connecting =
          (status?.operationBusy ?? false) ||
          status?.phase == 'starting' ||
          status?.phase == 'probing' ||
          status?.phase == 'rolling-back';
      final connected = psiphon.aetherOn && !connecting;
      final actual = status?.actualRegion ?? '';
      final title = settings == null
          ? l.navPsiphon
          : auto
          ? l.autoSection
          : countryName(l, region);
      // Connected says the actual exit, never the requested one as
      // if it were the exit; unknown actual guesses nothing.
      final subtitle = locked
          ? l.lockedHint
          : warpOnly
          ? l.psiphonCountryWarpOnly
          : connecting
          ? psiphonDetailText(l, status?.detail ?? '')
          : connected
          ? (actual.isNotEmpty
                ? (reverse
                      ? l.psiphonFinalWarpExit(countryName(l, actual))
                      : l.psiphonConnectedTo(countryName(l, actual)))
                : l.stateConnected)
          : auto && settings != null
          ? l.psiphonAutomaticHint
          : null;
      final flag = connected && actual.isNotEmpty && !reverse
          ? actual
          : auto || settings == null
          ? 'REC'
          : region;
      final enabled =
          !locked &&
          !warpOnly &&
          settings != null &&
          status != null &&
          !psiphon.busyEffective;
      return Opacity(
        opacity: enabled || connecting || connected ? 1 : 0.55,
        child: _HomeCard(
          palette: p,
          compact: compact,
          onTap: enabled
              ? () => _openPsiphonCountries(context, core, profiles, psiphon)
              : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: _homeCardContent(compact)),
            child: Row(
              children: [
                CountryFlag(code: flag, width: compact ? 34 : 44),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        reverse ? l.psiphonStartCountry : l.psiphonCountry,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.muted,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        title,
                        style:
                            (compact
                                    ? theme.textTheme.titleSmall
                                    : theme.textTheme.titleMedium)
                                ?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: p.text,
                                ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.muted,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (connecting)
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else if (enabled)
                  Icon(
                    Directionality.of(context) == TextDirection.rtl
                        ? Icons.chevron_left_rounded
                        : Icons.chevron_right_rounded,
                    color: p.muted,
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// The home Psiphon settings box: the selected config's remark (or
/// the route), route and protocol under it, and a tap to the
/// settings page (the locked card there when locked).
class _PsiphonSettingsBox extends StatelessWidget {
  const _PsiphonSettingsBox({
    required this.core,
    required this.profiles,
    required this.psiphon,
    required this.palette,
    this.onOpenSettings,
    this.compact = false,
  });

  final CoreController core;
  final XrayProfileStore profiles;
  final PsiphonController psiphon;
  final _HomePalette palette;
  final VoidCallback? onOpenSettings;
  final bool compact;

  @override
  Widget build(BuildContext context) => _PsiphonBoxShell(
    psiphon: psiphon,
    builder: (context) {
      final l = AppLocalizations.of(context);
      psiphon.bindLocalizations(l);
      final theme = Theme.of(context);
      final p = palette;
      final settings = psiphon.settings;
      final locked = !psiphon.allowed;
      final remark = profiles.selectedAetherCatalogItem?.remark;
      final route = settings?.route ?? '';
      final protocol = settings?.protocol ?? '';
      final title = locked || settings == null
          ? l.navPsiphon
          : (remark ?? psiphonRouteLabel(l, route));
      final subtitle = locked
          ? l.lockedHint
          : settings == null
          ? null
          : [
              if (remark != null) psiphonRouteLabel(l, route),
              if (route != 'psiphon') psiphonProtocolLabel(protocol),
            ].join(' · ');
      return _HomeCard(
        palette: p,
        compact: compact,
        onTap:
            onOpenSettings ??
            () => _openPsiphonSettingsPage(context, core, profiles, psiphon),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: _homeCardContent(compact)),
          child: Row(
            children: [
              Container(
                width: compact ? 34 : 44,
                height: (compact ? 34 : 44) * 3 / 4,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: p.cardBorder),
                ),
                child: Icon(
                  Icons.tune_rounded,
                  size: compact ? 18 : 22,
                  color: p.muted,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l.psiphonSettings,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.muted,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      style:
                          (compact
                                  ? theme.textTheme.titleSmall
                                  : theme.textTheme.titleMedium)
                              ?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: p.text,
                              ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (subtitle != null && subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: p.muted,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: p.muted,
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// The BlueGate account card on home (package 3, v1.45.0): in BlueGate
/// mode the second card speaks about the license/subscription, not the
/// Mozilla account — "No active account" there while a license was
/// active was simply wrong. Mozilla mode keeps [_HomeData].
class _BlueGateAccountCard extends StatelessWidget {
  const _BlueGateAccountCard({
    required this.profiles,
    required this.palette,
    this.onTap,
    this.compact = false,
  });

  final XrayProfileStore profiles;
  final _HomePalette palette;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = palette;
    final muted = theme.textTheme.bodySmall?.copyWith(color: p.muted);
    final info = profiles.licenseInfo;
    Widget body;
    if (!profiles.hasLicense || info == null) {
      body = Row(
        children: [
          Icon(Icons.person_add_alt_rounded, color: p.muted),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              l.noActiveAccount,
              style: theme.textTheme.titleMedium?.copyWith(color: p.text),
            ),
          ),
        ],
      );
    } else {
      final remaining = info.totalBytes > 0
          ? (info.totalBytes - info.usedBytes).clamp(0, info.totalBytes)
          : null;
      final days = info.daysLeft();
      body = Row(
        children: [
          Icon(
            profiles.licenseActive
                ? Icons.verified_user_rounded
                : Icons.error_outline_rounded,
            color: profiles.licenseActive ? p.connected : p.error,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  info.planName.isNotEmpty ? info.planName : l.engineBlueGate,
                  style:
                      (compact
                              ? theme.textTheme.titleSmall
                              : theme.textTheme.titleMedium)
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: p.text,
                          ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  [
                    if (remaining != null)
                      '${formatBytes(remaining)} ${l.dataLeftOf(formatBytes(info.totalBytes))}',
                    if (days != null) l.licenseDaysLeft(days),
                    if (profiles.upgradeRequired)
                      licenseErrorText(
                        l,
                        LicenseErrorKind.upgradeRequired,
                        minAppVersion: profiles.licenseUpgradeMinVersion,
                      )
                    else if (!profiles.licenseActive && info.status.isNotEmpty)
                      info.status,
                  ].join(' · '),
                  style: muted,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      );
    }
    return _HomeCard(
      palette: p,
      onTap: onTap,
      compact: compact,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: _homeCardContent(compact)),
        child: Row(
          children: [
            Expanded(child: body),
            if (onTap != null)
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: p.muted,
              ),
          ],
        ),
      ),
    );
  }
}

/// Sign-in banner (v1.37): without a license the app still opens
/// and gated areas stay locked; home says plainly how to unlock:
/// Telegram sign-in for the free trial, or a license code.
class _BlueGateShopBanner extends StatelessWidget {
  const _BlueGateShopBanner({
    required this.core,
    required this.profiles,
    this.onOpenProfiles,
  });

  final CoreController core;
  final XrayProfileStore profiles;
  final VoidCallback? onOpenProfiles;

  @override
  Widget build(BuildContext context) {
    if (profiles.hasLicense) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: LockedCard(core: core, store: profiles),
    );
  }
}

/// Opens profiles, landing on the BlueGate tab when the funnel or a
/// renewal is what the user needs there.
VoidCallback? _openProfilesFor(
  XrayProfileStore profiles,
  VoidCallback? onOpenProfiles,
) {
  if (onOpenProfiles == null) return null;
  return () {
    if (!profiles.hasLicense ||
        !profiles.licenseActive ||
        (profiles.licenseInfo?.needsRenewal() ?? false)) {
      profiles.openBlueGateTabOnce = true;
    }
    onOpenProfiles();
  };
}

/// The computer's home: the phone's look with the computer's logic. The
/// button turns the proxy on or off (off closes its port and gives Windows
/// its own proxy setting back); the mode chooses who uses it: Proxy, apps
/// set up by hand, or System proxy, Windows too. Switching modes never
/// disconnects. "Connecting" in orange until a test confirms the
/// connection. Where the traffic goes and the data used are in cards; the
/// email is on the accounts page.
class _DesktopHome extends StatelessWidget {
  const _DesktopHome({
    required this.core,
    required this.status,
    required this.showIp,
    required this.settings,
    required this.profiles,
    required this.psiphon,
    this.onOpenServers,
    this.onOpenProfiles,
    this.onOpenAccounts,
    this.onOpenConnection,
    this.onOpenUpstreamProxy,
    this.onOpenPsiphonSettings,
  });

  final CoreController core;
  final CoreStatus status;

  /// Settings, Show the public IP.
  final bool showIp;
  final AppSettings settings;
  final XrayProfileStore profiles;
  final PsiphonController psiphon;
  final VoidCallback? onOpenServers;
  final VoidCallback? onOpenProfiles;
  final VoidCallback? onOpenAccounts;
  final VoidCallback? onOpenConnection;
  final VoidCallback? onOpenUpstreamProxy;
  final VoidCallback? onOpenPsiphonSettings;

  /// The connection mode shown as chosen; changing it (chooseConnectionMode)
  /// keeps the proxy running and connected.
  String get _mode => connectionModeShown(status);

  /// The button: off, or on with a test that confirms the connection.
  Future<void> _power() async {
    await toggleEngine(core, profiles);
    if (connectionMachine.desiredOn) _testAfterPowerOn(core);
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).brightness == Brightness.dark
        ? _HomePalette.night
        : _HomePalette.day;
    // Flat white or pure black, like the rest of the app: no gradient,
    // no glow behind the switch.
    return ColoredBox(
      color: p.bg,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: _content(context, p),
          ),
        ),
      ),
    );
  }

  bool get _running => status.state.phase == Phase.running;

  /// The core is connecting, or the proxy still needs a passing test.
  bool get _xray => profiles.mode == EngineMode.xray;
  bool get _aether => profiles.mode == EngineMode.aether;

  /// BlueGate or Psiphon: the phase machine speaks, not Mozilla's
  /// core status.
  bool get _engine => _xray || _aether;

  bool get _confirming => _engine
      ? connectionPhase(core, profiles) == ConnectionPhase.connecting
      : status.connectPending ||
            (status.proxyOn && _running && !status.confirmedBy(core.lastTest));

  Color _accent(_HomePalette p) => switch (status.state.phase) {
    _ when status.connectPending => p.busy,
    _ when !status.proxyOn => p.idle,
    Phase.error => p.error,
    Phase.running when _confirming => p.busy,
    Phase.running => p.connected,
    Phase.starting => p.busy,
    _ => p.idle,
  };

  Widget _content(BuildContext context, _HomePalette p) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final look = PhaseLook.of(l, status);
    final proxy = status.proxy;
    final phase = connectionPhase(core, profiles);
    final on = _engine
        ? phase == ConnectionPhase.connected ||
              phase == ConnectionPhase.connecting
        : status.proxyOn;
    final confirming = _confirming;
    final test = status.isCurrentTest(core.lastTest) ? core.lastTest : null;
    final noNetwork = !status.connectPending && status.noNetwork && on;
    final failing =
        !_engine &&
        !status.connectPending &&
        confirming &&
        ((proxy?.wakeError.isNotEmpty ?? false) || test?.ok == false);
    // The real reason; a long press or hover shows the core's own text.
    final failure = failing ? failureText(l, proxy, test) : null;
    // The last connect was given up: why, until the next one.
    final gaveUp = !_engine && !on && status.connectFailure.isNotEmpty;
    // WARP still looking is a wait; a connect through it that was given
    // up is said as such.
    final warpWait = !noNetwork && failure?.code == Failure.warp;
    final warpBusy = on && !noNetwork && status.warpSearching;
    final connected = _engine
        ? phase == ConnectionPhase.connected
        : on && _running && !confirming;
    final accent = _engine
        ? (!on
              ? p.idle
              : connected
              ? p.connected
              : p.busy)
        : _accent(p);
    final ip = !showIp
        ? ''
        : status.exit?.ipv4.isNotEmpty == true
        ? status.exit!.ipv4
        : status.exit?.ipv6 ?? '';
    final place = _aether
        ? _psiphonPlace(l)
        : _xray
        ? _xrayPlace(l, profiles)
        : homeLocation(l, status, connected: connected);
    final mismatch = _engine ? null : exitMismatchText(l, status);
    // In Psiphon mode the two lower boxes are its country and its
    // settings; the other engines keep place + account/data.
    final cards = _aether
        ? <Widget>[
            _PsiphonCountryBox(
              core: core,
              profiles: profiles,
              psiphon: psiphon,
              palette: p,
              compact: true,
            ),
            _PsiphonSettingsBox(
              core: core,
              profiles: profiles,
              psiphon: psiphon,
              palette: p,
              onOpenSettings: onOpenPsiphonSettings,
              compact: true,
            ),
          ]
        : <Widget>[
            _PlaceCard(
              palette: p,
              compact: true,
              place: place,
              onTap: _xray
                  ? _openProfilesFor(profiles, onOpenProfiles)
                  : onOpenServers,
            ),
            _engine
                ? _BlueGateAccountCard(
                    profiles: profiles,
                    palette: p,
                    onTap: onOpenAccounts,
                    compact: true,
                  )
                : _HomeData(
                    status: status,
                    palette: p,
                    onTap: onOpenAccounts,
                    compact: true,
                  ),
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BlueGateShopBanner(
          core: core,
          profiles: profiles,
          onOpenProfiles: onOpenProfiles,
        ),
        Center(
          child: _PowerOrb(
            palette: p,
            on: on,
            accent: accent,
            busy: core.switchingProxy,
            connecting: confirming || status.state.phase == Phase.starting,
            tooltip: on ? l.tapToDisconnect : l.tapToConnect,
            // No account yet: the accounts page, which explains them.
            onPressed: () => _xray
                ? _xrayPower(
                    context,
                    core,
                    profiles,
                    onOpenProfiles: onOpenProfiles,
                  )
                : _aether
                ? unawaited(_aetherPower(context, core, profiles, psiphon))
                : status.totalAccounts == 0
                ? _openAccounts(
                    context,
                    core,
                    settings,
                    onOpenAccounts,
                    profiles,
                  )
                : runShowingErrors(context, () => _power()),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          phase == ConnectionPhase.disconnecting
              ? l.stateDisconnecting
              : confirming
              ? l.stateConnecting
              : connected
              ? l.stateConnected
              : _engine
              ? l.stateOff
              : look.label,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            // Green when connected, red on error, the page's own ink
            // otherwise (idle and connecting stay neutral).
            color: connected
                ? p.connected
                : on && status.state.phase == Phase.error
                ? p.error
                : p.text,
          ),
        ),
        const SizedBox(height: 8),
        if (connected)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _HomeDelay(core: core, palette: p, profiles: profiles),
              if (ip.isNotEmpty)
                _HomePill(
                  palette: p,
                  child: Text(
                    '${l.publicIp} ${ltr(ip)}',
                    style: theme.textTheme.labelLarge?.copyWith(color: p.muted),
                  ),
                ),
              if (status.upstreamProxy.isNotEmpty)
                _UpstreamProxyPill(
                  address: status.upstreamProxy,
                  palette: p,
                  onPressed: onOpenUpstreamProxy,
                ),
            ],
          )
        else if (warpBusy)
          // WARP coming up, or looking for a new tunnel: a wait, said
          // before any test fails.
          _ProblemBox(
            text: l.failWarp,
            color: warpOrange,
            icon: Icons.hourglass_top_rounded,
            tooltip: '',
          )
        else if (failing || noNetwork || gaveUp)
          // Not connecting stands out from the ordinary hints.
          _ProblemBox(
            text: noNetwork
                ? l.noNetwork
                : failure != null
                ? failure.text
                : status.connectFailure == Failure.warp
                ? l.failWarpGaveUp
                : failureCodeText(l, status.connectFailure),
            // WARP still looking for a way through is a wait, not an error.
            color: warpWait ? warpOrange : p.error,
            icon: warpWait
                ? Icons.hourglass_top_rounded
                : Icons.error_outline_rounded,
            tooltip: noNetwork ? '' : failure?.detail ?? '',
          )
        else
          // A start failure's hint is general; the core's reason is on
          // hover or a long press.
          Tooltip(
            message: !status.connectPending && status.state.phase == Phase.error
                ? status.state.message
                : '',
            child: Text(
              !on ? l.tapToConnect : look.hint,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: p.muted),
            ),
          ),
        if (failure?.code == Failure.unreachable && onOpenConnection != null)
          _ConnectionSettingsButton(onPressed: onOpenConnection!),
        if (failure?.code == Failure.upstreamProxy &&
            onOpenUpstreamProxy != null)
          _ConnectionSettingsButton(
            onPressed: onOpenUpstreamProxy!,
            label: AppLocalizations.of(context).upstreamProxy,
          ),
        if (!connected &&
            status.upstreamProxy.isNotEmpty &&
            failure?.code != Failure.upstreamProxy)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Center(
              child: _UpstreamProxyPill(
                address: status.upstreamProxy,
                palette: p,
                onPressed: onOpenUpstreamProxy,
              ),
            ),
          ),
        if (isLocationRefused(failure?.code ?? '') ||
            (gaveUp && isLocationRefused(status.connectFailure)))
          _RecommendedLocationButton(core: core),
        if (connected && mismatch != null) _ExitMismatchNote(text: mismatch),
        if (status.systemProxySet && status.systemProxyTakenBy != null)
          _SystemProxyTakenNote(core: core, by: status.systemProxyTakenBy!),
        if (status.state.proxyPortBlocked) ...[
          const SizedBox(height: 12),
          Center(
            child: FilledButton.tonalIcon(
              onPressed: () async {
                final port = await showPortDialog(
                  context,
                  taken: status.state.address,
                );
                if (port != null && context.mounted) {
                  await runShowingErrors(
                    context,
                    () => core.setProxyPort(port),
                  );
                }
              },
              icon: const Icon(Icons.settings_ethernet_rounded),
              label: Text(l.changePort),
            ),
          ),
        ],
        if (_xray && connected) ...[
          const SizedBox(height: 8),
          Center(
            child: _HomePill(
              palette: p,
              child: Text(
                '↓ ${formatBytes(status.engine.downBytes)} · '
                '↑ ${formatBytes(status.engine.upBytes)}',
                style: theme.textTheme.labelLarge?.copyWith(color: p.muted),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Center(
          child: _engineSwitch(
            context,
            p,
            core,
            profiles,
            psiphon,
            onOpenProfiles: onOpenProfiles,
          ),
        ),
        const SizedBox(height: 12),
        // The same choice as the button and the tray, by name, where this
        // computer has more than proxy only.
        if (status.systemProxySupported || status.tunSupported)
          Center(
            child: _ModeSwitch(
              palette: p,
              selected: _mode,
              onSelected: core.switchingProxy || core.installingTun
                  ? null
                  : (mode) => chooseConnectionMode(context, core, mode),
              modes: [
                (
                  value: 'clear',
                  icon: Icons.settings_ethernet_rounded,
                  label: l.modeProxy,
                  // Where apps set up by hand find the proxy, which always
                  // runs.
                  tooltip: _running && proxy != null
                      ? '${l.proxyServiceActive} · ${proxy.listen}'
                      : '',
                ),
                if (status.systemProxySupported)
                  (
                    value: 'set',
                    icon: Icons.computer_rounded,
                    label: l.systemProxy,
                    tooltip: '',
                  ),
                if (status.tunSupported)
                  (
                    value: 'tun',
                    icon: Icons.vpn_lock_rounded,
                    label: l.modeTun,
                    tooltip: '',
                  ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Text(
          // Windows names itself; Linux and macOS say "the system".
          connectionModeHint(
            l,
            status,
            installing: core.installingTun,
            windows: defaultTargetPlatform == TargetPlatform.windows,
          ),
          textAlign: TextAlign.center,
          style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
        ),
        TunNote(
          core: core,
          box: (text, tooltip) => _ProblemBox(
            text: text,
            color: StatusColors.busy,
            icon: Icons.warning_amber_rounded,
            tooltip: tooltip,
          ),
        ),
        const SizedBox(height: 24),
        _UdpNotice(status: status, settings: settings, palette: p),
        _Notices(notices: homeNotices(status.notices)),
        if (!_engine)
          _LowQuotaNotice(
            core: core,
            status: status,
            settings: settings,
            profiles: profiles,
            connected: connected,
            palette: p,
          ),
        _PsiphonErrorBox(psiphon: psiphon),
        // Side by side when there is room.
        LayoutBuilder(
          builder: (context, box) => box.maxWidth >= 560
              ? IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: cards[0]),
                      const SizedBox(width: 12),
                      Expanded(child: cards[1]),
                    ],
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [cards[0], const SizedBox(height: 12), cards[1]],
                ),
        ),
      ],
    );
  }
}

/// A small neutral pill on the home background.
class _HomePill extends StatelessWidget {
  const _HomePill({required this.palette, required this.child});

  final _HomePalette palette;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
    decoration: ShapeDecoration(
      color: palette.card,
      shape: StadiumBorder(side: BorderSide(color: palette.cardBorder)),
    ),
    child: child,
  );
}

/// While the upstream proxy is on: says so whatever the connection's state, with
/// its address on hover or a long press, and opens its settings.
class _UpstreamProxyPill extends StatelessWidget {
  const _UpstreamProxyPill({
    required this.address,
    required this.palette,
    this.onPressed,
  });

  final String address;
  final _HomePalette palette;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: ltr(address),
    child: Material(
      color: palette.card,
      shape: StadiumBorder(side: BorderSide(color: palette.cardBorder)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lan_outlined, size: 16, color: palette.muted),
              const SizedBox(width: 6),
              Text(
                AppLocalizations.of(context).upstreamProxyOn,
                style: Theme.of(context).textTheme.labelLarge
                    ?.copyWith(color: palette.muted),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// A connection mode in [_ModeSwitch]; an empty tooltip shows none.
typedef _Mode = ({String value, IconData icon, String label, String tooltip});

/// The connection modes as one rounded track with no lines between them:
/// the chosen mode sits on a pill that slides to the one tapped. The modes
/// are equally wide (the widest one's width), and the whole track shrinks
/// to fit a narrow window. A tap on the chosen mode changes nothing.
class _ModeSwitch extends StatelessWidget {
  const _ModeSwitch({
    required this.palette,
    required this.modes,
    required this.selected,
    required this.onSelected,
    this.onTapSelected,
  });

  final _HomePalette palette;
  final List<_Mode> modes;
  final String selected;

  /// Null while a change is under way.
  final ValueChanged<String>? onSelected;

  /// Called when the already-chosen mode is tapped (e.g. to open its settings).
  final ValueChanged<String>? onTapSelected;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final theme = Theme.of(context);
    final n = modes.length;
    final index = modes.indexWhere((m) => m.value == selected);
    final still = MediaQuery.of(context).disableAnimations;
    final onSelected = this.onSelected;
    Widget option(_Mode m) {
      final chosen = m.value == selected;
      // The chosen mode sits on a solid black (white at night) pill,
      // its label inverted; the rest stay neutral.
      final color = chosen ? p.bg : p.muted;
      Widget child = InkWell(
        customBorder: const StadiumBorder(),
        onTap: onSelected == null
            ? null
            : chosen
            ? (onTapSelected != null ? () => onTapSelected!(m.value) : null)
            : () => onSelected(m.value),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(m.icon, size: 18, color: color),
              const SizedBox(width: 8),
              Text(
                m.label,
                maxLines: 1,
                softWrap: false,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: color,
                  fontWeight: chosen ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
      if (m.tooltip.isNotEmpty) {
        child = Tooltip(message: m.tooltip, child: child);
      }
      return Semantics(
        button: true,
        selected: chosen,
        enabled: onSelected != null,
        child: child,
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: AnimatedOpacity(
        opacity: onSelected == null ? 0.6 : 1,
        duration: const Duration(milliseconds: 150),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: p.card,
            shape: StadiumBorder(side: BorderSide(color: p.cardBorder)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
            // The row is as wide as its widest mode times their number
            // (each mode Expanded under IntrinsicWidth), so the pill is one
            // mode wide wherever it is.
            child: IntrinsicWidth(
              child: Stack(
                children: [
                  if (index >= 0)
                    Positioned.fill(
                      child: AnimatedAlign(
                        alignment: AlignmentDirectional(
                          n == 1 ? 0 : -1 + 2 * index / (n - 1),
                          0,
                        ),
                        duration: still
                            ? Duration.zero
                            : const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        child: FractionallySizedBox(
                          widthFactor: 1 / n,
                          heightFactor: 1,
                          child: DecoratedBox(
                            decoration: ShapeDecoration(
                              color: p.text,
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  // A line between two modes, so each reads as a button of
                  // its own; none beside the pill, which marks its mode.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: Row(
                        children: [
                          for (var i = 0; i < n; i++)
                            Expanded(
                              child: Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: i == n - 1
                                    ? null
                                    : AnimatedOpacity(
                                        opacity: i == index || i + 1 == index
                                            ? 0
                                            : 1,
                                        duration: still
                                            ? Duration.zero
                                            : const Duration(milliseconds: 180),
                                        child: Container(
                                          width: 1.2,
                                          height: 22,
                                          decoration: BoxDecoration(
                                            color: p.muted.withValues(
                                              alpha: 0.45,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              1,
                                            ),
                                          ),
                                        ),
                                      ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Material(
                    type: MaterialType.transparency,
                    child: Row(
                      children: [
                        for (final m in modes) Expanded(child: option(m)),
                      ],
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

/// Where the traffic goes: the flag and the country, under how the
/// location is chosen (a sparkle for the app's choice); a tap opens the
/// server list.
class _PlaceCard extends StatelessWidget {
  const _PlaceCard({
    required this.palette,
    required this.place,
    this.onTap,
    this.compact = false,
  });

  final _HomePalette palette;
  final HomePlace place;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = palette;
    return _HomeCard(
      palette: p,
      onTap: onTap,
      compact: compact,
      // As tall as the data card's ring, so the two cards match.
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: _homeCardContent(compact)),
        child: Row(
          children: [
            if (place.flag.isEmpty)
              Container(
                width: compact ? 34 : 44,
                height: (compact ? 34 : 44) * 3 / 4,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(color: p.cardBorder),
                ),
                child: Icon(
                  Icons.public_rounded,
                  size: compact ? 18 : 22,
                  color: p.muted,
                ),
              )
            else
              CountryFlag(code: place.flag, width: compact ? 34 : 44),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (place.auto) ...[
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 14,
                          color: p.muted,
                        ),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          place.caption,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: p.muted,
                            fontWeight: place.auto ? FontWeight.w600 : null,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    place.name,
                    style:
                        (compact
                                ? theme.textTheme.titleSmall
                                : theme.textTheme.titleMedium)
                            ?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: p.text,
                            ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left_rounded
                    : Icons.chevron_right_rounded,
                color: p.muted,
              ),
          ],
        ),
      ),
    );
  }
}

/// The home page's flat palette: white or pure black, neutral cards with
/// hairline borders, green/red for status only.
class _HomePalette {
  const _HomePalette({
    required this.dark,
    required this.bg,
    required this.text,
    required this.muted,
    required this.card,
    required this.cardBorder,
    required this.idle,
    required this.connected,
    required this.busy,
    required this.error,
  });

  final bool dark;
  final Color bg;
  final Color text;
  final Color muted;
  final Color card;
  final Color cardBorder;
  final Color idle;
  final Color connected;
  final Color busy;
  final Color error;

  static const night = _HomePalette(
    dark: true,
    bg: BgColors.black,
    text: BgColors.white,
    muted: BgColors.gray400,
    card: BgColors.darkCard,
    cardBorder: BgColors.gray800,
    idle: BgColors.gray700,
    connected: BgColors.statusGreen,
    busy: BgColors.gray500,
    error: BgColors.statusRed,
  );

  static const day = _HomePalette(
    dark: false,
    bg: BgColors.white,
    text: BgColors.black,
    muted: BgColors.gray600,
    card: BgColors.white,
    cardBorder: BgColors.gray200,
    idle: BgColors.gray300,
    connected: BgColors.statusGreen,
    busy: BgColors.gray500,
    error: BgColors.statusRed,
  );
}

/// The phone's home: the switch in the middle on a flat background,
/// the state under it, then where the
/// traffic goes and the data used. Light or dark with the app's theme; the
/// email is on the accounts page.
class _PhoneHome extends StatelessWidget {
  const _PhoneHome({
    required this.core,
    required this.status,
    required this.showIp,
    required this.settings,
    required this.profiles,
    required this.psiphon,
    this.onOpenServers,
    this.onOpenProfiles,
    this.onOpenAccounts,
    this.onOpenConnection,
    this.onOpenUpstreamProxy,
    this.onOpenPsiphonSettings,
  });

  final CoreController core;
  final CoreStatus status;

  /// Settings, Show the public IP.
  final bool showIp;
  final AppSettings settings;
  final XrayProfileStore profiles;
  final PsiphonController psiphon;
  final VoidCallback? onOpenServers;
  final VoidCallback? onOpenProfiles;
  final VoidCallback? onOpenAccounts;
  final VoidCallback? onOpenConnection;
  final VoidCallback? onOpenUpstreamProxy;
  final VoidCallback? onOpenPsiphonSettings;

  Future<void> _toggle() async {
    await toggleEngine(core, profiles);
    if (connectionMachine.desiredOn) _testAfterPowerOn(core);
  }

  void _openBypassApps(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => const BypassAppsPage()))
        .then((_) async {
          try {
            final r = await AndroidCore.appRouting();
            AndroidCore.appRoutingMode.value =
                (r.onlyChosen || r.bypass.isNotEmpty) ? 'selected' : 'all';
            AndroidCore.selectedAppsCount.value = r.chosenCount;
          } catch (_) {}
        });
  }

  Future<void> _openPortSettings(
    BuildContext context,
    CoreStatus status,
  ) async {
    final port = await showPortDialog(context, taken: status.state.address);
    if (port != null && context.mounted) {
      await runShowingErrors(context, () => core.setProxyPort(port));
    }
  }

  void _openAllAppsSettings() {
    if (onOpenConnection != null) {
      onOpenConnection!();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Theme.of(context).brightness == Brightness.dark
        ? _HomePalette.night
        : _HomePalette.day;
    // Flat white or pure black, like the rest of the app.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (p.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(statusBarColor: Colors.transparent),
      child: ColoredBox(
        color: p.bg,
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: IntrinsicHeight(child: _content(context, p, box)),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, _HomePalette p, BoxConstraints box) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final look = PhaseLook.of(l, status);
    final running = status.state.phase == Phase.running;
    // Connecting, or connected but still waiting on a passing test: the
    // same connecting state the label shows, so the ring moves with it.
    final xray = profiles.mode == EngineMode.xray;
    final aether = profiles.mode == EngineMode.aether;
    final engine = xray || aether;
    final phase = connectionPhase(core, profiles);
    final connecting = engine
        ? phase == ConnectionPhase.connecting ||
              phase == ConnectionPhase.disconnecting
        : status.connectPending ||
              status.state.phase == Phase.starting ||
              (status.proxyOn && running && !status.confirmedBy(core.lastTest));
    final canSwitch = status.systemProxySupported;
    final width = box.maxWidth;
    // Not enough height for the switch at its full size: it shrinks and
    // the spacing tightens, so the location and the quota still show
    // without scrolling. A window pinned to the side of a screen is as
    // short as a TV is (960 x 540), and narrower.
    final short = box.maxHeight < 700;
    // The two cards fit beside each other only when the width is there;
    // narrower, each would be too narrow for its own name and would break
    // the words. They stay one above the other then, which the smaller
    // switch has made room for.
    final sideBySide = short && width >= 600;
    // On a tablet the content keeps about a phone's width in the middle,
    // and the problem boxes their own limit.
    // Both as padding, since IntrinsicHeight measures through padding but
    // not through a width limit.
    final side = math.max(20.0, (width - (sideBySide ? 720 : 560)) / 2);
    final boxSide = math.max(0.0, (width - 2 * side - _problemBoxWidth) / 2);
    Widget problem(Widget box) => Padding(
      padding: EdgeInsets.symmetric(horizontal: boxSide),
      child: box,
    );
    final on = engine
        ? phase == ConnectionPhase.connected ||
              phase == ConnectionPhase.connecting
        : status.proxyOn;
    final proxy = status.proxy;
    // The phone's VPN is "Connecting" until a test confirms it
    // works (the controller tests again meanwhile): with no internet it
    // does not claim to be connected.
    final confirming = engine
        ? phase == ConnectionPhase.connecting
        : status.connectPending ||
              (on &&
                  running &&
                  !canSwitch &&
                  !status.confirmedBy(core.lastTest));
    final test = status.isCurrentTest(core.lastTest) ? core.lastTest : null;
    final noNetwork = !status.connectPending && status.noNetwork && on;
    final failing =
        !engine &&
        !status.connectPending &&
        confirming &&
        ((proxy?.wakeError.isNotEmpty ?? false) || test?.ok == false);
    // The real reason; a long press or hover shows the core's own text.
    final failure = failing ? failureText(l, proxy, test) : null;
    // The last connect was given up: why, until the next one.
    final gaveUp = !engine && !on && status.connectFailure.isNotEmpty;
    // WARP still looking is a wait; a connect through it that was given
    // up is said as such.
    final warpWait = !noNetwork && failure?.code == Failure.warp;
    final warpBusy = on && !noNetwork && status.warpSearching;
    final connected = engine
        ? phase == ConnectionPhase.connected
        : on &&
              running &&
              (status.computerUsesVpn || !canSwitch) &&
              !confirming;
    final ip = !showIp
        ? ''
        : status.exit?.ipv4.isNotEmpty == true
        ? status.exit!.ipv4
        : status.exit?.ipv6 ?? '';
    final proxyOnly = Platform.isAndroid && AndroidCore.mode.value == 'proxy';
    final accent = engine
        ? (!on && !confirming
              ? p.idle
              : confirming
              ? p.busy
              : p.connected)
        : !on
        ? p.idle
        : confirming
        ? p.busy
        : switch (status.state.phase) {
            Phase.running => p.connected,
            Phase.error => p.error,
            _ => p.busy,
          };
    // In BlueGate mode the Xray engine speaks, not the Mozilla core
    // status (which stays "off" over a live BlueGate connection).
    final label = phase == ConnectionPhase.disconnecting
        ? l.stateDisconnecting
        : confirming
        ? l.stateConnecting
        : engine
        ? (connected ? l.stateConnected : l.stateOff)
        : look.label;
    // A TV's remote presses OK; a phone is tapped.
    final tv = Platform.isAndroid && AndroidCore.isTv;
    final press = on
        ? (tv ? l.tapToDisconnectTv : l.tapToDisconnectPhone)
        : (tv ? l.tapToConnectTv : l.tapToConnectPhone);
    final place = aether
        ? _psiphonPlace(l)
        : xray
        ? _xrayPlace(l, profiles)
        : homeLocation(l, status, connected: connected);
    final mismatch = engine ? null : exitMismatchText(l, status);
    final top = MediaQuery.paddingOf(context).top;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        side,
        top + 14,
        side,
        MediaQuery.viewPaddingOf(context).bottom + 32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const AppLogo(size: 28),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l.appTitle,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: p.text,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              // The same capsule as the shell's, worded as the
              // headline below.
              Builder(
                builder: (context) {
                  final xrayState = xrayEngineState(core, profiles);
                  final capsule = statusCapsuleOf(
                    l,
                    status,
                    core.lastTest,
                    phoneLayout: true,
                    xrayMode: engine,
                    xrayOn: xrayState.on,
                    xrayConnecting: xrayState.connecting,
                    xrayDisconnecting: xrayState.disconnecting,
                  );
                  return BgStatusCapsule(
                    label: capsule.label,
                    kind: capsule.kind,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          _BlueGateShopBanner(
            core: core,
            profiles: profiles,
            onOpenProfiles: onOpenProfiles,
          ),
          const Spacer(),
          SizedBox(height: short ? 4 : 16),
          Center(
            child: _PowerOrb(
              palette: p,
              scale: short ? 0.68 : 1,
              // A TV starts on the switch, its ring showing.
              autofocus: Platform.isAndroid && AndroidCore.isTv,
              on: on,
              accent: accent,
              busy: core.switchingProxy,
              connecting: connecting,
              tooltip: press,
              // No account yet: the accounts page, which explains
              // them and links to Mozilla's sign-up.
              onPressed: () => xray
                  ? _xrayPower(
                      context,
                      core,
                      profiles,
                      onOpenProfiles: onOpenProfiles,
                    )
                  : aether
                  ? unawaited(_aetherPower(context, core, profiles, psiphon))
                  : status.totalAccounts == 0
                  ? _openAccounts(
                      context,
                      core,
                      settings,
                      onOpenAccounts,
                      profiles,
                    )
                  : runShowingErrors(context, () => _toggle()),
            ),
          ),
          SizedBox(height: short ? 8 : 14),
          Text(
            label,
            textAlign: TextAlign.center,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
              // Green when connected, red on error, neutral otherwise.
              color: connected
                  ? p.connected
                  : on && status.state.phase == Phase.error
                  ? p.error
                  : p.text,
            ),
          ),
          const SizedBox(height: 8),
          if (connected)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _HomeDelay(core: core, palette: p, profiles: profiles),
                if (ip.isNotEmpty)
                  _HomePill(
                    palette: p,
                    child: Text(
                      '${l.publicIp} ${ltr(ip)}',
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: p.muted,
                      ),
                    ),
                  ),
                if (status.upstreamProxy.isNotEmpty)
                  _UpstreamProxyPill(
                    address: status.upstreamProxy,
                    palette: p,
                    onPressed: onOpenUpstreamProxy,
                  ),
              ],
            )
          else if (warpBusy)
            // WARP coming up, or looking for a new tunnel: a wait, said
            // before any test fails.
            problem(
              _ProblemBox(
                text: l.failWarp,
                color: warpOrange,
                icon: Icons.hourglass_top_rounded,
                tooltip: '',
              ),
            )
          else if (failing || noNetwork || gaveUp)
            // Not connecting stands out from the ordinary hints.
            problem(
              _ProblemBox(
                text: noNetwork
                    ? l.noNetwork
                    : failure != null
                    ? failure.text
                    : status.connectFailure == Failure.warp
                    ? l.failWarpGaveUp
                    : failureCodeText(l, status.connectFailure),
                // WARP still looking for a way through is a wait, not an error.
                color: warpWait ? warpOrange : p.error,
                icon: warpWait
                    ? Icons.hourglass_top_rounded
                    : Icons.error_outline_rounded,
                tooltip: noNetwork ? '' : failure?.detail ?? '',
              ),
            )
          else
            // A start failure's hint is general; the core's reason is
            // on a long press.
            Tooltip(
              message:
                  !status.connectPending && status.state.phase == Phase.error
                  ? status.state.message
                  : '',
              child: Text(
                look.hint.isNotEmpty ? look.hint : press,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(color: p.muted),
              ),
            ),
          // Where to find the proxy, on a line of its own under the delay.
          if (connected && proxyOnly && proxy != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: _HomePill(
                  palette: p,
                  child: Text(
                    '${l.modeProxyOnly} ${ltr('127.0.0.1:${portOf(proxy.listen) ?? 10810}')}${proxy.loginRequired && proxy.username.isNotEmpty ? ' · ${ltr('${proxy.username}:${proxy.password}')}' : ''}',
                    style: theme.textTheme.labelLarge?.copyWith(color: p.muted),
                  ),
                ),
              ),
            ),
          if (failure?.code == Failure.unreachable && onOpenConnection != null)
            _ConnectionSettingsButton(onPressed: onOpenConnection!),
          if (failure?.code == Failure.upstreamProxy &&
              onOpenUpstreamProxy != null)
            _ConnectionSettingsButton(
              onPressed: onOpenUpstreamProxy!,
              label: AppLocalizations.of(context).upstreamProxy,
            ),
          if (!connected &&
              status.upstreamProxy.isNotEmpty &&
              failure?.code != Failure.upstreamProxy)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Center(
                child: _UpstreamProxyPill(
                  address: status.upstreamProxy,
                  palette: p,
                  onPressed: onOpenUpstreamProxy,
                ),
              ),
            ),
          if (isLocationRefused(failure?.code ?? '') ||
              (gaveUp && isLocationRefused(status.connectFailure)))
            _RecommendedLocationButton(core: core),
          if (connected && mismatch != null)
            problem(_ExitMismatchNote(text: mismatch)),
          if (canSwitch &&
              status.systemProxySet &&
              status.systemProxyTakenBy != null)
            problem(
              _SystemProxyTakenNote(core: core, by: status.systemProxyTakenBy!),
            ),
          if (status.state.proxyPortBlocked) ...[
            const SizedBox(height: 12),
            Center(
              child: FilledButton.tonalIcon(
                onPressed: () async {
                  final port = await showPortDialog(
                    context,
                    taken: status.state.address,
                  );
                  if (port != null && context.mounted) {
                    await runShowingErrors(
                      context,
                      () => core.setProxyPort(port),
                    );
                  }
                },
                icon: const Icon(Icons.settings_ethernet_rounded),
                label: Text(l.changePort),
              ),
            ),
          ],
          if (running &&
              proxy != null &&
              !canSwitch &&
              sharedWithLan(proxy.listen)) ...[
            const SizedBox(height: 10),
            Center(child: _LanChip(port: portOf(proxy.listen) ?? 10810)),
          ],
          if (xray && connected) ...[
            const SizedBox(height: 8),
            Center(
              child: _HomePill(
                palette: p,
                child: Text(
                  '↓ ${formatBytes(Platform.isAndroid ? profiles.xrayDown : status.engine.downBytes)} · '
                  '↑ ${formatBytes(Platform.isAndroid ? profiles.xrayUp : status.engine.upBytes)}',
                  style: theme.textTheme.labelLarge?.copyWith(color: p.muted),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Center(
            child: _engineSwitch(
              context,
              p,
              core,
              profiles,
              psiphon,
              onOpenProfiles: onOpenProfiles,
            ),
          ),
          const Spacer(),
          if (settings.showAppModeSwitch && Platform.isAndroid) ...[
            ListenableBuilder(
              listenable: Listenable.merge([
                AndroidCore.mode,
                AndroidCore.appRoutingMode,
                AndroidCore.selectedAppsCount,
              ]),
              builder: (context, _) {
                final mode = AndroidCore.mode.value;
                final routing = AndroidCore.appRoutingMode.value;
                final selected = mode == 'proxy' ? 'proxy' : routing;
                final port =
                    portOf(proxy?.listen ?? '') ??
                    portOf(status.state.address) ??
                    10810;
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: _ModeSwitch(
                        palette: p,
                        selected: selected,
                        onSelected: core.switchingProxy
                            ? null
                            : (newMode) async {
                                if (newMode == 'proxy') {
                                  await runShowingErrors(
                                    context,
                                    () => AndroidCore.setMode('proxy'),
                                  );
                                } else if (newMode == 'selected') {
                                  if (AndroidCore.mode.value != 'vpn') {
                                    await runShowingErrors(
                                      context,
                                      () => AndroidCore.setMode('vpn'),
                                    );
                                  }
                                  await AndroidCore.setRoutingEnabled(true);
                                  AndroidCore.appRoutingMode.value = 'selected';
                                  try {
                                    final r = await AndroidCore.appRouting();
                                    AndroidCore.selectedAppsCount.value =
                                        r.chosenCount;
                                  } catch (_) {}
                                } else if (newMode == 'all') {
                                  if (AndroidCore.mode.value != 'vpn') {
                                    await runShowingErrors(
                                      context,
                                      () => AndroidCore.setMode('vpn'),
                                    );
                                  }
                                  await AndroidCore.setRoutingEnabled(false);
                                  AndroidCore.appRoutingMode.value = 'all';
                                }
                              },
                        onTapSelected: (modeValue) {
                          if (modeValue == 'proxy') {
                            _openPortSettings(context, status);
                          } else if (modeValue == 'all') {
                            _openAllAppsSettings();
                          }
                        },
                        modes: [
                          (
                            value: 'all',
                            icon: Icons.public_rounded,
                            label: l.modeAllApps,
                            tooltip: l.modeAllAppsHint,
                          ),
                          (
                            value: 'selected',
                            icon: Icons.apps_rounded,
                            label: l.modeSelectedApps,
                            tooltip: l.modeSelectedAppsHint,
                          ),
                          (
                            value: 'proxy',
                            icon: Icons.settings_ethernet_rounded,
                            label: l.modeProxy,
                            tooltip: '${l.proxyPort}: $port',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (selected == 'proxy')
                      Center(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => _openPortSettings(context, status),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: ShapeDecoration(
                              color: p.card,
                              shape: StadiumBorder(
                                side: BorderSide(color: p.cardBorder),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  size: 14,
                                  color: p.muted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${l.proxyPort}: $port',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: p.text,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.edit_outlined,
                                  size: 13,
                                  color: p.muted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else if (selected == 'selected')
                      Center(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () => _openBypassApps(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: ShapeDecoration(
                              color: p.card,
                              shape: StadiumBorder(
                                side: BorderSide(color: p.cardBorder),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.apps_rounded,
                                  size: 14,
                                  color: p.muted,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  l.selectedAppsCount(
                                    '${AndroidCore.selectedAppsCount.value}',
                                  ),
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: p.text,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(
                                  Directionality.of(context) ==
                                          TextDirection.rtl
                                      ? Icons.chevron_left_rounded
                                      : Icons.chevron_right_rounded,
                                  size: 16,
                                  color: p.muted,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      Center(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: _openAllAppsSettings,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            child: Text(
                              l.allTrafficThroughVpn,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: p.muted,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ] else if (!Platform.isAndroid &&
              (status.systemProxySupported || status.tunSupported)) ...[
            Center(
              child: _ModeSwitch(
                palette: p,
                selected: connectionModeShown(status),
                onSelected: core.switchingProxy || core.installingTun
                    ? null
                    : (mode) => chooseConnectionMode(context, core, mode),
                modes: [
                  (
                    value: 'clear',
                    icon: Icons.settings_ethernet_rounded,
                    label: l.modeProxy,
                    tooltip: running && proxy != null
                        ? '${l.proxyServiceActive} · ${proxy.listen}'
                        : '',
                  ),
                  if (status.systemProxySupported)
                    (
                      value: 'set',
                      icon: Icons.computer_rounded,
                      label: l.systemProxy,
                      tooltip: '',
                    ),
                  if (status.tunSupported)
                    (
                      value: 'tun',
                      icon: Icons.vpn_lock_rounded,
                      label: l.modeTun,
                      tooltip: '',
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              connectionModeHint(
                l,
                status,
                installing: core.installingTun,
                windows: defaultTargetPlatform == TargetPlatform.windows,
              ),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
            ),
            TunNote(
              core: core,
              box: (text, tooltip) => _ProblemBox(
                text: text,
                color: StatusColors.busy,
                icon: Icons.warning_amber_rounded,
                tooltip: tooltip,
              ),
            ),
          ],
          SizedBox(height: short ? 12 : 20),
          _UdpNotice(status: status, settings: settings, palette: p),
          _Notices(notices: homeNotices(status.notices)),
          if (!engine)
            _LowQuotaNotice(
              core: core,
              status: status,
              settings: settings,
              profiles: profiles,
              connected: connected,
              palette: p,
            ),
          _PsiphonErrorBox(psiphon: psiphon),
          // In Psiphon mode the two lower boxes are its country and
          // its settings; the other engines keep place + account/data.
          if (sideBySide)
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: aether
                        ? _PsiphonCountryBox(
                            core: core,
                            profiles: profiles,
                            psiphon: psiphon,
                            palette: p,
                            compact: true,
                          )
                        : _PlaceCard(
                            palette: p,
                            place: place,
                            onTap: xray
                                ? _openProfilesFor(profiles, onOpenProfiles)
                                : onOpenServers,
                            compact: true,
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: aether
                        ? _PsiphonSettingsBox(
                            core: core,
                            profiles: profiles,
                            psiphon: psiphon,
                            palette: p,
                            onOpenSettings: onOpenPsiphonSettings,
                            compact: true,
                          )
                        : engine
                        ? _BlueGateAccountCard(
                            profiles: profiles,
                            palette: p,
                            onTap: onOpenAccounts,
                            compact: true,
                          )
                        : _HomeData(
                            status: status,
                            palette: p,
                            onTap: onOpenAccounts,
                            compact: true,
                          ),
                  ),
                ],
              ),
            )
          else ...[
            if (aether)
              _PsiphonCountryBox(
                core: core,
                profiles: profiles,
                psiphon: psiphon,
                palette: p,
              )
            else
              _PlaceCard(
                palette: p,
                place: place,
                onTap: xray
                    ? _openProfilesFor(profiles, onOpenProfiles)
                    : onOpenServers,
              ),
            const SizedBox(height: 12),
            if (aether)
              _PsiphonSettingsBox(
                core: core,
                profiles: profiles,
                psiphon: psiphon,
                palette: p,
                onOpenSettings: onOpenPsiphonSettings,
              )
            else if (engine)
              _BlueGateAccountCard(
                profiles: profiles,
                palette: p,
                onTap: onOpenAccounts,
              )
            else
              _HomeData(status: status, palette: p, onTap: onOpenAccounts),
          ],
        ],
      ),
    );
  }
}

/// A neutral card on the home background: solid surface, hairline border.
/// The height of the home cards' content: the data card's ring; smaller
/// on the computer, whose controls above the cards are small.
double _homeCardContent(bool compact) => compact ? 46 : 62;

class _HomeCard extends StatelessWidget {
  const _HomeCard({
    required this.palette,
    required this.child,
    this.onTap,
    this.compact = false,
  });

  final _HomePalette palette;
  final Widget child;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) => Material(
    color: palette.card,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BgRadius.lg),
      side: BorderSide(color: palette.cardBorder),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: compact
            ? const EdgeInsetsDirectional.fromSTEB(14, 10, 8, 10)
            : const EdgeInsetsDirectional.fromSTEB(16, 14, 10, 14),
        child: child,
      ),
    ),
  );
}

/// The real delay under the state; a tap tests again. In BlueGate
/// mode the test measures the selected profile through Xray (the
/// Mozilla proxy test would report its proxy as not running).
class _HomeDelay extends StatefulWidget {
  const _HomeDelay({
    required this.core,
    required this.palette,
    required this.profiles,
  });

  final CoreController core;
  final _HomePalette palette;
  final XrayProfileStore profiles;

  @override
  State<_HomeDelay> createState() => _HomeDelayState();
}

class _HomeDelayState extends State<_HomeDelay> {
  // Tied to the profile they were measured on: switching config
  // never shows the previous config's number (audit minor 3).
  String? _testingId;
  String? _xrayMsId;
  int? _xrayMs;

  CoreController get core => widget.core;
  _HomePalette get palette => widget.palette;
  bool get _xray => widget.profiles.mode == EngineMode.xray;

  Future<void> _testXray() async {
    final profile = widget.profiles.selected;
    if (profile == null || _testingId != null) return;
    setState(() => _testingId = profile.id);
    final ms = await profileDelay(core, profile);
    widget.profiles.noteDelay(profile.id, ms);
    if (!mounted) return;
    setState(() {
      _testingId = null;
      _xrayMsId = profile.id;
      _xrayMs = ms;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final test = core.lastTest;
    final selectedId = widget.profiles.selected?.id;
    final testing = _xray
        ? _testingId == selectedId && selectedId != null
        : core.testing;
    final shownMs = _xrayMsId == selectedId
        ? _xrayMs
        : widget.profiles.delays[selectedId];
    // The core settles a figure taken during the apps' rush before it
    // reports one (proxy.settledResponseMS), so what arrives here is
    // already the figure that holds and is shown as it is.
    final (text, color) = _xray
        ? switch (shownMs) {
            null => (l.testConnection, palette.muted),
            final ms when ms < 0 => (l.testFailed, palette.error),
            final ms => (l.milliseconds(ms), delayColor(ms)),
          }
        : switch (test) {
            null => (l.testConnection, palette.muted),
            final t when !t.ok => (l.testFailed, palette.error),
            final t => (l.milliseconds(t.responseMs), delayColor(t.responseMs)),
          };
    final pill = Tooltip(
      message: '${l.realDelay} · ${l.testConnection}',
      child: Material(
        color: palette.card,
        shape: StadiumBorder(side: BorderSide(color: palette.cardBorder)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: testing
              ? null
              : _xray
              ? _testXray
              : () => runShowingErrors(context, core.runTest),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (testing)
                  const SizedBox.square(
                    dimension: 12,
                    child: CircularProgressIndicator(strokeWidth: 1.5),
                  )
                else
                  Icon(Icons.bolt_rounded, size: 16, color: color),
                const SizedBox(width: 4),
                Text(
                  text,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final status = core.status;
    // Mozilla through WARP: said under the delay. Through WARP alone the
    // location card says it already.
    final viaWarp =
        !_xray && status != null && status.warpActive && !status.warpOnly;
    if (!viaWarp) return pill;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        pill,
        const SizedBox(height: 6),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CloudflareLogo(height: 11),
            const SizedBox(width: 6),
            Text(
              l.warpHelped,
              style: theme.textTheme.labelMedium?.copyWith(
                color: palette.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// The switch: a flat disc in the state's treatment — black with a white
/// power icon when idle (white with black at night), green when connected,
/// neutral gray while connecting (the ring around it moves), red on error.
/// No glow, gradient, or shadow. It stays still otherwise: an endless
/// animation redraws the window every frame, and kept a CPU core busy even
/// with the window hidden in the tray.
class _PowerOrb extends StatelessWidget {
  const _PowerOrb({
    required this.palette,
    this.scale = 1,
    this.autofocus = false,
    required this.on,
    required this.accent,
    required this.busy,
    this.connecting = false,
    required this.tooltip,
    required this.onPressed,
  });

  final _HomePalette palette;

  /// The size against a phone's: smaller on a low screen (a TV).
  final double scale;
  final bool autofocus;
  final bool on;

  /// The state's color: connected green, error red, busy/idle gray.
  final Color accent;
  final bool busy;

  /// The core is connecting, which can take a while. The ring moves so the
  /// wait reads as expected progress rather than a stuck button.
  final bool connecting;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final area = 250.0 * scale;
    final ring = 186.0 * scale;
    final disc = 148.0 * scale;
    final waiting = busy || connecting;
    // The disc's flat treatment by state.
    final (discColor, iconColor) = switch ((waiting, on, accent)) {
      (true, _, _) => (p.dark ? BgColors.gray800 : BgColors.gray200, p.text),
      (_, true, final a) when a == p.connected => (
        BgColors.statusGreen,
        BgColors.white,
      ),
      (_, _, final a) when a == p.error => (BgColors.statusRed, BgColors.white),
      _ => (p.text, p.bg),
    };
    return Tooltip(
      message: tooltip,
      child: SizedBox.square(
        dimension: area,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            Container(
              width: ring,
              height: ring,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: p.cardBorder, width: 1.5),
              ),
            ),
            // Connecting can take a while when Mozilla is slow to answer,
            // so the ring keeps moving to show the wait is expected and
            // something is still happening.
            if (waiting) _ConnectingRing(size: ring, color: p.busy),
            AnimatedContainer(
              key: const ValueKey('power-disc'),
              duration: BgMotion.of(context, const Duration(milliseconds: 400)),
              width: disc,
              height: disc,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: discColor,
              ),
              child: Material(
                type: MaterialType.transparency,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: Semantics(
                  button: true,
                  enabled: !busy,
                  label: tooltip,
                  child: InkWell(
                    autofocus: autofocus,
                    onTap: busy ? null : onPressed,
                    child: Icon(
                      Icons.power_settings_new_rounded,
                      size: 58 * scale,
                      color: iconColor,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The moving ring shown while the core connects: an arc travelling around
/// the switch with the outline breathing behind it, so a wait of half a
/// minute reads as work in progress instead of a button that did nothing.
///
/// Kept deliberately cheap. It is the only thing that animates: a widget of
/// its own, so the switch's gradients and shadows are built once and not
/// touched again; a [RepaintBoundary], so its frames repaint nothing else;
/// and strokes only, since a blur or a shadow is what makes an animation
/// expensive. The ticker exists only while this widget does, so a connected
/// or idle app animates nothing at all.
class _ConnectingRing extends StatefulWidget {
  const _ConnectingRing({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  State<_ConnectingRing> createState() => _ConnectingRingState();
}

class _ConnectingRingState extends State<_ConnectingRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _turn = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  )..repeat();

  @override
  void dispose() {
    _turn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // With the system's animations off, the ring is drawn once and stands
    // still: the state is still visible, nothing keeps waking the screen.
    final still = MediaQuery.of(context).disableAnimations;
    if (still && _turn.isAnimating) {
      _turn.stop();
    } else if (!still && !_turn.isAnimating) {
      _turn.repeat();
    }
    return RepaintBoundary(
      child: SizedBox.square(
        dimension: widget.size,
        child: CustomPaint(
          painter: _ConnectingArc(_turn, widget.color, still: still),
        ),
      ),
    );
  }
}

class _ConnectingArc extends CustomPainter {
  // The controller drives the repaints, so build is not run per frame.
  _ConnectingArc(this.turn, this.color, {this.still = false})
    : super(repaint: turn);

  final Animation<double> turn;
  final Color color;

  /// Animations are off: one frame, at a resting position.
  final bool still;

  @override
  void paint(Canvas canvas, Size size) {
    final t = still ? 0.0 : turn.value;
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final circle = Rect.fromCircle(center: center, radius: radius);

    // Only this arc is drawn. A ring here would sit on the switch's own
    // outline and add its colour to it, which made the whole circle read as
    // a solid band.
    //
    // The head goes round at a steady rate while the tail falls back and
    // catches up, so the arc stretches and gathers instead of speeding up
    // and slowing down, which looked like a stutter.
    const short = math.pi / 7;
    const long = math.pi * 0.85;
    final head = 2 * math.pi * t - math.pi / 2;
    final grow = 0.5 - 0.5 * math.cos(2 * math.pi * t);
    final sweep = still ? math.pi / 3 : short + (long - short) * grow;
    final start = head - sweep;

    // One flat neutral stroke; the dot at the head leads the eye.
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(circle, start, sweep, false, paint);

    // A dot at the head, which gives the motion something to lead with.
    canvas.drawCircle(
      center + Offset(math.cos(head), math.sin(head)) * radius,
      2.4,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(_ConnectingArc old) =>
      old.color != color || old.still != still;
}

/// The data used of the active account: a ring that fills as it is used,
/// in the quota's color, and the amount in large type.
class _HomeData extends StatelessWidget {
  const _HomeData({
    required this.status,
    required this.palette,
    this.onTap,
    this.compact = false,
  });

  final CoreStatus status;
  final _HomePalette palette;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = palette;
    final muted = theme.textTheme.bodySmall?.copyWith(color: p.muted);
    final a = status.activeAccount;
    final usage = a?.usage;
    Widget body;
    if (a != null && usage != null && usage.unlimited) {
      // The same shape as a quota that has a limit, so the card keeps its
      // height and its weight on the page: the ring is simply full, with the
      // sign for "no limit" in the middle instead of a percentage.
      body = Row(
        children: [
          SizedBox.square(
            dimension: _homeCardContent(compact),
            child: CustomPaint(
              painter: _QuotaRing(
                value: 1,
                color: theme.colorScheme.primary,
                track: p.text.withValues(alpha: 0.08),
              ),
              child: Center(
                child: Icon(
                  Icons.all_inclusive_rounded,
                  size: compact ? 20 : 26,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.monthlyData, style: muted),
                Text(
                  l.unlimited,
                  style:
                      (compact
                              ? theme.textTheme.titleSmall
                              : theme.textTheme.titleMedium)
                          ?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: p.text,
                          ),
                ),
              ],
            ),
          ),
        ],
      );
    } else if (a == null || usage == null) {
      body = Row(
        children: [
          Icon(
            a == null
                ? Icons.person_add_alt_rounded
                : Icons.all_inclusive_rounded,
            color: p.muted,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              a == null ? l.noActiveAccount : l.quotaNotRead,
              style: theme.textTheme.titleMedium?.copyWith(color: p.text),
            ),
          ),
        ],
      );
    } else {
      final used = usage.usedBytes.clamp(0, usage.limitBytes);
      final fraction = usage.limitBytes == 0 ? 0.0 : used / usage.limitBytes;
      final color = quotaColor(fraction * 100, status.thresholdPercent);
      body = Row(
        children: [
          SizedBox.square(
            dimension: _homeCardContent(compact),
            child: CustomPaint(
              painter: _QuotaRing(
                value: fraction,
                color: color,
                track: p.text.withValues(alpha: 0.08),
              ),
              child: Center(
                child: Text(
                  ltr('${(fraction * 100).round()}%'),
                  style:
                      (compact
                              ? theme.textTheme.labelMedium
                              : theme.textTheme.titleSmall)
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: p.text,
                          ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.dataUsedTitle, style: muted),
                Text(
                  formatBytes(used),
                  style:
                      (compact
                              ? theme.textTheme.titleLarge
                              : theme.textTheme.headlineSmall)
                          ?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: p.text,
                          ),
                ),
                Text(
                  [
                    l.dataLeftOf(formatBytes(usage.limitBytes)),
                    if (usage.resetAt != null)
                      l.resets(formatDate(l, usage.resetAt!)),
                  ].join(' · '),
                  style: muted,
                ),
              ],
            ),
          ),
        ],
      );
    }
    return _HomeCard(
      palette: p,
      onTap: onTap,
      compact: compact,
      child: Row(
        children: [
          Expanded(child: body),
          Icon(
            Directionality.of(context) == TextDirection.rtl
                ? Icons.chevron_left_rounded
                : Icons.chevron_right_rounded,
            color: p.muted,
          ),
        ],
      ),
    );
  }
}

class _QuotaRing extends CustomPainter {
  _QuotaRing({required this.value, required this.color, required this.track});

  final double value;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, 2 * math.pi, false, paint..color = track);
    if (value > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * value.clamp(0.0, 1.0),
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_QuotaRing old) =>
      old.value != value || old.color != color || old.track != track;
}

/// The proxy's address on the local network, for other devices; a tap
/// copies it.
class _LanChip extends StatefulWidget {
  const _LanChip({required this.port});

  final int port;

  @override
  State<_LanChip> createState() => _LanChipState();
}

class _LanChipState extends State<_LanChip> {
  String? _ip;

  @override
  void initState() {
    super.initState();
    lanAddress().then((ip) {
      if (mounted) setState(() => _ip = ip);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ip = _ip;
    if (ip == null) return const SizedBox.shrink();
    final address = '$ip:${widget.port}';
    return ActionChip(
      avatar: const Icon(Icons.lan_outlined, size: 18),
      label: Text(l.lanAddress(ltr(address))),
      onPressed: () {
        Clipboard.setData(ClipboardData(text: address));
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l.copied(address)),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 2),
          ),
        );
      },
    );
  }
}

/// Refusals dismissed in this session, by [Notice.key]; a newer refusal of
/// the same kind shows again.
final _dismissedNotices = <String>{};

/// Notes on requests the proxy refused in the last minutes: a port
/// Mozilla's proxy does not connect to, or UDP.
class _Notices extends StatefulWidget {
  const _Notices({required this.notices});

  final List<Notice> notices;

  @override
  State<_Notices> createState() => _NoticesState();
}

class _NoticesState extends State<_Notices> {
  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final shown = [
      for (final n in widget.notices)
        if (!_dismissedNotices.contains(n.key) &&
            (n.kind == 'port' || n.kind == 'command'))
          n,
    ];
    if (shown.isEmpty) return const SizedBox.shrink();
    return Column(
      children: [
        for (final n in shown)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Container(
              padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 6, 10),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(BgRadius.md),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.info_outline_rounded,
                      color: StatusColors.busy,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          n.kind == 'port'
                              ? l.noticePort(n.detail)
                              : l.noticeCommand,
                          style: theme.textTheme.bodySmall,
                        ),
                        if (n.last != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            [
                              l.noticeTimes(n.count, formatAgo(l, n.last!)),
                              if (n.hosts.isNotEmpty) n.hosts.join(', '),
                            ].join(' · '),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: l.dismiss,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.close_rounded, size: 16),
                    onPressed: () =>
                        setState(() => _dismissedNotices.add(n.key)),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _UdpNotice extends StatefulWidget {
  const _UdpNotice({
    required this.status,
    required this.settings,
    required this.palette,
  });

  final CoreStatus status;
  final AppSettings settings;
  final _HomePalette palette;

  @override
  State<_UdpNotice> createState() => _UdpNoticeState();
}

class _UdpNoticeState extends State<_UdpNotice> {
  static const _showFor = Duration(seconds: 60);

  /// The program the card is out for, and whether its minute is over; the
  /// minute starts when the card can first be seen (the window is shown, the
  /// app in front), also when the home page is built again meanwhile.
  static String? _shownFor;
  static bool _over = false;
  static Timer? _minute;
  static final _changed = ValueNotifier(0);

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _changed.addListener(_rebuild);
    // Shown from the tray, or the app brought to the front: seen now.
    _lifecycle = AppLifecycleListener(onStateChange: (_) => _rebuild());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _changed.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  /// Whether the user can see the home page now.
  static bool get _seen {
    final state = WidgetsBinding.instance.lifecycleState;
    return (state == AppLifecycleState.resumed ||
            state == AppLifecycleState.inactive) &&
        !Updates.windowHidden();
  }

  /// Whether to show the card for [program] ("" for none) now.
  bool _visible(String program) {
    if (program.isEmpty) {
      // The TUN stopped, or the program skips the VPN now: a later refusal
      // shows again.
      _shownFor = null;
      _over = false;
      _minute?.cancel();
      _minute = null;
      return false;
    }
    if (program != _shownFor) {
      _shownFor = program;
      _over = false;
      _minute?.cancel();
      _minute = null;
    }
    if (!_over && _minute == null && _seen) {
      _minute = Timer(_showFor, () {
        _over = true;
        _changed.value++;
      });
    }
    return !_over;
  }

  /// A program by the name people know: without ".exe".
  static String _label(String program) => program.toLowerCase().endsWith('.exe')
      ? program.substring(0, program.length - 4)
      : program;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.settings,
    builder: (context, _) {
      final status = widget.status, settings = widget.settings;
      final tun = status.tun;
      final refused = status.tunMode && tun != null && tun.on
          ? tun.refusedUdp
          : '';
      if (!_visible(refused) ||
          !tun!.programsSupported ||
          !settings.udpNotice) {
        return const SizedBox.shrink();
      }
      final program = refused;
      final l = AppLocalizations.of(context);
      final theme = Theme.of(context);
      final p = widget.palette;
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: p.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BgRadius.lg),
            side: BorderSide(color: p.cardBorder),
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 8, 6, 8),
            child: Row(
              children: [
                Icon(Icons.warning_amber_rounded, color: p.muted),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l.udpNoticeBody(ltr(_label(program))),
                    style: theme.textTheme.bodyMedium?.copyWith(color: p.text),
                  ),
                ),
                const SizedBox(width: 8),
                // The style starts from the theme, for its font.
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: p.muted,
                    visualDensity: VisualDensity.compact,
                    textStyle: theme.textTheme.labelLarge,
                  ),
                  onPressed: () => settings.update(udpNotice: false),
                  icon: const Icon(Icons.visibility_off_outlined, size: 18),
                  label: Text(l.dontShowAgain),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// When the user connects and the active account is nearly used up with
/// no other account to take over: adding an account gives another month's
/// data. Shown once per connection, for a minute; closed, it stays away for
/// a day.
class _LowQuotaNotice extends StatefulWidget {
  const _LowQuotaNotice({
    required this.core,
    required this.status,
    required this.settings,
    required this.profiles,
    required this.connected,
    required this.palette,
  });

  final CoreController core;
  final CoreStatus status;
  final AppSettings settings;
  final XrayProfileStore profiles;
  final bool connected;
  final _HomePalette palette;

  @override
  State<_LowQuotaNotice> createState() => _LowQuotaNoticeState();
}

class _LowQuotaNoticeState extends State<_LowQuotaNotice> {
  /// Below this much left, the account is running out.
  static const _left = 5 << 30;
  static const _showFor = Duration(seconds: 60);
  static const _quiet = Duration(hours: 24);

  /// The connection it was shown for (the proxy's start), and whether its
  /// minute is over: once per connection, also when the home page is
  /// built again meanwhile.
  static DateTime? _shownFor;
  static bool _started = false;
  static bool _over = false;
  static Timer? _minute;
  static final _changed = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _changed.addListener(_rebuild);
  }

  @override
  void dispose() {
    _changed.removeListener(_rebuild);
    super.dispose();
  }

  void _rebuild() {
    if (mounted) setState(() {});
  }

  bool get _due {
    final active = widget.status.activeAccount;
    final usage = active?.usage;
    if (!widget.connected || active == null || usage == null) return false;
    if (usage.unlimited || usage.limitBytes == 0) return false;
    if (usage.remainingBytes >= _left) return false;
    // Another account that can take over: the app moves to it by itself.
    final others = widget.core.accounts?.accounts ?? const <Account>[];
    final spare = others.any(
      (a) =>
          a.id != active.id &&
          a.enabled &&
          a.status == AccountStatus.ready &&
          (a.usage?.unlimited == true ||
              (a.usage?.remainingBytes ?? 0) >= _left),
    );
    if (spare) return false;
    final closed = widget.settings.lowQuotaDismissedAt;
    return closed == null || DateTime.now().difference(closed) >= _quiet;
  }

  /// Whether to show it now; the minute starts at the first look of a
  /// connection.
  bool _visible() {
    if (!_due) return false;
    final connection = widget.status.proxy?.startedAt;
    if (!_started || _shownFor != connection) {
      _started = true;
      _shownFor = connection;
      _over = false;
      _minute?.cancel();
      _minute = Timer(_showFor, () {
        _over = true;
        _changed.value++;
      });
    }
    return !_over;
  }

  @override
  Widget build(BuildContext context) {
    if (!_visible()) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = widget.palette;
    final usage = widget.status.activeAccount!.usage!;
    String rounded(int bytes) => formatBytes(bytes).replaceAll('.0 ', ' ');
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: p.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BgRadius.lg),
          side: BorderSide(color: p.cardBorder),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 6, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.data_usage_rounded,
                      color: BgColors.statusRed,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l.lowQuotaNotice(rounded(usage.limitBytes)),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: p.text,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: l.close,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close_rounded, size: 18, color: p.muted),
                    onPressed: () {
                      widget.settings.update(
                        lowQuotaDismissedAt: DateTime.now(),
                      );
                      setState(() {});
                    },
                  ),
                ],
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: widget.profiles.can(Entitlement.addAccount)
                      ? () => startAddAccount(
                          context,
                          widget.core,
                          widget.settings,
                        )
                      : null,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
                  label: Text(l.addAccount),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
