import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/core_controller.dart';
import '../core/engine_actions.dart';
import '../core/license.dart';
import '../core/xray_profiles.dart';
import '../l10n/app_localizations.dart';
import '../platform.dart';
import 'design.dart';
import 'format.dart';
import 'widgets.dart';

/// Entitlement UI (package 2): the clean locked card shown instead
/// of a gated area, the Telegram sign-in dialog, and the license
/// switcher for accounts with several active licenses. Data behind
/// a lock is preserved; only use is gated.

/// One quiet card for a locked area: why, and the way out (sign in
/// when there is no license, buy/renew otherwise).
class LockedCard extends StatelessWidget {
  const LockedCard({
    super.key,
    required this.core,
    required this.store,
    this.openExternal,
  });

  final CoreController core;
  final XrayProfileStore store;
  final Future<bool> Function(String)? openExternal;

  @override
  Widget build(BuildContext context) {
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
                const BgIconTile(Icons.lock_rounded),
                const SizedBox(width: BgSpacing.md),
                Expanded(
                  child: Text(
                    l.lockedTitle,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: BgSpacing.md),
            Text(
              l.lockedHint,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: BgSpacing.md),
            Wrap(
              spacing: BgSpacing.sm,
              runSpacing: BgSpacing.sm,
              children: [
                if (!store.hasLicense)
                  FilledButton.icon(
                    onPressed: () => showTelegramLogin(
                      context,
                      core,
                      store,
                      openExternal: openExternal,
                    ),
                    icon: const Icon(Icons.send_rounded, size: 18),
                    label: Text(l.loginTelegram),
                  ),
                OutlinedButton.icon(
                  onPressed: () async {
                    final opened = await (openExternal ?? openUrl)(
                      blueGateBuyUrl,
                    );
                    if (!opened && context.mounted) {
                      showError(context, l.licenseBotOpenFailed);
                    }
                  },
                  icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                  label: Text(store.hasLicense ? l.licenseRenew : l.licenseBuy),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Telegram sign-in: start a one-time login, open the bot, poll
/// until approved, rejected, or expired. Returns true on success.
Future<bool> showTelegramLogin(
  BuildContext context,
  CoreController core,
  XrayProfileStore store, {
  Future<bool> Function(String)? openExternal,
  LicenseClient? client,
}) async {
  final done = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _TelegramLoginDialog(
      core: core,
      store: store,
      openExternal: openExternal,
      client: client,
    ),
  );
  return done == true;
}

class _TelegramLoginDialog extends StatefulWidget {
  const _TelegramLoginDialog({
    required this.core,
    required this.store,
    this.openExternal,
    this.client,
  });

  final CoreController core;
  final XrayProfileStore store;
  final Future<bool> Function(String)? openExternal;
  final LicenseClient? client;

  @override
  State<_TelegramLoginDialog> createState() => _TelegramLoginDialogState();
}

class _TelegramLoginDialogState extends State<_TelegramLoginDialog> {
  String? _error;
  bool _waiting = false;
  bool _cancelled = false;

  LicenseClient get _client => widget.client ?? LicenseClient();

  @override
  void dispose() {
    _cancelled = true;
    super.dispose();
  }

  String _errorText(LicenseErrorKind? kind) {
    final l = AppLocalizations.of(context);
    return switch (kind) {
      LicenseErrorKind.rejected => l.loginRejected,
      LicenseErrorKind.expired => l.loginExpired,
      LicenseErrorKind.trialUsed => l.loginTrialUsed,
      LicenseErrorKind.trialDisabled => l.loginTrialDisabled,
      LicenseErrorKind.deviceLimit => l.licenseErrDeviceLimit,
      LicenseErrorKind.network => l.licenseErrNetwork,
      LicenseErrorKind.rateLimited => l.licenseErrRate,
      _ => l.licenseErrUnknown,
    };
  }

  Future<void> _start() async {
    final l = AppLocalizations.of(context);
    setState(() {
      _waiting = true;
      _error = null;
    });
    try {
      final start = await _client.startAppLogin(
        deviceId: widget.store.ensureDeviceId(),
      );
      final link = start.deepLink;
      if (link == null || link.isEmpty) {
        throw const LicenseException(LicenseErrorKind.server);
      }
      final opened = await (widget.openExternal ?? openUrl)(link);
      if (!opened && mounted) showError(context, l.licenseBotOpenFailed);
      // Poll until the bot decides or the code expires (10 min on
      // the shop; the deadline here is the shop's own expiry).
      while (!_cancelled && mounted) {
        await Future<void>.delayed(const Duration(seconds: 2));
        if (_cancelled || !mounted) return;
        if (start.expiresAt > 0 &&
            DateTime.now().millisecondsSinceEpoch > start.expiresAt) {
          setState(() {
            _waiting = false;
            _error = l.loginExpired;
          });
          return;
        }
        final AppLoginPoll poll;
        try {
          poll = await _client.pollAppLogin(start.code);
        } on LicenseException catch (e) {
          if (e.kind == LicenseErrorKind.network) continue;
          rethrow;
        }
        if (poll.isPending) continue;
        if (poll.isApproved) {
          await completeTelegramLogin(
            widget.core,
            widget.store,
            poll,
            client: widget.client,
          );
          if (mounted) Navigator.pop(context, true);
          return;
        }
        setState(() {
          _waiting = false;
          _error = _errorText(
            poll.error ??
                (poll.status == 'rejected'
                    ? LicenseErrorKind.rejected
                    : poll.status == 'expired'
                    ? LicenseErrorKind.expired
                    : LicenseErrorKind.unknown),
          );
        });
        return;
      }
    } on LicenseException catch (e) {
      if (!mounted) return;
      setState(() {
        _waiting = false;
        _error = _errorText(e.kind);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BgRadius.lg),
      ),
      title: Row(
        children: [
          const BgIconTile(Icons.send_rounded),
          const SizedBox(width: BgSpacing.md),
          Expanded(child: Text(l.loginTitle)),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.loginHint),
            if (_waiting) ...[
              const SizedBox(height: BgSpacing.lg),
              Row(
                children: [
                  const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: BgSpacing.md),
                  Expanded(child: Text(l.loginWaiting)),
                ],
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: BgSpacing.md),
              Text(_error!, style: const TextStyle(color: BgColors.statusRed)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            _cancelled = true;
            Navigator.pop(context, false);
          },
          child: Text(l.cancel),
        ),
        FilledButton.icon(
          onPressed: _waiting ? null : _start,
          icon: const Icon(Icons.send_rounded, size: 18),
          label: Text(l.loginTelegram),
        ),
      ],
    );
  }
}

/// The account's active licenses with remaining time and volume;
/// tapping another one switches this device to it. Shown only when
/// there is more than one.
class LicenseSwitcher extends StatelessWidget {
  const LicenseSwitcher({super.key, required this.core, required this.store});

  final CoreController core;
  final XrayProfileStore store;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    if (store.licenses.length < 2) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l.licenseSwitch,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: BgSpacing.sm),
        for (final s in store.licenses)
          Padding(
            padding: const EdgeInsets.only(bottom: BgSpacing.sm),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(
                  color: s.current
                      ? BgColors.statusGreen
                      : scheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(BgRadius.md),
              ),
              child: ListTile(
                leading: Icon(
                  s.isTrial ? Icons.bolt_rounded : Icons.key_rounded,
                  size: 20,
                ),
                title: Text(
                  s.planName.isEmpty
                      ? (s.isTrial ? l.licenseTrial : l.licenseTitle)
                      : s.planName,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  [
                    if (s.isTrial) l.licenseTrial,
                    if (s.daysLeft() != null) l.licenseDaysLeft(s.daysLeft()!),
                    if (s.remainingBytes != null)
                      l.licenseRemaining(formatBytes(s.remainingBytes!))
                    else
                      l.licenseUnlimited,
                    '${s.deviceCount}/${s.deviceCap}',
                  ].join(' · '),
                ),
                trailing: s.current
                    ? BgStatusCapsule(
                        label: l.licenseCurrent,
                        kind: BgStatusKind.connected,
                      )
                    : const Icon(Icons.chevron_right_rounded),
                onTap: s.current
                    ? null
                    : () => runShowingErrors(
                        context,
                        () => switchLicenseTo(core, store, s.id),
                      ),
              ),
            ),
          ),
      ],
    );
  }
}

/// First-entry gate: no license on this device yet. Telegram
/// sign-in (activates the free trial or the account's license) or
/// a license code. Settings stay reachable from the shell once
/// signed in; language follows the system until then.
class LoginGatePage extends StatefulWidget {
  const LoginGatePage({super.key, required this.core, required this.store});

  final CoreController core;
  final XrayProfileStore store;

  @override
  State<LoginGatePage> createState() => _LoginGatePageState();
}

class _LoginGatePageState extends State<LoginGatePage> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _activate() async {
    final l = AppLocalizations.of(context);
    if (!isValidLicenseCode(_code.text)) {
      setState(() => _error = l.licenseErrInvalid);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await activateLicense(widget.core, widget.store, _code.text);
    } on LicenseException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = switch (e.kind) {
          LicenseErrorKind.invalidCode => l.licenseErrInvalid,
          LicenseErrorKind.deviceLimit => l.licenseErrDeviceLimit,
          LicenseErrorKind.network => l.licenseErrNetwork,
          LicenseErrorKind.expired => l.licenseErrExpired,
          LicenseErrorKind.revoked => l.licenseErrRevoked,
          _ => l.licenseErrUnknown,
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(BgSpacing.xl),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: AppLogo(size: 72)),
                const SizedBox(height: BgSpacing.lg),
                Text(
                  l.loginTitle,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: BgSpacing.sm),
                Text(
                  l.loginHint,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: BgSpacing.xl),
                FilledButton.icon(
                  onPressed: _busy
                      ? null
                      : () => showTelegramLogin(
                          context,
                          widget.core,
                          widget.store,
                        ),
                  icon: const Icon(Icons.send_rounded, size: 20),
                  label: Text(l.loginTelegram),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: BgSpacing.lg),
                TextField(
                  controller: _code,
                  textCapitalization: TextCapitalization.characters,
                  autocorrect: false,
                  enableSuggestions: false,
                  onChanged: (v) {
                    final formatted = formatLicenseCode(v);
                    if (formatted != v) {
                      _code.value = TextEditingValue(
                        text: formatted,
                        selection: TextSelection.collapsed(
                          offset: formatted.length,
                        ),
                      );
                    }
                  },
                  decoration: InputDecoration(
                    labelText: l.licenseCodeLabel,
                    hintText: l.licenseCodeHint,
                    errorText: _error,
                  ),
                ),
                const SizedBox(height: BgSpacing.md),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _activate,
                  icon: _busy
                      ? const SizedBox.square(
                          dimension: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.key_rounded, size: 18),
                  label: Text(l.licenseHaveCode),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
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
