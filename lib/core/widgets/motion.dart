import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../format.dart';

/// Fast start, long settle. Shared by everything that moves so motion feels related.
const glide = Curves.easeOutQuart;

/// Zero when the device asks for reduced motion.
Duration motion(BuildContext context, int milliseconds) =>
    MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : Duration(milliseconds: milliseconds);

/// Rises into place once, when first shown. [order] staggers neighbours.
class Reveal extends StatelessWidget {
  final int order;
  final Widget child;

  const Reveal({super.key, this.order = 0, required this.child});

  @override
  Widget build(BuildContext context) {
    final delay = order * 60;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: motion(context, 460 + delay),
      curve: Interval(delay / (460 + delay), 1, curve: glide),
      child: child,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child:
            Transform.translate(offset: Offset(0, 22 * (1 - t)), child: child),
      ),
    );
  }
}

/// Cross-fades to a new child while the surrounding layout follows its height.
class Morph extends StatelessWidget {
  final Object? id;
  final Widget child;

  const Morph({super.key, required this.id, required this.child});

  @override
  Widget build(BuildContext context) => AnimatedSize(
        duration: motion(context, 340),
        curve: glide,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: motion(context, 260),
          switchInCurve: glide,
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            children: [
              // Out of the layout, so only the incoming child sets the height.
              for (final p in previous)
                Positioned(top: 0, left: 0, right: 0, child: p),
              if (current != null) current,
            ],
          ),
          child: KeyedSubtree(key: ValueKey(id), child: child),
        ),
      );
}

/// Counts to a new amount. Screen readers only get the final one.
class Rolling extends StatelessWidget {
  final double value;
  final Widget Function(String text) builder;

  const Rolling(this.value, {super.key, required this.builder});

  @override
  Widget build(BuildContext context) => Semantics(
        label: rupiah(value),
        child: ExcludeSemantics(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: value),
            duration: motion(context, 700),
            curve: glide,
            builder: (_, v, __) => builder(rupiah(v)),
          ),
        ),
      );
}

/// Gives way slightly under the finger.
class Pressable extends StatefulWidget {
  final Widget child;

  const Pressable({super.key, required this.child});

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool down) {
    if (mounted && _down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) => Listener(
        onPointerDown: (_) => _set(true),
        onPointerUp: (_) => _set(false),
        onPointerCancel: (_) => _set(false),
        child: AnimatedScale(
          scale: _down ? 0.955 : 1,
          duration: motion(context, _down ? 90 : 260),
          curve: _down ? Curves.easeOut : Curves.easeOutBack,
          child: widget.child,
        ),
      );
}

/// Choices with a thumb that slides to the selected one.
class PillSwitch<T> extends StatelessWidget {
  final List<(T, String)> options;
  final T selected;

  /// Also called when the current choice is tapped again.
  final ValueChanged<T> onChanged;
  final bool compact;

  const PillSwitch(
      {super.key,
      required this.options,
      required this.selected,
      required this.onChanged,
      this.compact = false});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final index = options.indexWhere((o) => o.$1 == selected);
    final row = Row(
      children: [
        for (final (value, label) in options)
          Expanded(
            child: Semantics(
              button: true,
              selected: value == selected,
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: () => onChanged(value),
                child: Container(
                  constraints: BoxConstraints(minHeight: compact ? 44 : 50),
                  padding: EdgeInsets.symmetric(horizontal: compact ? 12 : 6),
                  // Without a height factor this would fill whatever height is offered.
                  child: Align(
                      heightFactor: 1,
                      child: AnimatedDefaultTextStyle(
                        duration: motion(context, 220),
                        style: DefaultTextStyle.of(context).style.copyWith(
                            fontSize: compact ? 13 : 14,
                            fontWeight: FontWeight.w600,
                            color: value == selected
                                ? colors.onPrimary
                                : colors.onSurface),
                        child: Text(label,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                      )),
                ),
              ),
            ),
          ),
      ],
    );
    final body = Material(
      color: colors.surfaceContainerHighest,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: SlidingThumb(
              index: index,
              count: options.length,
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: DecoratedBox(
                    decoration: ShapeDecoration(
                        shape: const StadiumBorder(), color: colors.primary)),
              ),
            ),
          ),
          row,
        ],
      ),
    );
    return compact ? IntrinsicWidth(child: body) : body;
  }
}

/// Places [child] over one of [count] equal cells and slides it when [index] changes.
class SlidingThumb extends StatelessWidget {
  final int index, count;
  final Widget child;

  const SlidingThumb(
      {super.key,
      required this.index,
      required this.count,
      required this.child});

  @override
  Widget build(BuildContext context) => AnimatedAlign(
        duration: motion(context, 420),
        curve: Curves.easeInOutCubicEmphasized,
        alignment: Alignment(count < 2 ? 0 : -1 + 2 * index / (count - 1), 0),
        child: FractionallySizedBox(
            widthFactor: 1 / count, heightFactor: 1, child: child),
      );
}

/// Keeps every tab alive and slides between them in the direction of travel.
class TabStage extends StatefulWidget {
  final int index;
  final List<Widget> children;

  const TabStage({super.key, required this.index, required this.children});

  @override
  State<TabStage> createState() => _TabStageState();
}

class _TabStageState extends State<TabStage>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(vsync: this, value: 1);
  int _previous = -1;

  @override
  void didUpdateWidget(TabStage old) {
    super.didUpdateWidget(old);
    if (old.index != widget.index) {
      _previous = old.index;
      _controller.duration = motion(context, 380);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = glide.transform(_controller.value);
          final moving = _controller.value < 1;
          final side = widget.index > _previous ? 1.0 : -1.0;
          return Stack(
            fit: StackFit.expand,
            children: [
              for (final (i, child) in widget.children.indexed)
                _tab(
                  child,
                  visible: i == widget.index || (moving && i == _previous),
                  current: i == widget.index,
                  opacity: i == widget.index
                      ? (moving ? t : 1)
                      : (1 - _controller.value * 2.5).clamp(0, 1).toDouble(),
                  dx: !moving
                      ? 0
                      : i == widget.index
                          ? 56 * side * (1 - t)
                          : -32 * side * t,
                ),
            ],
          );
        },
      );

  Widget _tab(Widget child,
          {required bool visible,
          required bool current,
          required double opacity,
          required double dx}) =>
      Offstage(
        offstage: !visible,
        child: TickerMode(
          enabled: visible,
          child: IgnorePointer(
            ignoring: !current,
            child: Opacity(
              opacity: opacity,
              child: Transform.translate(offset: Offset(dx, 0), child: child),
            ),
          ),
        ),
      );
}

/// Opens [screen] as a circle growing out of the widget behind [context].
Future<void> openFrom(BuildContext context, Widget screen) {
  final box = context.findRenderObject()! as RenderBox;
  final center = box.localToGlobal(box.size.center(Offset.zero));
  final start = box.size.shortestSide / 2;
  final time = motion(context, 520);
  return Navigator.of(context, rootNavigator: true).push(PageRouteBuilder<void>(
    transitionDuration: time,
    reverseTransitionDuration: time * 0.7,
    pageBuilder: (_, __, ___) => screen,
    transitionsBuilder: (_, animation, __, child) {
      final growth = CurvedAnimation(
          parent: animation,
          curve: Curves.easeInOutCubicEmphasized,
          reverseCurve: Curves.easeInCubic);
      return AnimatedBuilder(
        animation: growth,
        child: child,
        builder: (_, child) => ClipPath(
          clipper: _Circle(center, start, growth.value),
          child: Opacity(
              opacity: (growth.value * 4).clamp(0, 1).toDouble(), child: child),
        ),
      );
    },
  ));
}

class _Circle extends CustomClipper<Path> {
  final Offset center;
  final double start, t;

  const _Circle(this.center, this.start, this.t);

  @override
  Path getClip(Size size) {
    if (t >= 1) return Path()..addRect(Offset.zero & size);
    final reach = Offset(math.max(center.dx, size.width - center.dx),
            math.max(center.dy, size.height - center.dy))
        .distance;
    return Path()
      ..addOval(
          Rect.fromCircle(center: center, radius: start + (reach - start) * t));
  }

  @override
  bool shouldReclip(_Circle old) => old.t != t || old.center != center;
}
