import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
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
        padding: const EdgeInsets.all(BgSpacing.md),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Security package 3: this build is too old for the
            // shop. Say so plainly, with no update button, link
            // or banner; the license and personal data are kept.
            if (store.upgradeRequired) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.lock_rounded, size: 20),
                  const SizedBox(width: BgSpacing.sm),
                  Expanded(
                    child: Text(
                      licenseErrorText(
                        l,
                        LicenseErrorKind.upgradeRequired,
                        minAppVersion: store.licenseUpgradeMinVersion,
                      ),
                    ),
                  ),
                ],
              );
            }
            final button = !store.hasLicense
                ? FilledButton(
                    onPressed: () => showBlueGateSignIn(
                      context,
                      core,
                      store,
                      openExternal: openExternal,
                    ),
                    child: Text(l.signIn),
                  )
                : OutlinedButton(
                    onPressed: () async {
                      final opened = await (openExternal ?? openUrl)(
                        blueGateBuyUrl,
                      );
                      if (!opened && context.mounted) {
                        showError(context, l.licenseBotOpenFailed);
                      }
                    },
                    child: Text(l.licenseRenew),
                  );
            final hint = Row(
              children: [
                const Icon(Icons.lock_rounded, size: 20),
                const SizedBox(width: BgSpacing.sm),
                Expanded(child: Text(l.lockedHint)),
              ],
            );
            // Narrow phones: button under the hint, full width,
            // instead of squeezing both into one row.
            if (constraints.maxWidth < 340) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  hint,
                  const SizedBox(height: BgSpacing.sm),
                  button,
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: hint),
                const SizedBox(width: BgSpacing.sm),
                button,
              ],
            );
          },
        ),
      ),
    );
  }
}

enum BlueGateSignInMode { choose, telegram, code }

/// The one clean BlueGate sign-in popup: Telegram or license code.
/// Waiting, rejection, expiry and errors stay inside this flow.
Future<bool> showBlueGateSignIn(
  BuildContext context,
  CoreController core,
  XrayProfileStore store, {
  Future<bool> Function(String)? openExternal,
  LicenseClient? client,
  BlueGateSignInMode initialMode = BlueGateSignInMode.choose,
}) async {
  final done = await showDialog<bool>(
    context: context,
    builder: (_) => _TelegramLoginDialog(
      core: core,
      store: store,
      openExternal: openExternal,
      client: client,
      initialMode: initialMode,
    ),
  );
  return done == true;
}

/// Telegram sign-in: start a one-time login, open the bot, poll
/// until approved, rejected, or expired. Returns true on success.
Future<bool> showTelegramLogin(
  BuildContext context,
  CoreController core,
  XrayProfileStore store, {
  Future<bool> Function(String)? openExternal,
  LicenseClient? client,
}) => showBlueGateSignIn(
  context,
  core,
  store,
  openExternal: openExternal,
  client: client,
  initialMode: BlueGateSignInMode.telegram,
);

class _TelegramLoginDialog extends StatefulWidget {
  const _TelegramLoginDialog({
    required this.core,
    required this.store,
    this.openExternal,
    this.client,
    this.initialMode = BlueGateSignInMode.choose,
  });

  final CoreController core;
  final XrayProfileStore store;
  final Future<bool> Function(String)? openExternal;
  final LicenseClient? client;
  final BlueGateSignInMode initialMode;

  @override
  State<_TelegramLoginDialog> createState() => _TelegramLoginDialogState();
}

class _TelegramLoginDialogState extends State<_TelegramLoginDialog>
    with WidgetsBindingObserver {
  String? _error;
  bool _waiting = false;

  /// Package 3: on device_limit, the active devices the shop
  /// listed (or a code-authenticated fetch), so an old device can
  /// be removed here and sign-in retried without leaving.
  List<LicenseDevice> _limitDevices = const [];
  bool _cancelled = false;
  late BlueGateSignInMode _mode = widget.initialMode;
  final _code = TextEditingController();

  LicenseClient get _client => widget.client ?? LicenseClient();

  /// Wakes the poll loop at once when the app returns from
  /// Telegram instead of waiting out a suspended timer.
  Completer<void>? _wake;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final wake = _wake;
      _wake = null;
      if (wake != null && !wake.isCompleted) wake.complete();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelled = true;
    final wake = _wake;
    _wake = null;
    if (wake != null && !wake.isCompleted) wake.complete();
    _code.dispose();
    super.dispose();
  }

  String _errorText(LicenseErrorKind? kind, {String? minAppVersion}) =>
      licenseErrorText(
        AppLocalizations.of(context),
        kind,
        minAppVersion: minAppVersion,
      );

  /// An upgrade demand learned in this dialog locks the gates at
  /// once (token/personal data preserved), not just this dialog.
  void _noteUpgrade(LicenseException e) {
    if (e.kind == LicenseErrorKind.upgradeRequired) {
      widget.store.markUpgradeRequired(minAppVersion: e.minAppVersion);
    }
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
      // Poll until the bot decides. Returning from Telegram
      // wakes the loop immediately; transient failures keep
      // polling, and expiry is checked only after a poll, so an
      // approval made while the app was in the background is
      // still collected on return.
      final deadline = start.expiresAt > 0
          ? start.expiresAt + const Duration(minutes: 2).inMilliseconds
          : DateTime.now()
                .add(const Duration(minutes: 12))
                .millisecondsSinceEpoch;
      var first = true;
      var pollWait = Duration.zero;
      final jitter = Random();
      while (!_cancelled && mounted) {
        if (!first) {
          _wake = Completer<void>();
          await Future.any([Future<void>.delayed(pollWait), _wake!.future]);
          _wake = null;
        }
        first = false;
        // 3-5s between polls (plus any longer server-requested
        // wait below): frequent enough to feel instant after
        // approval, sparse enough not to fight the bot's lock.
        pollWait = Duration(milliseconds: 3000 + jitter.nextInt(2000));
        if (_cancelled || !mounted) return;
        final AppLoginPoll poll;
        try {
          poll = await _client.pollAppLogin(
            start.code,
            deviceId: widget.store.ensureDeviceId(),
          );
        } on LicenseException catch (e) {
          if (e.isTransient &&
              DateTime.now().millisecondsSinceEpoch < deadline) {
            if (e.retryAfter != null && e.retryAfter! > pollWait) {
              pollWait = e.retryAfter!;
            }
            continue;
          }
          rethrow;
        }
        if (poll.retryAfter != null && poll.retryAfter! > pollWait) {
          pollWait = poll.retryAfter!;
        }
        if (poll.isPending || poll.isTransientFailure) {
          if (DateTime.now().millisecondsSinceEpoch > deadline) {
            setState(() {
              _waiting = false;
              _error = l.loginExpired;
            });
            return;
          }
          continue;
        }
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
      _noteUpgrade(e);
      if (!mounted) return;
      setState(() {
        _waiting = false;
        _error = _errorText(e.kind, minAppVersion: e.minAppVersion);
      });
    } catch (_) {
      // A malformed shop answer must not wedge the dialog in
      // its waiting state (audit important 7).
      if (!mounted) return;
      setState(() {
        _waiting = false;
        _error = _errorText(LicenseErrorKind.server);
      });
    }
  }

  Future<void> _activateCode() async {
    final l = AppLocalizations.of(context);
    if (!isValidLicenseCode(_code.text)) {
      setState(() => _error = l.licenseErrInvalid);
      return;
    }
    setState(() {
      _waiting = true;
      _error = null;
    });
    try {
      await activateLicense(
        widget.core,
        widget.store,
        _code.text,
        client: widget.client,
      );
      if (mounted) Navigator.pop(context, true);
    } on LicenseException catch (e) {
      _noteUpgrade(e);
      if (!mounted) return;
      var failure = e;
      var devices = e.devices;
      if (e.kind == LicenseErrorKind.deviceLimit && devices.isEmpty) {
        try {
          devices = (await _client.devices(
            code: _code.text,
            currentDeviceId: widget.store.deviceId,
          )).devices;
        } on LicenseException catch (deviceError) {
          _noteUpgrade(deviceError);
          devices = const [];
          if (deviceError.kind == LicenseErrorKind.upgradeRequired) {
            failure = deviceError;
          }
        } on Object {
          devices = const [];
        }
      }
      if (!mounted) return;
      setState(() {
        _waiting = false;
        _error = _errorText(failure.kind, minAppVersion: failure.minAppVersion);
        _limitDevices = failure.kind == LicenseErrorKind.deviceLimit
            ? devices
            : const [];
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _waiting = false;
          _error = _errorText(LicenseErrorKind.server);
        });
      }
    }
  }

  Future<void> _removeLimitDevice(LicenseDevice device) async {
    final l = AppLocalizations.of(context);
    setState(() => _waiting = true);
    try {
      final result = await _client.removeDevice(
        device.id,
        code: _code.text,
        currentDeviceId: widget.store.deviceId,
      );
      if (!mounted) return;
      setState(() {
        _waiting = false;
        _limitDevices = result.devices;
        _error = l.licenseDeviceRemoved;
      });
    } on LicenseException catch (e) {
      _noteUpgrade(e);
      if (!mounted) return;
      setState(() {
        _waiting = false;
        _error = _errorText(e.kind, minAppVersion: e.minAppVersion);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _waiting = false;
        _error = _errorText(LicenseErrorKind.server);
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
          BgIconTile(
            _mode == BlueGateSignInMode.code
                ? Icons.key_rounded
                : Icons.send_rounded,
          ),
          const SizedBox(width: BgSpacing.md),
          Expanded(child: Text(l.loginTitle)),
        ],
      ),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_mode == BlueGateSignInMode.choose) ...[
              FilledButton.icon(
                onPressed: () =>
                    setState(() => _mode = BlueGateSignInMode.telegram),
                icon: const Icon(Icons.send_rounded, size: 18),
                label: Text(l.loginTelegram),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
              const SizedBox(height: BgSpacing.sm),
              OutlinedButton.icon(
                onPressed: () =>
                    setState(() => _mode = BlueGateSignInMode.code),
                icon: const Icon(Icons.key_rounded, size: 18),
                label: Text(l.loginLicenseCode),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
              ),
            ] else if (_mode == BlueGateSignInMode.telegram) ...[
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
            ] else ...[
              TextField(
                controller: _code,
                autofocus: true,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                enableSuggestions: false,
                onChanged: (v) {
                  final f = formatLicenseCode(v);
                  if (f != v) {
                    _code.value = TextEditingValue(
                      text: f,
                      selection: TextSelection.collapsed(offset: f.length),
                    );
                  }
                },
                decoration: InputDecoration(
                  labelText: l.licenseCodeLabel,
                  hintText: l.licenseCodeHint,
                  suffixIcon: IconButton(
                    tooltip: MaterialLocalizations.of(context).pasteButtonLabel,
                    icon: const Icon(Icons.content_paste_rounded),
                    onPressed: _waiting
                        ? null
                        : () async {
                            final data = await Clipboard.getData(
                              Clipboard.kTextPlain,
                            );
                            final text = data?.text?.trim() ?? '';
                            if (text.isNotEmpty) {
                              _code.text = formatLicenseCode(text);
                            }
                          },
                  ),
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: BgSpacing.md),
              Text(_error!, style: const TextStyle(color: BgColors.statusRed)),
            ],
            if (_limitDevices.isNotEmpty) ...[
              const SizedBox(height: BgSpacing.md),
              Text(
                l.deviceLimitRemoveHint,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              for (final device in _limitDevices)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    device.platform == 'android'
                        ? Icons.smartphone_rounded
                        : Icons.computer_rounded,
                    size: 20,
                  ),
                  title: Text(
                    device.name.isEmpty ? device.platform : device.name,
                  ),
                  subtitle: Text(
                    [
                      if (device.current) l.licenseDeviceCurrent,
                      if (device.platform.isNotEmpty) device.platform,
                      if (device.city.isNotEmpty) device.city,
                      if (device.country.isNotEmpty) device.country,
                    ].join(' · '),
                  ),
                  trailing: device.current
                      ? null
                      : IconButton(
                          tooltip: l.licenseDeviceRemove,
                          icon: const Icon(Icons.delete_outline_rounded),
                          onPressed: _waiting
                              ? null
                              : () => _removeLimitDevice(device),
                        ),
                ),
            ],
          ],
        ),
      ),
      actions: [
        if (_mode != BlueGateSignInMode.choose && !_waiting)
          TextButton(
            onPressed: () => setState(() {
              _mode = BlueGateSignInMode.choose;
              _error = null;
            }),
            child: Text(l.back),
          ),
        TextButton(
          onPressed: () {
            _cancelled = true;
            Navigator.pop(context, false);
          },
          child: Text(l.cancel),
        ),
        if (_mode == BlueGateSignInMode.telegram)
          FilledButton.icon(
            onPressed: _waiting ? null : _start,
            icon: const Icon(Icons.send_rounded, size: 18),
            label: Text(l.loginTelegram),
          ),
        if (_mode == BlueGateSignInMode.code)
          FilledButton(
            onPressed: _waiting ? null : _activateCode,
            child: _waiting
                ? const SizedBox.square(
                    dimension: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l.signIn),
          ),
      ],
    );
  }
}

/// The account's active licenses with remaining time and volume;
/// tapping another one switches this device to it. Shown only when
/// there is more than one.
class LicenseSwitcher extends StatefulWidget {
  const LicenseSwitcher({
    super.key,
    required this.core,
    required this.store,
    this.hideCurrent = false,
  });

  final CoreController core;
  final XrayProfileStore store;

  /// True where the current license is already shown above
  /// (BlueGate profiles card): only the other licenses list.
  final bool hideCurrent;

  @override
  State<LicenseSwitcher> createState() => _LicenseSwitcherState();
}

class _LicenseSwitcherState extends State<LicenseSwitcher> {
  String? _switchingId;

  @override
  Widget build(BuildContext context) {
    final core = widget.core;
    final store = widget.store;
    final hideCurrent = widget.hideCurrent;
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final shown = hideCurrent
        ? store.licenses.where((s) => !s.current).toList()
        : store.licenses;
    if (shown.isEmpty || (!hideCurrent && shown.length < 2)) {
      return const SizedBox.shrink();
    }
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
        for (final s in shown)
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
                      l.licenseRemaining(
                        '${s.usageUncertain ? '≈' : ''}${formatBytes(s.remainingBytes!)}',
                      ),
                    '${s.deviceCount}/${s.deviceCap}',
                  ].join(' · '),
                ),
                trailing: _switchingId == s.id
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : s.current
                    ? BgStatusCapsule(
                        label: l.licenseCurrent,
                        kind: BgStatusKind.connected,
                      )
                    : const Icon(Icons.chevron_right_rounded),
                onTap: s.current || _switchingId != null
                    ? null
                    : () async {
                        setState(() => _switchingId = s.id);
                        try {
                          await runShowingErrors(
                            context,
                            () => switchLicenseTo(core, store, s.id),
                          );
                        } finally {
                          if (mounted) {
                            setState(() => _switchingId = null);
                          }
                        }
                      },
              ),
            ),
          ),
      ],
    );
  }
}
