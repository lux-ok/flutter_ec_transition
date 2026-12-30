// ec_transition_page.dart

import 'package:flutter/widgets.dart';

import '../ec_transition.dart';
import 'ec_transition_page_route.dart';

/// A pure-`widgets` [Page] that creates an [EcTransitionPageRoute] for
/// declarative Navigator 2.0 APIs such as `Navigator.pages` and `go_router`'s
/// `GoRoute.pageBuilder`.
///
/// ### `go_router` usage
/// ```dart
/// GoRoute(
///   path: '/detail',
///   pageBuilder: (context, state) => EcTransitionPage<void>(
///     key: state.pageKey,
///     transition: const EcTransition.slide(),
///     secondaryTransition: const EcTransition.slide(translateFactor: 0.3),
///     child: const DetailPage(),
///   ),
/// )
/// ```
class EcTransitionPage<T> extends Page<T> {
  /// Creates a page whose route uses [transition] for entering/exiting and an
  /// optional [secondaryTransition] when covered by another route.
  const EcTransitionPage({
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    super.canPop,
    super.onPopInvoked,
    required this.child,
    this.transition = const EcTransition.slide(),
    this.secondaryTransition = const EcTransition.none(),
    this.direction = .right,
    this.oppositeSecondaryDirection = true,
    this.distance,
    this.curve = Curves.easeOutCubic,
    this.reverseCurve,
    this.transitionDuration = const Duration(milliseconds: 300),
    this.reverseTransitionDuration,
    this.opaque = true,
    this.barrierDismissible = false,
    this.barrierColor,
    this.barrierLabel,
    this.maintainState = true,
    this.requestFocus,
    this.fullscreenDialog = false,
    this.allowSnapshotting = true,
  });

  /// Primary content widget displayed by the created route.
  final Widget child;

  /// Primary transition applied as this page enters and exits.
  final EcTransition transition;

  /// Secondary transition applied when another route is pushed on top.
  final EcTransition secondaryTransition;

  /// Directional axis for [transition]. Defaults to [AxisDirection.right].
  final AxisDirection direction;

  /// When `true`, [secondaryTransition] uses `flipAxisDirection(direction)`.
  final bool oppositeSecondaryDirection;

  /// Optional fixed pixel distance passed to [transition] and
  /// [secondaryTransition].
  final double? distance;

  /// Forward push curve. Defaults to [Curves.easeOutCubic].
  final Curve curve;

  /// Reverse pop curve.
  final Curve? reverseCurve;

  /// Forward push duration. Defaults to 300ms.
  final Duration transitionDuration;

  /// Reverse pop duration. Defaults to [transitionDuration] when `null`.
  final Duration? reverseTransitionDuration;

  /// Whether this route obscures previous routes when completely visible.
  final bool opaque;

  /// Whether tapping the barrier dismisses the route.
  final bool barrierDismissible;

  /// Optional modal barrier color.
  final Color? barrierColor;

  /// Optional semantic label for the modal barrier.
  final String? barrierLabel;

  /// Whether this route remains built while inactive behind another route.
  final bool maintainState;

  /// Whether this route requests focus when pushed.
  final bool? requestFocus;

  /// Whether this page route represents a fullscreen dialog.
  final bool fullscreenDialog;

  /// Whether snapshot-based route transitions are permitted.
  final bool allowSnapshotting;

  @override
  Route<T> createRoute(BuildContext context) => EcTransitionPageRoute<T>(
    settings: this,
    builder: (_) => child,
    transition: transition,
    secondaryTransition: secondaryTransition,
    direction: direction,
    oppositeSecondaryDirection: oppositeSecondaryDirection,
    distance: distance,
    curve: curve,
    reverseCurve: reverseCurve,
    transitionDuration: transitionDuration,
    reverseTransitionDuration: reverseTransitionDuration,
    opaque: opaque,
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor,
    barrierLabel: barrierLabel,
    maintainState: maintainState,
    requestFocus: requestFocus,
    fullscreenDialog: fullscreenDialog,
    allowSnapshotting: allowSnapshotting,
  );
}
