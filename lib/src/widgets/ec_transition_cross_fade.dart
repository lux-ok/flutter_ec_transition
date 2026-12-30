// ec_transition_cross_fade.dart

import 'package:flutter/widgets.dart';

import '../ec_transition.dart';

/// Switches between [firstChild] and [secondChild] using a single
/// [AnimationController] and complementary [EcTransition] animations.
///
/// [firstChild] is driven by `ReverseAnimation(curvedAnimation)` and
/// [secondChild] by `curvedAnimation`, guaranteeing exact frame-locked symmetry
/// (`a + b == 1.0`) for 3D card flips, cube rotations, and mixed transitions
/// (e.g., `blur` out while `wipe` or `circularReveal` enters) with zero
/// per-frame `setState` or child widget rebuilds.
class const EcTransitionCrossFade({
  super.key,

  /// Widget shown when [showSecond] is `false`.
  required final Widget firstChild,

  /// Widget shown when [showSecond] is `true`.
  required final Widget secondChild,

  /// Whether [secondChild] should be displayed.
  required final bool showSecond,

  /// Transition applied to [firstChild]. Defaults to [EcTransition.fade].
  final EcTransition firstTransition = const EcTransition.fade(),

  /// Transition applied to [secondChild]. Defaults to [firstTransition].
  final EcTransition? secondTransition,

  /// Directional axis for [firstChild]. Defaults to [AxisDirection.left].
  final AxisDirection direction = .left,

  /// When `true`, [secondChild] uses `flipAxisDirection(direction)` so paired
  /// transitions (like 3D flip or cube cards) rotate/slide seamlessly in the
  /// same visual direction. Defaults to `true`.
  final bool oppositeDirection = true,

  /// Optional fixed pixel distance passed to both transitions.
  final double? distance,

  /// Forward (`first → second`) animation duration. Defaults to 300ms.
  final Duration duration = const Duration(milliseconds: 300),

  /// Reverse (`second → first`) animation duration. Defaults to [duration].
  final Duration? reverseDuration,

  /// Forward curve. Defaults to [Curves.easeOutCubic].
  final Curve curve = Curves.easeOutCubic,

  /// Reverse curve. When `null`, [CurvedAnimation] uses the inverse of [curve].
  final Curve? reverseCurve,

  /// Alignment of the internal [Stack]. Defaults to [Alignment.center].
  final AlignmentGeometry alignment = Alignment.center,

  /// Sizing strategy of the internal [Stack]. Defaults to
  /// [StackFit.passthrough].
  final StackFit fit = .passthrough,

  /// Clip behavior of the internal [Stack]. Defaults to [Clip.none].
  final Clip clipBehavior = .none,

  /// Whether to keep the inactive child mounted (`Offstage` + disabled
  /// `TickerMode`) when settled. Defaults to `true`.
  final bool maintainState = true,

  /// Called when the transition settles at the side selected by [showSecond].
  final VoidCallback? onEnd,
}) extends StatefulWidget {
  @override
  State<EcTransitionCrossFade> createState() => _EcTransitionCrossFadeState();
}

final class _EcTransitionCrossFadeState extends State<EcTransitionCrossFade>
    with SingleTickerProviderStateMixin {
  static const Key _firstSlotKey = ValueKey(#_ecTransitionCrossFadeFirst);
  static const Key _secondSlotKey = ValueKey(#_ecTransitionCrossFadeSecond);

  late final AnimationController _controller;
  late final CurvedAnimation _secondAnimation;
  late final ReverseAnimation _firstAnimation;
  late bool _firstActive;
  late bool _secondActive;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: widget.showSecond ? 1.0 : 0.0,
      duration: widget.duration,
      reverseDuration: widget.reverseDuration,
    );
    _secondAnimation = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
      reverseCurve: widget.reverseCurve,
    );
    _firstAnimation = ReverseAnimation(_secondAnimation);
    _firstActive = !_controller.isCompleted;
    _secondActive = !_controller.isDismissed;
    _controller.addStatusListener(_handleStatusChanged);
  }

  @override
  void didUpdateWidget(covariant EcTransitionCrossFade oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller
      ..duration = widget.duration
      ..reverseDuration = widget.reverseDuration;
    _secondAnimation
      ..curve = widget.curve
      ..reverseCurve = widget.reverseCurve;

    if (widget.showSecond != oldWidget.showSecond) {
      _firstActive = true;
      _secondActive = true;
      if (widget.showSecond) {
        _controller.forward();
      } else {
        _controller.reverse();
      }
    }
  }

  void _handleStatusChanged(AnimationStatus status) {
    final nextFirst = !status.isCompleted;
    final nextSecond = !status.isDismissed;
    if (nextFirst != _firstActive || nextSecond != _secondActive) {
      setState(() {
        _firstActive = nextFirst;
        _secondActive = nextSecond;
      });
    }
    if ((status.isCompleted && widget.showSecond) ||
        (status.isDismissed && !widget.showSecond)) {
      widget.onEnd?.call();
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatusChanged);
    _secondAnimation.dispose();
    _controller.dispose();
    super.dispose();
  }

  Widget _buildSlot({
    required BuildContext context,
    required Key key,
    required bool active,
    required bool interactive,
    required Animation<double> animation,
    required EcTransition transition,
    required AxisDirection direction,
    required Widget child,
  }) {
    if (!active && !widget.maintainState) {
      return SizedBox.shrink(key: key);
    }

    final animated = transition.build(
      context: context,
      animation: animation,
      direction: direction,
      distance: widget.distance,
      child: IgnorePointer(ignoring: !interactive, child: child),
    );

    if (!widget.maintainState) {
      return KeyedSubtree(key: key, child: animated);
    }

    return Offstage(
      key: key,
      offstage: !active,
      child: TickerMode(enabled: active, child: animated),
    );
  }

  @override
  Widget build(BuildContext context) {
    final secondTransition = widget.secondTransition ?? widget.firstTransition;
    final secondDirection = widget.oppositeDirection
        ? flipAxisDirection(widget.direction)
        : widget.direction;

    return Stack(
      alignment: widget.alignment,
      fit: widget.fit,
      clipBehavior: widget.clipBehavior,
      children: [
        _buildSlot(
          context: context,
          key: _firstSlotKey,
          active: _firstActive,
          interactive: !widget.showSecond,
          animation: _firstAnimation,
          transition: widget.firstTransition,
          direction: widget.direction,
          child: widget.firstChild,
        ),
        _buildSlot(
          context: context,
          key: _secondSlotKey,
          active: _secondActive,
          interactive: widget.showSecond,
          animation: _secondAnimation,
          transition: secondTransition,
          direction: secondDirection,
          child: widget.secondChild,
        ),
      ],
    );
  }
}
