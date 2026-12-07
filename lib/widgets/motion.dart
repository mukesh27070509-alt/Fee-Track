import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Fades and slides a child in, driven by a shared [animation] (used for form fields).
class Staggered extends StatelessWidget {
  const Staggered({super.key, required this.animation, required this.index, required this.child});

  final Animation<double> animation;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final start = math.min(index * 0.12, 0.6);
    final t = animation.drive(CurveTween(curve: Interval(start, 1.0, curve: Curves.easeOutCubic)));
    return FadeTransition(
      opacity: t,
      child: SlideTransition(
        position: t.drive(Tween<Offset>(begin: const Offset(0, 0.15), end: Offset.zero)),
        child: child,
      ),
    );
  }
}

/// Plays a short fade + slide-up once when first inserted. Set [animate] to false to skip it.
class Entrance extends StatefulWidget {
  const Entrance({super.key, required this.child, this.animate = true, this.delay = Duration.zero});

  final Widget child;
  final bool animate;
  final Duration delay;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 420));
  late final Animation<double> _curve = _c.drive(CurveTween(curve: Curves.easeOutCubic));
  late final Animation<Offset> _slide =
      _curve.drive(Tween<Offset>(begin: const Offset(0, 0.12), end: Offset.zero));
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (!widget.animate) {
      _c.value = 1;
    } else if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _curve, child: SlideTransition(position: _slide, child: widget.child));
}

/// Collapses, fades and slides its child away. Call `exit()` through a GlobalKey,
/// then remove the item from the data once the future completes.
class Exitable extends StatefulWidget {
  const Exitable({super.key, required this.child, this.toLeft = false});

  final Widget child;
  final bool toLeft;

  @override
  State<Exitable> createState() => ExitableState();
}

class ExitableState extends State<Exitable> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 340));
  late final Animation<double> _k = _c.drive(CurveTween(curve: Curves.easeInOutCubic));
  late final Animation<double> _shrink = _k.drive(Tween<double>(begin: 1, end: 0));

  Future<void> exit() => _c.forward();
  Future<void> restore() => _c.reverse();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slide = _k.drive(
      Tween<Offset>(begin: Offset.zero, end: Offset(widget.toLeft ? -0.3 : 0.3, 0)),
    );
    return SizeTransition(
      sizeFactor: _shrink,
      axisAlignment: -1,
      child: FadeTransition(
        opacity: _shrink,
        child: SlideTransition(position: slide, child: widget.child),
      ),
    );
  }
}
