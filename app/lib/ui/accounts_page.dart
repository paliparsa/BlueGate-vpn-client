import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../app_settings.dart';
import '../core/core_api.dart';
import '../core/core_controller.dart';
import '../core/engine_actions.dart';
import '../core/license.dart';
import '../core/models.dart';
import '../core/xray_profiles.dart';
import '../l10n/app_localizations.dart';
import 'backup.dart';
import 'design.dart';
import 'entitlement_gate.dart';
import 'browser_signin.dart';
import 'format.dart';
import 'signin_dialog.dart';
import 'widgets.dart';

class AccountsPage extends StatefulWidget {
  const AccountsPage({
    super.key,
    required this.core,
    required this.settings,
    this.store,
    this.onOpenProfiles,
  });

  final CoreController core;
  final AppSettings settings;

  /// The BlueGate profile store: in BlueGate mode the add button
  /// adds a license (via the profiles page), not a Mozilla account.
  final XrayProfileStore? store;
  final VoidCallback? onOpenProfiles;

  @override
  State<AccountsPage> createState() => _AccountsPageState();
}

class _AccountsPageState extends State<AccountsPage> {
  /// 0 = BlueGate, 1 = Firefox (v1.37 two-tab Accounts).
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _tab = widget.store?.mode == EngineMode.mozilla ? 1 : 0;
    // A quota figure a day old or more is read again when this page opens:
    // an account that is not in use is read nowhere else, so its figure would
    // keep a limit that no longer applies.
    widget.store?.addListener(_storeChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.store == null || widget.store!.can(Entitlement.addAccount)) {
        widget.core.refreshStaleQuotas();
      }
      final store = widget.store;
      if (store != null) unawaited(refreshEntitlements(store));
    });
  }

  void _storeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    widget.store?.removeListener(_storeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final core = widget.core;
    final settings = widget.settings;
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final list = core.accounts?.accounts ?? const <Account>[];
    final threshold = core.accounts?.thresholdPercent ?? 0;
    return ListView(
      padding: pagePadding(context),
      children: [
        Row(
          children: [
            Expanded(child: PageTitle(l.navAccounts)),
            if (widget.store != null &&
                widget.store!.mode != EngineMode.mozilla)
              FilledButton.icon(
                onPressed: () {
                  widget.store!.openBlueGateTabOnce = true;
                  widget.onOpenProfiles?.call();
                },
                icon: const Icon(Icons.key_rounded),
                label: Text(l.addBlueGateLicense),
              )
            else
              FilledButton.icon(
                onPressed:
                    widget.store == null ||
                        widget.store!.can(Entitlement.addAccount)
                    ? () => startAddAccount(context, core, settings)
                    : null,
                icon: Icon(
                  widget.store != null &&
                          !widget.store!.can(Entitlement.addAccount)
                      ? Icons.lock_rounded
                      : Icons.add_rounded,
                ),
                label: Text(l.addAccount),
              ),
            const SizedBox(width: 4),
            BackupMenuButton(core: core, store: widget.store),
          ],
        ),
        const SizedBox(height: 20),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 0, label: Text('BlueGate')),
            ButtonSegment(value: 1, label: Text('Firefox')),
          ],
          selected: {_tab},
          onSelectionChanged: (v) => setState(() => _tab = v.first),
        ),
        const SizedBox(height: 16),
        if (_tab == 0)
          _BlueGateAccountTab(
            core: core,
            store: widget.store,
            onOpenProfiles: widget.onOpenProfiles,
          )
        else ...[
          if (widget.store != null &&
              !widget.store!.can(Entitlement.addAccount)) ...[
            LockedCard(core: core, store: widget.store!),
            const SizedBox(height: 12),
          ],
          if (core.accounts == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            if (list.isEmpty)
              const NoAccountsPanel()
            else
              for (var i = 0; i < list.length; i++) ...[
                if (i > 0) const SizedBox(height: 12),
                _AccountCard(
                  core: core,
                  store: widget.store,
                  settings: settings,
                  account: list[i],
                  threshold: threshold,
                  first: i == 0,
                  last: i == list.length - 1,
                ),
              ],
            const SizedBox(height: 12),
            _SignInMethodRow(settings: settings),
            // Nothing to switch to with one account.
            if (list.length > 1) ...[
              const SizedBox(height: 12),
              _AccountSwitching(core: core, percent: threshold),
            ],
          ],
          // More accounts, more data: each has its own month's allowance,
          // and the app moves to the next one by itself.
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  [
                    if (_noLimitNow(list))
                      l.accountsGuideUnlimited
                    else
                      l.accountsGuide(_allowance(list)),
                    if (list.length > 1 && !_noLimitNow(list))
                      l.accountsOrderNote(threshold.round()),
                  ].join(' '),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const _CreateAccountGuide(),
        ],
      ],
    );
  }
}

/// The BlueGate tab of Accounts: sign-in state, trial/paid status,
/// remaining time and data, license switching, and sign-out.
/// The Firefox tab keeps the Mozilla accounts as before.
class _BlueGateAccountTab extends StatelessWidget {
  const _BlueGateAccountTab({
    required this.core,
    required this.store,
    this.onOpenProfiles,
  });

  final CoreController core;
  final XrayProfileStore? store;
  final VoidCallback? onOpenProfiles;

  @override
  Widget build(BuildContext context) {
    final store = this.store;
    if (store == null) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final info = store.licenseInfo;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.brightness == Brightness.dark
                ? BgColors.darkCard
                : BgColors.white,
            border: Border.all(color: theme.colorScheme.outlineVariant),
            borderRadius: BorderRadius.circular(BgRadius.lg),
          ),
          child: Padding(
            padding: const EdgeInsets.all(BgSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.hasLicense
                      ? (info?.planName.isNotEmpty == true
                            ? info!.planName
                            : l.licenseTitle)
                      : l.signIn,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: BgSpacing.sm),
                Text(
                  store.hasLicense
                      ? [
                          if (store.isTrial) l.licenseTrial,
                          if (info?.daysLeft() != null)
                            l.licenseDaysLeft(info!.daysLeft()!),
                          if (info?.remainingBytes != null)
                            l.licenseRemaining(
                              formatBytes(info!.remainingBytes!),
                            ),
                          if (info != null)
                            '${info.deviceCount}/${info.deviceCap}',
                        ].join(' · ')
                      : l.lockedHint,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: BgSpacing.md),
                if (!store.hasLicense)
                  FilledButton(
                    onPressed: () => showBlueGateSignIn(context, core, store),
                    child: Text(l.signIn),
                  )
                else ...[
                  LicenseSwitcher(core: core, store: store),
                  Wrap(
                    spacing: BgSpacing.sm,
                    runSpacing: BgSpacing.sm,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => runShowingErrors(
                          context,
                          () => refreshLicense(core, store, force: true),
                        ),
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text(l.licenseRefresh),
                      ),
                      OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (context) => AlertDialog(
                              content: Text(l.licenseDeactivateConfirm),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: Text(l.cancel),
                                ),
                                FilledButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  child: Text(l.licenseDeactivate),
                                ),
                              ],
                            ),
                          );
                          if (ok == true && context.mounted) {
                            await runShowingErrors(
                              context,
                              () => deactivateLicense(core, store),
                            );
                          }
                        },
                        icon: const Icon(Icons.logout_rounded, size: 18),
                        label: Text(l.licenseDeactivate),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Chooses which sign-in flow Add account opens.
class _SignInMethodRow extends StatelessWidget {
  const _SignInMethodRow({required this.settings});

  final AppSettings settings;

  static String _label(AppLocalizations l, SignInMethod method) =>
      switch (method) {
        SignInMethod.browser => l.signInMethodBrowser,
        SignInMethod.api => l.signInMethodApi,
      };

  Future<void> _change(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final picked = await showDialog<SignInMethod>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.signInMethod),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        content: SizedBox(
          width: 360,
          child: RadioGroup<SignInMethod>(
            groupValue: settings.signInMethod,
            onChanged: (v) => Navigator.pop(context, v),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final method in SignInMethod.values)
                  RadioListTile<SignInMethod>(
                    value: method,
                    title: Text(_label(l, method)),
                  ),
              ],
            ),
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
    if (picked != null) settings.update(signInMethod: picked);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: settings,
    builder: (context, _) => Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: const _IconCircle(icon: Icons.login_rounded),
        title: Text(
          AppLocalizations.of(context).signInMethod,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        // The value goes under the title: too long beside it on a phone.
        subtitle: Text(
          _label(AppLocalizations.of(context), settings.signInMethod),
        ),
        // Mirrors itself in right-to-left languages.
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => _change(context),
      ),
    ),
  );
}

/// How much of an account's data is used before the next one takes over
/// (accounts.switch_threshold_percent): one row, since few people change it.
class _AccountSwitching extends StatelessWidget {
  const _AccountSwitching({required this.core, required this.percent});

  final CoreController core;
  final double percent;

  Future<void> _change(BuildContext context) async {
    final value = await showDialog<int>(
      context: context,
      builder: (_) => _SwitchThresholdDialog(percent: percent.round()),
    );
    if (value == null || !context.mounted) return;
    await runShowingErrors(
      context,
      () => core.editSettings((config) {
        final accounts = switch (config['accounts']) {
          final Map<String, Object?> m => m,
          _ => config['accounts'] = <String, Object?>{},
        };
        accounts['switch_threshold_percent'] = value;
      }),
    );
  }

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      leading: const _IconCircle(icon: Icons.swap_horiz_rounded),
      title: Text(
        AppLocalizations.of(context).sectionAccounts,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            ltr('${percent.round()}%'),
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(width: 4),
          // Mirrors itself in right-to-left languages.
          const Icon(Icons.chevron_right_rounded),
        ],
      ),
      onTap: () => _change(context),
    ),
  );
}

class _SwitchThresholdDialog extends StatefulWidget {
  const _SwitchThresholdDialog({required this.percent});

  final int percent;

  @override
  State<_SwitchThresholdDialog> createState() => _SwitchThresholdDialogState();
}

class _SwitchThresholdDialogState extends State<_SwitchThresholdDialog> {
  late final _field = TextEditingController(text: '${widget.percent}');
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _submit() {
    final value = int.tryParse(_field.text);
    if (value == null || value < 1 || value > 100) {
      setState(
        () => _error = AppLocalizations.of(context).numberInvalid(1, 100),
      );
      return;
    }
    Navigator.pop(context, value);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l.switchThreshold),
      content: TextField(
        controller: _field,
        autofocus: true,
        textDirection: TextDirection.ltr,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        decoration: InputDecoration(
          suffixText: '%',
          helperText: l.switchThresholdHint,
          helperMaxLines: 3,
          errorText: _error,
        ),
        onChanged: (_) => setState(() => _error = null),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(onPressed: _submit, child: Text(l.save)),
      ],
    );
  }
}

/// Why an account is out of the rotation, in the user's language; the
/// core's English for a reason the app does not know; null for none.
/// [threshold] is the account-switch setting, in percent.
String? accountReason(AppLocalizations l, Account a, double threshold) {
  final known = switch (a.reasonCode) {
    'quota_threshold' => l.reasonQuotaThreshold(
      (threshold > 0 ? threshold : 95).round(),
    ),
    'quota_exhausted' => l.reasonQuotaExhausted,
    'signin_required' ||
    'signin_confirm' ||
    'signin_failed' ||
    'signin_wait' ||
    'signin_retry' => l.reasonSignInRequired,
    'not_entitled' => l.reasonNotEntitled,
    _ => null,
  };
  return known ?? (a.reason.isEmpty ? null : a.reason);
}

/// Whether every account that has been read reports no limit, in which case
/// the note must not name a monthly allowance that is not being applied.
bool _noLimitNow(List<Account> list) {
  final read = [
    for (final a in list)
      if (a.usage != null) a.usage!,
  ];
  return read.isNotEmpty && read.every((u) => u.unlimited);
}

/// An account's monthly allowance as the accounts report it (50 GB until
/// one has been read).
String _allowance(List<Account> list) {
  final limit =
      list
          .map((a) => a.usage?.limitBytes ?? 0)
          .where((b) => b > 0)
          .firstOrNull ??
      50 << 30;
  return formatBytes(limit).replaceAll('.0 ', ' ');
}

/// Where to make a Firefox Account: Mozilla's site, then Add account here.
class _CreateAccountGuide extends StatelessWidget {
  const _CreateAccountGuide();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Panel(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _IconCircle(icon: Icons.help_outline_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.createAccountTitle,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l.createAccountHint,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                  ),
                  onPressed: () => openLink(context, firefoxAccountSignUpUrl),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  // The address reads left to right in every language.
                  label: Text(
                    'accounts.firefox.com',
                    textDirection: TextDirection.ltr,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({
    required this.core,
    required this.store,
    required this.settings,
    required this.account,
    required this.threshold,
    required this.first,
    required this.last,
  });

  final CoreController core;
  final XrayProfileStore? store;
  final AppSettings settings;
  final Account account;
  final double threshold;
  final bool first;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final a = account;
    final busy = core.busyAccounts.contains(a.id);
    // Locked Firefox tab: only remove/disable stay available.
    final allowed = store == null || store!.can(Entitlement.addAccount);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final usage = a.usage;
    return Opacity(
      opacity: a.enabled ? 1 : 0.6,
      child: Card(
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(BgRadius.lg),
          side: a.active
              ? BorderSide(color: theme.colorScheme.primary, width: 1.5)
              : BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        child: LayoutBuilder(
          builder: (context, box) {
            // A phone: the controls go under the account.
            final narrow = box.maxWidth < 520;
            // What the account needs now, beside its name on a computer, so
            // every card's bar is as wide and the threshold marks line up.
            final Widget? action = busy
                ? const Padding(
                    padding: EdgeInsets.all(8),
                    child: SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : a.needsSignIn
                ? FilledButton(
                    onPressed: allowed ? () => _signInAgain(context) : null,
                    child: Text(l.signInAgain),
                  )
                : !a.active && a.enabled && a.status == AccountStatus.ready
                ? OutlinedButton(
                    onPressed: allowed
                        ? () =>
                              runShowingErrors(context, () => core.activate(a))
                        : null,
                    child: Text(l.useNow),
                  )
                : null;
            final controls = <Widget>[
              Tooltip(
                message: a.enabled ? l.statusEnabled : l.statusDisabled,
                child: Switch(
                  value: a.enabled,
                  onChanged: busy || (!allowed && !a.enabled)
                      ? null
                      : (v) {
                          if (!allowed && v) return;
                          runShowingErrors(
                            context,
                            () => core.setEnabled(a, v),
                          );
                        },
                ),
              ),
              PopupMenuButton<String>(
                tooltip: l.more,
                enabled: !busy,
                onSelected: (v) => switch (v) {
                  'refresh' => runShowingErrors(
                    context,
                    () => core.refreshQuota(a),
                  ),
                  'remove' => _remove(context),
                  _ => null,
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'refresh',
                    enabled: allowed,
                    child: ListTile(
                      leading: const Icon(Icons.sync_rounded),
                      title: Text(l.refreshQuota),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'remove',
                    child: ListTile(
                      leading: const Icon(
                        Icons.delete_outline_rounded,
                        color: BgColors.statusRed,
                      ),
                      title: Text(
                        l.remove,
                        style: const TextStyle(color: BgColors.statusRed),
                      ),
                    ),
                  ),
                ],
              ),
            ];
            return Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(8, 14, 16, 14),
              child: Row(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: l.moveUp,
                        onPressed: first || busy || !allowed
                            ? null
                            : () => runShowingErrors(
                                context,
                                () => core.move(a, -1),
                              ),
                        icon: const Icon(Icons.keyboard_arrow_up_rounded),
                      ),
                      Text('${a.position}', style: theme.textTheme.titleMedium),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        tooltip: l.moveDown,
                        onPressed: last || busy || !allowed
                            ? null
                            : () => runShowingErrors(
                                context,
                                () => core.move(a, 1),
                              ),
                        icon: const Icon(Icons.keyboard_arrow_down_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            // The name takes all the room the button leaves.
                            Expanded(
                              child: Row(
                                children: [
                                  _Avatar(name: a.name),
                                  const SizedBox(width: BgSpacing.md),
                                  Flexible(
                                    child: Text(
                                      a.name,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w800,
                                          ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  _StatusPill(account: a),
                                ],
                              ),
                            ),
                            if (!narrow && action != null) ...[
                              const SizedBox(width: 12),
                              action,
                            ],
                          ],
                        ),
                        if (a.name != a.email && a.email.isNotEmpty)
                          Text(a.email, style: muted),
                        if (accountReason(l, a, threshold)
                            case final reason?) ...[
                          const SizedBox(height: 4),
                          Text(reason, style: muted),
                        ],
                        const SizedBox(height: 12),
                        if (usage?.unlimited == true) ...[
                          const QuotaBar(percent: 100, unlimited: true),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.all_inclusive_rounded,
                                size: 14,
                                color: theme.colorScheme.onSurface,
                              ),
                              const SizedBox(width: 6),
                              Text(l.unlimitedQuota, style: muted),
                            ],
                          ),
                        ] else ...[
                          QuotaBar(
                            percent: usage == null ? 0 : a.usedPercent,
                            threshold: threshold,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            usage == null
                                ? ltr('0 MB')
                                : [
                                    l.usedOf(
                                      formatBytes(usage.usedBytes),
                                      formatBytes(usage.limitBytes),
                                    ),
                                    if (usage.resetAt != null)
                                      l.resets(formatDate(l, usage.resetAt!)),
                                  ].join(' · '),
                            style: muted,
                          ),
                        ],
                        if (narrow) ...[
                          const SizedBox(height: 8),
                          Wrap(
                            alignment: WrapAlignment.end,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              if (action != null) ...[
                                action,
                                const SizedBox(width: 8),
                              ],
                              ...controls,
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (!narrow) ...[const SizedBox(width: 16), ...controls],
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Signs in with the stored password; without one, asks for it.
  Future<void> _signInAgain(BuildContext context) async {
    final api = core.api;
    if (api == null) return;
    try {
      final started = await api.startSignInAgain(account.id);
      if (context.mounted) {
        await showSignInDialog(context, core, started: started);
      }
    } on CoreApiException catch (e) {
      if (!context.mounted) return;
      if (e.statusCode == 409) {
        // No stored password (a browser-added or Google/Apple account):
        // the whole sign-in again, the way the settings say.
        await startAddAccount(context, core, settings, email: account.email);
      } else {
        showError(context, e.message);
      }
    } on CoreUnavailable catch (e) {
      if (context.mounted) {
        showError(context, describeProblem(AppLocalizations.of(context), e));
      }
    }
  }

  Future<void> _remove(BuildContext context) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.removeTitle),
        content: Text(l.removeBody(account.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: BgColors.statusRed),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.remove),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await runShowingErrors(context, () => core.remove(account));
    }
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.account});

  final Account account;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final a = account;
    if (!a.enabled) return Pill(l.statusDisabled);
    if (a.active) {
      return Pill(
        l.statusActive,
        color: StatusColors.good,
        icon: Icons.bolt_rounded,
      );
    }
    return switch (a.status) {
      AccountStatus.ready => Pill(l.statusReady),
      AccountStatus.reauthRequired => Pill(
        l.statusNeedsSignIn,
        color: StatusColors.bad,
      ),
      AccountStatus.reserved => Pill(
        l.statusReserved,
        color: StatusColors.busy,
      ),
      AccountStatus.unavailable => Pill(
        a.retryAt != null
            ? l.statusUnavailableUntil(formatDate(l, a.retryAt!))
            : l.statusUnavailable,
        color: StatusColors.busy,
      ),
      _ => Pill(a.status),
    };
  }
}

/// A black circle with a white icon (white with black in dark).
class _IconCircle extends StatelessWidget {
  const _IconCircle({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
      child: SizedBox.square(
        dimension: 40,
        child: Icon(icon, size: 20, color: scheme.onPrimary),
      ),
    );
  }
}

/// An account's initial in a black circle (white in dark).
class _Avatar extends StatelessWidget {
  const _Avatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final initial = name.trim().isEmpty
        ? '?'
        : name.trim().characters.first.toUpperCase();
    return DecoratedBox(
      decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
      child: SizedBox.square(
        dimension: 40,
        child: Center(
          child: Text(
            initial,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: scheme.onPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
