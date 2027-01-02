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
    required AlignmentGeometry origin,
    double? distance,
    required Widget child,
  }) => _buildWidget(
    animation: animation,
    resolvedOrigin: _resolveOrigin(origin, context),
    translateFactor: translateFactor,
    fadeStrength: fadeStrength,
    distance: distance,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedOrigin,
    required double translateFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final hasMotion = _hasOriginMotion(resolvedOrigin);
    return _EcMatrixTransitionWidget(
      animation: animation,
      compositingEvaluator: (value) {
        final remaining = 1.0 - value;
        final alpha = ui.Color.getAlphaFromOpacity(
          _computeFadeOpacity(fadeStrength, remaining),
        );
        if (alpha == 0) return false;
        return (translateFactor != 0.0 && hasMotion) || alpha < 255;
      },
      evaluator: (size, value) {
        final remaining = 1.0 - value;
        return _MatrixFrame(
          offset: _computeTranslationOffset(
            size,
            resolvedOrigin,
            remaining,
            translateFactor,
            distance,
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
      other is _EcSlideTransition &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode => Object.hash(runtimeType, translateFactor, fadeStrength);
}

final class _EcFloatTransition extends EcTransition {
  const _EcFloatTransition({
    this.scale = 0.9,
    this.anchor,
    this.translateFactor,
    this.fadeStrength = 0.0,
  }) : assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final double scale;
  final AlignmentGeometry? anchor;
  final double? translateFactor;
  final double fadeStrength;

  @override
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AlignmentGeometry origin,
    double? distance,
    required Widget child,
  }) {
    final resolvedOrigin = _resolveOrigin(origin, context);
    return _buildWidget(
      animation: animation,
      resolvedOrigin: resolvedOrigin,
      scale: scale,
      resolvedAnchor: _resolveAnchor(anchor, resolvedOrigin, context),
      translateFactor: translateFactor,
      fadeStrength: fadeStrength,
      distance: distance,
      child: child,
    );
  }

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedOrigin,
    required double scale,
    required Alignment resolvedAnchor,
    double? translateFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final effectiveTranslateFactor =
        translateFactor ?? (distance != null ? 1.0 : 0.0);
    final hasMotion = _hasOriginMotion(resolvedOrigin);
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
            (effectiveTranslateFactor != 0.0 && hasMotion) ||
            alpha < 255;
      },
      evaluator: (size, value) {
        final remaining = 1.0 - value;
        final currentScale = 1.0 - (1.0 - scale) * remaining;
        final offset = _computeTranslationOffset(
          size,
          resolvedOrigin,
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
          matrix: _applyAnchorAndOffset(
            local,
            resolvedAnchor,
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
          anchor == other.anchor &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode =>
      Object.hash(runtimeType, scale, anchor, translateFactor, fadeStrength);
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
    required AlignmentGeometry origin,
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
    this.anchor,
    this.translateFactor,
    this.fadeStrength = 0.0,
  }) : assert(minScale >= 0.0, 'minScale must be >= 0.0.'),
       assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final double minScale;
  final AlignmentGeometry? anchor;
  final double? translateFactor;
  final double fadeStrength;

  @override
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AlignmentGeometry origin,
    double? distance,
    required Widget child,
  }) {
    final resolvedOrigin = _resolveOrigin(origin, context);
    return _buildWidget(
      animation: animation,
      resolvedOrigin: resolvedOrigin,
      minScale: minScale,
      resolvedAnchor: _resolveAnchor(anchor, resolvedOrigin, context),
      translateFactor: translateFactor,
      fadeStrength: fadeStrength,
      distance: distance,
      child: child,
    );
  }

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedOrigin,
    required double minScale,
    required Alignment resolvedAnchor,
    double? translateFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final hasX = resolvedOrigin.x.abs() >= 1e-6;
    final hasY = resolvedOrigin.y.abs() >= 1e-6;
    final scaleXAxis = !(!hasX && hasY);
    final scaleYAxis = !(hasX && !hasY);
    final hasMotion = hasX || hasY;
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
            (effectiveTranslateFactor != 0.0 && hasMotion) ||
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
          resolvedOrigin,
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
            scaleXAxis ? currentScale : 1.0,
            scaleYAxis ? currentScale : 1.0,
            1.0,
            1.0,
          );
        return _MatrixFrame(
          matrix: _applyAnchorAndOffset(
            local,
            resolvedAnchor,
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
          anchor == other.anchor &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode =>
      Object.hash(runtimeType, minScale, anchor, translateFactor, fadeStrength);
}
