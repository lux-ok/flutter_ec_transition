// render_ec_transition.dart

part of 'ec_transition.dart';

/// Base [RenderProxyBox] that listens directly to an [Animation<double>] and
/// schedules repaints/semantics updates without triggering widget rebuilds or
/// relayouts.
///
/// Caches [_cachedSize] during [performLayout] so pointer hit-testing and paint
/// transform queries stay safe even if a child triggers `markNeedsLayout()`
/// during event dispatch (e.g., `EcResizableBox` inside a drawer transition).
abstract class _RenderEcTransitionBox extends RenderProxyBox {
  _RenderEcTransitionBox({required this._animation});

  Animation<double> _animation;
  Size _cachedSize = .zero;
  bool _needsCompositing = false;

  Animation<double> get animation => _animation;
  set animation(Animation<double> value) {
    if (identical(_animation, value)) return;
    if (attached) {
      _animation.removeListener(_handleAnimationChanged);
    }
    _animation = value;
    if (attached) {
      _animation.addListener(_handleAnimationChanged);
    }
    _handleAnimationChanged();
  }

  double get remaining => 1.0 - _animation.value;

  bool get isAtRest => _animation.value == 1.0;

  @protected
  bool computeNeedsCompositing();

  @override
  bool get alwaysNeedsCompositing => child != null && _needsCompositing;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _animation.addListener(_handleAnimationChanged);
    _syncCompositingState(notify: false);
  }

  @override
  void detach() {
    _animation.removeListener(_handleAnimationChanged);
    super.detach();
  }

  @override
  void performLayout() {
    super.performLayout();
    _cachedSize = size;
  }

  void _syncCompositingState({bool notify = true}) {
    final next = computeNeedsCompositing();
    if (next == _needsCompositing) return;
    _needsCompositing = next;
    if (notify && attached) {
      markNeedsCompositingBitsUpdate();
    }
  }

  void _handleAnimationChanged() {
    _syncCompositingState();
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @protected
  void markConfigChanged() {
    _syncCompositingState();
    markNeedsPaint();
    markNeedsSemanticsUpdate();
  }

  @protected
  void clearLayers();

  @override
  void dispose() {
    clearLayers();
    super.dispose();
  }
}

// =============================================================================
// 1. Matrix / Offset / Transform + optional Opacity & FilterQuality engine
// =============================================================================

final class _MatrixFrame {
  const _MatrixFrame({
    this.offset = .zero,
    this.matrix,
    this.opacity = 1.0,
    this.hidden = false,
    this.filterQuality,
  });

  final Offset offset;
  final Matrix4? matrix;
  final double opacity;
  final bool hidden;
  final FilterQuality? filterQuality;
}

typedef _MatrixEval = _MatrixFrame Function(Size size, double animationValue);
typedef _CompositingEval = bool Function(double animationValue);

final class _EcMatrixTransitionWidget extends SingleChildRenderObjectWidget {
  const _EcMatrixTransitionWidget({
    required this.animation,
    required this.evaluator,
    required this.compositingEvaluator,
    super.child,
  });

  final Animation<double> animation;
  final _MatrixEval evaluator;
  final _CompositingEval compositingEvaluator;

  @override
  _RenderEcMatrixTransition createRenderObject(BuildContext context) =>
      _RenderEcMatrixTransition(
        animation: animation,
        evaluator: evaluator,
        compositingEvaluator: compositingEvaluator,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderEcMatrixTransition renderObject,
  ) {
    renderObject
      ..animation = animation
      ..updateEvaluators(evaluator, compositingEvaluator);
  }
}

final class _RenderEcMatrixTransition extends _RenderEcTransitionBox {
  _RenderEcMatrixTransition({
    required super.animation,
    required this._evaluator,
    required this._compositingEvaluator,
  });

  _MatrixEval _evaluator;
  _CompositingEval _compositingEvaluator;

  final LayerHandle<OpacityLayer> _opacityLayer = LayerHandle<OpacityLayer>();
  final LayerHandle<ImageFilterLayer> _filterLayer =
      LayerHandle<ImageFilterLayer>();

  void updateEvaluators(
    _MatrixEval evaluator,
    _CompositingEval compositingEvaluator,
  ) {
    _evaluator = evaluator;
    _compositingEvaluator = compositingEvaluator;
    markConfigChanged();
  }

  @override
  bool computeNeedsCompositing() {
    if (isAtRest) return false;
    return _compositingEvaluator(_animation.value);
  }

  @override
  void clearLayers() {
    _opacityLayer.layer = null;
    _filterLayer.layer = null;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) {
      clearLayers();
      return;
    }
    if (isAtRest) {
      clearLayers();
      super.paint(context, offset);
      return;
    }

    final frame = _evaluator(size, _animation.value);
    if (frame.hidden || frame.opacity <= 0.0) {
      clearLayers();
      return;
    }

    void paintTransformed(PaintingContext ctx, Offset off) {
      final matrix = frame.matrix;
      final Matrix4 layerMatrix;
      if (matrix != null) {
        final det = matrix.determinant();
        if (det == 0.0 || !det.isFinite) {
          _filterLayer.layer = null;
          return;
        }
        layerMatrix = off == .zero
            ? matrix
            : (Matrix4.translationValues(off.dx, off.dy, 0.0)
                ..multiply(matrix)
                ..translateByDouble(-off.dx, -off.dy, 0.0, 1.0));
      } else if (frame.offset != .zero) {
        layerMatrix = Matrix4.translationValues(
          frame.offset.dx,
          frame.offset.dy,
          0.0,
        );
      } else {
        _filterLayer.layer = null;
        super.paint(ctx, off);
        return;
      }

      final layer = _filterLayer.layer ?? ImageFilterLayer();
      layer.imageFilter = ui.ImageFilter.matrix(
        layerMatrix.storage,
        filterQuality: frame.filterQuality ?? .low,
      );
      _filterLayer.layer = layer;
      ctx.pushLayer(layer, super.paint, off);
    }

    if (frame.opacity < 1.0) {
      final alpha = ui.Color.getAlphaFromOpacity(frame.opacity);
      if (alpha == 0) {
        clearLayers();
        return;
      }
      if (alpha < 255) {
        _opacityLayer.layer = context.pushOpacity(
          offset,
          alpha,
          paintTransformed,
          oldLayer: _opacityLayer.layer,
        );
        return;
      }
    }

    _opacityLayer.layer = null;
    paintTransformed(context, offset);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      hitTestChildren(result, position: position);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (isAtRest) {
      return super.hitTestChildren(result, position: position);
    }
    final frame = _evaluator(_cachedSize, _animation.value);
    if (frame.hidden || frame.opacity <= 0.0) return false;
    final matrix = frame.matrix;
    if (matrix == null) {
      return result.addWithPaintOffset(
        offset: frame.offset,
        position: position,
        hitTest: (BoxHitTestResult result, Offset position) =>
            super.hitTestChildren(result, position: position),
      );
    }
    return result.addWithPaintTransform(
      transform: matrix,
      position: position,
      hitTest: (BoxHitTestResult result, Offset position) =>
          super.hitTestChildren(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (isAtRest) return;
    final frame = _evaluator(_cachedSize, _animation.value);
    if (frame.hidden) return;
    final matrix = frame.matrix;
    if (matrix == null) {
      if (frame.offset != .zero) {
        transform.translateByDouble(frame.offset.dx, frame.offset.dy, 0.0, 1.0);
      }
      return;
    }
    transform.multiply(matrix);
  }
}

// =============================================================================
// 2. Opacity-only engine (EcTransition.fade)
// =============================================================================

final class _EcOpacityTransitionWidget extends SingleChildRenderObjectWidget {
  const _EcOpacityTransitionWidget({
    required this.animation,
    required this.minOpacity,
    super.child,
  });

  final Animation<double> animation;
  final double minOpacity;

  @override
  _RenderEcOpacityTransition createRenderObject(BuildContext context) =>
      _RenderEcOpacityTransition(animation: animation, minOpacity: minOpacity);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderEcOpacityTransition renderObject,
  ) {
    renderObject
      ..animation = animation
      ..minOpacity = minOpacity;
  }
}

final class _RenderEcOpacityTransition extends _RenderEcTransitionBox {
  _RenderEcOpacityTransition({
    required super.animation,
    required this._minOpacity,
  });

  double _minOpacity;
  final LayerHandle<OpacityLayer> _opacityLayer = LayerHandle<OpacityLayer>();

  set minOpacity(double value) {
    if (_minOpacity == value) return;
    _minOpacity = value;
    markConfigChanged();
  }

  int get _alpha {
    final opacity = (_minOpacity + (1.0 - _minOpacity) * _animation.value)
        .clamp(0.0, 1.0);
    return ui.Color.getAlphaFromOpacity(opacity);
  }

  @override
  bool get isAtRest => _alpha == 255;

  @override
  bool computeNeedsCompositing() {
    final alpha = _alpha;
    return alpha > 0 && alpha < 255;
  }

  @override
  void clearLayers() {
    _opacityLayer.layer = null;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) {
      clearLayers();
      return;
    }
    final alpha = _alpha;
    if (alpha == 255) {
      clearLayers();
      super.paint(context, offset);
      return;
    }
    if (alpha == 0) {
      clearLayers();
      return;
    }
    _opacityLayer.layer = context.pushOpacity(
      offset,
      alpha,
      super.paint,
      oldLayer: _opacityLayer.layer,
    );
  }
}

// =============================================================================
// 3. ClipRect engine (wipe, curtain, parallax)
// =============================================================================

typedef _ClipRectEval = Rect Function(Size size, double t);
typedef _InnerOffsetEval = Offset Function(Size size, double remaining);

final class _EcClipRectTransitionWidget extends SingleChildRenderObjectWidget {
  const _EcClipRectTransitionWidget({
    required this.animation,
    required this.clipEvaluator,
    this.offsetEvaluator,
    required this.fadeStrength,
    required this.requireExactRest,
    super.child,
  });

  final Animation<double> animation;
  final _ClipRectEval clipEvaluator;
  final _InnerOffsetEval? offsetEvaluator;
  final double fadeStrength;
  final bool requireExactRest;

  @override
  _RenderEcClipRectTransition createRenderObject(BuildContext context) =>
      _RenderEcClipRectTransition(
        animation: animation,
        clipEvaluator: clipEvaluator,
        offsetEvaluator: offsetEvaluator,
        fadeStrength: fadeStrength,
        requireExactRest: requireExactRest,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderEcClipRectTransition renderObject,
  ) {
    renderObject
      ..animation = animation
      ..updateConfig(
        clipEvaluator: clipEvaluator,
        offsetEvaluator: offsetEvaluator,
        fadeStrength: fadeStrength,
        requireExactRest: requireExactRest,
      );
  }
}

final class _RenderEcClipRectTransition extends _RenderEcTransitionBox {
  _RenderEcClipRectTransition({
    required super.animation,
    required this._clipEvaluator,
    required this._offsetEvaluator,
    required this._fadeStrength,
    required this._requireExactRest,
  });

  _ClipRectEval _clipEvaluator;
  _InnerOffsetEval? _offsetEvaluator;
  double _fadeStrength;
  bool _requireExactRest;

  final LayerHandle<ClipRectLayer> _clipLayer = LayerHandle<ClipRectLayer>();
  final LayerHandle<OpacityLayer> _opacityLayer = LayerHandle<OpacityLayer>();
  final LayerHandle<ImageFilterLayer> _filterLayer =
      LayerHandle<ImageFilterLayer>();

  void updateConfig({
    required _ClipRectEval clipEvaluator,
    required _InnerOffsetEval? offsetEvaluator,
    required double fadeStrength,
    required bool requireExactRest,
  }) {
    _clipEvaluator = clipEvaluator;
    _offsetEvaluator = offsetEvaluator;
    _fadeStrength = fadeStrength;
    _requireExactRest = requireExactRest;
    markConfigChanged();
  }

  @override
  bool get isAtRest =>
      _requireExactRest ? _animation.value == 1.0 : _animation.value >= 1.0;

  @override
  bool computeNeedsCompositing() {
    if (isAtRest) return false;
    if (_offsetEvaluator != null) return true;
    if (_fadeStrength > 0.0) {
      final opacity = _computeFadeOpacity(_fadeStrength, remaining);
      if (opacity > 0.0 && opacity < 1.0) return true;
    }
    return false;
  }

  @override
  void clearLayers() {
    _clipLayer.layer = null;
    _opacityLayer.layer = null;
    _filterLayer.layer = null;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) {
      clearLayers();
      return;
    }
    if (isAtRest) {
      clearLayers();
      super.paint(context, offset);
      return;
    }

    final t = _animation.value.clamp(0.0, 1.0);
    final clipRect = _clipEvaluator(size, t);
    if (clipRect.isEmpty) {
      clearLayers();
      return;
    }

    final opacity = _computeFadeOpacity(_fadeStrength, remaining);
    final alpha = ui.Color.getAlphaFromOpacity(opacity);
    if (alpha == 0) {
      clearLayers();
      return;
    }

    final innerOffset = _offsetEvaluator?.call(size, remaining) ?? .zero;

    void paintOffset(PaintingContext ctx, Offset off) {
      if (innerOffset == .zero) {
        _filterLayer.layer = null;
        super.paint(ctx, off);
        return;
      }
      final layer = _filterLayer.layer ?? ImageFilterLayer();
      layer.imageFilter = ui.ImageFilter.matrix(
        Matrix4.translationValues(innerOffset.dx, innerOffset.dy, 0.0).storage,
        filterQuality: .low,
      );
      _filterLayer.layer = layer;
      ctx.pushLayer(layer, super.paint, off);
    }

    void paintClipped(PaintingContext ctx, Offset off) {
      if (alpha < 255) {
        _opacityLayer.layer = ctx.pushOpacity(
          off,
          alpha,
          paintOffset,
          oldLayer: _opacityLayer.layer,
        );
      } else {
        _opacityLayer.layer = null;
        paintOffset(ctx, off);
      }
    }

    _clipLayer.layer = context.pushClipRect(
      needsCompositing,
      offset,
      clipRect,
      paintClipped,
      oldLayer: _clipLayer.layer,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (isAtRest) {
      return super.hitTest(result, position: position);
    }
    final t = _animation.value.clamp(0.0, 1.0);
    final clipRect = _clipEvaluator(_cachedSize, t);
    if (clipRect.isEmpty || !clipRect.contains(position)) return false;
    return super.hitTest(result, position: position);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (isAtRest || _offsetEvaluator == null) {
      return super.hitTestChildren(result, position: position);
    }
    final innerOffset = _offsetEvaluator!(_cachedSize, remaining);
    return result.addWithPaintOffset(
      offset: innerOffset,
      position: position,
      hitTest: (BoxHitTestResult result, Offset position) =>
          super.hitTestChildren(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (isAtRest || _offsetEvaluator == null) return;
    final innerOffset = _offsetEvaluator!(_cachedSize, remaining);
    if (innerOffset != .zero) {
      transform.translateByDouble(innerOffset.dx, innerOffset.dy, 0.0, 1.0);
    }
  }
}

// =============================================================================
// 4. ClipRRect engine (pillReveal)
// =============================================================================

final class _EcClipRRectTransitionWidget extends SingleChildRenderObjectWidget {
  const _EcClipRRectTransitionWidget({
    required this.animation,
    required this.direction,
    required this.startRadius,
    required this.crossAxisScale,
    required this.alignment,
    required this.fadeStrength,
    super.child,
  });

  final Animation<double> animation;
  final AxisDirection direction;
  final double startRadius;
  final double crossAxisScale;
  final Alignment alignment;
  final double fadeStrength;

  @override
  _RenderEcClipRRectTransition createRenderObject(BuildContext context) =>
      _RenderEcClipRRectTransition(
        animation: animation,
        direction: direction,
        startRadius: startRadius,
        crossAxisScale: crossAxisScale,
        alignment: alignment,
        fadeStrength: fadeStrength,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderEcClipRRectTransition renderObject,
  ) {
    renderObject
      ..animation = animation
      ..updateConfig(
        direction: direction,
        startRadius: startRadius,
        crossAxisScale: crossAxisScale,
        alignment: alignment,
        fadeStrength: fadeStrength,
      );
  }
}

final class _RenderEcClipRRectTransition extends _RenderEcTransitionBox {
  _RenderEcClipRRectTransition({
    required super.animation,
    required this._direction,
    required this._startRadius,
    required this._crossAxisScale,
    required this._alignment,
    required this._fadeStrength,
  });

  AxisDirection _direction;
  double _startRadius;
  double _crossAxisScale;
  Alignment _alignment;
  double _fadeStrength;

  final LayerHandle<ClipRRectLayer> _clipLayer = LayerHandle<ClipRRectLayer>();
  final LayerHandle<OpacityLayer> _opacityLayer = LayerHandle<OpacityLayer>();

  void updateConfig({
    required AxisDirection direction,
    required double startRadius,
    required double crossAxisScale,
    required Alignment alignment,
    required double fadeStrength,
  }) {
    _direction = direction;
    _startRadius = startRadius;
    _crossAxisScale = crossAxisScale;
    _alignment = alignment;
    _fadeStrength = fadeStrength;
    markConfigChanged();
  }

  @override
  bool get isAtRest => _animation.value >= 1.0;

  @override
  bool computeNeedsCompositing() {
    if (isAtRest) return false;
    if (_fadeStrength > 0.0) {
      final opacity = _computeFadeOpacity(_fadeStrength, remaining);
      if (opacity > 0.0 && opacity < 1.0) return true;
    }
    return false;
  }

  @override
  void clearLayers() {
    _clipLayer.layer = null;
    _opacityLayer.layer = null;
  }

  RRect _computeRRect(Size s, double t) {
    if (t <= 0.0 || s.isEmpty) return RRect.zero;
    final crossFactor = _crossAxisScale + (1.0 - _crossAxisScale) * t;
    final double w;
    final double h;
    if (_direction == .left || _direction == .right) {
      w = s.width * t;
      h = s.height * crossFactor;
    } else {
      w = s.width * crossFactor;
      h = s.height * t;
    }
    final origin = _alignment.alongSize(s);
    final ax = (_alignment.x + 1.0) * 0.5;
    final ay = (_alignment.y + 1.0) * 0.5;
    final rect = Rect.fromLTWH(origin.dx - ax * w, origin.dy - ay * h, w, h);
    final radius = _startRadius * (1.0 - t);
    return RRect.fromRectAndRadius(rect, Radius.circular(radius));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) {
      clearLayers();
      return;
    }
    if (isAtRest) {
      clearLayers();
      super.paint(context, offset);
      return;
    }

    final t = _animation.value.clamp(0.0, 1.0);
    final rrect = _computeRRect(size, t);
    if (rrect.isEmpty) {
      clearLayers();
      return;
    }

    final opacity = _computeFadeOpacity(_fadeStrength, remaining);
    final alpha = ui.Color.getAlphaFromOpacity(opacity);
    if (alpha == 0) {
      clearLayers();
      return;
    }

    void paintClipped(PaintingContext ctx, Offset off) {
      if (alpha < 255) {
        _opacityLayer.layer = ctx.pushOpacity(
          off,
          alpha,
          super.paint,
          oldLayer: _opacityLayer.layer,
        );
      } else {
        _opacityLayer.layer = null;
        super.paint(ctx, off);
      }
    }

    _clipLayer.layer = context.pushClipRRect(
      needsCompositing,
      offset,
      rrect.outerRect,
      rrect,
      paintClipped,
      oldLayer: _clipLayer.layer,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (isAtRest) {
      return super.hitTest(result, position: position);
    }
    final t = _animation.value.clamp(0.0, 1.0);
    final rrect = _computeRRect(_cachedSize, t);
    if (rrect.isEmpty || !rrect.contains(position)) return false;
    return super.hitTest(result, position: position);
  }
}

// =============================================================================
// 5. ClipPath circular reveal engine (circularReveal)
// =============================================================================

final class _EcClipPathTransitionWidget extends SingleChildRenderObjectWidget {
  const _EcClipPathTransitionWidget({
    required this.animation,
    required this.alignment,
    required this.minRadius,
    required this.fadeStrength,
    super.child,
  });

  final Animation<double> animation;
  final Alignment alignment;
  final double minRadius;
  final double fadeStrength;

  @override
  _RenderEcClipPathTransition createRenderObject(BuildContext context) =>
      _RenderEcClipPathTransition(
        animation: animation,
        alignment: alignment,
        minRadius: minRadius,
        fadeStrength: fadeStrength,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderEcClipPathTransition renderObject,
  ) {
    renderObject
      ..animation = animation
      ..updateConfig(
        alignment: alignment,
        minRadius: minRadius,
        fadeStrength: fadeStrength,
      );
  }
}

final class _RenderEcClipPathTransition extends _RenderEcTransitionBox {
  _RenderEcClipPathTransition({
    required super.animation,
    required this._alignment,
    required this._minRadius,
    required this._fadeStrength,
  });

  Alignment _alignment;
  double _minRadius;
  double _fadeStrength;

  final LayerHandle<ClipPathLayer> _clipLayer = LayerHandle<ClipPathLayer>();
  final LayerHandle<OpacityLayer> _opacityLayer = LayerHandle<OpacityLayer>();

  Path? _cachedPath;
  Size? _pathSize;
  double? _pathT;
  Alignment? _pathAlignment;
  double? _pathMinRadius;

  void updateConfig({
    required Alignment alignment,
    required double minRadius,
    required double fadeStrength,
  }) {
    _alignment = alignment;
    _minRadius = minRadius;
    _fadeStrength = fadeStrength;
    _invalidatePath();
    markConfigChanged();
  }

  void _invalidatePath() {
    _cachedPath = null;
    _pathSize = null;
    _pathT = null;
    _pathAlignment = null;
    _pathMinRadius = null;
  }

  @override
  bool get isAtRest => _animation.value >= 1.0;

  @override
  bool computeNeedsCompositing() {
    if (isAtRest) return false;
    if (_fadeStrength > 0.0) {
      final opacity = _computeFadeOpacity(_fadeStrength, remaining);
      if (opacity > 0.0 && opacity < 1.0) return true;
    }
    return false;
  }

  @override
  void clearLayers() {
    _clipLayer.layer = null;
    _opacityLayer.layer = null;
    _invalidatePath();
  }

  (Offset center, double radius) _computeCircle(Size s, double t) {
    final center = _alignment.alongSize(s);
    final dx = math.max(center.dx, s.width - center.dx);
    final dy = math.max(center.dy, s.height - center.dy);
    final maxRadius = math.sqrt(dx * dx + dy * dy);
    final radius = _minRadius + (maxRadius - _minRadius) * t;
    return (center, radius);
  }

  Path _getPath(Size s, double t, Offset center, double radius) {
    if (_cachedPath != null &&
        _pathSize == s &&
        _pathT == t &&
        _pathAlignment == _alignment &&
        _pathMinRadius == _minRadius) {
      return _cachedPath!;
    }
    final path = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    _cachedPath = path;
    _pathSize = s;
    _pathT = t;
    _pathAlignment = _alignment;
    _pathMinRadius = _minRadius;
    return path;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) {
      clearLayers();
      return;
    }
    if (isAtRest) {
      clearLayers();
      super.paint(context, offset);
      return;
    }

    final t = _animation.value.clamp(0.0, 1.0);
    final (center, radius) = _computeCircle(size, t);
    if (radius <= 0.0) {
      clearLayers();
      return;
    }

    final opacity = _computeFadeOpacity(_fadeStrength, remaining);
    final alpha = ui.Color.getAlphaFromOpacity(opacity);
    if (alpha == 0) {
      clearLayers();
      return;
    }

    final path = _getPath(size, t, center, radius);

    void paintClipped(PaintingContext ctx, Offset off) {
      if (alpha < 255) {
        _opacityLayer.layer = ctx.pushOpacity(
          off,
          alpha,
          super.paint,
          oldLayer: _opacityLayer.layer,
        );
      } else {
        _opacityLayer.layer = null;
        super.paint(ctx, off);
      }
    }

    _clipLayer.layer = context.pushClipPath(
      needsCompositing,
      offset,
      Offset.zero & size,
      path,
      paintClipped,
      oldLayer: _clipLayer.layer,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (isAtRest) {
      return super.hitTest(result, position: position);
    }
    final t = _animation.value.clamp(0.0, 1.0);
    final (center, radius) = _computeCircle(_cachedSize, t);
    if (radius <= 0.0) return false;
    final dx = position.dx - center.dx;
    final dy = position.dy - center.dy;
    if (dx * dx + dy * dy > radius * radius) return false;
    return super.hitTest(result, position: position);
  }
}

// =============================================================================
// 6. Gaussian blur engine (blur)
// =============================================================================

final class _EcBlurTransitionWidget extends SingleChildRenderObjectWidget {
  const _EcBlurTransitionWidget({
    required this.animation,
    required this.direction,
    required this.sigma,
    required this.scale,
    required this.translateFactor,
    required this.distance,
    required this.fadeStrength,
    required this.tileMode,
    super.child,
  });

  final Animation<double> animation;
  final AxisDirection direction;
  final double sigma;
  final double scale;
  final double translateFactor;
  final double? distance;
  final double fadeStrength;
  final ui.TileMode tileMode;

  @override
  _RenderEcBlurTransition createRenderObject(BuildContext context) =>
      _RenderEcBlurTransition(
        animation: animation,
        direction: direction,
        sigma: sigma,
        scale: scale,
        translateFactor: translateFactor,
        distance: distance,
        fadeStrength: fadeStrength,
        tileMode: tileMode,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderEcBlurTransition renderObject,
  ) {
    renderObject
      ..animation = animation
      ..updateConfig(
        direction: direction,
        sigma: sigma,
        scale: scale,
        translateFactor: translateFactor,
        distance: distance,
        fadeStrength: fadeStrength,
        tileMode: tileMode,
      );
  }
}

final class _RenderEcBlurTransition extends _RenderEcTransitionBox {
  _RenderEcBlurTransition({
    required super.animation,
    required this._direction,
    required this._sigma,
    required this._scale,
    required this._translateFactor,
    required this._distance,
    required this._fadeStrength,
    required this._tileMode,
  });

  AxisDirection _direction;
  double _sigma;
  double _scale;
  double _translateFactor;
  double? _distance;
  double _fadeStrength;
  ui.TileMode _tileMode;

  final LayerHandle<ImageFilterLayer> _blurLayer =
      LayerHandle<ImageFilterLayer>();
  final LayerHandle<ImageFilterLayer> _matrixFilterLayer =
      LayerHandle<ImageFilterLayer>();
  final LayerHandle<OpacityLayer> _opacityLayer = LayerHandle<OpacityLayer>();

  void updateConfig({
    required AxisDirection direction,
    required double sigma,
    required double scale,
    required double translateFactor,
    required double? distance,
    required double fadeStrength,
    required ui.TileMode tileMode,
  }) {
    _direction = direction;
    _sigma = sigma;
    _scale = scale;
    _translateFactor = translateFactor;
    _distance = distance;
    _fadeStrength = fadeStrength;
    _tileMode = tileMode;
    markConfigChanged();
  }

  double get _currentSigma => math.max(0.0, _sigma * remaining);

  double get _currentScale => 1.0 - (1.0 - _scale) * remaining;

  double get _currentOpacity => _computeFadeOpacity(_fadeStrength, remaining);

  Offset _computeOffset(Size s) => _computeTranslationOffset(
    s,
    _direction,
    remaining,
    _translateFactor,
    _distance,
  );

  Matrix4? _computeTransformMatrix(Size s, Offset translation) {
    final currentScale = _currentScale;
    if (currentScale == 1.0) return null;
    final local = Matrix4.identity()
      ..scaleByDouble(currentScale, currentScale, 1.0, 1.0);
    return _applyAlignmentAndOffset(
      local,
      Alignment.center,
      s,
      offset: translation,
    );
  }

  @override
  bool computeNeedsCompositing() {
    if (isAtRest) return false;
    final alpha = ui.Color.getAlphaFromOpacity(_currentOpacity);
    if (alpha == 0) return false;
    if (_currentSigma > 0.001) return true;
    if (_scale != 1.0 || _translateFactor != 0.0) return true;
    return alpha < 255;
  }

  @override
  void clearLayers() {
    _blurLayer.layer = null;
    _matrixFilterLayer.layer = null;
    _opacityLayer.layer = null;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (child == null) {
      clearLayers();
      return;
    }

    final currentSigma = _currentSigma;
    final currentScale = _currentScale;
    final translation = _computeOffset(size);
    final alpha = ui.Color.getAlphaFromOpacity(_currentOpacity);

    if (isAtRest ||
        (currentSigma <= 0.001 &&
            currentScale == 1.0 &&
            translation == .zero &&
            alpha == 255)) {
      clearLayers();
      super.paint(context, offset);
      return;
    }

    if (alpha == 0) {
      clearLayers();
      return;
    }

    final transformMatrix = _computeTransformMatrix(size, translation);

    void paintTransformed(PaintingContext ctx, Offset off) {
      final Matrix4 layerMatrix;
      if (transformMatrix != null) {
        final det = transformMatrix.determinant();
        if (det == 0.0 || !det.isFinite) {
          _matrixFilterLayer.layer = null;
          return;
        }
        layerMatrix = off == .zero
            ? transformMatrix
            : (Matrix4.translationValues(off.dx, off.dy, 0.0)
                ..multiply(transformMatrix)
                ..translateByDouble(-off.dx, -off.dy, 0.0, 1.0));
      } else if (translation != .zero) {
        layerMatrix = Matrix4.translationValues(
          translation.dx,
          translation.dy,
          0.0,
        );
      } else {
        _matrixFilterLayer.layer = null;
        super.paint(ctx, off);
        return;
      }

      final layer = _matrixFilterLayer.layer ?? ImageFilterLayer();
      layer.imageFilter = ui.ImageFilter.matrix(
        layerMatrix.storage,
        filterQuality: .low,
      );
      _matrixFilterLayer.layer = layer;
      ctx.pushLayer(layer, super.paint, off);
    }

    void paintBlurred(PaintingContext ctx, Offset off) {
      if (currentSigma <= 0.001) {
        _blurLayer.layer = null;
        paintTransformed(ctx, off);
        return;
      }
      final layer = _blurLayer.layer ?? ImageFilterLayer();
      layer.imageFilter = ui.ImageFilter.blur(
        sigmaX: currentSigma,
        sigmaY: currentSigma,
        tileMode: _tileMode,
      );
      _blurLayer.layer = layer;
      ctx.pushLayer(layer, paintTransformed, off);
    }

    if (alpha < 255) {
      _opacityLayer.layer = context.pushOpacity(
        offset,
        alpha,
        paintBlurred,
        oldLayer: _opacityLayer.layer,
      );
      return;
    }

    _opacityLayer.layer = null;
    paintBlurred(context, offset);
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      hitTestChildren(result, position: position);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    if (isAtRest) {
      return super.hitTestChildren(result, position: position);
    }
    final alpha = ui.Color.getAlphaFromOpacity(_currentOpacity);
    if (alpha == 0) return false;
    final translation = _computeOffset(_cachedSize);
    final transformMatrix = _computeTransformMatrix(_cachedSize, translation);
    if (transformMatrix == null) {
      return result.addWithPaintOffset(
        offset: translation,
        position: position,
        hitTest: (BoxHitTestResult result, Offset position) =>
            super.hitTestChildren(result, position: position),
      );
    }
    return result.addWithPaintTransform(
      transform: transformMatrix,
      position: position,
      hitTest: (BoxHitTestResult result, Offset position) =>
          super.hitTestChildren(result, position: position),
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    if (isAtRest) return;
    final translation = _computeOffset(_cachedSize);
    final transformMatrix = _computeTransformMatrix(_cachedSize, translation);
    if (transformMatrix == null) {
      if (translation != .zero) {
        transform.translateByDouble(translation.dx, translation.dy, 0.0, 1.0);
      }
      return;
    }
    transform.multiply(transformMatrix);
  }
}
