import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/core_controller.dart';
import '../core/models.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'widgets.dart';

/// What WARP is doing, under its switch: a card with its state, the way
/// the connection takes (this network's operator, WARP's Cloudflare data
/// center, the country sites see), a test, and its engine's last log lines.
/// Read again every few seconds while shown.
class WarpDetails extends StatefulWidget {
  const WarpDetails({super.key, required this.core});

  final CoreController core;

  /// network.warp_only, and how it is changed (null while saving).
  @override
  State<WarpDetails> createState() => _WarpDetailsState();
}

class _WarpDetailsState extends State<WarpDetails> {
  WarpInfo? _info;
  Timer? _timer;
  bool _testing = false;
  WarpTest? _test;
  String _testError = '';

  @override
  void initState() {
    super.initState();
    _read();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _read());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _read() async {
    try {
      final info = await widget.core.call((api) => api.warp());
      if (mounted) setState(() => _info = info);
    } catch (_) {
      // The core is restarting, or older: the page keeps what it showed.
    }
  }

  Future<void> _runTest() async {
    setState(() {
      _testing = true;
      _test = null;
      _testError = '';
    });
    try {
      final result = await widget.core.call((api) => api.warpTest());
      if (mounted) setState(() => _test = result);
    } catch (e) {
      if (mounted) setState(() => _testError = '$e');
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final info = _info;
    if (info == null) return const SizedBox.shrink();
    if (!info.available) {
      return _StateCard(
        icon: Icons.cloud_off_rounded,
        title: l.warpUnavailable,
        tone: _Tone.off,
      );
    }
    final exit = widget.core.status?.exit;
    final test = _test;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (info.on || info.only) ...[
          _Path(info: info, exit: info.active ? exit : null),
          const SizedBox(height: 14),
          FilledButton.tonalIcon(
            onPressed: _testing ? null : _runTest,
            icon: _testing
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.speed_rounded),
            label: Text(_testing ? l.warpTesting : l.warpTest),
          ),
          if (test != null && test.ok) ...[
            const SizedBox(height: 12),
            // Where WARP itself comes out: usually Cloudflare's Iranian
            // address, which services that block Iran refuse; the traffic
            // then goes on to Mozilla, whose exit the path shows.
            _WarpExitCard(test: test),
          ] else if (test != null || _testError.isNotEmpty) ...[
            const SizedBox(height: 12),
            _StateCard(
              icon: Icons.error_outline_rounded,
              title: l.warpTestFailed,
              // Why, in the core's few English words.
              detail: test?.error.isNotEmpty == true ? test!.error : _testError,
              tone: _Tone.bad,
            ),
          ],
          if (info.lines.isNotEmpty) ...[
            const SizedBox(height: 14),
            _Log(
              lines: info.lines,
              onClear: () async {
                try {
                  await widget.core.call((api) => api.clearWarpLog());
                } catch (_) {}
                await _read();
              },
            ),
          ],
        ],
      ],
    );
  }
}

enum _Tone { good, busy, off, bad }

/// WARP's state: an icon in a circle and one line, coloured by how it is.
class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.icon,
    required this.title,
    this.detail = '',
    required this.tone,
  });

  final IconData icon;
  final String title;

  /// A line under the title (why it failed), left to right.
  final String detail;
  final _Tone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final color = switch (tone) {
      _Tone.good => BgColors.statusGreen,
      _Tone.busy => BgColors.gray500,
      _Tone.bad => BgColors.statusRed,
      _Tone.off => scheme.onSurfaceVariant,
    };
    final status = tone == _Tone.good || tone == _Tone.bad;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(BgRadius.lg),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: status ? color.withValues(alpha: 0.12) : scheme.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: status ? color : scheme.onPrimary),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: tone == _Tone.bad
                        ? BgColors.statusRed
                        : scheme.onSurface,
                  ),
                ),
                if (detail.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    detail,
                    textDirection: TextDirection.ltr,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The way the connection takes, as steps down a line: this network's
/// operator, WARP's Cloudflare data center, and the country sites see
/// ([exit], while WARP carries the connections). The steps the connection
/// goes through now are in colour.
class _Path extends StatelessWidget {
  const _Path({required this.info, required this.exit});

  final WarpInfo info;
  final ExitInfo? exit;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final (operator, asn) = _splitOperator(info.network);
    final exit = this.exit;
    final steps = [
      _Step(
        flag: info.networkCountry,
        icon: Icons.cell_tower_rounded,
        label: l.warpNetwork,
        value: operator.isEmpty ? '—' : operator,
        detail: asn,
        lit: true,
      ),
      _Step(
        flag: warpPlace,
        icon: Icons.cloud_rounded,
        label: 'WARP',
        value: info.colo.isEmpty ? '—' : info.coloName,
        detail: info.latency,
        lit: info.active,
      ),
      if (exit != null && exit.countryCode.isNotEmpty)
        _Step(
          flag: exit.countryCode,
          icon: Icons.public_rounded,
          label: l.warpSitesSee,
          value: countryName(l, exit.countryCode, exit.countryName),
          detail: exit.city,
          lit: true,
        ),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(BgRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l.warpPath,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < steps.length; i++)
            _StepRow(step: steps[i], last: i == steps.length - 1),
        ],
      ),
    );
  }

  /// "Iran Telecommunication Company PJS (AS58224)" is the name and the AS.
  static (String, String) _splitOperator(String network) {
    final at = network.lastIndexOf(' (AS');
    if (at < 0 || !network.endsWith(')')) return (network, '');
    return (
      network.substring(0, at),
      network.substring(at + 2, network.length - 1),
    );
  }
}

/// One step of the path: a flag (or an icon), what it is, and its name.
class _Step {
  const _Step({
    this.flag = '',
    required this.icon,
    required this.label,
    required this.value,
    this.detail = '',
    required this.lit,
  });

  final String flag;
  final IconData icon;
  final String label;
  final String value;
  final String detail;

  /// The connection goes through this step now.
  final bool lit;
}

/// A step with its marker, and the line down to the next one.
class _StepRow extends StatelessWidget {
  const _StepRow({required this.step, required this.last});

  final _Step step;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final marker = step.flag.isNotEmpty
        ? ClipRRect(
            borderRadius: BorderRadius.circular(BgRadius.xs),
            child: CountryFlag(code: step.flag, width: 34),
          )
        : Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: step.lit ? scheme.primary : scheme.surfaceContainerHigh,
              shape: BoxShape.circle,
            ),
            child: Icon(
              step.icon,
              size: 19,
              color: step.lit ? scheme.onPrimary : scheme.onSurfaceVariant,
            ),
          );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                marker,
                if (!last)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: scheme.outlineVariant,
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    step.value,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: step.lit
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                  if (step.detail.isNotEmpty)
                    Text(
                      step.detail,
                      textDirection: TextDirection.ltr,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The WARP test's result: the country WARP itself comes out in, with its
/// flag, and the time, Cloudflare's data center, and the address.
class _WarpExitCard extends StatelessWidget {
  const _WarpExitCard({required this.test});

  final WarpTest test;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    const good = BgColors.statusGreen;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(BgRadius.lg),
      ),
      child: Row(
        children: [
          CountryFlag(code: test.country, width: 44),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.check_circle_rounded, size: 16, color: good),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l.warpExit,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: good,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  countryName(l, test.country),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _Fact(
                      icon: Icons.speed_rounded,
                      text: l.milliseconds(test.ms),
                    ),
                    if (test.colo.isNotEmpty)
                      _Fact(
                        icon: Icons.cloud_outlined,
                        text: cloudflarePlace(test.coloCity, test.colo),
                      ),
                    if (test.ip.isNotEmpty)
                      _Fact(icon: Icons.public_rounded, text: test.ip),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One fact of the WARP test, as a small chip.
class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border.all(color: theme.colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(BgRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            text,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// The engine's last log lines, newest at the bottom, with a copy button.
class _Log extends StatelessWidget {
  const _Log({required this.lines, required this.onClear});

  final List<String> lines;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(BgRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 4, 0),
            child: Row(
              children: [
                const BgIconTile(Icons.receipt_long_rounded, size: 32),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l.warpLog,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: l.warpLogClear,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  onPressed: onClear,
                ),
                IconButton(
                  tooltip: l.warpLogCopy,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: lines.join('\n')));
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(l.logsCopied)));
                  },
                ),
              ],
            ),
          ),
          Container(
            constraints: const BoxConstraints(maxHeight: 220),
            margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.brightness == Brightness.dark
                  ? BgColors.black
                  : BgColors.gray50,
              border: Border.all(color: scheme.outlineVariant),
              borderRadius: BorderRadius.circular(BgRadius.md),
            ),
            child: SingleChildScrollView(
              reverse: true,
              child: SelectableText(
                lines.join('\n'),
                textDirection: TextDirection.ltr,
                style: theme.textTheme.bodySmall?.copyWith(
                  fontFamily: 'monospace',
                  height: 1.4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
