import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

/// Tells the screen when the player has been idle for a while.
///
/// [active] turns true after [delay] with no touch, stays true for
/// [wiggleTime], then the wait starts again and it repeats while idle.
/// A touch ([poke]) turns it off and the wait starts again. The timer is the plain
/// [Timer], so tests can use fake_async.
class IdleHint {
  IdleHint({
    this.delay = const Duration(seconds: 20),
    this.wiggleTime = const Duration(milliseconds: 2400),
  });

  final Duration delay;

  /// How long [active] stays true each cycle (the wiggle length).
  final Duration wiggleTime;
  final ValueNotifier<bool> active = ValueNotifier(false);
  Timer? _timer;
  bool _disposed = false;

  /// Starts (or restarts) the wait. Call it on every touch.
  void poke() {
    if (_disposed) return;
    _timer?.cancel();
    if (active.value) active.value = false;
    _timer = Timer(delay, _start);
  }

  // Repeats while idle: wait, wiggle, wait, wiggle... until a touch.
  void _start() {
    if (_disposed) return;
    active.value = true;
    _timer = Timer(wiggleTime, () {
      if (_disposed) return;
      active.value = false;
      _timer = Timer(delay, _start);
    });
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    active.dispose();
  }
}

/// A gentle wiggle of [child] for a few seconds once [active]. Silent, no flashing.
/// Stays still when the phone asks for less motion.
class IdleWiggle extends StatefulWidget {
  const IdleWiggle({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<IdleWiggle> createState() => _IdleWiggleState();
}

class _IdleWiggleState extends State<IdleWiggle>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );

  bool _wiggled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(IdleWiggle old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final on = widget.active && !MediaQuery.disableAnimationsOf(context);
    if (on && !_wiggled) {
      _wiggled = true;
      _c.forward(from: 0);
    } else if (!on) {
      _wiggled = false;
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        if (!_c.isAnimating) return child!;
        return Transform.rotate(
          angle: sin(_c.value * 2 * pi * 4) * 0.07 * (1 - _c.value),
          child: child,
        );
      },
    );
  }
}
