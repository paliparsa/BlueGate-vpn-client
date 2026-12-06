import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/core_controller.dart';
import '../core/engine_actions.dart';
import '../core/xray_profiles.dart';
import '../l10n/app_localizations.dart';
import 'design.dart';
import 'widgets.dart';

/// The BlueGate (Xray) profiles: hand-added links and subscriptions,
/// the selected one, and its delay. Choosing a profile while BlueGate
/// is connected moves the connection to it.
class ProfilesPage extends StatefulWidget {
  const ProfilesPage({super.key, required this.core, required this.store});

  final CoreController core;
  final XrayProfileStore store;

  @override
  State<ProfilesPage> createState() => _ProfilesPageState();
}

class _ProfilesPageState extends State<ProfilesPage> {
  String _query = '';
  bool _testingAll = false;
  final Set<String> _updating = {};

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
        final visible = _store.profiles.where(matches).toList();
        final manual = visible.where((p) => p.subscriptionId == null);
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
            Wrap(
              spacing: BgSpacing.sm,
              runSpacing: BgSpacing.sm,
              children: [
                FilledButton.icon(
                  onPressed: _addProfile,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: Text(l.addProfile),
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
            if (_store.profiles.length > 8) ...[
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
            if (_store.profiles.isEmpty)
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
              _group(manual.toList()),
            ],
            for (final sub in _store.subscriptions) ...[
              _subscriptionHeader(sub),
              _group(visible.where((p) => p.subscriptionId == sub.id).toList()),
            ],
          ],
        );
      },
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
              PopupMenuButton<void>(
                tooltip: profile.name,
                itemBuilder: (context) => [
                  PopupMenuItem(
                    onTap: () async {
                      await Clipboard.setData(
                        ClipboardData(text: profile.link),
                      );
                      if (context.mounted) showError(context, l.copyProfileLink);
                    },
                    child: Text(l.copyProfileLink),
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
