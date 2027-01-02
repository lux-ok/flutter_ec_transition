// ec_transition_switcher.dart

import 'package:flutter/widgets.dart';

import '../ec_transition.dart';

/// Switches between arbitrary keyed [child] widgets using paired [transition]
/// and [secondaryTransition] effects driven by a single [AnimationController].
///
/// Mirrors the ergonomics of [AnimatedSwitcher] while adding frame-locked
/// (`a + b == 1.0`) primary/secondary transitions and push/pop z-order via
/// [reverse] — with zero dependency on `Page` or any routing package.
///
/// Uses monotonically keyed [KeyedSubtree] slots inside a [Stack] so keyless
/// children (such as a `ShellRoute` child) still transition cleanly, settling
/// preserves the active child's `State` without a `GlobalKey`, and mid-flight
/// interruptions (`A → B → C`) retain `B`'s existing `State` as it moves to
/// outgoing.
class const EcTransitionSwitcher({
  super.key,

  /// Explicit identity key distinguishing consecutive children.
  ///
  /// When either the previous or next [transitionKey] is non-null, identity is
  /// compared strictly by [transitionKey] equality. When both are `null`,
  /// falls back to comparing `child.runtimeType` and `child.key`.
  final Object? transitionKey,

  /// Primary transition applied to the incoming child when [reverse] is `false`,
  /// or to the outgoing child on top when [reverse] is `true`. Defaults to
  /// [EcTransition.fade].
  final EcTransition transition = const EcTransition.fade(),

  /// Secondary transition applied to the lower layer (outgoing child when
  /// [reverse] is `false`, incoming child when [reverse] is `true`).
  ///
  /// Defaults to [transition] when `null`. Pass [EcTransition.none] to keep the
  /// lower layer stationary, or `EcTransition.slide(translateFactor: 0.3)` for
  /// parallax motion.
  final EcTransition? secondaryTransition,

  /// Directional axis for [transition]. Defaults to [AxisDirection.right].
  final AxisDirection direction = .right,

  /// When `true`, [secondaryTransition] uses `flipAxisDirection(direction)` so
  /// paired transitions move in the same visual direction. Defaults to `true`.
  final bool oppositeSecondaryDirection = true,

  /// Optional fixed pixel distance passed to both transitions.
  final double? distance,

  /// When `true`, reverses visual direction and z-order so the outgoing child
  /// animates away on top with [transition] (`1.0 → 0.0`) while the incoming
  /// child reveals underneath with [secondaryTransition] (`0.0 → 1.0`).
  final bool reverse = false,

  /// Forward (`reverse == false`) transition duration. Defaults to 300ms.
  final Duration duration = const Duration(milliseconds: 300),

  /// Reverse (`reverse == true`) transition duration. Defaults to [duration]
  /// when `null`.
  final Duration? reverseDuration,

  /// Forward (`reverse == false`) easing curve. Defaults to
  /// [Curves.easeOutCubic].
  final Curve curve = Curves.easeOutCubic,

  /// Reverse (`reverse == true`) easing curve. Defaults to [curve] when `null`.
  final Curve? reverseCurve,

  /// Alignment of the internal [Stack]. Defaults to [Alignment.center].
  final AlignmentGeometry alignment = Alignment.center,

  /// Sizing strategy of the internal [Stack]. Defaults to
  /// [StackFit.passthrough].
  final StackFit fit = .passthrough,

  /// Clip behavior of the internal [Stack]. Defaults to [Clip.none].
  final Clip clipBehavior = .none,

  /// Called when an active switch settles and the outgoing child is removed.
  final VoidCallback? onEnd,

  /// The active child widget displayed by the switcher.
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<EcTransitionSwitcher> createState() => _EcTransitionSwitcherState();
}

final class _EcTransitionSwitcherState extends State<EcTransitionSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _incomingAnimation;
  late final ReverseAnimation _outgoingAnimation;

  int _nextSlotId = 0;
  late int _currentSlotId;
  late Widget _currentChild;
  int? _outgoingSlotId;
  Widget? _outgoingChild;

  bool _activeReverse = false;
  late EcTransition _activeCurrentTransition;
  late AxisDirection _activeCurrentDirection;
  late EcTransition _activeOutgoingTransition;
  late AxisDirection _activeOutgoingDirection;
  double? _activeDistance;
  bool _updating = false;

  static bool _hasSameIdentity(
    EcTransitionSwitcher oldWidget,
    EcTransitionSwitcher newWidget,
  ) {
    if (oldWidget.transitionKey != null || newWidget.transitionKey != null) {
      return oldWidget.transitionKey == newWidget.transitionKey;
    }
    return oldWidget.child.runtimeType == newWidget.child.runtimeType &&
        oldWidget.child.key == newWidget.child.key;
  }

  @override
  void initState() {
    super.initState();
    _currentSlotId = ++_nextSlotId;
    _currentChild = widget.child;
    _activeReverse = false;
    _activeCurrentTransition = widget.transition;
    _activeCurrentDirection = widget.direction;
    _activeOutgoingTransition = widget.secondaryTransition ?? widget.transition;
    _activeOutgoingDirection = widget.oppositeSecondaryDirection
        ? flipAxisDirection(widget.direction)
        : widget.direction;
    _activeDistance = widget.distance;

    _controller = AnimationController(
      vsync: this,
      value: 1.0,
      duration: widget.duration,
    );
    _incomingAnimation = CurvedAnimation(
      parent: _controller,
      curve: widget.curve,
    );
    _outgoingAnimation = ReverseAnimation(_incomingAnimation);
    _controller.addStatusListener(_handleStatusChanged);
  }

  @override
  void didUpdateWidget(covariant EcTransitionSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_hasSameIdentity(oldWidget, widget)) {
      _currentChild = widget.child;
      if (_outgoingChild == null) {
        _activeCurrentTransition = widget.transition;
        _activeCurrentDirection = widget.direction;
        _activeDistance = widget.distance;
      }
      return;
    }

    _outgoingSlotId = _currentSlotId;
    _outgoingChild = _currentChild;
    _currentSlotId = ++_nextSlotId;
    _currentChild = widget.child;

    _activeReverse = widget.reverse;
    final effectiveSecondary = widget.secondaryTransition ?? widget.transition;
    final secondaryDirection = widget.oppositeSecondaryDirection
        ? flipAxisDirection(widget.direction)
        : widget.direction;
    if (_activeReverse) {
      _activeOutgoingTransition = widget.transition;
      _activeOutgoingDirection = widget.direction;
      _activeCurrentTransition = effectiveSecondary;
      _activeCurrentDirection = secondaryDirection;
    } else {
      _activeCurrentTransition = widget.transition;
      _activeCurrentDirection = widget.direction;
      _activeOutgoingTransition = effectiveSecondary;
      _activeOutgoingDirection = secondaryDirection;
    }
    _activeDistance = widget.distance;

    _controller.duration = _activeReverse
        ? (widget.reverseDuration ?? widget.duration)
        : widget.duration;
    _incomingAnimation
      ..curve = _activeReverse
          ? (widget.reverseCurve ?? widget.curve)
          : widget.curve
      ..reverseCurve = null;

    _updating = true;
    try {
      _controller.forward(from: 0.0);
    } finally {
      _updating = false;
    }
  }

  void _handleStatusChanged(AnimationStatus status) {
    if (!status.isCompleted) return;
    if (_outgoingChild != null) {
      if (_updating || !mounted) {
        _outgoingChild = null;
        _outgoingSlotId = null;
      } else {
        setState(() {
          _outgoingChild = null;
          _outgoingSlotId = null;
        });
      }
    }
    widget.onEnd?.call();
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatusChanged);
    _incomingAnimation.dispose();
    _controller.dispose();
    super.dispose();
  }

  Widget _buildSlot({
    required BuildContext context,
    required Key key,
    required bool interactive,
    required Animation<double> animation,
    required EcTransition transition,
    required AxisDirection direction,
    required Widget child,
  }) => KeyedSubtree(
    key: key,
    child: transition.build(
      context: context,
      animation: animation,
      direction: direction,
      distance: _activeDistance,
      child: IgnorePointer(ignoring: !interactive, child: child),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final currentSlot = _buildSlot(
      context: context,
      key: ValueKey<int>(_currentSlotId),
      interactive: true,
      animation: _incomingAnimation,
      transition: _activeCurrentTransition,
      direction: _activeCurrentDirection,
      child: _currentChild,
    );

    final outgoing = _outgoingChild;
    final outgoingSlotId = _outgoingSlotId;
    final children = <Widget>[
      if (outgoing != null && outgoingSlotId != null) ...[
        if (_activeReverse) ...[
          currentSlot,
          _buildSlot(
            context: context,
            key: ValueKey<int>(outgoingSlotId),
            interactive: false,
            animation: _outgoingAnimation,
            transition: _activeOutgoingTransition,
            direction: _activeOutgoingDirection,
            child: outgoing,
          ),
        ] else ...[
          _buildSlot(
            context: context,
            key: ValueKey<int>(outgoingSlotId),
            interactive: false,
            animation: _outgoingAnimation,
            transition: _activeOutgoingTransition,
            direction: _activeOutgoingDirection,
            child: outgoing,
          ),
          currentSlot,
        ],
      ] else
        currentSlot,
    ];

    return Stack(
      alignment: widget.alignment,
      fit: widget.fit,
      clipBehavior: widget.clipBehavior,
      children: children,
    );
  }
}
