import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../core/core_controller.dart';
import '../core/engine_actions.dart';
import '../core/license.dart';
import '../core/xray_android.dart';
import '../core/profile_editor.dart';
import '../core/xray_profiles.dart';
import '../l10n/app_localizations.dart';
import '../platform.dart';
import 'design.dart';
import 'format.dart';
import 'profile_editor_dialog.dart';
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

  /// Bumped to cancel a running test-all.
  int _pingRun = 0;
  final Set<String> _updating = {};
  bool _licenseBusy = false;

  /// 0 = BlueGate (license) tab, 1 = my profiles/subscriptions.
  int _tab = 1;

  /// Personal groups the user opened ('manual' or a subscription
  /// id). Groups start collapsed; only the selected profile's group
  /// starts open.
  final Set<String> _expandedGroups = {};

  @override
  void initState() {
    super.initState();
    final selected = _store.selected;
    if (selected != null &&
        selected.subscriptionId != XrayProfileStore.licenseSubscriptionId) {
      _expandedGroups.add(selected.subscriptionId ?? 'manual');
    }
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
    final run = ++_pingRun;
    setState(() => _testingAll = true);
    await pingProfilesBatch(
      profiles,
      (profile) => profileDelay(_core, profile),
      cancelled: () => !mounted || run != _pingRun,
      onStart: (profile) => _store.noteTesting(profile.id),
      onResult: (profile, ms) => _store.noteDelay(profile.id, ms),
    );
    if (mounted && run == _pingRun) setState(() => _testingAll = false);
  }

  void _stopPingAll() {
    _pingRun++;
    // Profiles still marked testing never got a result.
    for (final id in [..._store.testing]) {
      _store.noteDelay(id, _store.delays[id] ?? -1);
    }
    setState(() => _testingAll = false);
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

  /// Edits a hand-added profile in the full field editor; the link
  /// is rebuilt from the fields. A selected live profile re-applies.
  Future<void> _editProfile(XrayProfile profile) async {
    final l = AppLocalizations.of(context);
    final ProfileFields fields;
    try {
      fields = parseProfileFields(profile.link);
    } on FormatException {
      showError(context, l.invalidProfileLink);
      return;
    }
    if (fields.name.isEmpty) fields.name = profile.name;
    final link = await showProfileEditor(
      context,
      fields: fields,
      title: l.editProfile,
    );
    if (link == null || !mounted) return;
    try {
      _store.editManualProfile(profile.id, link: link, name: fields.name);
    } on FormatException {
      showError(context, l.invalidProfileLink);
      return;
    }
    if (_store.mode == EngineMode.xray && _store.selected?.id == profile.id) {
      await runShowingErrors(
        context,
        () => applySelectedProfile(_core, _store),
      );
    }
  }

  /// Creates a hand-added profile from scratch: pick a protocol,
  /// then the same field editor.
  Future<void> _createProfile() async {
    final l = AppLocalizations.of(context);
    final protocol = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(l.editorProtocol),
        children: [
          for (final p in editorProtocols)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, p),
              child: Text(p.toUpperCase()),
            ),
        ],
      ),
    );
    if (protocol == null || !mounted) return;
    final fields = ProfileFields(
      protocol: protocol,
      port: protocol == 'socks'
          ? 1080
          : protocol == 'http'
          ? 8080
          : 443,
      customJson: protocol == 'custom'
          ? '{\n  "protocol": "vless",\n  "settings": {\n    "vnext": [{\n      "address": "example.com",\n      "port": 443,\n      "users": [{"id": "", "encryption": "none"}]\n    }]\n  }\n}'
          : '',
    );
    final link = await showProfileEditor(
      context,
      fields: fields,
      title: l.newProfile,
    );
    if (link == null || !mounted) return;
    try {
      _store.addManualProfile(link, name: fields.name);
    } on FormatException {
      showError(context, l.invalidProfileLink);
    }
  }

  /// The one import action: whatever the clipboard holds (a
  /// subscription link, config links, a base64 blob) is sorted out
  /// and imported; the report says what landed and what was skipped.
  Future<void> _importFromClipboard() async {
    final l = AppLocalizations.of(context);
    final String? text;
    try {
      text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } on Exception {
      if (mounted) showError(context, l.appClipboardUnavailable);
      return;
    }
    if (!mounted) return;
    await _importText(text);
  }

  Future<void> _importText(String? text) async {
    final l = AppLocalizations.of(context);
    try {
      final result = await _store.importText(text);
      if (!mounted) return;
      showError(
        context,
        result.skipped == 0
            ? l.profilesAdded(result.added)
            : l.importReport(result.added, result.skipped),
      );
    } on FormatException catch (e) {
      if (!mounted) return;
      showError(context, switch (e.message) {
        'empty' => l.clipboardEmpty,
        'incompatible' => l.clipboardIncompatible,
        _ => _readable(e),
      });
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
      LicenseErrorKind.server => l.licenseErrServer,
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
    final text = await XrayAndroid.scanQr();
    if (text == null || !mounted) return;
    await _importText(text);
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
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: OutlinedButton.icon(
                    onPressed: _testingAll
                        ? _stopPingAll
                        : () => _pingAll(licenseProfiles),
                    icon: Icon(
                      _testingAll ? Icons.stop_rounded : Icons.speed_rounded,
                      size: 18,
                    ),
                    label: Text(
                      _testingAll ? l.stopDelayTest : l.testAllProfiles,
                    ),
                  ),
                ),
                const SizedBox(height: BgSpacing.md),
                _group(licenseProfiles),
              ],
            ] else ...[
              Wrap(
                spacing: BgSpacing.sm,
                runSpacing: BgSpacing.sm,
                children: [
                  OutlinedButton.icon(
                    onPressed: _createProfile,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(l.newProfile),
                  ),
                  FilledButton.icon(
                    onPressed: _importFromClipboard,
                    icon: const Icon(Icons.content_paste_rounded, size: 18),
                    label: Text(l.importFromClipboard),
                  ),
                  if (Platform.isAndroid)
                    OutlinedButton.icon(
                      onPressed: _scanQr,
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                      label: Text(l.scanQr),
                    ),
                  OutlinedButton.icon(
                    onPressed: visible.isEmpty && !_testingAll
                        ? null
                        : _testingAll
                        ? _stopPingAll
                        : () => _pingAll(visible),
                    icon: Icon(
                      _testingAll ? Icons.stop_rounded : Icons.speed_rounded,
                      size: 18,
                    ),
                    label: Text(
                      _testingAll ? l.stopDelayTest : l.testAllProfiles,
                    ),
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
                    actionLabel: l.importFromClipboard,
                    onAction: _importFromClipboard,
                  ),
                ),
              if (manual.isNotEmpty)
                _collapsibleGroup(
                  key: 'manual',
                  title: l.profilesManual,
                  subtitle: l.subscriptionProfileCount(manual.length),
                  profiles: _store.sorted(manual),
                  forceExpanded: query.isNotEmpty,
                ),
              for (final sub in _store.subscriptions.where((s) => !s.managed))
                _collapsibleGroup(
                  key: sub.id,
                  title: sub.name,
                  subtitle: _subscriptionSubtitle(sub),
                  profiles: _store.sorted(
                    visible.where((p) => p.subscriptionId == sub.id),
                  ),
                  forceExpanded: query.isNotEmpty,
                  trailing: _subscriptionActions(sub),
                ),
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

  String _subscriptionSubtitle(XraySubscription sub) {
    final l = AppLocalizations.of(context);
    final updated = sub.updatedAt;
    return [
      l.subscriptionProfileCount(_store.countOf(sub.id)),
      updated == null
          ? l.subscriptionNeverUpdated
          : l.subscriptionUpdated(
              updated.toIso8601String().substring(0, 16).replaceAll('T', ' '),
            ),
    ].join(' · ');
  }

  Widget _subscriptionActions(XraySubscription sub) {
    final l = AppLocalizations.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: l.updateSubscription,
          onPressed: _updating.contains(sub.id) ? null : () => _update(sub),
          icon: _updating.contains(sub.id)
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
        ),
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
    );
  }

  /// One personal group (hand-added profiles, or one subscription)
  /// as its own collapsible section: collapsed until its header is
  /// tapped, so a long list never opens every config at once.
  /// Searching forces groups open so matches stay visible.
  Widget _collapsibleGroup({
    required String key,
    required String title,
    required String subtitle,
    required List<XrayProfile> profiles,
    bool forceExpanded = false,
    Widget? trailing,
  }) {
    if (profiles.isEmpty && !forceExpanded) {
      // Still show an empty subscription so it can be updated or
      // deleted; a search with no match in it hides it instead.
      if (trailing == null) return const SizedBox.shrink();
    }
    if (profiles.isEmpty && forceExpanded) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final expanded = forceExpanded || _expandedGroups.contains(key);
    final hasSelected = profiles.any((p) => p.id == _store.selected?.id);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            BgSpacing.sm,
            BgSpacing.xl,
            BgSpacing.sm,
            BgSpacing.sm,
          ),
          child: Row(
            children: [
              Expanded(
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: () => setState(() {
                      if (!_expandedGroups.remove(key)) {
                        _expandedGroups.add(key);
                      }
                    }),
                    borderRadius: BorderRadius.circular(BgRadius.md),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: BgSpacing.xs,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            expanded
                                ? Icons.expand_more_rounded
                                : Icons.chevron_right_rounded,
                            size: 22,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: BgSpacing.xs),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (hasSelected && !expanded)
                            Icon(
                              Icons.check_circle_rounded,
                              size: 18,
                              color: BgColors.statusGreen,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
        if (expanded) _group(profiles),
      ],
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
                      '${profile.protocol.toUpperCase()} · ${profile.displayServer}',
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
                    if (profile.subscriptionId == null)
                      PopupMenuItem(
                        onTap: () => _editProfile(profile),
                        child: Text(l.editProfile),
                      ),
                    PopupMenuItem(
                      onTap: () => _store.duplicateProfile(
                        profile.id,
                        l.profileCopyName(profile.name),
                      ),
                      child: Text(l.duplicateProfile),
                    ),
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
/// The home page carries its own, in the home palette. It listens to
/// the store itself and the mode flips before the connection moves,
/// so a tap is never dead-looking.
class _EngineSwitch extends StatefulWidget {
  const _EngineSwitch({required this.core, required this.store});

  final CoreController core;
  final XrayProfileStore store;

  @override
  State<_EngineSwitch> createState() => _EngineSwitchState();
}

class _EngineSwitchState extends State<_EngineSwitch> {
  bool _busy = false;

  Future<void> _pick(EngineMode mode) async {
    final l = AppLocalizations.of(context);
    if (_busy || widget.store.mode == mode) return;
    if (mode == EngineMode.xray && widget.store.selected == null) {
      showError(context, l.noProfileSelected);
      return;
    }
    setState(() => _busy = true);
    await runShowingErrors(
      context,
      () => switchEngineMode(widget.core, widget.store, mode),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        Widget option(EngineMode mode, String label) {
          final selected = widget.store.mode == mode;
          return Semantics(
            button: true,
            selected: selected,
            label: label,
            child: Material(
              color: selected ? scheme.primary : Colors.transparent,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: _busy ? null : () => _pick(mode),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: BgSpacing.lg,
                    vertical: BgSpacing.sm,
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      color: selected
                          ? scheme.onPrimary
                          : scheme.onSurfaceVariant,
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
            shape: StadiumBorder(
              side: BorderSide(color: scheme.outlineVariant),
            ),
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
      },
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
