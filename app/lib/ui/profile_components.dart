import 'package:material_ui/material_ui.dart';

import 'design.dart';

/// Shared building blocks for the profiles redesign (package 1):
/// segmented tabs with counts, the fixed toolbar, config cards,
/// ping capsules, protocol badges, icon buttons, operations menus,
/// empty states and loading skeletons. White/black with neutral
/// grays; red/green only for status.

/// BlueGate / My profiles as one clean segmented control. Each
/// segment carries its profile count in a small neutral capsule.
class BgSegmentedTabs extends StatelessWidget {
  const BgSegmentedTabs({
    super.key,
    required this.labels,
    required this.counts,
    required this.selected,
    required this.onChanged,
  });

  final List<String> labels;
  final List<int> counts;
  final int selected;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: scheme.surfaceContainerLow,
        shape: StadiumBorder(side: BorderSide(color: scheme.outlineVariant)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++)
              Expanded(child: _segment(context, i)),
          ],
        ),
      ),
    );
  }

  Widget _segment(BuildContext context, int index) {
    final scheme = Theme.of(context).colorScheme;
    final active = index == selected;
    return Semantics(
      button: true,
      selected: active,
      label: labels[index],
      child: Material(
        color: active ? scheme.primary : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: active ? null : () => onChanged(index),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: BgSpacing.sm,
              vertical: BgSpacing.sm,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    labels[index],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: active
                          ? scheme.onPrimary
                          : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: BgSpacing.sm),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: active
                        ? scheme.onPrimary.withValues(alpha: 0.18)
                        : scheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(BgRadius.pill),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1,
                    ),
                    child: Text(
                      '${counts[index]}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: active
                            ? scheme.onPrimary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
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

/// One action in a [BgProfileMenu] or the toolbar add menu.
class BgMenuAction {
  const BgMenuAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.destructive = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool destructive;
}

/// The operations menu on a config card (edit, duplicate, copy…).
class BgProfileMenu extends StatelessWidget {
  const BgProfileMenu({
    super.key,
    required this.tooltip,
    required this.actions,
  });

  final String tooltip;
  final List<BgMenuAction> actions;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: tooltip,
      icon: const Icon(Icons.more_vert_rounded),
      onSelected: (i) => actions[i].onTap(),
      itemBuilder: (context) => [
        for (var i = 0; i < actions.length; i++)
          PopupMenuItem(
            value: i,
            child: Row(
              children: [
                Icon(
                  actions[i].icon,
                  size: 19,
                  color: actions[i].destructive
                      ? BgColors.statusRed
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: BgSpacing.md),
                Flexible(
                  child: Text(
                    actions[i].label,
                    style: actions[i].destructive
                        ? const TextStyle(color: BgColors.statusRed)
                        : null,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// A round neutral icon button for toolbar and group actions.
class BgProfileIconButton extends StatelessWidget {
  const BgProfileIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      label: tooltip,
      child: Material(
        color: filled ? scheme.primary : scheme.surfaceContainerLow,
        shape: CircleBorder(
          side: BorderSide(
            color: filled ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox.square(
            dimension: 42,
            child: Icon(
              icon,
              size: 20,
              color: onPressed == null
                  ? scheme.onSurfaceVariant.withValues(alpha: 0.4)
                  : filled
                  ? scheme.onPrimary
                  : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

/// The protocol name as a small neutral badge (VLESS, SS, …).
class BgProtocolBadge extends StatelessWidget {
  const BgProtocolBadge(this.protocol, {super.key});

  final String protocol;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(BgRadius.xs),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
        child: Text(
          protocol.toUpperCase(),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// A profile's delay as a pill; tapping it measures again. Green
/// under 300ms, neutral above, red when unreachable.
class BgPingCapsule extends StatelessWidget {
  const BgPingCapsule({
    super.key,
    required this.delay,
    required this.testing,
    required this.label,
    required this.onTap,
  });

  final int? delay;
  final bool testing;

  /// Shown before any measurement (localized "Ping").
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final (text, color) = switch ((testing, delay)) {
      (true, _) => ('…', scheme.onSurfaceVariant),
      (_, null) => (label, scheme.onSurfaceVariant),
      (_, final int ms) when ms >= 0 && ms < 300 => (
        '$ms ms',
        BgColors.statusGreen,
      ),
      (_, final int ms) when ms >= 0 => ('$ms ms', scheme.onSurface),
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
            text,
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

/// One config as a card row: selection disc, name, protocol badge,
/// server line, ping capsule and an optional operations menu.
/// License configs pass no menu, so they stay non-copyable and
/// non-editable.
class BgConfigCard extends StatelessWidget {
  const BgConfigCard({
    super.key,
    required this.name,
    required this.server,
    required this.protocol,
    required this.selected,
    required this.ping,
    required this.onTap,
    this.menu,
    this.checked,
    this.onLongPress,
    this.footer,
  });

  final String name;
  final String server;
  final String protocol;
  final bool selected;
  final Widget ping;
  final VoidCallback onTap;
  final Widget? menu;

  /// Non-null in multi-select mode: shows a checkbox disc.
  final bool? checked;
  final VoidCallback? onLongPress;

  /// Optional strip under the row (the SNI Spoofing toggle on an
  /// eligible license config).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: onTap,
        onLongPress: onLongPress,
        borderRadius: BorderRadius.circular(BgRadius.lg),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            BgSpacing.md,
            BgSpacing.sm,
            BgSpacing.sm,
            BgSpacing.sm,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: (checked ?? selected)
                          ? scheme.primary
                          : scheme.surfaceContainerLow,
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: SizedBox.square(
                      dimension: 36,
                      child: Icon(
                        checked != null
                            ? (checked!
                                  ? Icons.check_rounded
                                  : Icons.circle_outlined)
                            : selected
                            ? Icons.check_rounded
                            : Icons.vpn_lock_outlined,
                        size: 18,
                        color: (checked ?? selected)
                            ? scheme.onPrimary
                            : scheme.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: BgSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: selected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: BgSpacing.sm),
                            BgProtocolBadge(protocol),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          server,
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
                  ping,
                  ?menu,
                ],
              ),
              if (footer != null)
                Padding(
                  padding: const EdgeInsetsDirectional.only(
                    start: 52,
                    top: BgSpacing.xs,
                  ),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The card shell a group of [BgConfigCard]s sits in.
class BgConfigGroup extends StatelessWidget {
  const BgConfigGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    if (children.isEmpty) return const SizedBox.shrink();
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
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 56),
                child: Divider(height: 1, color: scheme.outlineVariant),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

/// Placeholder rows while profiles load.
class BgProfileSkeleton extends StatelessWidget {
  const BgProfileSkeleton({super.key, this.rows = 3});

  final int rows;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    Widget bar(double width, double height) => DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(BgRadius.pill),
      ),
      child: SizedBox(width: width, height: height),
    );
    return BgConfigGroup(
      children: [
        for (var i = 0; i < rows; i++)
          Padding(
            padding: const EdgeInsets.all(BgSpacing.md),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest,
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox.square(dimension: 36),
                ),
                const SizedBox(width: BgSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      bar(140, 12),
                      const SizedBox(height: BgSpacing.sm),
                      bar(90, 10),
                    ],
                  ),
                ),
                bar(56, 24),
              ],
            ),
          ),
      ],
    );
  }
}

/// The fixed toolbar above the profile list: search, test-all with
/// stop, sort and add. Stays put while the list scrolls under it.
class BgProfilesToolbar extends StatelessWidget {
  const BgProfilesToolbar({
    super.key,
    required this.searchHint,
    required this.onSearch,
    required this.testing,
    required this.testLabel,
    required this.stopLabel,
    required this.onTestAll,
    required this.onStop,
    required this.sortLabel,
    required this.sortOptions,
    required this.sortSelected,
    required this.onSort,
    required this.addLabel,
    required this.addActions,
    this.onAdd,
    this.showTest = true,
  });

  final String searchHint;
  final ValueChanged<String> onSearch;
  final bool testing;
  final String testLabel;
  final String stopLabel;

  /// Null disables test-all (nothing to test).
  final VoidCallback? onTestAll;
  final VoidCallback onStop;
  final String sortLabel;
  final List<String> sortOptions;
  final int sortSelected;
  final ValueChanged<int> onSort;
  final String addLabel;

  /// Empty hides the add button (license tab).
  final List<BgMenuAction> addActions;

  /// When set, the add button opens this (the unified add sheet)
  /// instead of the [addActions] popup menu.
  final VoidCallback? onAdd;

  /// False when the page shows its own test-all action (BlueGate tab).
  final bool showTest;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            onChanged: onSearch,
            decoration: InputDecoration(
              isDense: true,
              hintText: searchHint,
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
        ),
        if (showTest) ...[
          const SizedBox(width: BgSpacing.sm),
          BgProfileIconButton(
            icon: testing ? Icons.stop_rounded : Icons.speed_rounded,
            tooltip: testing ? stopLabel : testLabel,
            onPressed: testing ? onStop : onTestAll,
          ),
        ],
        const SizedBox(width: BgSpacing.sm),
        PopupMenuButton<int>(
          tooltip: sortLabel,
          onSelected: onSort,
          itemBuilder: (context) => [
            for (var i = 0; i < sortOptions.length; i++)
              PopupMenuItem(
                value: i,
                child: Row(
                  children: [
                    Icon(
                      i == sortSelected
                          ? Icons.check_rounded
                          : Icons.sort_rounded,
                      size: 19,
                    ),
                    const SizedBox(width: BgSpacing.md),
                    Flexible(child: Text(sortOptions[i])),
                  ],
                ),
              ),
          ],
          child: IgnorePointer(
            child: BgProfileIconButton(
              icon: Icons.sort_rounded,
              tooltip: sortLabel,
              onPressed: () {},
            ),
          ),
        ),
        if (addActions.isNotEmpty || onAdd != null) ...[
          const SizedBox(width: BgSpacing.sm),
          if (onAdd != null)
            BgProfileIconButton(
              icon: Icons.add_rounded,
              tooltip: addLabel,
              filled: true,
              onPressed: onAdd,
            )
          else
            PopupMenuButton<int>(
              tooltip: addLabel,
              onSelected: (i) => addActions[i].onTap(),
              itemBuilder: (context) => [
                for (var i = 0; i < addActions.length; i++)
                  PopupMenuItem(
                    value: i,
                    child: Row(
                      children: [
                        Icon(addActions[i].icon, size: 19),
                        const SizedBox(width: BgSpacing.md),
                        Flexible(child: Text(addActions[i].label)),
                      ],
                    ),
                  ),
              ],
              child: IgnorePointer(
                child: BgProfileIconButton(
                  icon: Icons.add_rounded,
                  tooltip: addLabel,
                  filled: true,
                  onPressed: () {},
                ),
              ),
            ),
        ],
      ],
    );
  }
}
