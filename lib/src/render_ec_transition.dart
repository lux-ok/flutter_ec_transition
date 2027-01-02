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
    required this.origin,
    required this.startRadius,
    required this.endRadius,
    required this.crossAxisScale,
    required this.anchor,
    required this.fadeStrength,
    required this.clipOverflow,
    super.child,
  });

  final Animation<double> animation;
  final Alignment origin;
  final double startRadius;
  final double endRadius;
  final double crossAxisScale;
  final Alignment anchor;
  final double fadeStrength;
  final double clipOverflow;

  @override
  _RenderEcClipRRectTransition createRenderObject(BuildContext context) =>
      _RenderEcClipRRectTransition(
        animation: animation,
        origin: origin,
        startRadius: startRadius,
        endRadius: endRadius,
        crossAxisScale: crossAxisScale,
        anchor: anchor,
        fadeStrength: fadeStrength,
        clipOverflow: clipOverflow,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderEcClipRRectTransition renderObject,
  ) {
    renderObject
      ..animation = animation
      ..updateConfig(
        origin: origin,
        startRadius: startRadius,
        endRadius: endRadius,
        crossAxisScale: crossAxisScale,
        anchor: anchor,
        fadeStrength: fadeStrength,
        clipOverflow: clipOverflow,
      );
  }
}

final class _RenderEcClipRRectTransition extends _RenderEcTransitionBox {
  _RenderEcClipRRectTransition({
    required super.animation,
    required this._origin,
    required this._startRadius,
    required this._endRadius,
    required this._crossAxisScale,
    required this._anchor,
    required this._fadeStrength,
    required this._clipOverflow,
  });

  Alignment _origin;
  double _startRadius;
  double _endRadius;
  double _crossAxisScale;
  Alignment _anchor;
  double _fadeStrength;
  double _clipOverflow;

  final LayerHandle<ClipRRectLayer> _clipLayer = LayerHandle<ClipRRectLayer>();
  final LayerHandle<OpacityLayer> _opacityLayer = LayerHandle<OpacityLayer>();

  void updateConfig({
    required Alignment origin,
    required double startRadius,
    required double endRadius,
    required double crossAxisScale,
    required Alignment anchor,
    required double fadeStrength,
    required double clipOverflow,
  }) {
    _origin = origin;
    _startRadius = startRadius;
    _endRadius = endRadius;
    _crossAxisScale = crossAxisScale;
    _anchor = anchor;
    _fadeStrength = fadeStrength;
    _clipOverflow = clipOverflow;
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
    final bounds = Rect.fromLTRB(
      -_clipOverflow,
      -_clipOverflow,
      s.width + _clipOverflow,
      s.height + _clipOverflow,
    );
    final hasX = _origin.x.abs() >= 1e-6;
    final hasY = _origin.y.abs() >= 1e-6;
    final crossFactor = _crossAxisScale + (1.0 - _crossAxisScale) * t;
    final double wFactor;
    final double hFactor;
    if (hasX && !hasY) {
      wFactor = t;
      hFactor = crossFactor;
    } else if (!hasX && hasY) {
      wFactor = crossFactor;
      hFactor = t;
    } else {
      wFactor = t;
      hFactor = t;
    }
    final w = bounds.width * wFactor;
    final h = bounds.height * hFactor;
    final ax = ((_anchor.x + 1.0) * 0.5).clamp(0.0, 1.0);
    final ay = ((_anchor.y + 1.0) * 0.5).clamp(0.0, 1.0);
    final originX = bounds.left + ax * bounds.width;
    final originY = bounds.top + ay * bounds.height;
    final rect = Rect.fromLTWH(originX - ax * w, originY - ay * h, w, h);
    final radius = _startRadius + (_endRadius - _startRadius) * t;
    return RRect.fromRectAndRadius(
      rect,
      Radius.circular(math.max(0.0, radius)),
    );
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
    required this.anchor,
    required this.minRadius,
    required this.fadeStrength,
    required this.clipOverflow,
    super.child,
  });

  final Animation<double> animation;
  final Alignment anchor;
  final double minRadius;
  final double fadeStrength;
  final double clipOverflow;

  @override
  _RenderEcClipPathTransition createRenderObject(BuildContext context) =>
      _RenderEcClipPathTransition(
        animation: animation,
        anchor: anchor,
        minRadius: minRadius,
        fadeStrength: fadeStrength,
        clipOverflow: clipOverflow,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderEcClipPathTransition renderObject,
  ) {
    renderObject
      ..animation = animation
      ..updateConfig(
        anchor: anchor,
        minRadius: minRadius,
        fadeStrength: fadeStrength,
        clipOverflow: clipOverflow,
      );
  }
}

final class _RenderEcClipPathTransition extends _RenderEcTransitionBox {
  _RenderEcClipPathTransition({
    required super.animation,
    required this._anchor,
    required this._minRadius,
    required this._fadeStrength,
    required this._clipOverflow,
  });

  Alignment _anchor;
  double _minRadius;
  double _fadeStrength;
  double _clipOverflow;

  final LayerHandle<ClipPathLayer> _clipLayer = LayerHandle<ClipPathLayer>();
  final LayerHandle<OpacityLayer> _opacityLayer = LayerHandle<OpacityLayer>();

  Path? _cachedPath;
  Size? _pathSize;
  double? _pathT;
  Alignment? _pathAnchor;
  double? _pathMinRadius;
  double? _pathClipOverflow;

  void updateConfig({
    required Alignment anchor,
    required double minRadius,
    required double fadeStrength,
    required double clipOverflow,
  }) {
    _anchor = anchor;
    _minRadius = minRadius;
    _fadeStrength = fadeStrength;
    _clipOverflow = clipOverflow;
    _invalidatePath();
    markConfigChanged();
  }

  void _invalidatePath() {
    _cachedPath = null;
    _pathSize = null;
    _pathT = null;
    _pathAnchor = null;
    _pathMinRadius = null;
    _pathClipOverflow = null;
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
    final center = _anchor.alongSize(s);
    final dx = math.max(
      (center.dx + _clipOverflow).abs(),
      (s.width + _clipOverflow - center.dx).abs(),
    );
    final dy = math.max(
      (center.dy + _clipOverflow).abs(),
      (s.height + _clipOverflow - center.dy).abs(),
    );
    final maxRadius = math.sqrt(dx * dx + dy * dy);
    final radius = _minRadius + (maxRadius - _minRadius) * t;
    return (center, radius);
  }

  Path _getPath(Size s, double t, Offset center, double radius) {
    if (_cachedPath != null &&
        _pathSize == s &&
        _pathT == t &&
        _pathAnchor == _anchor &&
        _pathMinRadius == _minRadius &&
        _pathClipOverflow == _clipOverflow) {
      return _cachedPath!;
    }
    final path = Path()
      ..addOval(Rect.fromCircle(center: center, radius: radius));
    _cachedPath = path;
    _pathSize = s;
    _pathT = t;
    _pathAnchor = _anchor;
    _pathMinRadius = _minRadius;
    _pathClipOverflow = _clipOverflow;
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

    final clipBounds = _clipOverflow > 0.0
        ? Rect.fromLTRB(
            -_clipOverflow,
            -_clipOverflow,
            size.width + _clipOverflow,
            size.height + _clipOverflow,
          )
        : Offset.zero & size;

    _clipLayer.layer = context.pushClipPath(
      needsCompositing,
      offset,
      clipBounds,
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
    required this.origin,
    required this.sigma,
    required this.scale,
    required this.translateFactor,
    required this.distance,
    required this.fadeStrength,
    required this.tileMode,
    super.child,
  });

  final Animation<double> animation;
  final Alignment origin;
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
        origin: origin,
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
        origin: origin,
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
    required this._origin,
    required this._sigma,
    required this._scale,
    required this._translateFactor,
    required this._distance,
    required this._fadeStrength,
    required this._tileMode,
  });

  Alignment _origin;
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
    required Alignment origin,
    required double sigma,
    required double scale,
    required double translateFactor,
    required double? distance,
    required double fadeStrength,
    required ui.TileMode tileMode,
  }) {
    _origin = origin;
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
    _origin,
    remaining,
    _translateFactor,
    _distance,
  );

  Matrix4? _computeTransformMatrix(Size s, Offset translation) {
    final currentScale = _currentScale;
    if (currentScale == 1.0) return null;
    final local = Matrix4.identity()
      ..scaleByDouble(currentScale, currentScale, 1.0, 1.0);
    return _applyAnchorAndOffset(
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
    if (_scale != 1.0 ||
        (_translateFactor != 0.0 && _hasOriginMotion(_origin))) {
      return true;
    }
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

// =============================================================================
// 7. Snapshot fragment shatter engine (EcTransition.shatter)
// =============================================================================

final class _EcSnapshotPaintingContext extends PaintingContext {
  _EcSnapshotPaintingContext(super.containerLayer, super.estimatedBounds);

  void finishRecording() => stopRecordingIfNeeded();
}

/// Deterministic cross-platform hash returning a value in `[0.0, 1.0)`.
///
/// Uses 31-bit integer masking so results are identical on Dart VM and JS/Web.
double _shatterHash(int a, int b, int c, int seed) {
  var h =
      (a * 73856093 ^ b * 19349663 ^ c * 83492791 ^ seed * 26544357) &
      0x7FFFFFFF;
  h = ((h ^ (h >> 13)) * 12741261) & 0x7FFFFFFF;
  h = (h ^ (h >> 16)) & 0x7FFFFFFF;
  return h / 0x80000000;
}

final class _ShatterPiece {
  const _ShatterPiece({
    required this.vertexStart,
    required this.vertexCount,
    required this.cx,
    required this.cy,
    required this.delayFactor,
    required this.targetScale,
    required this.speed,
    required this.scatterX,
    required this.scatterY,
    required this.rotRad,
    required this.fadeEnd,
  });

  final int vertexStart;
  final int vertexCount;
  final double cx;
  final double cy;
  final double delayFactor;
  final double targetScale;
  final double speed;
  final double scatterX;
  final double scatterY;
  final double rotRad;
  final double fadeEnd;
}

final class _ShatterMesh {
  _ShatterMesh({
    required this.size,
    required this.clipOverflow,
    required this.tileSize,
    required this.shape,
    required this.origin,
    required this.seed,
    required this.minScale,
    required this.maxScale,
    required this.rotation,
    required this.imageWidth,
    required this.imageHeight,
    required this.pieces,
    required this.relPositions,
    required this.uvs,
    required this.positions,
    required this.colors,
  });

  final Size size;
  final double clipOverflow;
  final double tileSize;
  final EcShatterShape shape;
  final Alignment origin;
  final int seed;
  final double minScale;
  final double maxScale;
  final double rotation;
  final int imageWidth;
  final int imageHeight;

  final List<_ShatterPiece> pieces;
  final Float32List relPositions;
  final Float32List uvs;
  final Float32List positions;
  final Int32List colors;

  bool matches({
    required Size size,
    required double clipOverflow,
    required double tileSize,
    required EcShatterShape shape,
    required Alignment origin,
    required int seed,
    required double minScale,
    required double maxScale,
    required double rotation,
    required int imageWidth,
    required int imageHeight,
  }) =>
      this.size == size &&
      this.clipOverflow == clipOverflow &&
      this.tileSize == tileSize &&
      this.shape == shape &&
      this.origin == origin &&
      this.seed == seed &&
      this.minScale == minScale &&
      this.maxScale == maxScale &&
      this.rotation == rotation &&
      this.imageWidth == imageWidth &&
      this.imageHeight == imageHeight;

  static _ShatterMesh build({
    required Size size,
    required double clipOverflow,
    required double tileSize,
    required EcShatterShape shape,
    required Alignment origin,
    required int seed,
    required double minScale,
    required double maxScale,
    required double rotation,
    required int imageWidth,
    required int imageHeight,
  }) {
    final bounds = Rect.fromLTRB(
      -clipOverflow,
      -clipOverflow,
      size.width + clipOverflow,
      size.height + clipOverflow,
    );
    final cols = (bounds.width / tileSize).round().clamp(2, 18);
    final rows = (bounds.height / tileSize).round().clamp(2, 18);
    final cellW = bounds.width / cols;
    final cellH = bounds.height / rows;

    final gridCols = cols + 1;
    final gridX = Float32List((rows + 1) * gridCols);
    final gridY = Float32List((rows + 1) * gridCols);

    for (var r = 0; r <= rows; r++) {
      for (var c = 0; c <= cols; c++) {
        final idx = r * gridCols + c;
        var x = bounds.left + c * cellW;
        var y = bounds.top + r * cellH;
        if (shape == .shard && r > 0 && r < rows && c > 0 && c < cols) {
          x += (_shatterHash(r, c, 1, seed) * 2.0 - 1.0) * 0.32 * cellW;
          y += (_shatterHash(r, c, 2, seed) * 2.0 - 1.0) * 0.32 * cellH;
        }
        gridX[idx] = x;
        gridY[idx] = y;
      }
    }

    final pieceCount = shape == .square ? rows * cols : rows * cols * 2;
    final totalVertices = pieceCount * (shape == .square ? 6 : 3);
    final relPositions = Float32List(totalVertices * 2);
    final uvs = Float32List(totalVertices * 2);
    final positions = Float32List(totalVertices * 2);
    final colors = Int32List(totalVertices);
    final pieces = <_ShatterPiece>[];

    final boundsCx = bounds.center.dx;
    final boundsCy = bounds.center.dy;
    final maxRadial = math.max(
      1.0,
      math.sqrt(
        bounds.width * bounds.width * 0.25 +
            bounds.height * bounds.height * 0.25,
      ),
    );
    final invW = bounds.width > 0.0 ? imageWidth / bounds.width : 0.0;
    final invH = bounds.height > 0.0 ? imageHeight / bounds.height : 0.0;
    final maxRotRad = rotation * math.pi / 180.0;
    final scaleRange = math.max(0.001, maxScale - minScale);
    final originMag = math.sqrt(origin.x * origin.x + origin.y * origin.y);

    _ShatterPiece makePiece({
      required int vertexStart,
      required List<int> gridIndices,
      required int row,
      required int col,
      required int sub,
    }) {
      var cx = 0.0;
      var cy = 0.0;
      for (final gi in gridIndices) {
        cx += gridX[gi];
        cy += gridY[gi];
      }
      cx /= gridIndices.length;
      cy /= gridIndices.length;

      for (var i = 0; i < gridIndices.length; i++) {
        final gi = gridIndices[i];
        final vx = gridX[gi];
        final vy = gridY[gi];
        final o = (vertexStart + i) * 2;
        relPositions[o] = vx - cx;
        relPositions[o + 1] = vy - cy;
        uvs[o] = (vx - bounds.left) * invW;
        uvs[o + 1] = (vy - bounds.top) * invH;
      }

      final nx = ((cx - bounds.left) / math.max(1.0, bounds.width)).clamp(
        0.0,
        1.0,
      );
      final ny = ((cy - bounds.top) / math.max(1.0, bounds.height)).clamp(
        0.0,
        1.0,
      );

      final hBase = sub * 11;
      final randDelay = _shatterHash(row, col, hBase + 3, seed);
      final randScale = _shatterHash(row, col, hBase + 4, seed);
      final randSpeed = _shatterHash(row, col, hBase + 5, seed);
      final randAngle = _shatterHash(row, col, hBase + 6, seed);
      final randRot = _shatterHash(row, col, hBase + 7, seed);
      final randFade = _shatterHash(row, col, hBase + 8, seed);

      var rx = cx - boundsCx;
      var ry = cy - boundsCy;
      final dist = math.sqrt(rx * rx + ry * ry);
      if (dist > 0.001) {
        rx /= dist;
        ry /= dist;
      } else {
        final fallbackAngle = randAngle * math.pi * 2.0;
        rx = math.cos(fallbackAngle);
        ry = math.sin(fallbackAngle);
      }

      final double directionalFactor;
      if (originMag < 1e-6) {
        directionalFactor = (dist / maxRadial).clamp(0.0, 1.0);
      } else {
        final ux = origin.x / originMag;
        final uy = origin.y / originMag;
        final dot = (nx - 0.5) * ux + (ny - 0.5) * uy;
        final maxProj = 0.5 * (ux.abs() + uy.abs());
        directionalFactor = (0.5 - dot / (2.0 * maxProj)).clamp(0.0, 1.0);
      }

      final delayFactor = (0.65 * directionalFactor + 0.35 * randDelay).clamp(
        0.0,
        1.0,
      );
      final targetScale = minScale + (maxScale - minScale) * randScale;
      final speed =
          0.65 +
          0.70 * randSpeed +
          0.20 * ((targetScale - minScale) / scaleRange);

      final jitter = (randAngle * 2.0 - 1.0) * 0.6;
      final cosJ = math.cos(jitter);
      final sinJ = math.sin(jitter);
      final radialWeight = 0.5 + 0.5 * (dist / maxRadial);
      final scatterX = (rx * cosJ - ry * sinJ) * radialWeight;
      final scatterY = (rx * sinJ + ry * cosJ) * radialWeight;

      return _ShatterPiece(
        vertexStart: vertexStart,
        vertexCount: gridIndices.length,
        cx: cx,
        cy: cy,
        delayFactor: delayFactor,
        targetScale: targetScale,
        speed: speed,
        scatterX: scatterX,
        scatterY: scatterY,
        rotRad: (randRot * 2.0 - 1.0) * maxRotRad,
        fadeEnd: 0.72 + 0.28 * randFade,
      );
    }

    var cursor = 0;
    for (var r = 0; r < rows; r++) {
      for (var c = 0; c < cols; c++) {
        final tl = r * gridCols + c;
        final tr = tl + 1;
        final bl = (r + 1) * gridCols + c;
        final br = bl + 1;
        if (shape == .square) {
          pieces.add(
            makePiece(
              vertexStart: cursor,
              gridIndices: [tl, tr, br, tl, br, bl],
              row: r,
              col: c,
              sub: 0,
            ),
          );
          cursor += 6;
        } else if ((r + c).isEven) {
          pieces.add(
            makePiece(
              vertexStart: cursor,
              gridIndices: [tl, tr, br],
              row: r,
              col: c,
              sub: 0,
            ),
          );
          cursor += 3;
          pieces.add(
            makePiece(
              vertexStart: cursor,
              gridIndices: [tl, br, bl],
              row: r,
              col: c,
              sub: 1,
            ),
          );
          cursor += 3;
        } else {
          pieces.add(
            makePiece(
              vertexStart: cursor,
              gridIndices: [tl, tr, bl],
              row: r,
              col: c,
              sub: 0,
            ),
          );
          cursor += 3;
          pieces.add(
            makePiece(
              vertexStart: cursor,
              gridIndices: [tr, br, bl],
              row: r,
              col: c,
              sub: 1,
            ),
          );
          cursor += 3;
        }
      }
    }

    return _ShatterMesh(
      size: size,
      clipOverflow: clipOverflow,
      tileSize: tileSize,
      shape: shape,
      origin: origin,
      seed: seed,
      minScale: minScale,
      maxScale: maxScale,
      rotation: rotation,
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      pieces: pieces,
      relPositions: relPositions,
      uvs: uvs,
      positions: positions,
      colors: colors,
    );
  }
}

final class _EcShatterTransitionWidget extends SingleChildRenderObjectWidget {
  const _EcShatterTransitionWidget({
    required this.animation,
    required this.origin,
    required this.shape,
    required this.tileSize,
    required this.scatter,
    required this.minScale,
    required this.maxScale,
    required this.rotation,
    required this.stagger,
    required this.translateFactor,
    required this.fadeStrength,
    required this.clipOverflow,
    required this.scrimColor,
    required this.seed,
    required this.distance,
    required this.devicePixelRatio,
    super.child,
  });

  final Animation<double> animation;
  final Alignment origin;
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
  final double? distance;
  final double devicePixelRatio;

  @override
  _RenderEcShatterTransition createRenderObject(BuildContext context) =>
      _RenderEcShatterTransition(
        animation: animation,
        origin: origin,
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
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderEcShatterTransition renderObject,
  ) {
    renderObject
      ..animation = animation
      ..updateConfig(
        origin: origin,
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
      );
  }
}

final class _RenderEcShatterTransition extends _RenderEcTransitionBox {
  _RenderEcShatterTransition({
    required super.animation,
    required this._origin,
    required this._shape,
    required this._tileSize,
    required this._scatter,
    required this._minScale,
    required this._maxScale,
    required this._rotation,
    required this._stagger,
    required this._translateFactor,
    required this._fadeStrength,
    required this._clipOverflow,
    required this._scrimColor,
    required this._seed,
    required this._distance,
    required this._devicePixelRatio,
  });

  Alignment _origin;
  EcShatterShape _shape;
  double _tileSize;
  double _scatter;
  double _minScale;
  double _maxScale;
  double _rotation;
  double _stagger;
  double _translateFactor;
  double _fadeStrength;
  double _clipOverflow;
  Color? _scrimColor;
  int _seed;
  double? _distance;
  double _devicePixelRatio;

  final LayerHandle<OpacityLayer> _fallbackOpacityLayer =
      LayerHandle<OpacityLayer>();
  final Paint _verticesPaint = Paint();

  ui.Image? _snapshot;
  ui.ImageShader? _snapshotShader;
  Size? _snapshotSize;
  double? _snapshotDpr;
  double? _snapshotOverflow;
  bool _snapshotUnsupported = false;
  _ShatterMesh? _mesh;

  void updateConfig({
    required Alignment origin,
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
    required double? distance,
    required double devicePixelRatio,
  }) {
    final snapshotInvalid =
        _clipOverflow != clipOverflow || _devicePixelRatio != devicePixelRatio;
    _origin = origin;
    _shape = shape;
    _tileSize = tileSize;
    _scatter = scatter;
    _minScale = minScale;
    _maxScale = maxScale;
    _rotation = rotation;
    _stagger = stagger;
    _translateFactor = translateFactor;
    _fadeStrength = fadeStrength;
    _clipOverflow = clipOverflow;
    _scrimColor = scrimColor;
    _seed = seed;
    _distance = distance;
    _devicePixelRatio = devicePixelRatio;
    if (snapshotInvalid) {
      _disposeSnapshot();
    }
    markConfigChanged();
  }

  @override
  bool get isAtRest => _animation.value >= 1.0;

  @override
  bool computeNeedsCompositing() {
    if (isAtRest) return false;
    if (_snapshotUnsupported && _fadeStrength > 0.0) {
      final alpha = ui.Color.getAlphaFromOpacity(
        _computeFadeOpacity(_fadeStrength, remaining),
      );
      return alpha > 0 && alpha < 255;
    }
    return false;
  }

  void _disposeSnapshot() {
    _snapshot?.dispose();
    _snapshot = null;
    _snapshotShader = null;
    _snapshotSize = null;
    _snapshotDpr = null;
    _snapshotOverflow = null;
    _snapshotUnsupported = false;
    _mesh = null;
  }

  @override
  void clearLayers() {
    _fallbackOpacityLayer.layer = null;
    _verticesPaint.colorFilter = null;
    _disposeSnapshot();
  }

  @override
  void detach() {
    _disposeSnapshot();
    super.detach();
  }

  bool _ensureSnapshot() {
    if (_snapshot != null &&
        _snapshotShader != null &&
        _snapshotSize == size &&
        _snapshotDpr == _devicePixelRatio &&
        _snapshotOverflow == _clipOverflow) {
      return true;
    }
    if (_snapshotUnsupported &&
        _snapshotSize == size &&
        _snapshotOverflow == _clipOverflow) {
      return false;
    }

    _disposeSnapshot();
    final pad = _clipOverflow;
    final bounds = Rect.fromLTRB(
      -pad,
      -pad,
      size.width + pad,
      size.height + pad,
    );
    if (size.isEmpty || bounds.isEmpty) return false;

    final layer = OffsetLayer();
    final childContext = _EcSnapshotPaintingContext(layer, bounds);
    super.paint(childContext, Offset.zero);
    childContext.finishRecording();
    if (!layer.supportsRasterization()) {
      layer.dispose();
      _snapshotUnsupported = true;
      _snapshotSize = size;
      _snapshotOverflow = _clipOverflow;
      _syncCompositingState();
      return false;
    }

    final image = layer.toImageSync(bounds, pixelRatio: _devicePixelRatio);
    layer.dispose();
    _snapshot = image;
    _snapshotShader = ui.ImageShader(
      image,
      ui.TileMode.clamp,
      ui.TileMode.clamp,
      Float64List.fromList(Matrix4.identity().storage),
      filterQuality: .low,
    );
    _snapshotSize = size;
    _snapshotDpr = _devicePixelRatio;
    _snapshotOverflow = _clipOverflow;
    return true;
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

    final r = remaining.clamp(0.0, 1.0);
    if (r >= 1.0 && _fadeStrength >= 1.0) {
      return;
    }

    if (!_ensureSnapshot()) {
      final alpha = ui.Color.getAlphaFromOpacity(
        _computeFadeOpacity(_fadeStrength, r),
      );
      if (alpha == 0) {
        _fallbackOpacityLayer.layer = null;
        return;
      }
      if (alpha < 255) {
        _fallbackOpacityLayer.layer = context.pushOpacity(
          offset,
          alpha,
          super.paint,
          oldLayer: _fallbackOpacityLayer.layer,
        );
      } else {
        _fallbackOpacityLayer.layer = null;
        super.paint(context, offset);
      }
      return;
    }

    _fallbackOpacityLayer.layer = null;
    final image = _snapshot!;
    var mesh = _mesh;
    if (mesh == null ||
        !mesh.matches(
          size: size,
          clipOverflow: _clipOverflow,
          tileSize: _tileSize,
          shape: _shape,
          origin: _origin,
          seed: _seed,
          minScale: _minScale,
          maxScale: _maxScale,
          rotation: _rotation,
          imageWidth: image.width,
          imageHeight: image.height,
        )) {
      mesh = _ShatterMesh.build(
        size: size,
        clipOverflow: _clipOverflow,
        tileSize: _tileSize,
        shape: _shape,
        origin: _origin,
        seed: _seed,
        minScale: _minScale,
        maxScale: _maxScale,
        rotation: _rotation,
        imageWidth: image.width,
        imageHeight: image.height,
      );
      _mesh = mesh;
    }

    final scrim = _scrimColor;
    final hasScrim = scrim != null && scrim.a > 0.0;
    if (hasScrim) {
      final effectiveAlpha = (scrim.a * math.sin(r * math.pi)).clamp(0.0, 1.0);
      _verticesPaint.colorFilter = effectiveAlpha > 0.001
          ? ui.ColorFilter.mode(
              scrim.withValues(alpha: effectiveAlpha),
              ui.BlendMode.srcATop,
            )
          : null;
    } else {
      _verticesPaint.colorFilter = null;
    }

    final lifespan = 1.0 - _stagger;
    final rel = mesh.relPositions;
    final pos = mesh.positions;
    final cols = mesh.colors;
    final pieces = mesh.pieces;

    for (var i = 0; i < pieces.length; i++) {
      final p = pieces[i];
      final localR = ((r - p.delayFactor * _stagger) / lifespan).clamp(
        0.0,
        1.0,
      );
      final fadeProgress = (localR / p.fadeEnd).clamp(0.0, 1.0);
      final alpha = (255.0 * (1.0 - _fadeStrength * fadeProgress))
          .round()
          .clamp(0, 255);
      final int rgb;
      if (hasScrim) {
        final facetWeight = (i % 5) / 4.0;
        final shade =
            (255.0 * (1.0 - 0.10 * math.sin(localR * math.pi) * facetWeight))
                .round()
                .clamp(0, 255);
        rgb = (shade << 16) | (shade << 8) | shade;
      } else {
        rgb = 0x00FFFFFF;
      }
      final color = (alpha << 24) | rgb;
      final pieceScale = math.max(0.0, 1.0 + (p.targetScale - 1.0) * localR);
      final pieceAngle = p.rotRad * localR;
      final cosA = math.cos(pieceAngle) * pieceScale;
      final sinA = math.sin(pieceAngle) * pieceScale;
      final baseDir = _computeTranslationOffset(
        size,
        _origin,
        localR,
        _translateFactor,
        _distance,
      );
      final tx =
          p.cx +
          baseDir.dx * p.speed +
          p.scatterX * _scatter * p.speed * localR;
      final ty =
          p.cy +
          baseDir.dy * p.speed +
          p.scatterY * _scatter * p.speed * localR;

      final start = p.vertexStart;
      final end = start + p.vertexCount;
      for (var v = start; v < end; v++) {
        cols[v] = color;
        final o = v * 2;
        final rx = rel[o];
        final ry = rel[o + 1];
        pos[o] = tx + rx * cosA - ry * sinA;
        pos[o + 1] = ty + rx * sinA + ry * cosA;
      }
    }

    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      pos,
      textureCoordinates: mesh.uvs,
      colors: cols,
    );
    _verticesPaint.shader = _snapshotShader;
    final canvas = context.canvas;
    if (offset != .zero) {
      canvas.save();
      canvas.translate(offset.dx, offset.dy);
      canvas.drawVertices(vertices, ui.BlendMode.modulate, _verticesPaint);
      canvas.restore();
    } else {
      canvas.drawVertices(vertices, ui.BlendMode.modulate, _verticesPaint);
    }
    vertices.dispose();
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (isAtRest) {
      return super.hitTest(result, position: position);
    }
    if (_animation.value <= 0.0) return false;
    return super.hitTest(result, position: position);
  }
}
