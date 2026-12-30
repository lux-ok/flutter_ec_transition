// core_transitions.dart

part of '../ec_transition.dart';

final class _EcNoneTransition extends EcTransition {
  const _EcNoneTransition();

  @override
  bool get isNone => true;

  @override
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AxisDirection direction,
    double? distance,
    required Widget child,
  }) => child;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is _EcNoneTransition;

  @override
  int get hashCode => runtimeType.hashCode;
}

final class _EcCustomTransition extends EcTransition {
  const _EcCustomTransition(this.builder);

  final EcTransitionBuilder builder;

  @override
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AxisDirection direction,
    double? distance,
    required Widget child,
  }) => builder(context, animation, direction, distance, child);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcCustomTransition && identical(builder, other.builder);

  @override
  int get hashCode => Object.hash(runtimeType, builder);
}

final class _EcComposeTransition extends EcTransition {
  const _EcComposeTransition(this.transitions);

  final List<EcTransition> transitions;

  @override
  bool get isNone => transitions.every((t) => t.isNone);

  @override
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AxisDirection direction,
    double? distance,
    required Widget child,
  }) {
    var result = child;
    for (var i = transitions.length - 1; i >= 0; i--) {
      final transition = transitions[i];
      if (transition.isNone) continue;
      result = transition.build(
        context: context,
        animation: animation,
        direction: direction,
        distance: distance,
        child: result,
      );
    }
    return result;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcComposeTransition &&
          listEquals(transitions, other.transitions);

  @override
  int get hashCode => Object.hash(runtimeType, Object.hashAll(transitions));
}
