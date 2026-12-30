// reveal_transitions.dart

part of '../ec_transition.dart';

Rect _directionalWipeRect(Size size, AxisDirection direction, double t) {
  if (t <= 0.0 || size.isEmpty) return Rect.zero;
  return switch (direction) {
    .left => Rect.fromLTWH(0.0, 0.0, size.width * t, size.height),
    .right => Rect.fromLTWH(
      size.width * (1.0 - t),
      0.0,
      size.width * t,
      size.height,
    ),
    .up => Rect.fromLTWH(0.0, 0.0, size.width, size.height * t),
    .down => Rect.fromLTWH(
      0.0,
      size.height * (1.0 - t),
      size.width,
      size.height * t,
    ),
  };
}

final class _EcWipeTransition extends EcTransition {
  const _EcWipeTransition({this.parallaxFactor = 0.0, this.fadeStrength = 0.0})
    : assert(
        fadeStrength >= 0.0 && fadeStrength <= 1.0,
        'fadeStrength must be between 0.0 and 1.0.',
      );

  final double parallaxFactor;
  final double fadeStrength;

  @override
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AxisDirection direction,
    double? distance,
    required Widget child,
  }) => _buildWidget(
    animation: animation,
    direction: direction,
    parallaxFactor: parallaxFactor,
    fadeStrength: fadeStrength,
    distance: distance,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required AxisDirection direction,
    required double parallaxFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final hasParallax = parallaxFactor != 0.0;
    return _EcClipRectTransitionWidget(
      animation: animation,
      clipEvaluator: (size, t) => _directionalWipeRect(size, direction, t),
      offsetEvaluator: hasParallax
          ? (size, remaining) => _computeTranslationOffset(
              size,
              direction,
              remaining,
              parallaxFactor,
              distance,
            )
          : null,
      fadeStrength: fadeStrength,
      requireExactRest: hasParallax,
      child: child,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcWipeTransition &&
          parallaxFactor == other.parallaxFactor &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode => Object.hash(runtimeType, parallaxFactor, fadeStrength);
}

final class _EcCircularRevealTransition extends EcTransition {
  const _EcCircularRevealTransition({
    this.alignment,
    this.minRadius = 0.0,
    this.fadeStrength = 0.0,
  }) : assert(minRadius >= 0.0, 'minRadius must be >= 0.0.'),
       assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final AlignmentGeometry? alignment;
  final double minRadius;
  final double fadeStrength;

  @override
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AxisDirection direction,
    double? distance,
    required Widget child,
  }) => _buildWidget(
    animation: animation,
    resolvedAlignment: _resolveAlignment(
      alignment,
      _edgeAlignment(direction),
      context,
    ),
    minRadius: minRadius,
    fadeStrength: fadeStrength,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedAlignment,
    required double minRadius,
    required double fadeStrength,
    required Widget child,
  }) => _EcClipPathTransitionWidget(
    animation: animation,
    alignment: resolvedAlignment,
    minRadius: minRadius,
    fadeStrength: fadeStrength,
    child: child,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcCircularRevealTransition &&
          alignment == other.alignment &&
          minRadius == other.minRadius &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode =>
      Object.hash(runtimeType, alignment, minRadius, fadeStrength);
}

final class _EcPillRevealTransition extends EcTransition {
  const _EcPillRevealTransition({
    this.startRadius = 48.0,
    this.crossAxisScale = 0.4,
    this.alignment,
    this.fadeStrength = 0.0,
  }) : assert(startRadius >= 0.0, 'startRadius must be >= 0.0.'),
       assert(
         crossAxisScale >= 0.0 && crossAxisScale <= 1.0,
         'crossAxisScale must be between 0.0 and 1.0.',
       ),
       assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final double startRadius;
  final double crossAxisScale;
  final AlignmentGeometry? alignment;
  final double fadeStrength;

  @override
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AxisDirection direction,
    double? distance,
    required Widget child,
  }) => _buildWidget(
    animation: animation,
    direction: direction,
    startRadius: startRadius,
    crossAxisScale: crossAxisScale,
    resolvedAlignment: _resolveAlignment(
      alignment,
      _edgeAlignment(direction),
      context,
    ),
    fadeStrength: fadeStrength,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required AxisDirection direction,
    required double startRadius,
    required double crossAxisScale,
    required Alignment resolvedAlignment,
    required double fadeStrength,
    required Widget child,
  }) => _EcClipRRectTransitionWidget(
    animation: animation,
    direction: direction,
    startRadius: startRadius,
    crossAxisScale: crossAxisScale,
    alignment: resolvedAlignment,
    fadeStrength: fadeStrength,
    child: child,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcPillRevealTransition &&
          startRadius == other.startRadius &&
          crossAxisScale == other.crossAxisScale &&
          alignment == other.alignment &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    startRadius,
    crossAxisScale,
    alignment,
    fadeStrength,
  );
}

final class _EcCurtainTransition extends EcTransition {
  const _EcCurtainTransition({this.axis, this.fadeStrength = 0.0})
    : assert(
        fadeStrength >= 0.0 && fadeStrength <= 1.0,
        'fadeStrength must be between 0.0 and 1.0.',
      );

  final Axis? axis;
  final double fadeStrength;

  @override
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AxisDirection direction,
    double? distance,
    required Widget child,
  }) => _buildWidget(
    animation: animation,
    axis: axis ?? axisDirectionToAxis(direction),
    fadeStrength: fadeStrength,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required Axis axis,
    required double fadeStrength,
    required Widget child,
  }) => _EcClipRectTransitionWidget(
    animation: animation,
    clipEvaluator: (size, t) {
      if (t <= 0.0 || size.isEmpty) return Rect.zero;
      if (axis == .horizontal) {
        final w = size.width * t;
        return Rect.fromLTWH((size.width - w) * 0.5, 0.0, w, size.height);
      }
      final h = size.height * t;
      return Rect.fromLTWH(0.0, (size.height - h) * 0.5, size.width, h);
    },
    fadeStrength: fadeStrength,
    requireExactRest: false,
    child: child,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcCurtainTransition &&
          axis == other.axis &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode => Object.hash(runtimeType, axis, fadeStrength);
}
