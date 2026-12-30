// reveal_transitions.dart

part of '../ec_transition.dart';

Rect _directionalWipeRect(
  Size size,
  AxisDirection direction,
  double t,
  double clipOverflow,
) {
  if (t <= 0.0 || size.isEmpty) return Rect.zero;
  final left = -clipOverflow;
  final top = -clipOverflow;
  final w = size.width + 2.0 * clipOverflow;
  final h = size.height + 2.0 * clipOverflow;
  return switch (direction) {
    .left => Rect.fromLTWH(left, top, w * t, h),
    .right => Rect.fromLTWH(left + w * (1.0 - t), top, w * t, h),
    .up => Rect.fromLTWH(left, top, w, h * t),
    .down => Rect.fromLTWH(left, top + h * (1.0 - t), w, h * t),
  };
}

final class _EcWipeTransition extends EcTransition {
  const _EcWipeTransition({
    this.parallaxFactor = 0.0,
    this.fadeStrength = 0.0,
    this.clipOverflow = 0.0,
  }) : assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       ),
       assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');

  final double parallaxFactor;
  final double fadeStrength;
  final double clipOverflow;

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
    clipOverflow: clipOverflow,
    distance: distance,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required AxisDirection direction,
    required double parallaxFactor,
    required double fadeStrength,
    required double clipOverflow,
    double? distance,
    required Widget child,
  }) {
    final hasParallax = parallaxFactor != 0.0;
    return _EcClipRectTransitionWidget(
      animation: animation,
      clipEvaluator: (size, t) =>
          _directionalWipeRect(size, direction, t, clipOverflow),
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
          fadeStrength == other.fadeStrength &&
          clipOverflow == other.clipOverflow;

  @override
  int get hashCode =>
      Object.hash(runtimeType, parallaxFactor, fadeStrength, clipOverflow);
}

final class _EcCircularRevealTransition extends EcTransition {
  const _EcCircularRevealTransition({
    this.alignment,
    this.minRadius = 0.0,
    this.fadeStrength = 0.0,
    this.clipOverflow = 0.0,
  }) : assert(minRadius >= 0.0, 'minRadius must be >= 0.0.'),
       assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       ),
       assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');

  final AlignmentGeometry? alignment;
  final double minRadius;
  final double fadeStrength;
  final double clipOverflow;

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
    clipOverflow: clipOverflow,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedAlignment,
    required double minRadius,
    required double fadeStrength,
    required double clipOverflow,
    required Widget child,
  }) => _EcClipPathTransitionWidget(
    animation: animation,
    alignment: resolvedAlignment,
    minRadius: minRadius,
    fadeStrength: fadeStrength,
    clipOverflow: clipOverflow,
    child: child,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcCircularRevealTransition &&
          alignment == other.alignment &&
          minRadius == other.minRadius &&
          fadeStrength == other.fadeStrength &&
          clipOverflow == other.clipOverflow;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    alignment,
    minRadius,
    fadeStrength,
    clipOverflow,
  );
}

final class _EcPillRevealTransition extends EcTransition {
  const _EcPillRevealTransition({
    this.startRadius = 48.0,
    this.endRadius = 0.0,
    this.crossAxisScale = 0.4,
    this.alignment,
    this.fadeStrength = 0.0,
    this.clipOverflow = 0.0,
  }) : assert(startRadius >= 0.0, 'startRadius must be >= 0.0.'),
       assert(endRadius >= 0.0, 'endRadius must be >= 0.0.'),
       assert(
         crossAxisScale >= 0.0 && crossAxisScale <= 1.0,
         'crossAxisScale must be between 0.0 and 1.0.',
       ),
       assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       ),
       assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');

  final double startRadius;
  final double endRadius;
  final double crossAxisScale;
  final AlignmentGeometry? alignment;
  final double fadeStrength;
  final double clipOverflow;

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
    endRadius: endRadius,
    crossAxisScale: crossAxisScale,
    resolvedAlignment: _resolveAlignment(
      alignment,
      _edgeAlignment(direction),
      context,
    ),
    fadeStrength: fadeStrength,
    clipOverflow: clipOverflow,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required AxisDirection direction,
    required double startRadius,
    required double endRadius,
    required double crossAxisScale,
    required Alignment resolvedAlignment,
    required double fadeStrength,
    required double clipOverflow,
    required Widget child,
  }) => _EcClipRRectTransitionWidget(
    animation: animation,
    direction: direction,
    startRadius: startRadius,
    endRadius: endRadius,
    crossAxisScale: crossAxisScale,
    alignment: resolvedAlignment,
    fadeStrength: fadeStrength,
    clipOverflow: clipOverflow,
    child: child,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcPillRevealTransition &&
          startRadius == other.startRadius &&
          endRadius == other.endRadius &&
          crossAxisScale == other.crossAxisScale &&
          alignment == other.alignment &&
          fadeStrength == other.fadeStrength &&
          clipOverflow == other.clipOverflow;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    startRadius,
    endRadius,
    crossAxisScale,
    alignment,
    fadeStrength,
    clipOverflow,
  );
}

final class _EcCurtainTransition extends EcTransition {
  const _EcCurtainTransition({
    this.axis,
    this.fadeStrength = 0.0,
    this.clipOverflow = 0.0,
  }) : assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       ),
       assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');

  final Axis? axis;
  final double fadeStrength;
  final double clipOverflow;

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
    clipOverflow: clipOverflow,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required Axis axis,
    required double fadeStrength,
    required double clipOverflow,
    required Widget child,
  }) => _EcClipRectTransitionWidget(
    animation: animation,
    clipEvaluator: (size, t) {
      if (t <= 0.0 || size.isEmpty) return Rect.zero;
      final totalW = size.width + 2.0 * clipOverflow;
      final totalH = size.height + 2.0 * clipOverflow;
      if (axis == .horizontal) {
        final w = totalW * t;
        return Rect.fromLTWH((size.width - w) * 0.5, -clipOverflow, w, totalH);
      }
      final h = totalH * t;
      return Rect.fromLTWH(-clipOverflow, (size.height - h) * 0.5, totalW, h);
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
          fadeStrength == other.fadeStrength &&
          clipOverflow == other.clipOverflow;

  @override
  int get hashCode =>
      Object.hash(runtimeType, axis, fadeStrength, clipOverflow);
}
