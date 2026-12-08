import 'package:material_ui/material_ui.dart';

import '../core/xray_profiles.dart';
import 'design.dart';

/// Core settings (Patt-feature package 8): one clean page for the
/// global fragment, finer mux and sniffing, log level, and routing
/// domain strategy. Defaults keep the previous behaviour; saving
/// applies everything at once to a live connection.
class CoreSettingsPage extends StatefulWidget {
  const CoreSettingsPage({
    super.key,
    required this.store,
    required this.onChanged,
  });

  final XrayProfileStore store;

  /// Re-apply engine settings to a live connection.
  final Future<void> Function() onChanged;

  @override
  State<CoreSettingsPage> createState() => _CoreSettingsPageState();
}

class _CoreSettingsPageState extends State<CoreSettingsPage> {
  late bool _fragment = widget.store.fragment;
  late String _packets = widget.store.fragmentPackets;
  late final _length = TextEditingController(text: widget.store.fragmentLength);
  late final _interval = TextEditingController(
    text: widget.store.fragmentInterval,
  );
  late final _maxSplit = TextEditingController(
    text: '${widget.store.fragmentMaxSplit}',
  );
  late bool _mux = widget.store.mux;
  late final _muxConcurrency = TextEditingController(
    text: '${widget.store.muxConcurrency}',
  );
  late final _muxXudp = TextEditingController(
    text: '${widget.store.muxXudpConcurrency}',
  );
  late String _udp443 = widget.store.muxXudpProxyUdp443;
  late bool _sniffing = widget.store.sniffing;
  late final Set<String> _dest = {...widget.store.sniffDestOverride};
  late bool _routeOnly = widget.store.sniffRouteOnly;
  late String _logLevel = widget.store.coreLogLevel;
  late String _domainStrategy = widget.store.domainStrategy;
  bool _showErrors = false;

  @override
  void dispose() {
    _length.dispose();
    _interval.dispose();
    _maxSplit.dispose();
    _muxConcurrency.dispose();
    _muxXudp.dispose();
    super.dispose();
  }

  bool _intIn(TextEditingController c, int min, int max) {
    final v = int.tryParse(c.text.trim());
    return v != null && v >= min && v <= max;
  }

  bool get _valid =>
      (!_fragment ||
          (isValidFragmentPackets(_packets) &&
              isValidFragmentRange(_length.text, min: 1, max: 10000) &&
              isValidFragmentRange(_interval.text, min: 0, max: 1000) &&
              _intIn(_maxSplit, 0, 1000))) &&
      (!_mux ||
          (_intIn(_muxConcurrency, 0, 1024) && _intIn(_muxXudp, 0, 1024))) &&
      (!_sniffing || _dest.isNotEmpty);

  void _save() {
    if (!_valid) {
      setState(() => _showErrors = true);
      return;
    }
    widget.store.applyCoreSettings(
      fragment: _fragment,
      fragmentPackets: _packets,
      fragmentLength: _length.text.trim(),
      fragmentInterval: _interval.text.trim(),
      // A disabled section's fields are not validated and may be
      // empty; keep the stored value instead of crashing on parse
      // (audit important 8).
      fragmentMaxSplit:
          int.tryParse(_maxSplit.text.trim()) ?? widget.store.fragmentMaxSplit,
      mux: _mux,
      muxConcurrency:
          int.tryParse(_muxConcurrency.text.trim()) ??
          widget.store.muxConcurrency,
      muxXudpConcurrency:
          int.tryParse(_muxXudp.text.trim()) ?? widget.store.muxXudpConcurrency,
      muxXudpProxyUdp443: _udp443,
      sniffing: _sniffing,
      sniffDestOverride: [
        for (final d in const ['http', 'tls', 'quic', 'fakedns'])
          if (_dest.contains(d)) d,
      ],
      sniffRouteOnly: _routeOnly,
      coreLogLevel: _logLevel,
      domainStrategy: _domainStrategy,
    );
    widget.onChanged();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: BgSpacing.xl, bottom: BgSpacing.sm),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    Widget chips<T>(
      List<(T, String)> options,
      T value,
      ValueChanged<T> onPick,
    ) => Wrap(
      spacing: BgSpacing.sm,
      runSpacing: BgSpacing.sm,
      children: [
        for (final (option, label) in options)
          ChoiceChip(
            label: Text(label),
            selected: option == value,
            onSelected: (_) => setState(() => onPick(option)),
          ),
      ],
    );
    Widget field(
      TextEditingController controller,
      String label,
      String hint,
      bool valid,
    ) => Padding(
      padding: const EdgeInsets.only(top: BgSpacing.sm),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.text,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          errorText: _showErrors && !valid ? 'Invalid value' : null,
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Core settings')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          BgSpacing.lg,
          0,
          BgSpacing.lg,
          BgSpacing.xl,
        ),
        children: [
          section('Fragment'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Global fragment'),
            subtitle: const Text(
              'Split the TLS hello on every connection. A profile '
              'with its own finalMask keeps it.',
            ),
            value: _fragment,
            onChanged: (v) => setState(() => _fragment = v),
          ),
          if (_fragment) ...[
            chips<String>(
              const [('tlshello', 'tlshello'), ('1-1', '1-1'), ('1-3', '1-3')],
              _packets,
              (v) => _packets = v,
            ),
            field(
              _length,
              'Length',
              '100-200',
              isValidFragmentRange(_length.text, min: 1, max: 10000),
            ),
            field(
              _interval,
              'Interval (ms)',
              '10-20',
              isValidFragmentRange(_interval.text, min: 0, max: 1000),
            ),
            field(_maxSplit, 'Max split', '0', _intIn(_maxSplit, 0, 1000)),
          ],
          section('Mux'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Mux'),
            subtitle: const Text('Multiplex connections over one stream'),
            value: _mux,
            onChanged: (v) => setState(() => _mux = v),
          ),
          if (_mux) ...[
            field(
              _muxConcurrency,
              'Concurrency (0 = default)',
              '8',
              _intIn(_muxConcurrency, 0, 1024),
            ),
            field(
              _muxXudp,
              'XUDP concurrency (0 = default)',
              '16',
              _intIn(_muxXudp, 0, 1024),
            ),
            const SizedBox(height: BgSpacing.md),
            chips<String>(
              const [
                ('', 'UDP 443: default'),
                ('reject', 'reject'),
                ('allow', 'allow'),
                ('skip', 'skip'),
              ],
              _udp443,
              (v) => _udp443 = v,
            ),
          ],
          section('Sniffing'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Sniffing'),
            subtitle: const Text('Read the real destination from traffic'),
            value: _sniffing,
            onChanged: (v) => setState(() => _sniffing = v),
          ),
          if (_sniffing) ...[
            Wrap(
              spacing: BgSpacing.sm,
              runSpacing: BgSpacing.sm,
              children: [
                for (final d in const ['http', 'tls', 'quic', 'fakedns'])
                  FilterChip(
                    label: Text(d),
                    selected: _dest.contains(d),
                    onSelected: (on) => setState(() {
                      if (on) {
                        _dest.add(d);
                      } else if (_dest.length > 1) {
                        _dest.remove(d);
                      }
                    }),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Route only'),
              subtitle: const Text(
                'Use the sniffed name for routing, not as destination',
              ),
              value: _routeOnly,
              onChanged: (v) => setState(() => _routeOnly = v),
            ),
          ],
          section('Core'),
          const Text('Log level'),
          const SizedBox(height: BgSpacing.sm),
          chips<String>(
            const [
              ('', 'warning'),
              ('error', 'error'),
              ('info', 'info'),
              ('debug', 'debug'),
              ('none', 'none'),
            ],
            _logLevel,
            (v) => _logLevel = v,
          ),
          const SizedBox(height: BgSpacing.md),
          const Text('Domain strategy'),
          const SizedBox(height: BgSpacing.sm),
          chips<String>(
            const [
              ('', 'AsIs'),
              ('IPIfNonMatch', 'IPIfNonMatch'),
              ('IPOnDemand', 'IPOnDemand'),
            ],
            _domainStrategy,
            (v) => _domainStrategy = v,
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(BgSpacing.lg),
          child: FilledButton(onPressed: _save, child: const Text('Save')),
        ),
      ),
    );
  }
}
