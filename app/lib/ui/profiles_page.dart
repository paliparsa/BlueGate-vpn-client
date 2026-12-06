import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../core/core_controller.dart';
import '../core/engine_actions.dart';
import '../core/license.dart';
import '../core/xray_android.dart';
import '../core/xray_profiles.dart';
import '../l10n/app_localizations.dart';
import '../platform.dart';
import 'design.dart';
import 'format.dart';
import 'widgets.dart';

/// The BlueGate (Xray) profiles: hand-added links and subscriptions,
/// the selected one, and its delay. Choosing a profile while BlueGate
/// is connected moves the connection to it.
class ProfilesPage extends StatefulWidget {
  const ProfilesPage({
    super.key,
    required this.core,
    required this.store,
    this.openExternal,
  });

  final CoreController core;
  final XrayProfileStore store;

  /// Opens the shop bot link; injectable for tests.
  final Future<bool> Function(String)? openExternal;

  @override
  State<ProfilesPage> createState() => _ProfilesPageState();
}

class _ProfilesPageState extends State<ProfilesPage> {
  String _query = '';
  bool _testingAll = false;
  final Set<String> _updating = {};
  bool _licenseBusy = false;

  /// 0 = BlueGate (license) tab, 1 = my profiles/subscriptions.
  int _tab = 1;

  @override
  void initState() {
    super.initState();
    if (_store.hasLicense || _store.openBlueGateTabOnce) _tab = 0;
    _store.openBlueGateTabOnce = false;
    unawaited(XrayAndroid.setSecureScreen(_tab == 0));
    // Fresh configs and entitlement state when the page opens.
    if (_store.hasLicense) {
      unawaited(refreshLicense(_core, _store));
    }
    unawaited(_store.autoUpdateSubscriptions());
  }

  @override
  void dispose() {
    unawaited(XrayAndroid.setSecureScreen(false));
    super.dispose();
  }

  void _setTab(int tab) {
    setState(() => _tab = tab);
    unawaited(XrayAndroid.setSecureScreen(tab == 0));
  }

  CoreController get _core => widget.core;
  XrayProfileStore get _store => widget.store;

  Future<void> _ping(XrayProfile profile) async {
    _store.noteTesting(profile.id);
    final ms = await profileDelay(_core, profile);
    if (mounted) _store.noteDelay(profile.id, ms);
  }

  Future<void> _pingAll(List<XrayProfile> profiles) async {
    if (_testingAll) return;
    setState(() => _testingAll = true);
    // A few at a time: each test opens its own engine instance.
    final queue = [...profiles];
    Future<void> worker() async {
      while (queue.isNotEmpty && mounted) {
        await _ping(queue.removeAt(0));
      }
    }

    await Future.wait([for (var i = 0; i < 4; i++) worker()]);
    if (mounted) setState(() => _testingAll = false);
  }

  Future<void> _choose(XrayProfile profile) async {
    _store.select(profile.id);
    if (_store.mode == EngineMode.xray) {
      await runShowingErrors(
        context,
        () => applySelectedProfile(_core, _store),
      );
    }
  }

  Future<void> _addProfile() async {
    final l = AppLocalizations.of(context);
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.addProfile),
        content: SizedBox(
          width: 480,
          child: TextField(
            controller: controller,
            autofocus: true,
            minLines: 3,
            maxLines: 8,
            decoration: InputDecoration(hintText: l.profileLinksHint),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l.addProfile),
          ),
        ],
      ),
    );
    if (text == null || !mounted) return;
    final result = _store.addLinks(text);
    if (result.added == 0) {
      showError(context, l.invalidProfileLink);
    } else {
      showError(context, l.profilesAdded(result.added));
    }
  }

  Future<void> _addSubscription() async {
    final l = AppLocalizations.of(context);
    final name = TextEditingController();
    final url = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.addSubscription),
        content: SizedBox(
          width: 480,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: InputDecoration(labelText: l.subscriptionName),
              ),
              const SizedBox(height: BgSpacing.md),
              TextField(
                controller: url,
                autofocus: true,
                keyboardType: TextInputType.url,
                decoration: InputDecoration(labelText: l.subscriptionUrl),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.addSubscription),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      final sub = await _store.addSubscription(name.text, url.text);
      if (mounted) {
        showError(context, l.profilesAdded(_store.countOf(sub.id)));
      }
    } on Exception catch (e) {
      if (mounted) showError(context, _readable(e));
    }
  }

  String _readable(Exception e) => switch (e) {
    FormatException(message: final m) => m.toString(),
    _ => '$e',
  };

  Future<void> _update(XraySubscription sub) async {
    if (!_updating.add(sub.id)) return;
    setState(() {});
    try {
      final result = await _store.updateSubscription(sub.id);
      if (mounted) {
        showError(
          context,
          AppLocalizations.of(context).profilesAdded(result.added),
        );
      }
      if (_store.mode == EngineMode.xray && mounted) {
        await runShowingErrors(
          context,
          () => applySelectedProfile(_core, _store),
        );
      }
    } on Exception catch (e) {
      if (mounted) showError(context, _readable(e));
    } finally {
      _updating.remove(sub.id);
      if (mounted) setState(() {});
    }
  }

  Future<bool> _confirm(String title) async {
    final l = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(title),
              ),
            ],
          ),
        ) ??
        false;
  }

  String _licenseErrorText(LicenseErrorKind kind) {
    final l = AppLocalizations.of(context);
    return switch (kind) {
      LicenseErrorKind.invalidCode => l.licenseErrInvalid,
      LicenseErrorKind.revoked => l.licenseErrRevoked,
      LicenseErrorKind.expired => l.licenseErrExpired,
      LicenseErrorKind.depleted => l.licenseErrDepleted,
      LicenseErrorKind.disabled => l.licenseErrDisabled,
      LicenseErrorKind.deviceLimit => l.licenseErrDeviceLimit,
      LicenseErrorKind.rateLimited => l.licenseErrRate,
      LicenseErrorKind.upstream => l.licenseErrUpstream,
      LicenseErrorKind.busy => l.licenseErrBusy,
      LicenseErrorKind.unauthorized => l.licenseErrUnauthorized,
      LicenseErrorKind.network => l.licenseErrNetwork,
      LicenseErrorKind.unknown => l.licenseErrUnknown,
    };
  }

  Future<void> _activateLicense() async {
    final l = AppLocalizations.of(context);
    final controller = TextEditingController();
    String? error;
    var busy = false;
    final done = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l.licenseActivate),
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l.licenseHint),
                const SizedBox(height: BgSpacing.md),
                TextField(
                  controller: controller,
                  autofocus: true,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  enableSuggestions: false,
                  inputFormatters: [_LicenseCodeFormatter()],
                  decoration: InputDecoration(
                    labelText: l.licenseCodeLabel,
                    hintText: l.licenseCodeHint,
                    errorText: error,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: busy ? null : () => Navigator.pop(context, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (!isValidLicenseCode(controller.text)) {
                        setState(() => error = l.licenseErrInvalid);
                        return;
                      }
                      setState(() {
                        busy = true;
                        error = null;
                      });
                      try {
                        await activateLicense(_core, _store, controller.text);
                        if (context.mounted) Navigator.pop(context, true);
                      } on LicenseException catch (e) {
                        setState(() {
                          busy = false;
                          error = _licenseErrorText(e.kind);
                        });
                      }
                    },
              child: busy
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l.licenseActivate),
            ),
          ],
        ),
      ),
    );
    if (done == true && mounted) {
      _setTab(0);
      showError(context, l.licenseActivated);
    }
  }

  Future<void> _refreshLicense() async {
    if (_licenseBusy) return;
    setState(() => _licenseBusy = true);
    final wasActive = _store.licenseActive;
    await refreshLicense(_core, _store, force: true);
    if (!mounted) return;
    setState(() => _licenseBusy = false);
    final l = AppLocalizations.of(context);
    if (!_store.licenseActive && _store.licenseError != null) {
      showError(context, _licenseErrorText(_store.licenseError!));
    } else if (wasActive || _store.licenseActive) {
      showError(context, l.licenseRefreshed);
    }
  }

  Future<void> _deactivateLicense() async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.licenseDeactivate),
        content: Text(l.licenseDeactivateConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.licenseDeactivate),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _licenseBusy = true);
    await deactivateLicense(_core, _store);
    if (mounted) setState(() => _licenseBusy = false);
  }

  /// Trial, purchase, and renewal all start in the shop bot.
  Future<void> _openBot(String url) async {
    final opened = await (widget.openExternal ?? openUrl)(url);
    if (!opened && mounted) {
      showError(context, AppLocalizations.of(context).licenseBotOpenFailed);
    }
  }

  Future<void> _scanQr() async {
    final l = AppLocalizations.of(context);
    final text = await XrayAndroid.scanQr();
    if (text == null || !mounted) return;
    final result = _store.addLinks(text);
    showError(
      context,
      result.added == 0 ? l.qrScanFailed : l.profilesAdded(result.added),
    );
  }

  /// A manual profile's link as a QR code. License configs never get
  /// here: their rows have no menu at all.
  Future<void> _showQr(XrayProfile profile) async {
    final l = AppLocalizations.of(context);
    QrImage? image;
    try {
      image = QrImage(QrCode(payload: QrPayload.fromString(profile.link)));
    } on Exception {
      image = null;
    }
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(profile.name),
        content: SizedBox.square(
          dimension: 260,
          child: image == null
              ? Center(child: Text(l.qrScanFailed))
              : DecoratedBox(
                  decoration: const BoxDecoration(color: BgColors.white),
                  child: CustomPaint(painter: _QrPainter(image)),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancel),
          ),
        ],
      ),
    );
  }

  Future<void> _applySettings() async {
    await runShowingErrors(context, () => applyXraySettings(_core, _store));
  }

  /// Routing, remote DNS, sniffing, mux, sort, and subscription
  /// auto-update. Engine settings re-apply to a live connection.
  Widget _settingsCard() {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    Widget chips<T>(
      List<(T, String)> options,
      T value,
      ValueChanged<T> onPick,
    ) {
      return Wrap(
        spacing: BgSpacing.sm,
        runSpacing: BgSpacing.sm,
        children: [
          for (final (option, label) in options)
            ChoiceChip(
              label: Text(label),
              selected: option == value,
              onSelected: option == value ? null : (_) => onPick(option),
            ),
        ],
      );
    }

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(bottom: BgSpacing.sm),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.brightness == Brightness.dark
            ? BgColors.darkCard
            : BgColors.white,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(BgRadius.lg),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: BgSpacing.lg),
          childrenPadding: const EdgeInsets.fromLTRB(
            BgSpacing.lg,
            0,
            BgSpacing.lg,
            BgSpacing.lg,
          ),
          shape: const Border(),
          collapsedShape: const Border(),
          leading: const BgIconTile(Icons.tune_rounded),
          title: Text(
            l.xraySettings,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label(l.xrayRouting),
                chips<XrayRouting>(
                  [
                    (XrayRouting.global, l.xrayRoutingGlobal),
                    (XrayRouting.bypassLan, l.xrayRoutingBypassLan),
                    (XrayRouting.bypassCnIr, l.xrayRoutingBypassCnIr),
                  ],
                  _store.routing,
                  (v) {
                    _store.setRouting(v);
                    unawaited(_applySettings());
                  },
                ),
                const SizedBox(height: BgSpacing.lg),
                _RemoteDnsField(
                  initial: _store.remoteDns,
                  onApply: (v) {
                    _store.setRemoteDns(v);
                    unawaited(_applySettings());
                  },
                ),
                const SizedBox(height: BgSpacing.sm),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.xraySniffing),
                  subtitle: Text(l.xraySniffingHint),
                  value: _store.sniffing,
                  onChanged: (v) {
                    _store.setSniffing(v);
                    unawaited(_applySettings());
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l.xrayMux),
                  subtitle: Text(l.xrayMuxHint),
                  value: _store.mux,
                  onChanged: (v) {
                    _store.setMux(v);
                    unawaited(_applySettings());
                  },
                ),
                const SizedBox(height: BgSpacing.md),
                label(l.profilesSort),
                chips<ProfileSort>(
                  [
                    (ProfileSort.none, l.profilesSortNone),
                    (ProfileSort.name, l.profilesSortName),
                    (ProfileSort.delay, l.profilesSortDelay),
                  ],
                  _store.sort,
                  _store.setSort,
                ),
                const SizedBox(height: BgSpacing.lg),
                label(l.subscriptionAutoUpdate),
                chips<int>(
                  [
                    (0, l.subscriptionAutoUpdateOff),
                    (6, l.subscriptionAutoUpdateHours(6)),
                    (12, l.subscriptionAutoUpdateHours(12)),
                    (24, l.subscriptionAutoUpdateHours(24)),
                  ],
                  _store.subAutoUpdateHours,
                  (v) {
                    _store.setSubAutoUpdateHours(v);
                    unawaited(_store.autoUpdateSubscriptions());
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The BlueGate license card: activation entry, or the plan,
  /// quota, devices, and refresh/deactivate once activated.
  Widget _licenseCard() {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final info = _store.licenseInfo;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.brightness == Brightness.dark
            ? BgColors.darkCard
            : BgColors.white,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(BgRadius.lg),
      ),
      child: Padding(
        padding: const EdgeInsets.all(BgSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const BgIconTile(Icons.key_rounded),
                const SizedBox(width: BgSpacing.md),
                Expanded(
                  child: Text(
                    l.licenseTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (_store.hasLicense)
                  BgStatusCapsule(
                    label: _store.licenseActive
                        ? l.licenseActive
                        : l.licenseInactive,
                    kind: _store.licenseActive
                        ? BgStatusKind.connected
                        : BgStatusKind.error,
                  ),
              ],
            ),
            const SizedBox(height: BgSpacing.md),
            if (!_store.hasLicense) ...[
              Text(
                l.licenseStorefrontHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: BgSpacing.md),
              for (final benefit in [
                l.licenseBenefitAuto,
                l.licenseBenefitQuota,
                l.licenseBenefitOneTap,
                l.licenseBenefitDevices,
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: BgSpacing.sm),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_rounded,
                        size: 18,
                        color: BgColors.statusGreen,
                      ),
                      const SizedBox(width: BgSpacing.sm),
                      Expanded(child: Text(benefit)),
                    ],
                  ),
                ),
              const SizedBox(height: BgSpacing.sm),
              Wrap(
                spacing: BgSpacing.sm,
                runSpacing: BgSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: () => _openBot(blueGateTrialUrl),
                    icon: const Icon(Icons.bolt_rounded, size: 18),
                    label: Text(l.licenseFreeTrial),
                  ),
                  OutlinedButton.icon(
                    onPressed: () => _openBot(blueGateBuyUrl),
                    icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                    label: Text(l.licenseBuy),
                  ),
                  TextButton.icon(
                    onPressed: _activateLicense,
                    icon: const Icon(Icons.key_rounded, size: 18),
                    label: Text(l.licenseHaveCode),
                  ),
                ],
              ),
            ] else if (info != null) ...[
              if (info.planName.isNotEmpty)
                Text(
                  info.planName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              const SizedBox(height: BgSpacing.sm),
              Text(
                [
                  info.expiryTime == 0
                      ? l.licenseNoExpiry
                      : l.licenseExpiry(
                          formatDate(
                            l,
                            DateTime.fromMillisecondsSinceEpoch(
                              info.expiryTime,
                            ),
                          ),
                        ),
                  l.licenseDevices(info.deviceCount, info.deviceCap),
                ].join(' · '),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: BgSpacing.sm),
              if (info.totalBytes > 0) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(BgRadius.pill),
                  child: LinearProgressIndicator(
                    value: (info.usedBytes / info.totalBytes).clamp(0, 1),
                    minHeight: 6,
                    backgroundColor: scheme.surfaceContainerLow,
                    color: scheme.primary,
                  ),
                ),
                const SizedBox(height: BgSpacing.xs),
                Text(
                  l.licenseQuota(
                    formatBytes(info.usedBytes),
                    formatBytes(info.totalBytes),
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ] else
                Text(
                  l.licenseUnlimited,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              if (!_store.licenseActive && _store.licenseError != null) ...[
                const SizedBox(height: BgSpacing.sm),
                Text(
                  _licenseErrorText(_store.licenseError!),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: BgColors.statusRed,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (_store.licenseActive && info.needsRenewal()) ...[
                const SizedBox(height: BgSpacing.md),
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: BgColors.statusRed),
                    borderRadius: BorderRadius.circular(BgRadius.md),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(BgSpacing.md),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.schedule_rounded,
                          size: 20,
                          color: BgColors.statusRed,
                        ),
                        const SizedBox(width: BgSpacing.sm),
                        Expanded(
                          child: Text(
                            info.quotaAlmostUsed && !info.expiringSoon()
                                ? l.licenseQuotaAlmost
                                : l.licenseRenewSoon,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SizedBox(height: BgSpacing.md),
              Wrap(
                spacing: BgSpacing.sm,
                runSpacing: BgSpacing.sm,
                children: [
                  if (!_store.licenseActive || info.needsRenewal())
                    FilledButton.icon(
                      onPressed: () => _openBot(blueGateBuyUrl),
                      icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                      label: Text(
                        _store.licenseActive ? l.licenseRenew : l.licenseBuy,
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: _licenseBusy ? null : _refreshLicense,
                    icon: _licenseBusy
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(l.licenseRefresh),
                  ),
                  OutlinedButton.icon(
                    onPressed: _licenseBusy ? null : _deactivateLicense,
                    icon: const Icon(Icons.key_off_rounded, size: 18),
                    label: Text(l.licenseDeactivate),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: _store,
      builder: (context, _) {
        final query = _query.trim().toLowerCase();
        bool matches(XrayProfile p) =>
            query.isEmpty ||
            p.name.toLowerCase().contains(query) ||
            p.server.toLowerCase().contains(query) ||
            p.protocol.contains(query);
        final licenseProfiles = _store.sorted(
          _store.profiles.where(
            (p) => p.subscriptionId == XrayProfileStore.licenseSubscriptionId,
          ),
        );
        final visible = _store.profiles
            .where(
              (p) =>
                  p.subscriptionId != XrayProfileStore.licenseSubscriptionId &&
                  matches(p),
            )
            .toList();
        final manual = visible.where((p) => p.subscriptionId == null);
        final mineCount = _store.profiles
            .where(
              (p) => p.subscriptionId != XrayProfileStore.licenseSubscriptionId,
            )
            .length;
        return ListView(
          padding: pagePadding(context),
          children: [
            Row(
              children: [
                Expanded(child: PageTitle(l.navProfiles)),
                _EngineSwitch(core: _core, store: _store),
              ],
            ),
            const SizedBox(height: BgSpacing.lg),
            _tabSwitch(),
            const SizedBox(height: BgSpacing.lg),
            _settingsCard(),
            const SizedBox(height: BgSpacing.lg),
            if (_tab == 0) ...[
              _licenseCard(),
              if (licenseProfiles.isNotEmpty) ...[
                BgSectionHeader(l.engineBlueGate),
                _group(licenseProfiles),
                const SizedBox(height: BgSpacing.md),
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: _testingAll
                        ? null
                        : () => _pingAll(licenseProfiles),
                    icon: _testingAll
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.speed_rounded, size: 18),
                    label: Text(l.testAllProfiles),
                  ),
                ),
              ],
            ] else ...[
              Wrap(
                spacing: BgSpacing.sm,
                runSpacing: BgSpacing.sm,
                children: [
                  FilledButton.icon(
                    onPressed: _addProfile,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l.addProfile),
                  ),
                  if (Platform.isAndroid)
                    OutlinedButton.icon(
                      onPressed: _scanQr,
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                      label: Text(l.scanQr),
                    ),
                  OutlinedButton.icon(
                    onPressed: _addSubscription,
                    icon: const Icon(Icons.cloud_download_outlined, size: 18),
                    label: Text(l.addSubscription),
                  ),
                  OutlinedButton.icon(
                    onPressed: visible.isEmpty || _testingAll
                        ? null
                        : () => _pingAll(visible),
                    icon: _testingAll
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.speed_rounded, size: 18),
                    label: Text(l.testAllProfiles),
                  ),
                ],
              ),
              if (mineCount > 8) ...[
                const SizedBox(height: BgSpacing.md),
                TextField(
                  onChanged: (v) => setState(() => _query = v),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: l.profilesSearchHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                  ),
                ),
              ],
              if (mineCount == 0)
                Padding(
                  padding: const EdgeInsets.only(top: BgSpacing.xxxl),
                  child: BgEmptyState(
                    icon: Icons.list_alt_rounded,
                    title: l.profilesEmpty,
                    subtitle: l.profilesEmptyHint,
                    actionLabel: l.addProfile,
                    onAction: _addProfile,
                  ),
                ),
              if (manual.isNotEmpty) ...[
                BgSectionHeader(l.profilesManual),
                _group(_store.sorted(manual)),
              ],
              for (final sub in _store.subscriptions.where(
                (s) => !s.managed,
              )) ...[
                _subscriptionHeader(sub),
                _group(
                  _store.sorted(
                    visible.where((p) => p.subscriptionId == sub.id),
                  ),
                ),
              ],
            ],
          ],
        );
      },
    );
  }

  /// BlueGate (license configs, managed) apart from my own profiles.
  Widget _tabSwitch() {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget option(int tab, String label) {
      final selected = _tab == tab;
      return Expanded(
        child: Material(
          color: selected ? scheme.primary : Colors.transparent,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: selected ? null : () => _setTab(tab),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: BgSpacing.sm),
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerLow,
        shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [option(0, l.engineBlueGate), option(1, l.profilesManual)],
        ),
      ),
    );
  }

  Widget _subscriptionHeader(XraySubscription sub) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final updated = sub.updatedAt;
    final subtitle = [
      l.subscriptionProfileCount(_store.countOf(sub.id)),
      updated == null
          ? l.subscriptionNeverUpdated
          : l.subscriptionUpdated(
              updated.toIso8601String().substring(0, 16).replaceAll('T', ' '),
            ),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        BgSpacing.sm,
        BgSpacing.xl,
        BgSpacing.sm,
        BgSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sub.name,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  subtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: sub.managed ? l.licenseRefresh : l.updateSubscription,
            onPressed: sub.managed
                ? (_licenseBusy ? null : _refreshLicense)
                : (_updating.contains(sub.id) ? null : () => _update(sub)),
            icon: _updating.contains(sub.id) || (sub.managed && _licenseBusy)
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.refresh_rounded),
          ),
          if (!sub.managed)
            IconButton(
              tooltip: l.deleteSubscription,
              onPressed: () async {
                if (await _confirm(l.deleteSubscription)) {
                  _store.deleteSubscription(sub.id);
                }
              },
              icon: const Icon(Icons.delete_outline_rounded),
            ),
        ],
      ),
    );
  }

  Widget _group(List<XrayProfile> profiles) {
    final scheme = Theme.of(context).colorScheme;
    if (profiles.isEmpty) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.brightness == Brightness.dark
            ? BgColors.darkCard
            : BgColors.white,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(BgRadius.lg),
      ),
      child: Column(
        children: [
          for (var i = 0; i < profiles.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 56),
                child: Divider(height: 1, color: scheme.outlineVariant),
              ),
            _row(profiles[i]),
          ],
        ],
      ),
    );
  }

  Widget _row(XrayProfile profile) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final selected = _store.selected?.id == profile.id;
    final delay = _store.delays[profile.id];
    final testing = _store.testing.contains(profile.id);
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: () => _choose(profile),
        borderRadius: BorderRadius.circular(BgRadius.lg),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            BgSpacing.md,
            BgSpacing.sm,
            BgSpacing.sm,
            BgSpacing.sm,
          ),
          child: Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: selected ? scheme.primary : scheme.surfaceContainerLow,
                  shape: BoxShape.circle,
                  border: Border.all(color: scheme.outlineVariant),
                ),
                child: SizedBox.square(
                  dimension: 36,
                  child: Icon(
                    selected ? Icons.check_rounded : Icons.vpn_lock_outlined,
                    size: 18,
                    color: selected ? scheme.onPrimary : scheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: BgSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: selected
                            ? FontWeight.w800
                            : FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${profile.protocol.toUpperCase()} · ${profile.server}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: BgSpacing.sm),
              _PingCapsule(
                delay: delay,
                testing: testing,
                onTap: testing ? null : () => _ping(profile),
              ),
              if (profile.subscriptionId !=
                  XrayProfileStore.licenseSubscriptionId)
                PopupMenuButton<void>(
                  tooltip: profile.name,
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      onTap: () async {
                        await Clipboard.setData(
                          ClipboardData(text: profile.link),
                        );
                        if (context.mounted) {
                          showError(context, l.copyProfileLink);
                        }
                      },
                      child: Text(l.copyProfileLink),
                    ),
                    PopupMenuItem(
                      onTap: () => _showQr(profile),
                      child: Text(l.showQr),
                    ),
                    PopupMenuItem(
                      onTap: () async {
                        if (await _confirm(l.deleteProfile)) {
                          _store.deleteProfile(profile.id);
                        }
                      },
                      child: Text(l.deleteProfile),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A profile's delay as a pill; tapping it measures again.
class _PingCapsule extends StatelessWidget {
  const _PingCapsule({
    required this.delay,
    required this.testing,
    required this.onTap,
  });

  final int? delay;
  final bool testing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (label, color) = switch ((testing, delay)) {
      (true, _) => ('…', scheme.onSurfaceVariant),
      (_, null) => (l.profilePing, scheme.onSurfaceVariant),
      (_, final int ms) when ms >= 0 => ('$ms ms', BgColors.statusGreen),
      _ => ('—', BgColors.statusRed),
    };
    return Material(
      color: scheme.surfaceContainerLow,
      shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      child: InkWell(
        onTap: onTap,
        customBorder: const StadiumBorder(),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: BgSpacing.md,
            vertical: 6,
          ),
          child: Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// The Mozilla/BlueGate choice, shared by the profiles page header.
/// The home page carries its own, in the home palette.
class _EngineSwitch extends StatelessWidget {
  const _EngineSwitch({required this.core, required this.store});

  final CoreController core;
  final XrayProfileStore store;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    Widget option(EngineMode mode, String label) {
      final selected = store.mode == mode;
      return Material(
        color: selected ? scheme.primary : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: selected
              ? null
              : () async {
                  if (mode == EngineMode.xray && store.selected == null) {
                    showError(context, l.noProfileSelected);
                    return;
                  }
                  await runShowingErrors(
                    context,
                    () => switchEngineMode(core, store, mode),
                  );
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: BgSpacing.lg,
              vertical: BgSpacing.sm,
            ),
            child: Text(
              label,
              style: TextStyle(
                color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerLow,
        shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            option(EngineMode.mozilla, l.engineMozilla),
            option(EngineMode.xray, l.engineBlueGate),
          ],
        ),
      ),
    );
  }
}

/// Keeps the license code grouped BG-XXXX-... while typing or pasting.
class _LicenseCodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final formatted = formatLicenseCode(newValue.text);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Paints a QR code black on white (scanners want the contrast,
/// whatever the theme).
class _QrPainter extends CustomPainter {
  const _QrPainter(this.image);

  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    const quiet = 2;
    final count = image.moduleCount + quiet * 2;
    final cell = size.shortestSide / count;
    final paint = Paint()..color = BgColors.black;
    for (var row = 0; row < image.moduleCount; row++) {
      for (var col = 0; col < image.moduleCount; col++) {
        if (image.isDark(row, col)) {
          canvas.drawRect(
            Rect.fromLTWH(
              (col + quiet) * cell,
              (row + quiet) * cell,
              cell + 0.5,
              cell + 0.5,
            ),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.image != image;
}

/// The remote DNS field: applies on submit or when it loses focus,
/// refusing anything the core would reject.
class _RemoteDnsField extends StatefulWidget {
  const _RemoteDnsField({required this.initial, required this.onApply});

  final String initial;
  final ValueChanged<String> onApply;

  @override
  State<_RemoteDnsField> createState() => _RemoteDnsFieldState();
}

class _RemoteDnsFieldState extends State<_RemoteDnsField> {
  late final _controller = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    final l = AppLocalizations.of(context);
    final value = _controller.text.trim();
    if (!isValidRemoteDns(value)) {
      setState(() => _error = l.xrayRemoteDnsInvalid);
      return;
    }
    setState(() => _error = null);
    widget.onApply(value);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return TextField(
      controller: _controller,
      autocorrect: false,
      enableSuggestions: false,
      keyboardType: TextInputType.url,
      decoration: InputDecoration(
        labelText: l.xrayRemoteDns,
        hintText: l.xrayRemoteDnsHint,
        errorText: _error,
      ),
      onSubmitted: (_) => _apply(),
      onTapOutside: (_) => _apply(),
    );
  }
}
