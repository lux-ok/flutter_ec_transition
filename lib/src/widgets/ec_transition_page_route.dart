// ec_transition_page_route.dart

import 'package:flutter/widgets.dart';

import '../ec_transition.dart';

/// A pure-`widgets` [PageRoute] whose push/pop and secondary (covered-page)
/// transitions are driven by [EcTransition].
///
/// Caches internal [CurvedAnimation] instances per parent animation and
/// disposes them automatically when the route is disposed.
class EcTransitionPageRoute<T> extends PageRoute<T> {
  /// Creates a page route using [transition] for entering/exiting and an
  /// optional [secondaryTransition] for when another route is pushed on top.
  EcTransitionPageRoute({
    required this.builder,
    this.transition = const EcTransition.slide(),
    this.secondaryTransition = const EcTransition.none(),
    this.direction = .right,
    this.oppositeSecondaryDirection = true,
    this.distance,
    this.curve = Curves.easeOutCubic,
    this.reverseCurve,
    this.transitionDuration = const Duration(milliseconds: 300),
    this._reverseTransitionDuration,
    this.opaque = true,
    this.barrierDismissible = false,
    this.barrierColor,
    this.barrierLabel,
    this.maintainState = true,
    super.settings,
    super.requestFocus,
    super.fullscreenDialog,
    super.allowSnapshotting,
  });

  /// Builds the primary content of the route.
  final WidgetBuilder builder;

  /// Primary transition applied to this route as it enters and exits.
  final EcTransition transition;

  /// Secondary transition applied to this route when another route is pushed
  /// over it. Defaults to [EcTransition.none].
  final EcTransition secondaryTransition;

  /// Direction for [transition]. Defaults to [AxisDirection.right].
  final AxisDirection direction;

  /// When `true`, [secondaryTransition] uses `flipAxisDirection(direction)`.
  /// Defaults to `true`.
  final bool oppositeSecondaryDirection;

  /// Optional fixed pixel distance passed to [transition] and
  /// [secondaryTransition].
  final double? distance;

  /// Curve applied during forward push animation. Defaults to
  /// [Curves.easeOutCubic].
  final Curve curve;

  /// Curve applied during reverse pop animation.
  final Curve? reverseCurve;

  final Duration? _reverseTransitionDuration;

  @override
  final Duration transitionDuration;

  @override
  Duration get reverseTransitionDuration =>
      _reverseTransitionDuration ?? transitionDuration;

  @override
  final bool opaque;

  @override
  final bool barrierDismissible;

  @override
  final Color? barrierColor;

  @override
  final String? barrierLabel;

  @override
  final bool maintainState;

  CurvedAnimation? _curvedPrimary;
  CurvedAnimation? _curvedSecondary;
  ReverseAnimation? _reversedSecondary;

  Animation<double> _ensurePrimary(Animation<double> animation) {
    final existing = _curvedPrimary;
    if (existing != null && identical(existing.parent, animation)) {
      return existing;
    }
    existing?.dispose();
    final created = CurvedAnimation(
      parent: animation,
      curve: curve,
      reverseCurve: reverseCurve,
    );
    _curvedPrimary = created;
    return created;
  }

  Animation<double> _ensureSecondary(Animation<double> secondaryAnimation) {
    final existing = _curvedSecondary;
    if (existing != null && identical(existing.parent, secondaryAnimation)) {
      return _reversedSecondary!;
    }
    existing?.dispose();
    final created = CurvedAnimation(
      parent: secondaryAnimation,
      curve: curve,
      reverseCurve: reverseCurve,
    );
    _curvedSecondary = created;
    final reversed = ReverseAnimation(created);
    _reversedSecondary = reversed;
    return reversed;
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => builder(context);

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    var result = transition.build(
      context: context,
      animation: _ensurePrimary(animation),
      direction: direction,
      distance: distance,
      child: child,
    );

    if (!secondaryTransition.isNone) {
      result = secondaryTransition.build(
        context: context,
        animation: _ensureSecondary(secondaryAnimation),
        direction: oppositeSecondaryDirection
            ? flipAxisDirection(direction)
            : direction,
        distance: distance,
        child: result,
      );
    }

    return result;
  }

  @override
  void dispose() {
    _curvedPrimary?.dispose();
    _curvedPrimary = null;
    _curvedSecondary?.dispose();
    _curvedSecondary = null;
    _reversedSecondary = null;
    super.dispose();
  }
}
