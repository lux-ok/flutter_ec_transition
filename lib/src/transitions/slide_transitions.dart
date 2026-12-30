// slide_transitions.dart

part of '../ec_transition.dart';

final class _EcSlideTransition extends EcTransition {
  const _EcSlideTransition({
    this.translateFactor = 1.0,
    this.fadeStrength = 0.0,
  }) : assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final double translateFactor;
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
    translateFactor: translateFactor,
    fadeStrength: fadeStrength,
    distance: distance,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required AxisDirection direction,
    required double translateFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) => _EcMatrixTransitionWidget(
    animation: animation,
    compositingEvaluator: (value) {
      final remaining = 1.0 - value;
      final alpha = ui.Color.getAlphaFromOpacity(
        _computeFadeOpacity(fadeStrength, remaining),
      );
      if (alpha == 0) return false;
      return translateFactor != 0.0 || alpha < 255;
    },
    evaluator: (size, value) {
      final remaining = 1.0 - value;
      return _MatrixFrame(
        offset: _computeTranslationOffset(
          size,
          direction,
          remaining,
          translateFactor,
          distance,
        ),
        opacity: _computeFadeOpacity(fadeStrength, remaining),
      );
    },
    child: child,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcSlideTransition &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode => Object.hash(runtimeType, translateFactor, fadeStrength);
}

final class _EcFloatTransition extends EcTransition {
  const _EcFloatTransition({
    this.scale = 0.9,
    this.alignment,
    this.translateFactor,
    this.fadeStrength = 0.0,
  }) : assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final double scale;
  final AlignmentGeometry? alignment;
  final double? translateFactor;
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
    scale: scale,
    resolvedAlignment: _resolveAlignment(
      alignment,
      _edgeAlignment(direction),
      context,
    ),
    translateFactor: translateFactor,
    fadeStrength: fadeStrength,
    distance: distance,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required AxisDirection direction,
    required double scale,
    required Alignment resolvedAlignment,
    double? translateFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final effectiveTranslateFactor =
        translateFactor ?? (distance != null ? 1.0 : 0.0);
    return _EcMatrixTransitionWidget(
      animation: animation,
      compositingEvaluator: (value) {
        final remaining = 1.0 - value;
        final currentScale = 1.0 - (1.0 - scale) * remaining;
        if (currentScale <= 0.0) return false;
        final alpha = ui.Color.getAlphaFromOpacity(
          _computeFadeOpacity(fadeStrength, remaining),
        );
        if (alpha == 0) return false;
        return currentScale != 1.0 ||
            effectiveTranslateFactor != 0.0 ||
            alpha < 255;
      },
      evaluator: (size, value) {
        final remaining = 1.0 - value;
        final currentScale = 1.0 - (1.0 - scale) * remaining;
        final offset = _computeTranslationOffset(
          size,
          direction,
          remaining,
          effectiveTranslateFactor,
          distance,
        );
        if (currentScale == 1.0) {
          return _MatrixFrame(
            offset: offset,
            opacity: _computeFadeOpacity(fadeStrength, remaining),
          );
        }
        if (currentScale <= 0.0) {
          return const _MatrixFrame(hidden: true);
        }
        final local = Matrix4.identity()
          ..scaleByDouble(currentScale, currentScale, 1.0, 1.0);
        return _MatrixFrame(
          matrix: _applyAlignmentAndOffset(
            local,
            resolvedAlignment,
            size,
            offset: offset,
          ),
          opacity: _computeFadeOpacity(fadeStrength, remaining),
        );
      },
      child: child,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcFloatTransition &&
          scale == other.scale &&
          alignment == other.alignment &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode =>
      Object.hash(runtimeType, scale, alignment, translateFactor, fadeStrength);
}

final class _EcFadeTransition extends EcTransition {
  const _EcFadeTransition({this.minOpacity = 0.0})
    : assert(
        minOpacity >= 0.0 && minOpacity <= 1.0,
        'minOpacity must be between 0.0 and 1.0.',
      );

  final double minOpacity;

  @override
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AxisDirection direction,
    double? distance,
    required Widget child,
  }) =>
      _buildWidget(animation: animation, minOpacity: minOpacity, child: child);

  static Widget _buildWidget({
    required Animation<double> animation,
    required double minOpacity,
    required Widget child,
  }) => _EcOpacityTransitionWidget(
    animation: animation,
    minOpacity: minOpacity,
    child: child,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcFadeTransition && minOpacity == other.minOpacity;

  @override
  int get hashCode => Object.hash(runtimeType, minOpacity);
}

final class _EcStretchTransition extends EcTransition {
  const _EcStretchTransition({
    this.minScale = 0.0,
    this.alignment,
    this.translateFactor,
    this.fadeStrength = 0.0,
  }) : assert(minScale >= 0.0, 'minScale must be >= 0.0.'),
       assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final double minScale;
  final AlignmentGeometry? alignment;
  final double? translateFactor;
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
    minScale: minScale,
    resolvedAlignment: _resolveAlignment(
      alignment,
      _edgeAlignment(direction),
      context,
    ),
    translateFactor: translateFactor,
    fadeStrength: fadeStrength,
    distance: distance,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required AxisDirection direction,
    required double minScale,
    required Alignment resolvedAlignment,
    double? translateFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final isHorizontal = direction == .left || direction == .right;
    final effectiveTranslateFactor =
        translateFactor ?? (distance != null ? 1.0 : 0.0);
    return _EcMatrixTransitionWidget(
      animation: animation,
      compositingEvaluator: (value) {
        final remaining = 1.0 - value;
        final currentScale = 1.0 - (1.0 - minScale) * remaining;
        if (currentScale <= 0.0) return false;
        final alpha = ui.Color.getAlphaFromOpacity(
          _computeFadeOpacity(fadeStrength, remaining),
        );
        if (alpha == 0) return false;
        return currentScale != 1.0 ||
            effectiveTranslateFactor != 0.0 ||
            alpha < 255;
      },
      evaluator: (size, value) {
        final remaining = 1.0 - value;
        final currentScale = 1.0 - (1.0 - minScale) * remaining;
        if (currentScale <= 0.0) {
          return const _MatrixFrame(hidden: true);
        }
        final offset = _computeTranslationOffset(
          size,
          direction,
          remaining,
          effectiveTranslateFactor,
          distance,
        );
        final opacity = _computeFadeOpacity(fadeStrength, remaining);
        if (currentScale == 1.0) {
          return _MatrixFrame(offset: offset, opacity: opacity);
        }
        final local = Matrix4.identity()
          ..scaleByDouble(
            isHorizontal ? currentScale : 1.0,
            isHorizontal ? 1.0 : currentScale,
            1.0,
            1.0,
          );
        return _MatrixFrame(
          matrix: _applyAlignmentAndOffset(
            local,
            resolvedAlignment,
            size,
            offset: offset,
          ),
          opacity: opacity,
        );
      },
      child: child,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcStretchTransition &&
          minScale == other.minScale &&
          alignment == other.alignment &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    minScale,
    alignment,
    translateFactor,
    fadeStrength,
  );
}
