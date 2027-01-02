// transform_3d_transitions.dart

part of '../ec_transition.dart';

final class _EcPerspectiveTransition extends EcTransition {
  const _EcPerspectiveTransition({
    this.scale = 1.0,
    this.angle = 15.0,
    this.perspective = 0.001,
    this.anchor,
    this.oppositeOrigin = false,
    this.rotationAxis,
    this.hideBack = false,
    this.translateFactor = 1.0,
    this.fadeStrength = 0.0,
  }) : assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final double scale;
  final double angle;
  final double perspective;
  final AlignmentGeometry? anchor;
  final bool oppositeOrigin;
  final Axis? rotationAxis;
  final bool hideBack;
  final double translateFactor;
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
    final fallback = oppositeOrigin ? -resolvedOrigin : resolvedOrigin;
    return _buildWidget(
      animation: animation,
      resolvedOrigin: resolvedOrigin,
      scale: scale,
      angle: angle,
      perspective: perspective,
      resolvedAnchor: _resolveAnchor(anchor, fallback, context),
      rotationAxis: rotationAxis,
      hideBack: hideBack,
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
    required double angle,
    required double perspective,
    required Alignment resolvedAnchor,
    required Axis? rotationAxis,
    required bool hideBack,
    required double translateFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final radPerUnit = angle * math.pi / 180.0;
    final hasMotion = _hasOriginMotion(resolvedOrigin);
    return _EcMatrixTransitionWidget(
      animation: animation,
      compositingEvaluator: (value) {
        final remaining = 1.0 - value;
        if (hideBack && (remaining * angle).abs() >= 90.0) return false;
        final currentScale = 1.0 - (1.0 - scale) * remaining;
        if (currentScale <= 0.0) return false;
        final alpha = ui.Color.getAlphaFromOpacity(
          _computeFadeOpacity(fadeStrength, remaining),
        );
        if (alpha == 0) return false;
        return remaining * radPerUnit != 0.0 ||
            currentScale != 1.0 ||
            (translateFactor != 0.0 && hasMotion) ||
            alpha < 255;
      },
      evaluator: (size, value) {
        final remaining = 1.0 - value;
        if (hideBack && (remaining * angle).abs() >= 90.0) {
          return const _MatrixFrame(hidden: true);
        }
        final currentScale = 1.0 - (1.0 - scale) * remaining;
        if (currentScale <= 0.0) return const _MatrixFrame(hidden: true);
        final radians = remaining * radPerUnit;
        final local = Matrix4.identity()..setEntry(3, 2, perspective);
        _applyPerspectiveRotation(local, resolvedOrigin, rotationAxis, radians);
        if (currentScale != 1.0) {
          local.scaleByDouble(currentScale, currentScale, 1.0, 1.0);
        }
        final offset = _computeTranslationOffset(
          size,
          resolvedOrigin,
          remaining,
          translateFactor,
          distance,
        );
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
      other is _EcPerspectiveTransition &&
          scale == other.scale &&
          angle == other.angle &&
          perspective == other.perspective &&
          anchor == other.anchor &&
          oppositeOrigin == other.oppositeOrigin &&
          rotationAxis == other.rotationAxis &&
          hideBack == other.hideBack &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    scale,
    angle,
    perspective,
    anchor,
    oppositeOrigin,
    rotationAxis,
    hideBack,
    translateFactor,
    fadeStrength,
  );
}

final class _EcRotateTransition extends EcTransition {
  const _EcRotateTransition({
    this.scale = 1.0,
    this.angle = 4.5,
    this.anchor,
    this.translateFactor = 1.0,
    this.fadeStrength = 0.0,
  }) : assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final double scale;
  final double angle;
  final AlignmentGeometry? anchor;
  final double translateFactor;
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
      angle: angle,
      resolvedAnchor: _resolveAnchor(
        anchor,
        _rotateDefaultAnchor(resolvedOrigin),
        context,
      ),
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
    required double angle,
    required Alignment resolvedAnchor,
    required double translateFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final radPerUnit = angle * math.pi / 180.0;
    final hasMotion = _hasOriginMotion(resolvedOrigin);
    final sign = _originSign(resolvedOrigin);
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
        return remaining * radPerUnit != 0.0 ||
            currentScale != 1.0 ||
            (translateFactor != 0.0 && hasMotion) ||
            alpha < 255;
      },
      evaluator: (size, value) {
        final remaining = 1.0 - value;
        final currentScale = 1.0 - (1.0 - scale) * remaining;
        if (currentScale <= 0.0) return const _MatrixFrame(hidden: true);
        final rotateZ = remaining * radPerUnit * sign;
        final local = Matrix4.identity()..rotateZ(rotateZ);
        if (currentScale != 1.0) {
          local.scaleByDouble(currentScale, currentScale, 1.0, 1.0);
        }
        final offset = _computeTranslationOffset(
          size,
          resolvedOrigin,
          remaining,
          translateFactor,
          distance,
        );
        return _MatrixFrame(
          matrix: _applyAnchorAndOffset(
            local,
            resolvedAnchor,
            size,
            offset: offset,
          ),
          opacity: _computeFadeOpacity(fadeStrength, remaining),
          filterQuality: rotateZ == 0.0 ? null : .low,
        );
      },
      child: child,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcRotateTransition &&
          scale == other.scale &&
          angle == other.angle &&
          anchor == other.anchor &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    scale,
    angle,
    anchor,
    translateFactor,
    fadeStrength,
  );
}
