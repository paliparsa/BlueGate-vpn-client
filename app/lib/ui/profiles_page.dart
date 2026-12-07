import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../core/config_health.dart';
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
import 'profile_components.dart';
import 'profile_editor_dialog.dart';
import 'core_settings_page.dart';
import 'entitlement_gate.dart';
import 'profile_backup.dart';
import 'routing_rules_page.dart';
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

  /// Protocol filter for personal profiles; null shows all.
  String? _protocol;
  bool _selecting = false;
  final Set<String> _checked = {};
  bool _testingAll = false;
  bool _healthTesting = false;
  bool _bestBusy = false;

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
      unawaited(refreshEntitlements(_store));
    }
    unawaited(autoUpdateSubscriptionsAndTest(_core, _store));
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

  Future<void> _bestConfig() async {
    if (_bestBusy || _testingAll) return;
    final l = AppLocalizations.of(context);
    if (!_store.can(Entitlement.connectBlueGate)) {
      showError(context, l.lockedHint);
      return;
    }
    setState(() => _bestBusy = true);
    try {
      final best = await connectBestLicenseConfig(_core, _store);
      if (mounted && best == null) showError(context, l.bestConfigNone);
    } on Exception catch (e) {
      if (mounted) showError(context, '$e');
    } finally {
      if (mounted) setState(() => _bestBusy = false);
    }
  }

  void _stopPingAll() {
    _pingRun++;
    // Profiles still marked testing never got a result.
    for (final id in [..._store.testing]) {
      _store.noteDelay(id, _store.delays[id] ?? -1);
    }
    setState(() => _testingAll = false);
  }

  /// Health-tests [targets] one by one (speed probes are heavy:
  /// up to ~15 MB each, stated in the confirm dialog first).
  /// Results land on the cards; broken personal configs can then
  /// be deleted if the user confirms. License configs are never
  /// deleted.
  Future<void> _healthTestAll(List<XrayProfile> targets) async {
    if (_healthTesting || targets.isEmpty) return;
    final l = AppLocalizations.of(context);
    final mb =
        targets.length * (healthDownloadBytes + healthUploadBytes) ~/ 1000000;
    if (!await _confirmBody(
      l.healthTest,
      l.healthTestData(targets.length, mb),
    )) {
      return;
    }
    if (!mounted) return;
    setState(() => _healthTesting = true);
    final byLink = <String, List<XrayProfile>>{};
    for (final profile in targets) {
      byLink.putIfAbsent(profile.link, () => []).add(profile);
    }
    for (final group in byLink.values) {
      if (!mounted) break;
      for (final profile in group) {
        _store.noteTesting(profile.id);
      }
      final result = await profileHealth(_core, group.first);
      for (final profile in group) {
        _store.noteHealth(profile.id, result);
      }
    }
    if (!mounted) return;
    setState(() => _healthTesting = false);
    final broken = targets
        .where(
          (p) =>
              p.subscriptionId != XrayProfileStore.licenseSubscriptionId &&
              _store.health[p.id]?.ok == false,
        )
        .toList();
    if (broken.isNotEmpty &&
        await _confirm(l.healthDeleteBroken(broken.length))) {
      _store.deleteProfiles({for (final p in broken) p.id});
    }
  }

  String? _healthLine(XrayProfile profile) {
    final h = _store.health[profile.id];
    if (h == null) return null;
    if (!h.ok) return '✕';
    final ip = h.country.isEmpty ? h.ip : '${h.ip} · ${h.country}';
    return '↓ ${formatBps(h.downloadBps)}  ↑ ${formatBps(h.uploadBps)}'
        '  ·  UDP ${h.udpOk ? '✓' : '✕'}  ·  $ip';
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
    // PattNG hides the editor's delete action while the profile is
    // the running one.
    final running =
        _store.mode == EngineMode.xray &&
        engineOn(_core, _store) &&
        _store.selected?.id == profile.id;
    final result = await showProfileEditor(
      context,
      fields: fields,
      canDelete: !running,
    );
    if (result == null || !mounted) return;
    if (result.deleted) {
      _store.deleteProfile(profile.id);
      return;
    }
    final link = result.link!;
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
  Future<void> _createProfile([String? chosen]) async {
    final l = AppLocalizations.of(context);
    if (!_store.can(Entitlement.personalProfiles)) {
      showError(context, l.lockedHint);
      return;
    }
    final protocol =
        chosen ??
        await showDialog<String>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(l.editorProtocol),
            children: [
              for (final p in editorProtocols)
                if (p != 'wireguard' || _store.can(Entitlement.wireGuard))
                  SimpleDialogOption(
                    onPressed: () => Navigator.pop(context, p),
                    child: Text(p.toUpperCase()),
                  ),
            ],
          ),
        );
    if (protocol == null || !mounted) return;
    final fields = defaultProfileFields(protocol);
    final result = await showProfileEditor(context, fields: fields);
    if (result?.link == null || !mounted) return;
    final link = result!.link!;
    try {
      // PattNG does not auto-select a newly created profile.
      _store.addManualProfile(link, name: fields.name);
    } on FormatException {
      showError(context, l.invalidProfileLink);
    }
  }

  /// The unified add sheet: clipboard import, QR scan (Android),
  /// manual create, and custom JSON, in one place. Personal
  /// profiles only; the license tab never shows it.
  Future<void> _showAddSheet() async {
    final l = AppLocalizations.of(context);
    if (!_store.can(Entitlement.personalProfiles)) {
      showError(context, l.lockedHint);
      return;
    }
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                BgSpacing.lg,
                0,
                BgSpacing.lg,
                BgSpacing.sm,
              ),
              child: Text(
                l.addProfile,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.content_paste_rounded),
              title: Text(l.importFromClipboard),
              onTap: () => Navigator.pop(context, 'clipboard'),
            ),
            if (Platform.isAndroid)
              ListTile(
                leading: const Icon(Icons.qr_code_scanner_rounded),
                title: Text(l.scanQr),
                onTap: () => Navigator.pop(context, 'qr'),
              ),
            ListTile(
              leading: const Icon(Icons.add_rounded),
              title: Text(l.newProfile),
              onTap: () => Navigator.pop(context, 'manual'),
            ),
            ListTile(
              leading: const Icon(Icons.code_rounded),
              title: Text(l.addCustomJsonProfile),
              onTap: () => Navigator.pop(context, 'custom'),
            ),
            const SizedBox(height: BgSpacing.sm),
          ],
        ),
      ),
    );
    if (action == null || !mounted) return;
    switch (action) {
      case 'clipboard':
        await _importFromClipboard();
      case 'qr':
        await _scanQr();
      case 'manual':
        await _createProfile();
      case 'custom':
        await _createProfile('custom');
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
    final trimmed = text?.trim() ?? '';
    if (!_store.can(Entitlement.personalProfiles)) {
      showError(context, l.lockedHint);
      return;
    }
    if ((trimmed.startsWith('http://') || trimmed.startsWith('https://')) &&
        !_store.can(Entitlement.personalSubscriptions)) {
      showError(context, l.lockedHint);
      return;
    }
    if (trimmed.contains('wireguard://') &&
        !_store.can(Entitlement.wireGuard)) {
      showError(context, l.lockedHint);
      return;
    }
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
      if (sub.autoTest && mounted) {
        unawaited(
          _pingAll(
            _store.profiles.where((p) => p.subscriptionId == sub.id).toList(),
          ),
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

  Future<bool> _confirmBody(String title, String body) async {
    final l = AppLocalizations.of(context);
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(title),
            content: Text(body),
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
      LicenseErrorKind.trialUsed => l.loginTrialUsed,
      LicenseErrorKind.trialDisabled => l.loginTrialDisabled,
      LicenseErrorKind.blocked => l.licenseErrUnknown,
      LicenseErrorKind.rejected => l.loginRejected,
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
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(BgRadius.lg),
          ),
          title: Row(
            children: [
              const BgIconTile(Icons.key_rounded),
              const SizedBox(width: BgSpacing.md),
              Expanded(child: Text(l.licenseActivate)),
            ],
          ),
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
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.2,
                  ),
                  decoration: InputDecoration(
                    labelText: l.licenseCodeLabel,
                    hintText: l.licenseCodeHint,
                    errorText: error,
                    suffixIcon: IconButton(
                      tooltip: 'Paste',
                      icon: const Icon(Icons.content_paste_rounded),
                      onPressed: busy
                          ? null
                          : () async {
                              final data = await Clipboard.getData(
                                Clipboard.kTextPlain,
                              );
                              final text = data?.text?.trim() ?? '';
                              if (text.isNotEmpty) {
                                controller.text = formatLicenseCode(text);
                              }
                            },
                    ),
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
                if (!_store.can(Entitlement.routingDnsCore))
                  LockedCard(
                    core: _core,
                    store: _store,
                    openExternal: widget.openExternal,
                  )
                else ...[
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
                  const SizedBox(height: BgSpacing.sm),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.alt_route_rounded),
                    title: const Text('Custom routing rules'),
                    subtitle: Text(
                      _store.routingRules.isEmpty
                          ? 'Domain, IP, port, protocol and process rules'
                          : '${_store.routingRules.length} rules',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => RoutingRulesPage(
                          store: _store,
                          onChanged: _applySettings,
                        ),
                      ),
                    ),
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
                  _RemoteDnsField(
                    label: 'Direct DNS',
                    hint: 'For direct-routed domains. Empty = off',
                    initial: _store.directDns,
                    onApply: (v) {
                      _store.setDirectDns(v);
                      unawaited(_applySettings());
                    },
                  ),
                  const SizedBox(height: BgSpacing.sm),
                  _RemoteDnsField(
                    label: 'Bootstrap DNS',
                    hint: 'Resolves the remote DoH host. Empty = off',
                    initial: _store.bootstrapDns,
                    onApply: (v) {
                      _store.setBootstrapDns(v);
                      unawaited(_applySettings());
                    },
                  ),
                  const SizedBox(height: BgSpacing.sm),
                  _DnsHostsField(
                    initial: _store.dnsHosts,
                    onApply: (v) {
                      _store.setDnsHosts(v);
                      unawaited(_applySettings());
                    },
                  ),
                  const SizedBox(height: BgSpacing.md),
                  label('DNS query strategy'),
                  chips<String>(
                    [
                      ('', 'Default'),
                      ('UseIP', 'UseIP'),
                      ('UseIPv4', 'UseIPv4'),
                      ('UseIPv6', 'UseIPv6'),
                    ],
                    _store.dnsQueryStrategy,
                    (v) {
                      _store.setDnsQueryStrategy(v);
                      unawaited(_applySettings());
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Parallel DNS query'),
                    subtitle: const Text('Query all DNS servers at once'),
                    value: _store.dnsParallel,
                    onChanged: (v) {
                      _store.setDnsParallel(v);
                      unawaited(_applySettings());
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Serve stale DNS'),
                    subtitle: const Text(
                      'Answer from expired cache while refreshing',
                    ),
                    value: _store.dnsServeStale,
                    onChanged: (v) {
                      _store.setDnsServeStale(v);
                      unawaited(_applySettings());
                    },
                  ),
                  const SizedBox(height: BgSpacing.sm),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.memory_rounded),
                    title: const Text('Core settings'),
                    subtitle: Text(
                      _store.fragment
                          ? 'Fragment on · mux ${_store.mux ? 'on' : 'off'} · sniffing ${_store.sniffing ? 'on' : 'off'}'
                          : 'Fragment, mux, sniffing, log level',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => CoreSettingsPage(
                          store: _store,
                          onChanged: _applySettings,
                        ),
                      ),
                    ),
                  ),
                ],
                if (_store.can(Entitlement.backup))
                  ProfileBackupTile(store: _store, onChanged: _applySettings)
                else
                  LockedCard(
                    core: _core,
                    store: _store,
                    openExternal: widget.openExternal,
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
                    unawaited(autoUpdateSubscriptionsAndTest(_core, _store));
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// The BlueGate license card: a storefront without a license, or
  /// the full subscription card once activated.
  Widget _licenseCard() {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final info = _store.licenseInfo;
    final dark = scheme.brightness == Brightness.dark;
    // Stat tiles never ellipsize: key numbers (remaining data,
    // expiry date, devices) wrap in full, even on narrow phones.
    Widget statTile(IconData icon, String value, String label) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerLow,
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(BgRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.all(BgSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: scheme.onSurfaceVariant),
              const SizedBox(height: BgSpacing.sm),
              Text(
                value,
                softWrap: true,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                label,
                softWrap: true,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
    }

    Widget banner(IconData icon, String text) {
      return DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: BgColors.statusRed),
          borderRadius: BorderRadius.circular(BgRadius.md),
        ),
        child: Padding(
          padding: const EdgeInsets.all(BgSpacing.md),
          child: Row(
            children: [
              Icon(icon, size: 20, color: BgColors.statusRed),
              const SizedBox(width: BgSpacing.sm),
              Expanded(
                child: Text(
                  text,
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? BgColors.darkCard : BgColors.white,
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
                    style: theme.textTheme.titleMedium?.copyWith(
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
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: BgSpacing.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  final benefits = [
                    (Icons.sync_rounded, l.licenseBenefitAuto),
                    (Icons.data_usage_rounded, l.licenseBenefitQuota),
                    (Icons.touch_app_rounded, l.licenseBenefitOneTap),
                    (Icons.devices_rounded, l.licenseBenefitDevices),
                  ];
                  final twoCol = constraints.maxWidth >= 520;
                  final tileWidth = twoCol
                      ? (constraints.maxWidth - BgSpacing.sm) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: BgSpacing.sm,
                    runSpacing: BgSpacing.sm,
                    children: [
                      for (final (icon, text) in benefits)
                        SizedBox(
                          width: tileWidth,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: scheme.surfaceContainerLow,
                              border: Border.all(color: scheme.outlineVariant),
                              borderRadius: BorderRadius.circular(BgRadius.md),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(BgSpacing.md),
                              child: Row(
                                children: [
                                  Icon(
                                    icon,
                                    size: 20,
                                    color: BgColors.statusGreen,
                                  ),
                                  const SizedBox(width: BgSpacing.sm),
                                  Expanded(child: Text(text)),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: BgSpacing.lg),
              Wrap(
                spacing: BgSpacing.sm,
                runSpacing: BgSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  FilledButton.icon(
                    onPressed: () => showTelegramLogin(
                      context,
                      _core,
                      _store,
                      openExternal: widget.openExternal,
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: Text(l.loginTelegram),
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
              if (_store.isTrial) ...[
                BgStatusCapsule(label: l.licenseTrial, kind: BgStatusKind.busy),
                const SizedBox(height: BgSpacing.sm),
              ],
              if (info.planName.isNotEmpty)
                Text(
                  info.planName,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              const SizedBox(height: BgSpacing.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  final dataTile = statTile(
                    Icons.data_usage_rounded,
                    info.remainingBytes == null
                        ? l.licenseUnlimited
                        : l.licenseRemaining(formatBytes(info.remainingBytes!)),
                    info.totalBytes > 0
                        ? l.licenseQuota(
                            formatBytes(info.usedBytes),
                            formatBytes(info.totalBytes),
                          )
                        : '',
                  );
                  final expiryTile = statTile(
                    Icons.schedule_rounded,
                    info.daysLeft() == null
                        ? l.licenseNoExpiry
                        : l.licenseDaysLeft(info.daysLeft()!),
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
                  );
                  final devicesTile = statTile(
                    Icons.devices_rounded,
                    '${info.deviceCount}/${info.deviceCap}',
                    l.licenseDevices(info.deviceCount, info.deviceCap),
                  );
                  if (constraints.maxWidth < 520) {
                    // Narrow phone: remaining data prominent on its
                    // own row, expiry and devices share the next;
                    // nothing truncates.
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        dataTile,
                        const SizedBox(height: BgSpacing.sm),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: expiryTile),
                            const SizedBox(width: BgSpacing.sm),
                            Expanded(child: devicesTile),
                          ],
                        ),
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: dataTile),
                      const SizedBox(width: BgSpacing.sm),
                      Expanded(child: expiryTile),
                      const SizedBox(width: BgSpacing.sm),
                      Expanded(child: devicesTile),
                    ],
                  );
                },
              ),
              const SizedBox(height: BgSpacing.md),
              if (info.quotaFraction != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(BgRadius.pill),
                  child: LinearProgressIndicator(
                    value: info.quotaFraction,
                    minHeight: 8,
                    backgroundColor: dark ? BgColors.gray800 : BgColors.gray200,
                    color: info.quotaAlmostUsed
                        ? BgColors.statusRed
                        : BgColors.statusGreen,
                  ),
                ),
                const SizedBox(height: BgSpacing.xs),
                Text(
                  '${(info.quotaFraction! * 100).round()}% · '
                  '${l.licenseQuota(formatBytes(info.usedBytes), formatBytes(info.totalBytes))}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (!_store.licenseActive) ...[
                const SizedBox(height: BgSpacing.md),
                banner(
                  Icons.error_outline_rounded,
                  info.expired()
                      ? l.licenseExpiredTitle
                      : (_store.licenseError != null
                            ? _licenseErrorText(_store.licenseError!)
                            : l.licenseInactive),
                ),
              ] else if (info.needsRenewal()) ...[
                const SizedBox(height: BgSpacing.md),
                banner(
                  Icons.schedule_rounded,
                  info.quotaAlmostUsed && !info.expiringSoon()
                      ? l.licenseQuotaAlmost
                      : l.licenseRenewSoon,
                ),
              ],
              const SizedBox(height: BgSpacing.md),
              LicenseSwitcher(core: _core, store: _store),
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
              if (_store.licenseLastRefreshAt != null) ...[
                const SizedBox(height: BgSpacing.sm),
                Text(
                  l.subscriptionUpdated(
                    _store.licenseLastRefreshAt!
                        .toIso8601String()
                        .substring(0, 16)
                        .replaceAll('T', ' '),
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: BgSpacing.md),
              Wrap(
                spacing: BgSpacing.sm,
                runSpacing: BgSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    l.licenseAutoRefresh,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  for (final (hours, label) in [
                    (0, l.licenseAutoRefreshEveryOpen),
                    (1, l.subscriptionAutoUpdateHours(1)),
                    (6, l.subscriptionAutoUpdateHours(6)),
                    (12, l.subscriptionAutoUpdateHours(12)),
                    (24, l.subscriptionAutoUpdateHours(24)),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _store.licenseAutoRefreshHours == hours,
                      onSelected: _store.licenseAutoRefreshHours == hours
                          ? null
                          : (_) => _store.setLicenseAutoRefreshHours(hours),
                    ),
                ],
              ),
              Row(
                children: [
                  Expanded(child: Text(l.licenseAutoTest)),
                  Switch(
                    value: _store.licenseAutoTest,
                    onChanged: _store.setLicenseAutoTest,
                  ),
                ],
              ),
              const SizedBox(height: BgSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _bestBusy || _testingAll ? null : _bestConfig,
                  icon: _bestBusy
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.speed_rounded, size: 18),
                  label: Text(l.bestConfig),
                ),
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
      listenable: Listenable.merge([_store, _core]),
      builder: (context, _) {
        final query = _query.trim().toLowerCase();
        bool matches(XrayProfile p) =>
            query.isEmpty ||
            p.name.toLowerCase().contains(query) ||
            p.server.toLowerCase().contains(query) ||
            p.protocol.contains(query);
        final licenseAll = _store.profiles
            .where(
              (p) => p.subscriptionId == XrayProfileStore.licenseSubscriptionId,
            )
            .toList();
        final licenseProfiles = _store.sorted(licenseAll.where(matches));
        final visible = _store.profiles
            .where(
              (p) =>
                  p.subscriptionId != XrayProfileStore.licenseSubscriptionId &&
                  (_protocol == null || p.protocol == _protocol) &&
                  matches(p),
            )
            .toList();
        final protocols =
            _store.profiles
                .where(
                  (p) =>
                      p.subscriptionId !=
                      XrayProfileStore.licenseSubscriptionId,
                )
                .map((p) => p.protocol)
                .toSet()
                .toList()
              ..sort();
        final manual = visible.where((p) => p.subscriptionId == null);
        final mineCount = _store.profiles
            .where(
              (p) => p.subscriptionId != XrayProfileStore.licenseSubscriptionId,
            )
            .length;
        final capsule = statusCapsuleOf(
          l,
          _core.status,
          null,
          phoneLayout: false,
          xrayMode: _store.mode == EngineMode.xray,
          xrayOn: _store.xrayOn,
          xrayConnecting: _store.xrayConnecting,
        );
        final personalOpen = _store.can(Entitlement.personalProfiles);
        final testTargets = _tab == 0
            ? licenseProfiles
            : (personalOpen ? visible : const <XrayProfile>[]);
        final padding = pagePadding(context);
        return Column(
          children: [
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                padding.left,
                padding.top,
                padding.right,
                0,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: PageTitle(l.navProfiles)),
                      BgStatusCapsule(label: capsule.label, kind: capsule.kind),
                    ],
                  ),
                  const SizedBox(height: BgSpacing.md),
                  BgSegmentedTabs(
                    labels: [l.engineBlueGate, l.profilesManual],
                    counts: [licenseAll.length, mineCount],
                    selected: _tab,
                    onChanged: _setTab,
                  ),
                  const SizedBox(height: BgSpacing.md),
                  BgProfilesToolbar(
                    searchHint: l.profilesSearchHint,
                    onSearch: (v) => setState(() => _query = v),
                    testing: _testingAll,
                    testLabel: l.testAllProfiles,
                    stopLabel: l.stopDelayTest,
                    onTestAll: testTargets.isEmpty
                        ? null
                        : () => _pingAll(testTargets),
                    onStop: _stopPingAll,
                    sortLabel: l.profilesSort,
                    sortOptions: [
                      l.profilesSortNone,
                      l.profilesSortName,
                      l.profilesSortDelay,
                      l.profilesSortSpeed,
                    ],
                    sortSelected: _store.sort.index,
                    onSort: (i) => _store.setSort(ProfileSort.values[i]),
                    addLabel: l.addProfile,
                    addActions: const [],
                    onAdd: _tab == 0 || !personalOpen ? null : _showAddSheet,
                  ),
                  if (testTargets.isNotEmpty) ...[
                    const SizedBox(height: BgSpacing.sm),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: _healthTesting
                            ? null
                            : () => _healthTestAll(testTargets),
                        icon: const Icon(
                          Icons.monitor_heart_outlined,
                          size: 18,
                        ),
                        label: Text(
                          _healthTesting ? '…' : l.healthTest,
                          maxLines: 1,
                        ),
                      ),
                    ),
                  ],
                  if (_tab == 1 && personalOpen && mineCount > 0) ...[
                    const SizedBox(height: BgSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                ChoiceChip(
                                  label: Text(l.profilesFilterAll),
                                  selected: _protocol == null,
                                  onSelected: (_) =>
                                      setState(() => _protocol = null),
                                ),
                                for (final protocol in protocols) ...[
                                  const SizedBox(width: BgSpacing.sm),
                                  ChoiceChip(
                                    label: Text(protocol.toUpperCase()),
                                    selected: _protocol == protocol,
                                    onSelected: (_) =>
                                        setState(() => _protocol = protocol),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: BgSpacing.sm),
                        BgProfileIconButton(
                          icon: Icons.checklist_rounded,
                          tooltip: l.profilesSelect,
                          filled: _selecting,
                          onPressed: () => setState(() {
                            _selecting = !_selecting;
                            if (!_selecting) _checked.clear();
                          }),
                        ),
                      ],
                    ),
                  ],
                  if (_tab == 1 && personalOpen && _selecting) ...[
                    const SizedBox(height: BgSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l.profilesSelectedCount(_checked.length),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          tooltip: l.profilesTestSelected,
                          onPressed: _checked.isEmpty || _testingAll
                              ? null
                              : () => _pingAll(
                                  visible
                                      .where((p) => _checked.contains(p.id))
                                      .toList(),
                                ),
                          icon: const Icon(Icons.speed_rounded),
                        ),
                        IconButton(
                          tooltip: l.profilesDeleteSelected,
                          onPressed: _checked.isEmpty
                              ? null
                              : () async {
                                  if (await _confirm(
                                    l.profilesDeleteSelected,
                                  )) {
                                    _store.deleteProfiles({..._checked});
                                    setState(() {
                                      _checked.clear();
                                      _selecting = false;
                                    });
                                  }
                                },
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: BgColors.statusRed,
                          ),
                        ),
                        IconButton(
                          tooltip: l.profilesSelect,
                          onPressed: () => setState(() {
                            _selecting = false;
                            _checked.clear();
                          }),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsetsDirectional.fromSTEB(
                  padding.left,
                  BgSpacing.lg,
                  padding.right,
                  padding.bottom,
                ),
                children: [
                  if (_tab == 0) ...[
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: _activateLicense,
                              icon: const Icon(Icons.key_rounded, size: 20),
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  l.licenseActivate,
                                  maxLines: 1,
                                  softWrap: false,
                                ),
                              ),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                                textStyle: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: BgSpacing.sm),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: licenseProfiles.isEmpty || _testingAll
                                  ? null
                                  : () => _pingAll(licenseProfiles),
                              icon: const Icon(Icons.speed_rounded, size: 20),
                              label: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  l.testAllProfiles,
                                  maxLines: 1,
                                  softWrap: false,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(52),
                                textStyle: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: BgSpacing.md),
                    if (licenseAll.length >= 2) ...[
                      _licensePolicyCard(licenseAll.length),
                      const SizedBox(height: BgSpacing.md),
                    ],
                    _licenseCard(),
                    if (licenseProfiles.isNotEmpty) ...[
                      BgSectionHeader(l.engineBlueGate),
                      _group(licenseProfiles),
                    ] else if (licenseAll.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: BgSpacing.xxl),
                        child: BgEmptyState(
                          icon: Icons.search_off_rounded,
                          title: l.profilesSearchHint,
                        ),
                      ),
                  ] else if (!_store.can(Entitlement.personalProfiles)) ...[
                    LockedCard(
                      core: _core,
                      store: _store,
                      openExternal: widget.openExternal,
                    ),
                  ] else ...[
                    if (mineCount == 0)
                      Padding(
                        padding: const EdgeInsets.only(top: BgSpacing.xxxl),
                        child: BgEmptyState(
                          icon: Icons.list_alt_rounded,
                          title: l.profilesEmpty,
                          subtitle: l.profilesEmptyHint,
                          actionLabel: l.addProfile,
                          onAction: _showAddSheet,
                        ),
                      ),
                    if (!_store.can(Entitlement.groupsChains))
                      Padding(
                        padding: const EdgeInsets.only(bottom: BgSpacing.md),
                        child: LockedCard(
                          core: _core,
                          store: _store,
                          openExternal: widget.openExternal,
                        ),
                      )
                    else if (mineCount >= 2)
                      _policyGroupsSection(),
                    if (manual.isNotEmpty)
                      _collapsibleGroup(
                        key: 'manual',
                        title: l.profilesManual,
                        subtitle: l.subscriptionProfileCount(manual.length),
                        profiles: _store.sorted(manual),
                        forceExpanded: query.isNotEmpty,
                      ),
                    if (!_store.can(Entitlement.personalSubscriptions))
                      Padding(
                        padding: const EdgeInsets.only(top: BgSpacing.md),
                        child: LockedCard(
                          core: _core,
                          store: _store,
                          openExternal: widget.openExternal,
                        ),
                      )
                    else
                      for (final sub in _store.subscriptions.where(
                        (s) => !s.managed,
                      ))
                        _collapsibleGroup(
                          key: sub.id,
                          title: sub.name,
                          subtitle: _subscriptionSubtitle(sub),
                          profiles: _store.sorted(
                            visible.where((p) => p.subscriptionId == sub.id),
                          ),
                          forceExpanded: query.isNotEmpty,
                          trailing: _subscriptionActions(sub),
                          footer: _subscriptionUsageCard(sub),
                        ),
                  ],
                  const SizedBox(height: BgSpacing.lg),
                  _settingsCard(),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _applyPolicySelection() async {
    if (_store.mode == EngineMode.xray && mounted) {
      await runShowingErrors(
        context,
        () => applySelectedProfile(_core, _store),
      );
    }
  }

  Widget _strategyChips(
    PolicyStrategy selected,
    ValueChanged<PolicyStrategy> onChanged,
  ) {
    return Wrap(
      spacing: BgSpacing.sm,
      children: [
        for (final strategy in PolicyStrategy.values)
          ChoiceChip(
            label: Text(strategy.wire),
            selected: selected == strategy,
            onSelected: (_) => onChanged(strategy),
          ),
      ],
    );
  }

  /// BlueGate auto failover: every license config as one policy
  /// group. Configs stay masked and non-editable; only the
  /// strategy and the toggle are the user's.
  Widget _licensePolicyCard(int count) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? BgColors.darkCard : BgColors.white,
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
                const Icon(Icons.swap_horiz_rounded, size: 22),
                const SizedBox(width: BgSpacing.sm),
                Expanded(
                  child: Text(
                    '${l.policyAutoFailover} · ${l.policyMembers(count)}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Switch(
                  value: _store.licensePolicyEnabled,
                  onChanged: (value) async {
                    _store.setLicensePolicy(enabled: value);
                    await _applyPolicySelection();
                  },
                ),
              ],
            ),
            Text(
              l.policyAutoFailoverHint,
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            if (_store.licensePolicyEnabled) ...[
              const SizedBox(height: BgSpacing.md),
              _strategyChips(_store.licensePolicyStrategy, (strategy) async {
                _store.setLicensePolicy(strategy: strategy);
                await _applyPolicySelection();
              }),
            ],
          ],
        ),
      ),
    );
  }

  Widget _policyGroupsSection() {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: BgSectionHeader(l.policyGroupsAndChains)),
            PopupMenuButton<String>(
              tooltip: l.policyGroupAdd,
              icon: const Icon(Icons.add_rounded),
              onSelected: (value) {
                if (value == 'chain') {
                  _editProxyChain();
                } else {
                  _addPolicyGroup();
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(value: 'group', child: Text(l.policyGroupAdd)),
                PopupMenuItem(value: 'chain', child: Text(l.proxyChainAdd)),
              ],
            ),
          ],
        ),
        for (final group in _store.policyGroups)
          Padding(
            padding: const EdgeInsets.only(bottom: BgSpacing.sm),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: dark ? BgColors.darkCard : BgColors.white,
                border: Border.all(
                  color: _store.selectedGroupId == group.id
                      ? BgColors.statusGreen
                      : scheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(BgRadius.lg),
              ),
              child: ListTile(
                leading: const Icon(Icons.hub_rounded),
                title: Text(
                  group.name,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  '${group.strategy.wire} · '
                  '${l.policyMembers(group.profileIds.length)}',
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_store.selectedGroupId == group.id)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: BgColors.statusGreen,
                      ),
                    IconButton(
                      tooltip: l.deleteProfile,
                      onPressed: () => _store.deletePolicyGroup(group.id),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
                onTap: () async {
                  _store.selectPolicyGroup(group.id);
                  await _applyPolicySelection();
                },
              ),
            ),
          ),
        for (final chain in _store.proxyChains)
          Padding(
            padding: const EdgeInsets.only(bottom: BgSpacing.sm),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: dark ? BgColors.darkCard : BgColors.white,
                border: Border.all(
                  color: _store.selectedChainId == chain.id
                      ? BgColors.statusGreen
                      : scheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(BgRadius.lg),
              ),
              child: ListTile(
                leading: const Icon(Icons.link_rounded),
                title: Text(
                  chain.name,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  [
                    for (final id in chain.profileIds)
                      _store.profiles
                              .where((profile) => profile.id == id)
                              .firstOrNull
                              ?.name ??
                          '?',
                  ].join(' → '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_store.selectedChainId == chain.id)
                      const Icon(
                        Icons.check_circle_rounded,
                        color: BgColors.statusGreen,
                      ),
                    IconButton(
                      tooltip: l.editProfile,
                      onPressed: () => _editProxyChain(chain),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                    IconButton(
                      tooltip: l.deleteProfile,
                      onPressed: () => _store.deleteProxyChain(chain.id),
                      icon: const Icon(Icons.delete_outline_rounded),
                    ),
                  ],
                ),
                onTap: () async {
                  _store.selectProxyChain(chain.id);
                  await _applyPolicySelection();
                },
              ),
            ),
          ),
        const SizedBox(height: BgSpacing.sm),
      ],
    );
  }

  /// Creates or edits a proxy chain: tap profiles to append them
  /// in order, arrows reorder, ✕ removes. One clean dialog.
  Future<void> _editProxyChain([ProxyChain? existing]) async {
    final l = AppLocalizations.of(context);
    final personal = _store.profiles
        .where(
          (p) => p.subscriptionId != XrayProfileStore.licenseSubscriptionId,
        )
        .toList();
    final nameController = TextEditingController(text: existing?.name ?? '');
    final order = <String>[...?existing?.profileIds];
    final done = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l.proxyChainAdd),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(labelText: l.proxyChainName),
                  ),
                  const SizedBox(height: BgSpacing.sm),
                  Text(l.proxyChainHint),
                  const SizedBox(height: BgSpacing.sm),
                  for (var i = 0; i < order.length; i++)
                    ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        radius: 13,
                        child: Text('${i + 1}'),
                      ),
                      title: Text(
                        personal
                                .where((p) => p.id == order[i])
                                .firstOrNull
                                ?.name ??
                            '?',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.arrow_upward_rounded),
                            onPressed: i == 0
                                ? null
                                : () => setState(() {
                                    final id = order.removeAt(i);
                                    order.insert(i - 1, id);
                                  }),
                          ),
                          IconButton(
                            icon: const Icon(Icons.arrow_downward_rounded),
                            onPressed: i == order.length - 1
                                ? null
                                : () => setState(() {
                                    final id = order.removeAt(i);
                                    order.insert(i + 1, id);
                                  }),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => setState(() => order.removeAt(i)),
                          ),
                        ],
                      ),
                    ),
                  const Divider(),
                  for (final profile in personal)
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.add_rounded),
                      title: Text(profile.name),
                      subtitle: Text(
                        '${profile.protocol.toUpperCase()} · ${profile.server}',
                      ),
                      onTap: () => setState(() => order.add(profile.id)),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: order.length >= 2
                  ? () => Navigator.pop(context, true)
                  : null,
              child: Text(existing == null ? l.proxyChainAdd : l.save),
            ),
          ],
        ),
      ),
    );
    if (done != true || !mounted) return;
    try {
      if (existing == null) {
        final chain = _store.addProxyChain(nameController.text, order);
        _store.selectProxyChain(chain.id);
      } else {
        _store.updateProxyChain(existing.id, nameController.text, order);
        if (_store.selectedChainId == existing.id) {
          _store.selectProxyChain(existing.id);
        }
      }
      await _applyPolicySelection();
    } on FormatException {
      if (mounted) showError(context, l.proxyChainNeedsTwo);
    }
  }

  Future<void> _addPolicyGroup() async {
    final l = AppLocalizations.of(context);
    final personal = _store.profiles
        .where(
          (p) => p.subscriptionId != XrayProfileStore.licenseSubscriptionId,
        )
        .toList();
    final nameController = TextEditingController();
    var strategy = PolicyStrategy.leastPing;
    final checked = <String>{};
    final done = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: Text(l.policyGroupAdd),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: InputDecoration(labelText: l.policyGroupName),
                  ),
                  const SizedBox(height: BgSpacing.md),
                  _strategyChips(
                    strategy,
                    (value) => setState(() => strategy = value),
                  ),
                  const SizedBox(height: BgSpacing.sm),
                  for (final profile in personal)
                    CheckboxListTile(
                      dense: true,
                      value: checked.contains(profile.id),
                      title: Text(profile.name),
                      subtitle: Text(
                        '${profile.protocol.toUpperCase()} · ${profile.server}',
                      ),
                      onChanged: (value) => setState(() {
                        if (value == true) {
                          checked.add(profile.id);
                        } else {
                          checked.remove(profile.id);
                        }
                      }),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.cancel),
            ),
            FilledButton(
              onPressed: checked.length >= 2
                  ? () => Navigator.pop(context, true)
                  : null,
              child: Text(l.policyGroupAdd),
            ),
          ],
        ),
      ),
    );
    if (done != true || !mounted) return;
    try {
      final group = _store.addPolicyGroup(
        nameController.text,
        strategy,
        checked.toList(),
      );
      _store.selectPolicyGroup(group.id);
      await _applyPolicySelection();
    } on FormatException {
      if (mounted) showError(context, l.policyGroupNeedsTwo);
    }
  }

  /// A personal subscription's volume and time, big and readable:
  /// remaining data, used of total with a quota bar, and expiry
  /// with days left. Nothing truncates on narrow phones.
  Widget? _subscriptionUsageCard(XraySubscription sub) {
    final info = sub.userInfo;
    if (info == null || (info.total <= 0 && info.expiry == null)) {
      return null;
    }
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final fraction = info.total > 0
        ? (info.used / info.total).clamp(0.0, 1.0)
        : null;
    final expiry = info.expiry;
    final daysLeft = expiry?.difference(DateTime.now()).inDays;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        BgSpacing.sm,
        0,
        BgSpacing.sm,
        BgSpacing.sm,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: dark ? BgColors.darkCard : BgColors.white,
          border: Border.all(color: scheme.outlineVariant),
          borderRadius: BorderRadius.circular(BgRadius.lg),
        ),
        child: Padding(
          padding: const EdgeInsets.all(BgSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (info.total > 0) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    const Icon(Icons.data_usage_rounded, size: 20),
                    const SizedBox(width: BgSpacing.sm),
                    Expanded(
                      child: Text(
                        l.licenseRemaining(formatBytes(info.remaining ?? 0)),
                        softWrap: true,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      '${(fraction! * 100).round()}%',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: BgSpacing.sm),
                ClipRRect(
                  borderRadius: BorderRadius.circular(BgRadius.pill),
                  child: LinearProgressIndicator(
                    value: fraction,
                    minHeight: 8,
                    backgroundColor: dark ? BgColors.gray800 : BgColors.gray200,
                    color: fraction >= 0.9
                        ? BgColors.statusRed
                        : BgColors.statusGreen,
                  ),
                ),
                const SizedBox(height: BgSpacing.xs),
                Text(
                  l.subscriptionUsage(
                    formatBytes(info.used),
                    formatBytes(info.total),
                  ),
                  softWrap: true,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
              if (expiry != null) ...[
                if (info.total > 0) const SizedBox(height: BgSpacing.md),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded, size: 20),
                    const SizedBox(width: BgSpacing.sm),
                    Expanded(
                      child: Text(
                        info.expiredAt(DateTime.now())
                            ? l.subscriptionExpired
                            : '${l.licenseDaysLeft(daysLeft ?? 0)} · '
                                  '${l.subscriptionExpires(formatDate(l, expiry))}',
                        softWrap: true,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: info.expiredAt(DateTime.now())
                              ? BgColors.statusRed
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _subscriptionSubtitle(XraySubscription sub) {
    final l = AppLocalizations.of(context);
    final updated = sub.updatedAt;
    return [
      l.subscriptionProfileCount(_store.countOf(sub.id)),
      if (!sub.enabled) l.subscriptionDisabled,
      updated == null
          ? l.subscriptionNeverUpdated
          : l.subscriptionUpdated(
              updated.toIso8601String().substring(0, 16).replaceAll('T', ' '),
            ),
    ].join(' · ');
  }

  Future<void> _subscriptionSettings(XraySubscription sub) async {
    final l = AppLocalizations.of(context);
    final first = _store.profiles
        .where((p) => p.subscriptionId == sub.id)
        .firstOrNull;
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => _SubscriptionSettingsDialog(
        sub: sub,
        previewProfile: first,
        onSave:
            ({
              required name,
              required enabled,
              required autoUpdateHours,
              required clearAutoUpdateHours,
              required filterRegex,
              required userAgent,
              required headers,
              required autoTest,
              required overrideAddress,
              required overridePort,
            }) {
              _store.updateSubscriptionSettings(
                sub.id,
                name: name,
                enabled: enabled,
                autoUpdateHours: autoUpdateHours,
                clearAutoUpdateHours: clearAutoUpdateHours,
                filterRegex: filterRegex,
                userAgent: userAgent,
                headers: headers,
                autoTest: autoTest,
                overrideAddress: overrideAddress,
                overridePort: overridePort,
              );
            },
      ),
    );
    if (saved == true && mounted) {
      unawaited(autoUpdateSubscriptionsAndTest(_core, _store));
      showError(context, l.subscriptionSettings);
    }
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
          tooltip: l.subscriptionSettings,
          onPressed: () => _subscriptionSettings(sub),
          icon: const Icon(Icons.settings_outlined),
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
    Widget? footer,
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
        ?footer,
        if (expanded) _group(profiles),
      ],
    );
  }

  Widget _group(List<XrayProfile> profiles) {
    final draggable =
        _tab == 1 &&
        !_selecting &&
        _query.isEmpty &&
        _protocol == null &&
        _store.sort == ProfileSort.none &&
        profiles.length > 1 &&
        profiles.every(
          (p) => p.subscriptionId != XrayProfileStore.licenseSubscriptionId,
        );
    if (!draggable) {
      return BgConfigGroup(
        children: [for (final profile in profiles) _row(profile)],
      );
    }
    return BgConfigGroup(
      children: [
        for (final profile in profiles)
          DragTarget<XrayProfile>(
            onAcceptWithDetails: (details) {
              final ids = [for (final p in profiles) p.id];
              ids.remove(details.data.id);
              ids.insert(ids.indexOf(profile.id), details.data.id);
              _store.reorderGroup(ids);
            },
            builder: (context, candidate, _) => LongPressDraggable<XrayProfile>(
              data: profile,
              feedback: Material(
                elevation: 6,
                borderRadius: BorderRadius.circular(BgRadius.lg),
                child: SizedBox(
                  width: 320,
                  child: _row(profile, dragging: true),
                ),
              ),
              childWhenDragging: Opacity(opacity: 0.35, child: _row(profile)),
              child: _row(profile),
            ),
          ),
      ],
    );
  }

  Widget _row(XrayProfile profile, {bool dragging = false}) {
    final l = AppLocalizations.of(context);
    final isLicense =
        profile.subscriptionId == XrayProfileStore.licenseSubscriptionId;
    return BgConfigCard(
      name: profile.name,
      server: profile.displayServer,
      protocol: profile.protocol,
      selected: _store.selected?.id == profile.id,
      checked: _selecting && !isLicense ? _checked.contains(profile.id) : null,
      onLongPress: isLicense || dragging
          ? null
          : () => setState(() {
              _selecting = true;
              _checked.add(profile.id);
            }),
      onTap: () {
        if (_selecting && !isLicense) {
          setState(() {
            if (!_checked.remove(profile.id)) _checked.add(profile.id);
          });
        } else {
          _choose(profile);
        }
      },
      healthLine: _healthLine(profile),
      ping: BgPingCapsule(
        delay: _store.delays[profile.id],
        testing: _store.testing.contains(profile.id),
        label: l.profilePing,
        onTap: _store.testing.contains(profile.id)
            ? null
            : () => _ping(profile),
      ),
      // License configs get no menu at all: non-copyable,
      // non-editable. Personal profiles get the full menu.
      menu: isLicense
          ? null
          : BgProfileMenu(
              tooltip: profile.name,
              actions: [
                if (profile.subscriptionId == null)
                  BgMenuAction(
                    label: l.editProfile,
                    icon: Icons.edit_outlined,
                    onTap: () => _editProfile(profile),
                  ),
                BgMenuAction(
                  label: l.healthTest,
                  icon: Icons.monitor_heart_outlined,
                  onTap: () => _healthTestAll([profile]),
                ),
                BgMenuAction(
                  label: l.duplicateProfile,
                  icon: Icons.copy_rounded,
                  onTap: () => _store.duplicateProfile(
                    profile.id,
                    l.profileCopyName(profile.name),
                  ),
                ),
                BgMenuAction(
                  label: l.copyProfileLink,
                  icon: Icons.link_rounded,
                  onTap: () async {
                    await Clipboard.setData(ClipboardData(text: profile.link));
                    if (mounted) showError(context, l.copyProfileLink);
                  },
                ),
                BgMenuAction(
                  label: l.showQr,
                  icon: Icons.qr_code_rounded,
                  onTap: () => _showQr(profile),
                ),
                BgMenuAction(
                  label: l.deleteProfile,
                  icon: Icons.delete_outline_rounded,
                  destructive: true,
                  onTap: () async {
                    if (await _confirm(l.deleteProfile)) {
                      _store.deleteProfile(profile.id);
                    }
                  },
                ),
              ],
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
  const _RemoteDnsField({
    required this.initial,
    required this.onApply,
    this.label,
    this.hint,
  });

  final String initial;
  final ValueChanged<String> onApply;
  final String? label;
  final String? hint;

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
        labelText: widget.label ?? l.xrayRemoteDns,
        hintText: widget.hint ?? l.xrayRemoteDnsHint,
        errorText: _error,
      ),
      onSubmitted: (_) => _apply(),
      onTapOutside: (_) => _apply(),
    );
  }
}

/// DNS host mappings, one `domain = ip` per line; applies on
/// submit or focus loss, refusing unusable lines.
class _DnsHostsField extends StatefulWidget {
  const _DnsHostsField({required this.initial, required this.onApply});

  final Map<String, String> initial;
  final ValueChanged<Map<String, String>> onApply;

  @override
  State<_DnsHostsField> createState() => _DnsHostsFieldState();
}

class _DnsHostsFieldState extends State<_DnsHostsField> {
  late final _controller = TextEditingController(
    text: widget.initial.entries.map((e) => '${e.key} = ${e.value}').join('\n'),
  );
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    final hosts = parseDnsHosts(_controller.text);
    if (hosts == null) {
      setState(() => _error = 'Use one domain = IP per line');
      return;
    }
    setState(() => _error = null);
    widget.onApply(hosts);
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      autocorrect: false,
      enableSuggestions: false,
      minLines: 1,
      maxLines: 4,
      decoration: InputDecoration(
        labelText: 'DNS hosts',
        hintText: 'example.com = 1.2.3.4',
        errorText: _error,
      ),
      onTapOutside: (_) => _apply(),
    );
  }
}

/// One personal subscription's professional settings: enable,
/// its own auto-update interval, name filter, User-Agent and
/// headers (only ever sent to this subscription's URL), auto-test
/// after update, and the address/port override with its warning
/// and a live preview on the first profile.
class _SubscriptionSettingsDialog extends StatefulWidget {
  const _SubscriptionSettingsDialog({
    required this.sub,
    required this.previewProfile,
    required this.onSave,
  });

  final XraySubscription sub;
  final XrayProfile? previewProfile;
  final void Function({
    required String name,
    required bool enabled,
    required int? autoUpdateHours,
    required bool clearAutoUpdateHours,
    required String filterRegex,
    required String userAgent,
    required Map<String, String> headers,
    required bool autoTest,
    required String overrideAddress,
    required int overridePort,
  })
  onSave;

  @override
  State<_SubscriptionSettingsDialog> createState() =>
      _SubscriptionSettingsDialogState();
}

class _SubscriptionSettingsDialogState
    extends State<_SubscriptionSettingsDialog> {
  late final _name = TextEditingController(text: widget.sub.name);
  late final _filter = TextEditingController(text: widget.sub.filterRegex);
  late final _userAgent = TextEditingController(text: widget.sub.userAgent);
  late final _headers = TextEditingController(
    text: widget.sub.headers.entries
        .map((e) => '${e.key}: ${e.value}')
        .join('\n'),
  );
  late final _overrideAddress = TextEditingController(
    text: widget.sub.overrideAddress,
  );
  late final _overridePort = TextEditingController(
    text: widget.sub.overridePort > 0 ? '${widget.sub.overridePort}' : '',
  );
  late bool _enabled = widget.sub.enabled;
  late int? _autoUpdateHours = widget.sub.autoUpdateHours;
  late bool _autoTest = widget.sub.autoTest;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _name,
      _filter,
      _userAgent,
      _headers,
      _overrideAddress,
      _overridePort,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  String? get _preview {
    final profile = widget.previewProfile;
    final address = _overrideAddress.text.trim();
    final port = int.tryParse(_overridePort.text.trim()) ?? 0;
    if (profile == null || (address.isEmpty && port <= 0)) return null;
    try {
      final rewritten = parseProfileLink(
        applySubscriptionOverride(profile.link, address, port),
      );
      return AppLocalizations.of(context)
          .subscriptionOverridePreview(profile.server, rewritten.server);
    } on FormatException {
      return null;
    }
  }

  void _save() {
    final l = AppLocalizations.of(context);
    final filter = _filter.text.trim();
    if (filter.isNotEmpty) {
      try {
        RegExp(filter);
      } on FormatException {
        setState(() => _error = l.subscriptionInvalidFilter);
        return;
      }
    }
    final Map<String, String> headers;
    try {
      headers = parseSubscriptionHeaders(_headers.text);
    } on FormatException {
      setState(() => _error = l.subscriptionInvalidHeaders);
      return;
    }
    final portText = _overridePort.text.trim();
    final port = portText.isEmpty ? 0 : int.tryParse(portText);
    if (port == null || port < 0 || port > 65535) {
      setState(() => _error = l.subscriptionOverridePort);
      return;
    }
    try {
      widget.onSave(
        name: _name.text,
        enabled: _enabled,
        autoUpdateHours: _autoUpdateHours,
        clearAutoUpdateHours: _autoUpdateHours == null,
        filterRegex: filter,
        userAgent: _userAgent.text,
        headers: headers,
        autoTest: _autoTest,
        overrideAddress: _overrideAddress.text,
        overridePort: port,
      );
    } on FormatException {
      setState(() => _error = l.subscriptionInvalidFilter);
      return;
    }
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget field(
      TextEditingController controller,
      String label, {
      String? hint,
      int maxLines = 1,
      TextInputType? keyboardType,
      ValueChanged<String>? onChanged,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: BgSpacing.md),
        child: TextField(
          controller: controller,
          autocorrect: false,
          enableSuggestions: false,
          maxLines: maxLines,
          keyboardType: keyboardType,
          decoration: InputDecoration(labelText: label, hintText: hint),
          onChanged: onChanged,
        ),
      );
    }

    final preview = _preview;
    return AlertDialog(
      title: Text(l.subscriptionSettings),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              field(_name, l.subscriptionName),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.subscriptionEnabled),
                value: _enabled,
                onChanged: (v) => setState(() => _enabled = v),
              ),
              const SizedBox(height: BgSpacing.sm),
              Text(
                l.subscriptionAutoUpdate,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: BgSpacing.sm),
              Wrap(
                spacing: BgSpacing.sm,
                runSpacing: BgSpacing.sm,
                children: [
                  for (final (hours, label) in <(int?, String)>[
                    (null, l.subscriptionAutoUpdateDefault),
                    (0, l.subscriptionAutoUpdateOff),
                    (6, l.subscriptionAutoUpdateHours(6)),
                    (12, l.subscriptionAutoUpdateHours(12)),
                    (24, l.subscriptionAutoUpdateHours(24)),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _autoUpdateHours == hours,
                      onSelected: _autoUpdateHours == hours
                          ? null
                          : (_) => setState(() => _autoUpdateHours = hours),
                    ),
                ],
              ),
              const SizedBox(height: BgSpacing.lg),
              field(
                _filter,
                l.subscriptionFilter,
                hint: l.subscriptionFilterHint,
              ),
              field(_userAgent, l.subscriptionUserAgent),
              field(
                _headers,
                l.subscriptionHeaders,
                hint: l.subscriptionHeadersHint,
                maxLines: 3,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l.subscriptionAutoTest),
                value: _autoTest,
                onChanged: (v) => setState(() => _autoTest = v),
              ),
              const SizedBox(height: BgSpacing.sm),
              field(
                _overrideAddress,
                l.subscriptionOverrideAddress,
                onChanged: (_) => setState(() {}),
              ),
              field(
                _overridePort,
                l.subscriptionOverridePort,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
              ),
              Text(
                l.subscriptionOverrideWarning,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: BgColors.statusRed,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (preview != null) ...[
                const SizedBox(height: BgSpacing.sm),
                Text(preview, style: theme.textTheme.bodySmall),
              ],
              if (_error != null) ...[
                const SizedBox(height: BgSpacing.sm),
                Text(
                  _error!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: BgColors.statusRed,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _save, child: Text(l.save)),
      ],
    );
  }
}
