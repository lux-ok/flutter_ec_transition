// transform_3d_transitions.dart

part of '../ec_transition.dart';

final class _EcPerspectiveTransition extends EcTransition {
  const _EcPerspectiveTransition({
    this.scale = 1.0,
    this.angle = 15.0,
    this.perspective = 0.001,
    this.alignment,
    this.oppositeEdge = false,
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
  final AlignmentGeometry? alignment;
  final bool oppositeEdge;
  final Axis? rotationAxis;
  final bool hideBack;
  final double translateFactor;
  final double fadeStrength;

  @override
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AxisDirection direction,
    double? distance,
    required Widget child,
  }) {
    final fallback = oppositeEdge
        ? _oppositeEdgeAlignment(direction)
        : _edgeAlignment(direction);
    return _buildWidget(
      animation: animation,
      direction: direction,
      scale: scale,
      angle: angle,
      perspective: perspective,
      resolvedAlignment: _resolveAlignment(alignment, fallback, context),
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
    required AxisDirection direction,
    required double scale,
    required double angle,
    required double perspective,
    required Alignment resolvedAlignment,
    required Axis? rotationAxis,
    required bool hideBack,
    required double translateFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final radPerUnit = angle * math.pi / 180.0;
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
            translateFactor != 0.0 ||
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
        switch (rotationAxis) {
          case null:
            switch (direction) {
              case .left:
                local.rotateY(-radians);
              case .right:
                local.rotateY(radians);
              case .up:
                local.rotateX(radians);
              case .down:
                local.rotateX(-radians);
            }
          case .horizontal:
            local.rotateX(direction == .up ? radians : -radians);
          case .vertical:
            local.rotateY(direction == .left ? -radians : radians);
        }
        if (currentScale != 1.0) {
          local.scaleByDouble(currentScale, currentScale, 1.0, 1.0);
        }
        final offset = _computeTranslationOffset(
          size,
          direction,
          remaining,
          translateFactor,
          distance,
        );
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
      other is _EcPerspectiveTransition &&
          scale == other.scale &&
          angle == other.angle &&
          perspective == other.perspective &&
          alignment == other.alignment &&
          oppositeEdge == other.oppositeEdge &&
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
    alignment,
    oppositeEdge,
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
    this.alignment,
    this.translateFactor = 1.0,
    this.fadeStrength = 0.0,
  }) : assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       );

  final double scale;
  final double angle;
  final AlignmentGeometry? alignment;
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
    scale: scale,
    angle: angle,
    resolvedAlignment: _resolveAlignment(
      alignment,
      _rotateCornerAlignment(direction),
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
    required double angle,
    required Alignment resolvedAlignment,
    required double translateFactor,
    required double fadeStrength,
    double? distance,
    required Widget child,
  }) {
    final radPerUnit = angle * math.pi / 180.0;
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
            translateFactor != 0.0 ||
            alpha < 255;
      },
      evaluator: (size, value) {
        final remaining = 1.0 - value;
        final currentScale = 1.0 - (1.0 - scale) * remaining;
        if (currentScale <= 0.0) return const _MatrixFrame(hidden: true);
        final radians = remaining * radPerUnit;
        final rotateZ = switch (direction) {
          .left || .up => -radians,
          .right || .down => radians,
        };
        final local = Matrix4.identity()..rotateZ(rotateZ);
        if (currentScale != 1.0) {
          local.scaleByDouble(currentScale, currentScale, 1.0, 1.0);
        }
        final offset = _computeTranslationOffset(
          size,
          direction,
          remaining,
          translateFactor,
          distance,
        );
        return _MatrixFrame(
          matrix: _applyAlignmentAndOffset(
            local,
            resolvedAlignment,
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
          alignment == other.alignment &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    scale,
    angle,
    alignment,
    translateFactor,
    fadeStrength,
  );
}
