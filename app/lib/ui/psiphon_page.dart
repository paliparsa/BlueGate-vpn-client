import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/core_api.dart';
import '../core/core_controller.dart';
import '../core/license.dart';
import '../core/xray_profiles.dart';
import '../l10n/app_localizations.dart';
import 'country_choice.dart';
import 'design.dart';
import 'entitlement_gate.dart';
import 'psiphon_controller.dart';
import 'psiphon_pencil_page.dart';
import 'widgets.dart';

export 'psiphon_controller.dart'
    show
        PsiphonController,
        psiphonDetailText,
        psiphonErrorText,
        psiphonProtocolLabel,
        psiphonProtocols,
        psiphonRouteLabel,
        psiphonRoutes;

/// The Psiphon settings page (package 2, v1.80.0): catalog config,
/// route (WARP, Psiphon, WARP+Psiphon), WARP protocol, the pencil
/// advanced settings, renew-WARP-key and the endpoint scanner, over
/// the shared [PsiphonController]. Connecting is the home power
/// button's job and the country is the home country box's; neither
/// lives here any more. Settings save through the core, which
/// switches a live session with rollback.
class PsiphonPage extends StatefulWidget {
  const PsiphonPage({
    super.key,
    required this.core,
    required this.store,
    required this.controller,
    this.showTitle = true,
  });

  final CoreController core;
  final XrayProfileStore store;
  final PsiphonController controller;

  /// False when a pushed route's app bar already names the page.
  final bool showTitle;

  @override
  State<PsiphonPage> createState() => _PsiphonPageState();
}

class _PsiphonPageState extends State<PsiphonPage> {
  PsiphonController get _c => widget.controller;
  XrayProfileStore get _store => widget.store;

  @override
  void initState() {
    super.initState();
    _c.acquire();
  }

  @override
  void dispose() {
    _c.release();
    super.dispose();
  }

  Future<void> _saveShowingError(AetherSettings next) async {
    final l = AppLocalizations.of(context);
    final failure = await _c.saveCatalogAware(l, next);
    if (failure != null && mounted) showError(context, failure);
  }

  Future<void> _selectCatalogItem(AetherCatalogItem item) async {
    final l = AppLocalizations.of(context);
    final failure = await _c.selectCatalogItem(l, item);
    if (failure != null && mounted) showError(context, failure);
  }

  Future<void> _openPencil() async {
    final l = AppLocalizations.of(context);
    final settings = _c.settings;
    if (settings == null) return;
    final protocol = psiphonProtocols.contains(settings.protocol)
        ? settings.protocol
        : 'masque';
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PsiphonPencilPage(
          settings: settings,
          protocolLabel: psiphonProtocolLabel(protocol),
          onSave: (next) => _c.savePencil(l, next),
          onCancel: _c.cancelOperation,
          catalogBase: _store.selectedAetherCatalogItem?.baseSettings,
          catalogRemark: _store.selectedAetherCatalogItem?.remark,
        ),
      ),
    );
    unawaited(_c.refresh());
  }

  Future<void> _renewKey() async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.psiphonRenewConfirmTitle),
        content: Text(l.psiphonRenewConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.psiphonRenewKey),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final failure = await _c.renewKey(l);
    if (failure != null && mounted) showError(context, failure);
  }

  Future<void> _startScan() async {
    final l = AppLocalizations.of(context);
    final failure = await _c.startScan(l);
    if (failure != null && mounted) showError(context, failure);
  }

  Future<void> _cancelScan() async {
    final l = AppLocalizations.of(context);
    final failure = await _c.cancelScan(l);
    if (failure != null && mounted) showError(context, failure);
  }

  Future<void> _applyEndpoint(AetherEndpointCandidate result) async {
    final l = AppLocalizations.of(context);
    final failure = await _c.applyEndpoint(l, result);
    if (failure != null && mounted) showError(context, failure);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    _c.bindLocalizations(l);
    return ListenableBuilder(
      listenable: Listenable.merge([_c, _store]),
      builder: (context, _) => _build(context, l),
    );
  }

  Widget _build(BuildContext context, AppLocalizations l) {
    final title = widget.showTitle
        ? <Widget>[PageTitle(l.psiphonSettings), const SizedBox(height: 12)]
        : const <Widget>[];
    if (!_c.allowed) {
      // No license, or no Psiphon in it: the clean locked card.
      // Saved settings stay in the core, untouched.
      return ListView(
        padding: pagePadding(context),
        children: [
          ...title,
          LockedCard(core: widget.core, store: _store),
        ],
      );
    }
    final status = _c.status;
    final settings = _c.settings;
    if (status == null || settings == null) {
      return ListView(
        padding: pagePadding(context),
        children: [
          ...title,
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        ],
      );
    }
    final route = psiphonRoutes.contains(settings.route)
        ? settings.route
        : 'warp-psiphon';
    final protocol = psiphonProtocols.contains(settings.protocol)
        ? settings.protocol
        : 'masque';
    final busy = _c.busyEffective;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    // The status/error line: what the session is doing, or why the
    // last attempt failed. No connect button and no status card:
    // home owns connecting.
    final connecting =
        status.operationBusy ||
        status.phase == 'starting' ||
        status.phase == 'probing' ||
        status.phase == 'rolling-back';
    final errorText =
        _c.error ??
        (status.errorCode.isEmpty || connecting || _c.aetherOn
            ? null
            : psiphonErrorText(l, status.errorCode));
    final statusText = connecting
        ? psiphonDetailText(l, status.detail)
        : _c.aetherOn
        ? (route != 'warp' && status.actualRegion.isNotEmpty
              ? l.psiphonConnectedTo(countryName(l, status.actualRegion))
              : l.stateConnected)
        : null;
    return ListView(
      padding: pagePadding(context),
      children: [
        ...title,
        if (statusText != null) ...[
          Text(
            statusText,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
        ],
        if (errorText != null) ...[
          Text(
            errorText,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: BgColors.statusRed,
            ),
          ),
          const SizedBox(height: 4),
        ],
        if (_store.aetherCatalogItems.isNotEmpty) ...[
          const SizedBox(height: 8),
          CountrySectionHeader(title: l.psiphonCatalogConfig),
          _CatalogSelector(
            items: _store.aetherCatalogItems,
            selectedId: _store.selectedAetherCatalogItem?.id,
            editedIds: {
              for (final e in _store.aetherCatalogOverrides.entries)
                if (e.value.isNotEmpty) e.key,
            },
            enabled: !busy,
            onSelected: _selectCatalogItem,
          ),
          const SizedBox(height: 8),
          Text(l.psiphonCatalogHint, style: muted),
        ],
        const SizedBox(height: 20),
        CountrySectionHeader(title: l.psiphonRoute),
        _Segmented(
          values: psiphonRoutes,
          selected: route,
          label: (v) => psiphonRouteLabel(l, v),
          icon: (v) => switch (v) {
            'warp' => Icons.cloud_outlined,
            'psiphon' => Icons.public_rounded,
            _ => Icons.alt_route_rounded,
          },
          onSelected: busy
              ? null
              : (v) => _saveShowingError(settings.copyWith(route: v)),
        ),
        if (route != 'warp') ...[
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(l.psiphonUdpNote, style: muted)),
            ],
          ),
        ],
        const SizedBox(height: 20),
        CountrySectionHeader(
          title: l.psiphonProtocol,
          action: IconButton(
            onPressed: busy ? null : _openPencil,
            tooltip: l.psiphonAdvanced,
            icon: const Icon(Icons.edit_outlined),
          ),
        ),
        _ProtocolSelector(
          selected: protocol,
          enabled: route != 'psiphon' && !busy,
          onSelected: (v) => _saveShowingError(settings.copyWith(protocol: v)),
        ),
        const SizedBox(height: 20),
        CountrySectionHeader(title: l.psiphonActions),
        _ActionsCard(
          status: status,
          protocol: protocol,
          enabled: _c.nothingOn && !busy,
          scanSlot: _c.scanSlot,
          message: _c.actionMessage,
          onSlot: _c.setScanSlot,
          onRenew: _renewKey,
          onScan: _startScan,
          onCancelScan: _cancelScan,
          onApply: _applyEndpoint,
        ),
      ],
    );
  }
}

/// Renew-WARP-key and endpoint scanner. Both run only while
/// disconnected; the core enforces that too. Scan results are real
/// engine probes, ranked by the core; only a successful result from
/// the same scan can be applied.
class _ActionsCard extends StatelessWidget {
  const _ActionsCard({
    required this.status,
    required this.protocol,
    required this.enabled,
    required this.scanSlot,
    required this.message,
    required this.onSlot,
    required this.onRenew,
    required this.onScan,
    required this.onCancelScan,
    required this.onApply,
  });

  final AetherStatus status;
  final String protocol;
  final bool enabled;
  final String scanSlot;
  final String? message;
  final ValueChanged<String> onSlot;
  final VoidCallback onRenew;
  final VoidCallback onScan;
  final VoidCallback onCancelScan;
  final ValueChanged<AetherEndpointCandidate> onApply;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final renew = status.actions.renewWarpKey;
    final scan = status.actions.scan;
    final doubleLayer = aetherIsDoubleLayer(protocol);
    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(BgRadius.lg),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: enabled ? onRenew : null,
                    icon: renew.busy
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.key_rounded),
                    label: Text(l.psiphonRenewKey),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: scan.busy
                        ? onCancelScan
                        : enabled
                        ? onScan
                        : null,
                    icon: Icon(
                      scan.busy ? Icons.stop_rounded : Icons.radar_rounded,
                    ),
                    label: Text(
                      scan.busy ? l.psiphonScanCancel : l.psiphonScanStart,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(l.psiphonRenewKeyHint, style: muted),
            Text(l.psiphonScanHint, style: muted),
            if (!enabled && !scan.busy && !renew.busy) ...[
              const SizedBox(height: 6),
              Text(l.psiphonActionsDisconnectedOnly, style: muted),
            ],
            if (doubleLayer) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  for (final slot in ['outer', 'inner'])
                    ChoiceChip(
                      label: Text(
                        slot == 'outer'
                            ? l.psiphonScanSlotOuter
                            : l.psiphonScanSlotInner,
                      ),
                      selected: scanSlot == slot,
                      onSelected: enabled && !scan.busy
                          ? (_) => onSlot(slot)
                          : null,
                    ),
                ],
              ),
            ],
            if (scan.busy || scan.total > 0) ...[
              const SizedBox(height: 14),
              LinearProgressIndicator(
                value: scan.total > 0 ? scan.progress : null,
              ),
              const SizedBox(height: 6),
              Text(
                scan.busy
                    ? l.psiphonScanProgress(scan.done, scan.total)
                    : scan.state == 'cancelled'
                    ? l.psiphonScanCancelled
                    : scan.state == 'error'
                    ? l.psiphonScanFailed
                    : l.psiphonScanDone,
                style: muted,
              ),
            ],
            if (renew.state == 'done') ...[
              const SizedBox(height: 8),
              Text(l.psiphonRenewDone, style: muted),
            ] else if (renew.state == 'error') ...[
              const SizedBox(height: 8),
              Text(l.psiphonRenewFailed, style: muted),
            ],
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message!, style: muted),
            ],
            if (scan.results.isNotEmpty) ...[
              const SizedBox(height: 12),
              for (final r in scan.results)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    r.success
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: r.success
                        ? BgColors.statusGreen
                        : BgColors.statusRed,
                  ),
                  title: Text(
                    r.endpoint,
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  subtitle: Text(
                    '${psiphonProtocolLabel(r.protocol)} · ${r.transport} · ${r.ipVersion}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (r.success) Text(l.psiphonScanLatency(r.latencyMs)),
                      if (r.success)
                        TextButton(
                          onPressed: enabled ? () => onApply(r) : null,
                          child: Text(l.psiphonScanApply),
                        ),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The admin catalog configs as remark chips, in the protocol
/// selector's style. Remark only: a config's endpoint or link is
/// never shown, copied or shared. A config the user edited
/// carries the edited mark.
class _CatalogSelector extends StatelessWidget {
  const _CatalogSelector({
    required this.items,
    required this.selectedId,
    required this.editedIds,
    required this.enabled,
    required this.onSelected,
  });

  final List<AetherCatalogItem> items;
  final String? selectedId;
  final Set<String> editedIds;
  final bool enabled;
  final ValueChanged<AetherCatalogItem> onSelected;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final item in items)
            ChoiceChip(
              key: ValueKey('aether-catalog-${item.id}'),
              avatar: editedIds.contains(item.id)
                  ? Icon(
                      Icons.edit_rounded,
                      size: 14,
                      color: item.id == selectedId
                          ? scheme.surface
                          : scheme.onSurfaceVariant,
                    )
                  : null,
              label: Text(
                editedIds.contains(item.id)
                    ? '${item.remark} · ${l.psiphonCatalogEdited}'
                    : item.remark,
              ),
              selected: item.id == selectedId,
              onSelected: enabled
                  ? (_) {
                      if (item.id != selectedId) onSelected(item);
                    }
                  : null,
              selectedColor: scheme.onSurface,
              labelStyle: theme.textTheme.labelLarge?.copyWith(
                color: item.id == selectedId
                    ? scheme.surface
                    : scheme.onSurfaceVariant,
                fontWeight: item.id == selectedId
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
              showCheckmark: false,
              side: BorderSide(color: scheme.outlineVariant),
              shape: const StadiumBorder(),
            ),
        ],
      ),
    );
  }
}

/// The route choice as one rounded track with a sliding pill: the
/// overview mode switch's pattern, in the page theme.
class _Segmented extends StatelessWidget {
  const _Segmented({
    required this.values,
    required this.selected,
    required this.label,
    required this.icon,
    required this.onSelected,
  });

  final List<String> values;
  final String selected;
  final String Function(String) label;
  final IconData Function(String) icon;

  /// Null while a change is under way.
  final ValueChanged<String>? onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final n = values.length;
    final index = values.indexOf(selected);
    final still = MediaQuery.of(context).disableAnimations;
    Widget option(String v) {
      final chosen = v == selected;
      final color = chosen ? scheme.surface : scheme.onSurfaceVariant;
      return Semantics(
        button: true,
        selected: chosen,
        enabled: onSelected != null,
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onSelected == null || chosen ? null : () => onSelected!(v),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon(v), size: 18, color: color),
                const SizedBox(width: 6),
                Text(
                  label(v),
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
        ),
      );
    }

    // FittedBox + IntrinsicWidth, as the overview switch: every
    // mode is as wide as the widest label, and the whole track
    // shrinks to fit a narrow phone instead of truncating a label.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: AnimatedOpacity(
        opacity: onSelected == null ? 0.6 : 1,
        duration: const Duration(milliseconds: 150),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: scheme.surfaceContainerLow,
            shape: StadiumBorder(
              side: BorderSide(color: scheme.outlineVariant),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(4),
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
                              color: scheme.onSurface,
                              shape: const StadiumBorder(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Material(
                    type: MaterialType.transparency,
                    child: Row(
                      children: [
                        for (final v in values) Expanded(child: option(v)),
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

/// The WARP protocol choices as chips; disabled on the Psiphon-only
/// route, where no WARP protocol is used.
class _ProtocolSelector extends StatelessWidget {
  const _ProtocolSelector({
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  final String selected;
  final bool enabled;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Opacity(
      opacity: enabled ? 1 : 0.45,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final v in psiphonProtocols)
            ChoiceChip(
              label: Text(psiphonProtocolLabel(v)),
              selected: v == selected,
              onSelected: enabled
                  ? (_) {
                      if (v != selected) onSelected(v);
                    }
                  : null,
              selectedColor: scheme.onSurface,
              labelStyle: theme.textTheme.labelLarge?.copyWith(
                color: v == selected ? scheme.surface : scheme.onSurfaceVariant,
                fontWeight: v == selected ? FontWeight.w700 : FontWeight.w500,
              ),
              showCheckmark: false,
              side: BorderSide(color: scheme.outlineVariant),
              shape: const StadiumBorder(),
            ),
        ],
      ),
    );
  }
}

/// The Psiphon exit-country list, in the Firefox server list's
/// design: Automatic first, then the locations Psiphon reported,
/// alphabetical in the app's language. The actual exit carries a
/// badge where the server list shows a delay. A selected country
/// Psiphon no longer offers stays, marked unavailable; before the
/// first connect the list is empty and says so, with the saved
/// country still selected.
class PsiphonCountryPage extends StatefulWidget {
  const PsiphonCountryPage({
    super.key,
    required this.status,
    required this.selectedRegion,
    required this.onChoose,
  });

  final AetherStatus status;

  /// `auto` or a country code, as saved.
  final String selectedRegion;

  /// Saves the choice; returns an error text, or null on success
  /// (the page then closes).
  final Future<String?> Function(String region) onChoose;

  @override
  State<PsiphonCountryPage> createState() => _PsiphonCountryPageState();
}

class _PsiphonCountryPageState extends State<PsiphonCountryPage> {
  String? _busy;

  Future<void> _choose(String region) async {
    if (_busy != null || region == widget.selectedRegion) return;
    setState(() => _busy = region);
    final error = await widget.onChoose(region);
    if (!mounted) return;
    setState(() => _busy = null);
    if (error == null) {
      Navigator.of(context).pop();
    } else {
      showError(context, error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final selected = widget.selectedRegion.toUpperCase();
    final available = {
      for (final r in widget.status.availableRegions) r.toUpperCase(),
    };
    final actual = widget.status.actualRegion.toUpperCase();
    // The selected country stays even when Psiphon does not offer
    // it now, and the actual exit shows even if the reported list
    // somehow lacks it.
    final codes = {
      ...available,
      if (selected.length == 2) selected,
      if (actual.length == 2) actual,
    }.toList();
    codes.sort(
      (a, b) => nameSortKey(
        l.localeName,
        countryName(l, a),
      ).compareTo(nameSortKey(l.localeName, countryName(l, b))),
    );
    return ListView(
      padding: pagePadding(context),
      children: [
        PageTitle(l.psiphonCountry),
        CountrySectionHeader(title: l.autoSection),
        CountryChoiceCard(
          children: [
            CountryChoiceRow(
              leading: const CountryFlag(code: 'REC', width: 36),
              title: l.autoSection,
              subtitle: l.psiphonAutomaticHint,
              selected: selected == 'AUTO' || selected.isEmpty,
              busy: _busy == 'auto',
              onTap: () => _choose('auto'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        CountrySectionHeader(title: l.locationsSection),
        if (codes.isNotEmpty)
          CountryChoiceCard(
            children: [
              for (final code in codes)
                CountryChoiceRow(
                  key: ValueKey(code),
                  leading: CountryFlag(code: code, width: 36),
                  title: countryName(l, code),
                  subtitle: code == selected && !available.contains(code)
                      ? l.psiphonCountryUnavailable
                      : null,
                  trailing: code == actual && widget.status.connected
                      ? Pill(l.psiphonExitBadge, color: StatusColors.good)
                      : null,
                  selected: code == selected,
                  busy: _busy == code,
                  onTap: () => _choose(code),
                ),
            ],
          ),
        if (available.isEmpty) ...[
          if (codes.isNotEmpty) const SizedBox(height: 12),
          Panel(
            child: BgEmptyState(
              icon: Icons.public_rounded,
              title: l.psiphonNoCountries,
              subtitle: l.psiphonNoCountriesHint,
            ),
          ),
        ],
      ],
    );
  }
}
