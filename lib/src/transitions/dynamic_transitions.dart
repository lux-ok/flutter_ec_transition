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
    required AlignmentGeometry origin,
    double? distance,
    required Widget child,
  }) => _buildWidget(
    animation: animation,
    resolvedOrigin: _resolveOrigin(origin, context),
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
    required Alignment resolvedOrigin,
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
      origin: resolvedOrigin,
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
    required AlignmentGeometry origin,
    double? distance,
    required Widget child,
  }) => _buildWidget(
    animation: animation,
    resolvedOrigin: _resolveOrigin(origin, context),
    skew: skew,
    translateFactor: translateFactor,
    fadeStrength: fadeStrength,
    distance: distance,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedOrigin,
    required double skew,
    required double translateFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final mag = math.sqrt(
      resolvedOrigin.x * resolvedOrigin.x + resolvedOrigin.y * resolvedOrigin.y,
    );
    final hasMotion = mag >= 1e-6;
    final ux = hasMotion ? resolvedOrigin.x / mag : 1.0;
    final uy = hasMotion ? resolvedOrigin.y / mag : 0.0;
    final hasX = ux.abs() >= 1e-6;
    final hasY = uy.abs() >= 1e-6;
    return _EcMatrixTransitionWidget(
      animation: animation,
      compositingEvaluator: (value) {
        final remaining = 1.0 - value;
        final alpha = ui.Color.getAlphaFromOpacity(
          _computeFadeOpacity(fadeStrength, remaining),
        );
        if (alpha == 0) return false;
        return skew != 0.0 ||
            (translateFactor != 0.0 && hasMotion) ||
            alpha < 255;
      },
      evaluator: (size, value) {
        final remaining = 1.0 - value;
        final clamped = remaining.clamp(0.0, 1.0);
        final baseShear = math.sin(clamped * math.pi) * skew;
        final shearX = baseShear * ux;
        final shearY = baseShear * uy;
        final offset = _computeTranslationOffset(
          size,
          resolvedOrigin,
          remaining,
          translateFactor,
          distance,
        );
        final opacity = _computeFadeOpacity(fadeStrength, remaining);
        if (shearX == 0.0 && shearY == 0.0) {
          return _MatrixFrame(offset: offset, opacity: opacity);
        }
        final local = hasX && !hasY
            ? Matrix4.skewX(shearX)
            : (!hasX && hasY
                  ? Matrix4.skewY(shearY)
                  : Matrix4.skew(shearX, shearY));
        return _MatrixFrame(
          matrix: _applyAnchorAndOffset(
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
    required AlignmentGeometry origin,
    double? distance,
    required Widget child,
  }) => _buildWidget(
    animation: animation,
    resolvedOrigin: _resolveOrigin(origin, context),
    arcOffset: arcOffset,
    translateFactor: translateFactor,
    angle: angle,
    fadeStrength: fadeStrength,
    distance: distance,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedOrigin,
    required double arcOffset,
    required double translateFactor,
    required double angle,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final ox = resolvedOrigin.x;
    final oy = resolvedOrigin.y;
    final mag = math.sqrt(ox * ox + oy * oy);
    final hasMotion = mag >= 1e-6;
    final hasX = ox.abs() >= 1e-6;
    final hasY = oy.abs() >= 1e-6;
    final double px;
    final double py;
    if (!hasMotion || (hasX && !hasY)) {
      px = 0.0;
      py = -1.0;
    } else if (!hasX && hasY) {
      px = 1.0;
      py = 0.0;
    } else {
      final ux = ox / mag;
      final uy = oy / mag;
      // Pick the perpendicular normal with py < 0 so diagonal arcs always bow upward.
      if (ox > 0.0) {
        px = uy;
        py = -ux;
      } else {
        px = -uy;
        py = ux;
      }
    }
    final radPerUnit = angle * math.pi / 180.0;
    final sign = _originSign(resolvedOrigin);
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
            (translateFactor != 0.0 && hasMotion) ||
            alpha < 255;
      },
      evaluator: (size, value) {
        final remaining = 1.0 - value;
        final clamped = remaining.clamp(0.0, 1.0);
        final arcDelta = math.sin(clamped * math.pi) * arcOffset;
        final baseOffset = _computeTranslationOffset(
          size,
          resolvedOrigin,
          remaining,
          translateFactor,
          distance,
        );
        final totalOffset = Offset(
          baseOffset.dx + px * arcDelta,
          baseOffset.dy + py * arcDelta,
        );
        final opacity = _computeFadeOpacity(fadeStrength, remaining);
        final rotateZ = remaining * radPerUnit * sign;
        if (rotateZ == 0.0) {
          return _MatrixFrame(offset: totalOffset, opacity: opacity);
        }
        final local = Matrix4.identity()..rotateZ(rotateZ);
        return _MatrixFrame(
          matrix: _applyAnchorAndOffset(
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
