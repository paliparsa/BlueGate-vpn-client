import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/xray_profiles.dart';
import 'design.dart';

/// Custom Xray routing rules (Patt-feature package 2): ordered
/// domain/IP/port/network/protocol/process rules to proxy, direct,
/// or block, tried before the preset routing mode. Presets are the
/// existing modes (global, bypass LAN, bypass China/Iran); import
/// and export share the rules as JSON through the clipboard.
class RoutingRulesPage extends StatefulWidget {
  const RoutingRulesPage({
    super.key,
    required this.store,
    required this.onChanged,
  });

  final XrayProfileStore store;

  /// Re-apply engine settings to a live connection.
  final Future<void> Function() onChanged;

  @override
  State<RoutingRulesPage> createState() => _RoutingRulesPageState();
}

class _RoutingRulesPageState extends State<RoutingRulesPage> {
  XrayProfileStore get _store => widget.store;

  void _apply() {
    setState(() {});
    widget.onChanged();
  }

  void _notify(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<void> _edit([int? index]) async {
    final rule = index == null
        ? XrayRoutingRule()
        : _store.routingRules[index].copy();
    final saved = await showDialog<XrayRoutingRule>(
      context: context,
      builder: (_) => _RuleEditorDialog(rule: rule),
    );
    if (saved == null) return;
    final rules = [..._store.routingRules];
    if (index == null) {
      rules.add(saved);
    } else {
      rules[index] = saved;
    }
    _store.setRoutingRules(rules);
    _apply();
  }

  Future<void> _export() async {
    await Clipboard.setData(
      ClipboardData(text: exportRoutingRules(_store.routingRules)),
    );
    if (mounted) _notify('Routing rules copied to the clipboard.');
  }

  Future<void> _import() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import routing rules'),
        content: TextField(
          controller: controller,
          minLines: 4,
          maxLines: 10,
          decoration: const InputDecoration(
            hintText: 'Paste exported rules JSON',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    if (text == null || text.trim().isEmpty) return;
    final rules = importRoutingRules(text);
    if (rules == null) {
      if (mounted) _notify('Those routing rules are not usable.');
      return;
    }
    _store.setRoutingRules(rules);
    _apply();
    if (mounted) _notify('Imported ${rules.length} routing rules.');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rules = _store.routingRules;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Routing rules'),
        actions: [
          IconButton(
            tooltip: 'Import rules',
            icon: const Icon(Icons.file_download_outlined),
            onPressed: _import,
          ),
          IconButton(
            tooltip: 'Export rules',
            icon: const Icon(Icons.file_upload_outlined),
            onPressed: rules.isEmpty ? null : _export,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add),
        label: const Text('Add rule'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(BgSpacing.lg),
        children: [
          Text(
            'Preset',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: BgSpacing.sm),
          Wrap(
            spacing: BgSpacing.sm,
            runSpacing: BgSpacing.sm,
            children: [
              for (final (mode, label) in const [
                (XrayRouting.global, 'Global'),
                (XrayRouting.bypassLan, 'Bypass LAN'),
                (XrayRouting.bypassCnIr, 'Iran / China direct'),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _store.routing == mode,
                  onSelected: _store.routing == mode
                      ? null
                      : (_) {
                          _store.setRouting(mode);
                          _apply();
                        },
                ),
            ],
          ),
          const SizedBox(height: BgSpacing.sm),
          Text(
            'Your rules run first, in order; the preset applies to '
            'everything else. DNS stays inside the tunnel unless a '
            'rule sends a destination direct.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: BgSpacing.lg),
          if (rules.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: BgSpacing.xl),
              child: Text(
                'No custom rules yet.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          for (var i = 0; i < rules.length; i++)
            Card(
              margin: const EdgeInsets.only(bottom: BgSpacing.sm),
              child: ListTile(
                leading: Switch(
                  value: rules[i].enabled,
                  onChanged: (v) {
                    final next = [...rules];
                    next[i] = next[i].copy()..enabled = v;
                    _store.setRoutingRules(next);
                    _apply();
                  },
                ),
                title: Text(
                  rules[i].name.isEmpty ? 'Rule ${i + 1}' : rules[i].name,
                ),
                subtitle: Text(
                  '${rules[i].outbound} · ${rules[i].summary}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: PopupMenuButton<String>(
                  onSelected: (action) {
                    final next = [...rules];
                    switch (action) {
                      case 'edit':
                        _edit(i);
                        return;
                      case 'up':
                        if (i > 0) {
                          next.insert(i - 1, next.removeAt(i));
                        }
                      case 'down':
                        if (i < next.length - 1) {
                          next.insert(i + 1, next.removeAt(i));
                        }
                      case 'delete':
                        next.removeAt(i);
                    }
                    _store.setRoutingRules(next);
                    _apply();
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'up', child: Text('Move up')),
                    PopupMenuItem(value: 'down', child: Text('Move down')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
                onTap: () => _edit(i),
              ),
            ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }
}

class _RuleEditorDialog extends StatefulWidget {
  const _RuleEditorDialog({required this.rule});
  final XrayRoutingRule rule;

  @override
  State<_RuleEditorDialog> createState() => _RuleEditorDialogState();
}

class _RuleEditorDialogState extends State<_RuleEditorDialog> {
  late final _name = TextEditingController(text: widget.rule.name);
  late final _domain = TextEditingController(
    text: widget.rule.domain.join(', '),
  );
  late final _ip = TextEditingController(text: widget.rule.ip.join(', '));
  late final _port = TextEditingController(text: widget.rule.port);
  late final _protocol = TextEditingController(
    text: widget.rule.protocol.join(', '),
  );
  late final _process = TextEditingController(
    text: widget.rule.process.join(', '),
  );
  late String _outbound = widget.rule.outbound;
  late String _network = widget.rule.network;
  String? _error;

  List<String> _list(TextEditingController c) => [
    for (final e in c.text.split(RegExp(r'[,\n]')))
      if (e.trim().isNotEmpty) e.trim(),
  ];

  void _save() {
    final rule = XrayRoutingRule(
      name: _name.text.trim(),
      enabled: widget.rule.enabled,
      outbound: _outbound,
      domain: _list(_domain),
      ip: _list(_ip),
      port: _port.text.trim(),
      network: _network,
      protocol: _list(_protocol),
      process: _list(_process),
    );
    final error = validateRoutingRule(rule);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.pop(context, rule);
  }

  Widget _field(TextEditingController controller, String label, String hint) =>
      Padding(
        padding: const EdgeInsets.only(bottom: BgSpacing.md),
        child: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: label, hintText: hint),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Routing rule'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _field(_name, 'Name', 'Ads, Bank, Work apps…'),
              Wrap(
                spacing: BgSpacing.sm,
                children: [
                  for (final outbound in const ['proxy', 'direct', 'block'])
                    ChoiceChip(
                      label: Text(outbound),
                      selected: _outbound == outbound,
                      onSelected: (_) => setState(() => _outbound = outbound),
                    ),
                ],
              ),
              const SizedBox(height: BgSpacing.md),
              _field(
                _domain,
                'Domains',
                'domain:example.com, full:host, keyword:cdn',
              ),
              _field(_ip, 'IPs / CIDR', '203.0.113.0/24, 198.51.100.7'),
              _field(_port, 'Ports', '443 or 80,443 or 1000-2000'),
              Wrap(
                spacing: BgSpacing.sm,
                children: [
                  for (final (network, label) in const [
                    ('', 'Any network'),
                    ('tcp', 'TCP'),
                    ('udp', 'UDP'),
                    ('tcp,udp', 'TCP+UDP'),
                  ])
                    ChoiceChip(
                      label: Text(label),
                      selected: _network == network,
                      onSelected: (_) => setState(() => _network = network),
                    ),
                ],
              ),
              const SizedBox(height: BgSpacing.md),
              _field(_protocol, 'Protocols', 'http, tls, bittorrent, quic'),
              _field(_process, 'Processes (desktop)', 'Telegram.exe, firefox'),
              if (_error != null)
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    );
  }
}
