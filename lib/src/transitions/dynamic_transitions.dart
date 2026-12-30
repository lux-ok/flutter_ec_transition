// dynamic_transitions.dart

part of '../ec_transition.dart';

final class _EcBlurTransition extends EcTransition {
  const _EcBlurTransition({
    this.sigma = 12.0,
    this.scale = 1.0,
    this.translateFactor,
    this.fadeStrength = 1.0,
    this.tileMode = ui.TileMode.decal,
  }) : assert(sigma >= 0.0, 'sigma must be >= 0.0.'),
       assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final double sigma;
  final double scale;
  final double? translateFactor;
  final double fadeStrength;
  final ui.TileMode tileMode;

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
    sigma: sigma,
    scale: scale,
    translateFactor: translateFactor,
    fadeStrength: fadeStrength,
    distance: distance,
    tileMode: tileMode,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required AxisDirection direction,
    required double sigma,
    required double scale,
    double? translateFactor,
    required double fadeStrength,
    double? distance,
    required ui.TileMode tileMode,
    required Widget child,
  }) {
    final effectiveTranslateFactor =
        translateFactor ?? (distance != null ? 1.0 : 0.0);
    return _EcBlurTransitionWidget(
      animation: animation,
      direction: direction,
      sigma: sigma,
      scale: scale,
      translateFactor: effectiveTranslateFactor,
      distance: distance,
      fadeStrength: fadeStrength,
      tileMode: tileMode,
      child: child,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcBlurTransition &&
          sigma == other.sigma &&
          scale == other.scale &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength &&
          tileMode == other.tileMode;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    sigma,
    scale,
    translateFactor,
    fadeStrength,
    tileMode,
  );
}

final class _EcSkewTransition extends EcTransition {
  const _EcSkewTransition({
    this.skew = 0.25,
    this.translateFactor = 1.0,
    this.fadeStrength = 0.0,
  }) : assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final double skew;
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
    skew: skew,
    translateFactor: translateFactor,
    fadeStrength: fadeStrength,
    distance: distance,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required AxisDirection direction,
    required double skew,
    required double translateFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final isHorizontal = direction == .left || direction == .right;
    final sign = switch (direction) {
      .left || .up => -1.0,
      .right || .down => 1.0,
    };
    return _EcMatrixTransitionWidget(
      animation: animation,
      compositingEvaluator: (value) {
        final remaining = 1.0 - value;
        final alpha = ui.Color.getAlphaFromOpacity(
          _computeFadeOpacity(fadeStrength, remaining),
        );
        if (alpha == 0) return false;
        return skew != 0.0 || translateFactor != 0.0 || alpha < 255;
      },
      evaluator: (size, value) {
        final remaining = 1.0 - value;
        final clamped = remaining.clamp(0.0, 1.0);
        final shear = math.sin(clamped * math.pi) * skew * sign;
        final offset = _computeTranslationOffset(
          size,
          direction,
          remaining,
          translateFactor,
          distance,
        );
        final opacity = _computeFadeOpacity(fadeStrength, remaining);
        if (shear == 0.0) {
          return _MatrixFrame(offset: offset, opacity: opacity);
        }
        final local = isHorizontal
            ? Matrix4.skewX(shear)
            : Matrix4.skewY(shear);
        return _MatrixFrame(
          matrix: _applyAlignmentAndOffset(
            local,
            Alignment.center,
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
      other is _EcSkewTransition &&
          skew == other.skew &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode =>
      Object.hash(runtimeType, skew, translateFactor, fadeStrength);
}

final class _EcArcTransition extends EcTransition {
  const _EcArcTransition({
    this.arcOffset = 48.0,
    this.translateFactor = 1.0,
    this.angle = 0.0,
    this.fadeStrength = 0.0,
  }) : assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final double arcOffset;
  final double translateFactor;
  final double angle;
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
    arcOffset: arcOffset,
    translateFactor: translateFactor,
    angle: angle,
    fadeStrength: fadeStrength,
    distance: distance,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required AxisDirection direction,
    required double arcOffset,
    required double translateFactor,
    required double angle,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final isHorizontal = direction == .left || direction == .right;
    final radPerUnit = angle * math.pi / 180.0;
    final sign = switch (direction) {
      .left || .up => -1.0,
      .right || .down => 1.0,
    };
    return _EcMatrixTransitionWidget(
      animation: animation,
      compositingEvaluator: (value) {
        final remaining = 1.0 - value;
        final alpha = ui.Color.getAlphaFromOpacity(
          _computeFadeOpacity(fadeStrength, remaining),
        );
        if (alpha == 0) return false;
        return arcOffset != 0.0 ||
            angle != 0.0 ||
            translateFactor != 0.0 ||
            alpha < 255;
      },
      evaluator: (size, value) {
        final remaining = 1.0 - value;
        final clamped = remaining.clamp(0.0, 1.0);
        final arcDelta = math.sin(clamped * math.pi) * arcOffset;
        final baseOffset = _computeTranslationOffset(
          size,
          direction,
          remaining,
          translateFactor,
          distance,
        );
        final totalOffset = isHorizontal
            ? Offset(baseOffset.dx, baseOffset.dy - arcDelta)
            : Offset(baseOffset.dx + arcDelta, baseOffset.dy);
        final opacity = _computeFadeOpacity(fadeStrength, remaining);
        final rotateZ = remaining * radPerUnit * sign;
        if (rotateZ == 0.0) {
          return _MatrixFrame(offset: totalOffset, opacity: opacity);
        }
        final local = Matrix4.identity()..rotateZ(rotateZ);
        return _MatrixFrame(
          matrix: _applyAlignmentAndOffset(
            local,
            Alignment.center,
            size,
            offset: totalOffset,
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
      other is _EcArcTransition &&
          arcOffset == other.arcOffset &&
          translateFactor == other.translateFactor &&
          angle == other.angle &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode =>
      Object.hash(runtimeType, arcOffset, translateFactor, angle, fadeStrength);
}
