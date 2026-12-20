import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import 'package:material_ui/material_ui.dart';

import 'design.dart';

/// The country-choice components shared by the Firefox server list
/// and the Psiphon country page, extracted mechanically from
/// servers_page.dart: same padding, colors, fonts and slide
/// animation in both places.

class CountrySectionHeader extends StatelessWidget {
  const CountrySectionHeader({super.key, required this.title, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 0, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurface,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

/// Rows of choices in one card, divided by thin lines. Rows with a key
/// slide to a new place when their order changes ([_Slide]).
class CountryChoiceCard extends StatelessWidget {
  const CountryChoiceCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(BgRadius.lg),
      side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
    ),
    child: Column(
      children: [
        for (var i = 0; i < children.length; i++)
          if (children[i].key case final key?)
            _Slide(key: key, divider: i > 0, child: children[i])
          else ...[
            if (i > 0) const Divider(height: 1),
            children[i],
          ],
      ],
    ),
  );
}

/// A row of a list whose order changes: when its place changes, it slides
/// there from where it was on a soft spring instead of jumping, and a row
/// moved again mid-slide goes on from where it is, at the speed it has. It
/// carries the line above it and paints the card's color, so rows passing
/// each other do not show through.
class _Slide extends StatefulWidget {
  const _Slide({super.key, required this.divider, required this.child});

  final bool divider;
  final Widget child;

  @override
  State<_Slide> createState() => _SlideState();
}

class _SlideState extends State<_Slide> with SingleTickerProviderStateMixin {
  /// The spring: critically damped, so it eases in and settles without
  /// passing its place, in about three quarters of a second.
  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 70,
  );

  /// The row's distance from its place, in pixels.
  late final _controller = AnimationController.unbounded(vsync: this);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _moved(double shift) {
    if (!mounted) return;
    final velocity = _controller.isAnimating ? _controller.velocity : 0.0;
    _controller.animateWith(SpringSimulation(_spring, shift, 0, velocity));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return _SlideBox(
      animation: _controller,
      enabled: !MediaQuery.disableAnimationsOf(context),
      onMoved: _moved,
      child: ColoredBox(
        color: theme.cardTheme.color ?? theme.colorScheme.surfaceContainerLow,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.divider) const Divider(height: 1),
            widget.child,
          ],
        ),
      ),
    );
  }
}

class _SlideBox extends SingleChildRenderObjectWidget {
  const _SlideBox({
    required this.animation,
    required this.enabled,
    required this.onMoved,
    super.child,
  });

  final Animation<double> animation;
  final bool enabled;
  final ValueChanged<double> onMoved;

  @override
  _RenderSlide createRenderObject(BuildContext context) =>
      _RenderSlide(animation, enabled, onMoved);

  @override
  void updateRenderObject(BuildContext context, _RenderSlide renderObject) {
    renderObject
      ..animation = animation
      ..enabled = enabled
      ..onMoved = onMoved;
  }
}

/// Paints its row shifted from its laid-out place while it slides. The
/// move is found where the row is painted, so the frame that moves it
/// already shows it where it was, and the slide starts from there; a row
/// moved again mid-slide goes on from where it is seen.
class _RenderSlide extends RenderProxyBox {
  _RenderSlide(this._animation, this.enabled, this.onMoved);

  /// The distance from its place while it slides.
  Animation<double> _animation;
  bool enabled;

  /// Starts a slide from the given distance.
  ValueChanged<double> onMoved;

  set animation(Animation<double> value) {
    if (identical(value, _animation)) return;
    if (attached) {
      _animation.removeListener(markNeedsPaint);
      value.addListener(markNeedsPaint);
    }
    _animation = value;
  }

  /// The place in the list at the last paint.
  double? _lastY;

  /// Moved in this frame: painted [_start] away, the slide starts after it.
  bool _waiting = false;
  double _start = 0;

  double get _shift => _waiting ? _start : _animation.value;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _animation.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _animation.removeListener(markNeedsPaint);
    super.detach();
  }

  /// The move is found where the row is painted, so the frame that moves
  /// it still shows it where it was.
  @override
  void paint(PaintingContext context, Offset offset) {
    if (parentData case final BoxParentData data) {
      final y = data.offset.dy;
      final last = _lastY;
      _lastY = y;
      if (enabled && last != null && last != y) {
        _start = last + _shift - y;
        _waiting = true;
        SchedulerBinding.instance.addPostFrameCallback((_) {
          _waiting = false;
          onMoved(_start);
        });
      }
    }
    super.paint(context, offset.translate(0, _shift));
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      result.addWithPaintOffset(
        offset: Offset(0, _shift),
        position: position,
        hitTest: (result, position) =>
            super.hitTestChildren(result, position: position),
      );

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.translateByDouble(0, _shift, 0, 1);
  }
}

/// An icon in the size of a flag, for a choice that is not a country.
class CountryIconTile extends StatelessWidget {
  const CountryIconTile({super.key, required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 36,
      height: 27,
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(BgRadius.xs),
      ),
      child: Icon(icon, size: 20, color: scheme.onPrimary),
    );
  }
}

/// One choice: what it is, its delay, and a radio mark; a tap chooses it.
class CountryChoiceRow extends StatelessWidget {
  const CountryChoiceRow({
    super.key,
    required this.leading,
    required this.title,
    required this.selected,
    required this.busy,
    required this.onTap,
    this.enabled = true,
    this.subtitle,
    this.trailing,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final bool selected;
  final bool busy;
  final VoidCallback? onTap;

  /// False greys the row and ignores taps (a choice the current
  /// route does not use); the servers page never disables a row.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: selected ? scheme.surfaceContainerHigh : Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 12, 12),
          child: Opacity(
            opacity: enabled ? 1 : 0.45,
            child: Row(
              children: [
                leading,
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: selected
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
                if (trailing != null) ...[const SizedBox(width: 10), trailing!],
                const SizedBox(width: 6),
                SizedBox.square(
                  dimension: 24,
                  child: busy
                      ? const Padding(
                          padding: EdgeInsets.all(3),
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : selected
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: scheme.onPrimary,
                          ),
                        )
                      : DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: scheme.outlineVariant),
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
