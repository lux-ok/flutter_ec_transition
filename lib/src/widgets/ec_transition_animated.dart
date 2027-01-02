// ec_transition_animated.dart

import 'package:flutter/widgets.dart';

import '../ec_transition.dart';

/// Implicitly animates the visibility of [child] using any [EcTransition].
///
/// Mirrors the ergonomics of [AnimatedOpacity], while driving [transition]
/// directly from an internal [CurvedAnimation] so built-in transitions incur
/// zero per-frame `setState` or child widget rebuilds.
class const EcTransitionAnimated({
  super.key,

  /// Whether [child] should be visible (`animation.value == 1.0`).
  required final bool visible,

  /// Transition applied to [child]. Defaults to [EcTransition.slide].
  final EcTransition transition = const EcTransition.slide(),

  /// 2D origin passed to [transition]. Defaults to [Alignment.centerLeft].
  final AlignmentGeometry origin = Alignment.centerLeft,

  /// Optional fixed pixel distance passed to [transition].
  final double? distance,

  /// Forward (show) animation duration. Defaults to 300ms.
  final Duration duration = const Duration(milliseconds: 300),

  /// Reverse (hide) animation duration. Defaults to [duration] when `null`.
  final Duration? reverseDuration,

  /// Curve applied during forward animation. Defaults to [Curves.easeOutCubic].
  final Curve curve = Curves.easeOutCubic,

  /// Curve applied during reverse animation. When `null`, [CurvedAnimation]
  /// uses the inverse of [curve].
  final Curve? reverseCurve,

  /// Whether to keep [child] mounted (`Offstage` + disabled `TickerMode`) when
  /// hidden instead of unmounting it after dismissal. Defaults to `false`.
  final bool maintainState = false,

  /// When `true` and [visible] is initially `true`, animates from `0.0` to
  /// `1.0` on mount instead of starting at rest. Defaults to `false`.
  final bool animateOnInit = false,

  /// Called when the show or hide animation settles at [visible].
  final VoidCallback? onEnd,

  /// The widget to animate in and out.
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<EcTransitionAnimated> createState() => _EcTransitionAnimatedState();
}

final class _EcTransitionAnimatedState extends State<EcTransitionAnimated>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _curvedAnimation;
  late bool _isMounted;

  @override
  void initState() {
    super.initState();
    _isMounted = widget.visible;
    _controller = AnimationController(
      vsync: this,
      value: (widget.visible && !widget.animateOnInit) ? 1.0 : 0.0,
      duration: widget.duration,
      reverseDuration: widget.reverseDuration,
    );
    _curvedAnimation = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
      reverseCurve: widget.reverseCurve,
    );
    _controller.addStatusListener(_handleStatusChanged);
    if (widget.visible && widget.animateOnInit) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant EcTransitionAnimated oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller
      ..duration = widget.duration
      ..reverseDuration = widget.reverseDuration;
    _curvedAnimation
      ..curve = widget.curve
      ..reverseCurve = widget.reverseCurve;

    if (widget.visible != oldWidget.visible) {
      if (widget.visible) {
        _isMounted = true;
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  void _handleStatusChanged(AnimationStatus status) {
    if (status.isDismissed) {
      if (_isMounted) {
        setState(() => _isMounted = false);
      }
      if (!widget.visible) {
        widget.onEnd?.call();
      }
    } else if (status.isCompleted) {
      if (widget.visible) {
        widget.onEnd?.call();
      }
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatusChanged);
    _curvedAnimation.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isMounted && !widget.maintainState) {
      return const SizedBox.shrink();
    }

    final animated = widget.transition.build(
      context: context,
      animation: _curvedAnimation,
      origin: widget.origin,
      distance: widget.distance,
      child: IgnorePointer(ignoring: !widget.visible, child: widget.child),
    );

    if (!widget.maintainState) return animated;

    return Offstage(
      offstage: !_isMounted,
      child: TickerMode(enabled: _isMounted, child: animated),
    );
  }
}
