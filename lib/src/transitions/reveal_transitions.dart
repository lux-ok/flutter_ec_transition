// reveal_transitions.dart

part of '../ec_transition.dart';

Rect _originWipeRect(
  Size size,
  Alignment origin,
  double t,
  double clipOverflow,
) {
  if (t <= 0.0 || size.isEmpty) return Rect.zero;
  final hasX = origin.x.abs() >= 1e-6;
  final hasY = origin.y.abs() >= 1e-6;
  final ax = ((origin.x + 1.0) * 0.5).clamp(0.0, 1.0);
  final ay = ((origin.y + 1.0) * 0.5).clamp(0.0, 1.0);
  final wFactor = (!hasX && hasY) ? 1.0 : t;
  final hFactor = (hasX && !hasY) ? 1.0 : t;
  final bounds = Rect.fromLTRB(
    -clipOverflow,
    -clipOverflow,
    size.width + clipOverflow,
    size.height + clipOverflow,
  );
  final w = bounds.width * wFactor;
  final h = bounds.height * hFactor;
  return Rect.fromLTWH(
    bounds.left + ax * (bounds.width - w),
    bounds.top + ay * (bounds.height - h),
    w,
    h,
  );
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
    required AlignmentGeometry origin,
    double? distance,
    required Widget child,
  }) => _buildWidget(
    animation: animation,
    resolvedOrigin: _resolveOrigin(origin, context),
    parallaxFactor: parallaxFactor,
    fadeStrength: fadeStrength,
    clipOverflow: clipOverflow,
    distance: distance,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedOrigin,
    required double parallaxFactor,
    required double fadeStrength,
    required double clipOverflow,
    double? distance,
    required Widget child,
  }) {
    final hasParallax =
        parallaxFactor != 0.0 && _hasOriginMotion(resolvedOrigin);
    return _EcClipRectTransitionWidget(
      animation: animation,
      clipEvaluator: (size, t) =>
          _originWipeRect(size, resolvedOrigin, t, clipOverflow),
      offsetEvaluator: hasParallax
          ? (size, remaining) => _computeTranslationOffset(
              size,
              resolvedOrigin,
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
    this.anchor,
    this.minRadius = 0.0,
    this.fadeStrength = 0.0,
    this.clipOverflow = 0.0,
  }) : assert(minRadius >= 0.0, 'minRadius must be >= 0.0.'),
       assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       ),
       assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');

  final AlignmentGeometry? anchor;
  final double minRadius;
  final double fadeStrength;
  final double clipOverflow;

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
      resolvedAnchor: _resolveAnchor(anchor, resolvedOrigin, context),
      minRadius: minRadius,
      fadeStrength: fadeStrength,
      clipOverflow: clipOverflow,
      child: child,
    );
  }

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedAnchor,
    required double minRadius,
    required double fadeStrength,
    required double clipOverflow,
    required Widget child,
  }) => _EcClipPathTransitionWidget(
    animation: animation,
    anchor: resolvedAnchor,
    minRadius: minRadius,
    fadeStrength: fadeStrength,
    clipOverflow: clipOverflow,
    child: child,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcCircularRevealTransition &&
          anchor == other.anchor &&
          minRadius == other.minRadius &&
          fadeStrength == other.fadeStrength &&
          clipOverflow == other.clipOverflow;

  @override
  int get hashCode =>
      Object.hash(runtimeType, anchor, minRadius, fadeStrength, clipOverflow);
}

final class _EcPillRevealTransition extends EcTransition {
  const _EcPillRevealTransition({
    this.startRadius = 48.0,
    this.endRadius = 0.0,
    this.crossAxisScale = 0.4,
    this.anchor,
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
  final AlignmentGeometry? anchor;
  final double fadeStrength;
  final double clipOverflow;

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
      startRadius: startRadius,
      endRadius: endRadius,
      crossAxisScale: crossAxisScale,
      resolvedAnchor: _resolveAnchor(anchor, resolvedOrigin, context),
      fadeStrength: fadeStrength,
      clipOverflow: clipOverflow,
      child: child,
    );
  }

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedOrigin,
    required double startRadius,
    required double endRadius,
    required double crossAxisScale,
    required Alignment resolvedAnchor,
    required double fadeStrength,
    required double clipOverflow,
    required Widget child,
  }) => _EcClipRRectTransitionWidget(
    animation: animation,
    origin: resolvedOrigin,
    startRadius: startRadius,
    endRadius: endRadius,
    crossAxisScale: crossAxisScale,
    anchor: resolvedAnchor,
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
          anchor == other.anchor &&
          fadeStrength == other.fadeStrength &&
          clipOverflow == other.clipOverflow;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    startRadius,
    endRadius,
    crossAxisScale,
    anchor,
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
    required AlignmentGeometry origin,
    double? distance,
    required Widget child,
  }) => _buildWidget(
    animation: animation,
    resolvedOrigin: _resolveOrigin(origin, context),
    axis: axis,
    fadeStrength: fadeStrength,
    clipOverflow: clipOverflow,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedOrigin,
    required Axis? axis,
    required double fadeStrength,
    required double clipOverflow,
    required Widget child,
  }) {
    final hasX = resolvedOrigin.x.abs() >= 1e-6;
    final hasY = resolvedOrigin.y.abs() >= 1e-6;
    final splitX = axis == .horizontal || (axis == null && !(!hasX && hasY));
    final splitY = axis == .vertical || (axis == null && !(hasX && !hasY));
    return _EcClipRectTransitionWidget(
      animation: animation,
      clipEvaluator: (size, t) {
        if (t <= 0.0 || size.isEmpty) return Rect.zero;
        final totalW = size.width + 2.0 * clipOverflow;
        final totalH = size.height + 2.0 * clipOverflow;
        final w = splitX ? totalW * t : totalW;
        final h = splitY ? totalH * t : totalH;
        final left = splitX ? (size.width - w) * 0.5 : -clipOverflow;
        final top = splitY ? (size.height - h) * 0.5 : -clipOverflow;
        return Rect.fromLTWH(left, top, w, h);
      },
      fadeStrength: fadeStrength,
      requireExactRest: false,
      child: child,
    );
  }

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
