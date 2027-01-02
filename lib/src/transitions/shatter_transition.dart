// shatter_transition.dart

part of '../ec_transition.dart';

final class _EcShatterTransition extends EcTransition {
  const _EcShatterTransition({
    this.shape = EcShatterShape.square,
    this.tileSize = 40.0,
    this.scatter = 120.0,
    this.minScale = 0.2,
    this.maxScale = 1.35,
    this.rotation = 45.0,
    this.stagger = 0.45,
    this.translateFactor = 0.6,
    this.fadeStrength = 1.0,
    this.clipOverflow = 24.0,
    this.scrimColor,
    this.seed = 0,
  }) : assert(tileSize > 0.0, 'tileSize must be > 0.0.'),
       assert(scatter >= 0.0, 'scatter must be >= 0.0.'),
       assert(minScale >= 0.0, 'minScale must be >= 0.0.'),
       assert(maxScale >= minScale, 'maxScale must be >= minScale.'),
       assert(
         stagger >= 0.0 && stagger <= 0.85,
         'stagger must be between 0.0 and 0.85.',
       ),
       assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       ),
       assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');

  final EcShatterShape shape;
  final double tileSize;
  final double scatter;
  final double minScale;
  final double maxScale;
  final double rotation;
  final double stagger;
  final double translateFactor;
  final double fadeStrength;
  final double clipOverflow;
  final Color? scrimColor;
  final int seed;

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
    shape: shape,
    tileSize: tileSize,
    scatter: scatter,
    minScale: minScale,
    maxScale: maxScale,
    rotation: rotation,
    stagger: stagger,
    translateFactor: translateFactor,
    fadeStrength: fadeStrength,
    clipOverflow: clipOverflow,
    scrimColor: scrimColor,
    seed: seed,
    distance: distance,
    devicePixelRatio: View.maybeOf(context)?.devicePixelRatio ?? 1.0,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedOrigin,
    required EcShatterShape shape,
    required double tileSize,
    required double scatter,
    required double minScale,
    required double maxScale,
    required double rotation,
    required double stagger,
    required double translateFactor,
    required double fadeStrength,
    required double clipOverflow,
    required Color? scrimColor,
    required int seed,
    double? distance,
    required double devicePixelRatio,
    required Widget child,
  }) => _EcShatterTransitionWidget(
    animation: animation,
    origin: resolvedOrigin,
    shape: shape,
    tileSize: tileSize,
    scatter: scatter,
    minScale: minScale,
    maxScale: maxScale,
    rotation: rotation,
    stagger: stagger,
    translateFactor: translateFactor,
    fadeStrength: fadeStrength,
    clipOverflow: clipOverflow,
    scrimColor: scrimColor,
    seed: seed,
    distance: distance,
    devicePixelRatio: devicePixelRatio,
    child: child,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcShatterTransition &&
          shape == other.shape &&
          tileSize == other.tileSize &&
          scatter == other.scatter &&
          minScale == other.minScale &&
          maxScale == other.maxScale &&
          rotation == other.rotation &&
          stagger == other.stagger &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength &&
          clipOverflow == other.clipOverflow &&
          scrimColor == other.scrimColor &&
          seed == other.seed;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    shape,
    tileSize,
    scatter,
    minScale,
    maxScale,
    rotation,
    stagger,
    translateFactor,
    fadeStrength,
    clipOverflow,
    scrimColor,
    seed,
  );
}
