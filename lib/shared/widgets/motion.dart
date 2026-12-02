import 'dart:async';

import 'package:flutter/widgets.dart';

import '../design_system/theme.dart';

/// Fades and lifts a child into place, staggered by [index].
///
/// Runs once, when the widget first appears. Items past
/// [KoloMotion.maxStaggered] arrive together, so long lists never make
/// people wait. Taps aren't blocked while it runs. With Reduce Motion on,
/// only the fade remains.
class Entrance extends StatefulWidget {
  const Entrance({super.key, required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: KoloMotion.enter,
  );
  late final Animation<double> _t = CurvedAnimation(
    parent: _controller,
    curve: KoloMotion.easeOut,
  );

  Timer? _start;

  @override
  void initState() {
    super.initState();
    final slot = widget.index.clamp(0, KoloMotion.maxStaggered);
    if (slot == 0) {
      _controller.forward();
    } else {
      _start = Timer(KoloMotion.stagger * slot, _controller.forward);
    }
  }

  @override
  void dispose() {
    _start?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = context.reduceMotion;
    return AnimatedBuilder(
      animation: _t,
      child: widget.child,
      builder: (context, child) {
        final v = _t.value;
        if (still) return Opacity(opacity: v, child: child);
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - v)),
            child: Transform.scale(scale: 0.98 + 0.02 * v, child: child),
          ),
        );
      },
    );
  }
}

/// Wraps a list of children in staggered [Entrance]s.
List<Widget> staggered(List<Widget> children) => [
  for (final (i, c) in children.indexed) Entrance(index: i, child: c),
];

/// Scales a tappable surface to 97% while pressed, the way physical buttons
/// give. Short and ease-out, because people press things all day.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.onTap,
    required this.child,
    this.onLongPress,
  });

  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Widget child;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) {
    if (_down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.onTap == null) return widget.child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapCancel: () => _set(false),
      onTapUp: (_) => _set(false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _down && !context.reduceMotion ? KoloMotion.pressScale : 1,
        duration: KoloMotion.press,
        curve: KoloMotion.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Counts an integer up to [value] on first show, then glides between
/// values when it changes.
class CountUp extends StatelessWidget {
  const CountUp({super.key, required this.value, required this.builder});

  final int value;
  final Widget Function(BuildContext context, int value) builder;

  @override
  Widget build(BuildContext context) {
    if (context.reduceMotion) return builder(context, value);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: KoloMotion.countUp,
      curve: KoloMotion.easeOut,
      builder: (context, v, _) => builder(context, v.round()),
    );
  }
}
