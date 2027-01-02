// grid_reveal_transition.dart

part of '../ec_transition.dart';

final class _EcGridRevealTransition extends EcTransition {
  const _EcGridRevealTransition({
    this.shape = EcTransitionGridRevealShape.circle,
    this.tileSize = 36.0,
    this.stagger = 0.50,
    this.randomness = 0.18,
    this.angle = 0.0,
    this.invert = false,
    this.fadeStrength = 0.0,
    this.clipOverflow = 0.0,
    this.seed = 0,
  }) : assert(tileSize > 0.0, 'tileSize must be > 0.0.'),
       assert(
         stagger >= 0.0 && stagger <= 0.85,
         'stagger must be between 0.0 and 0.85.',
       ),
       assert(
         randomness >= 0.0 && randomness <= 1.0,
         'randomness must be between 0.0 and 1.0.',
       ),
       assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       ),
       assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');

  final EcTransitionGridRevealShape shape;
  final double tileSize;
  final double stagger;
  final double randomness;
  final double angle;
  final bool invert;
  final double fadeStrength;
  final double clipOverflow;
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
    stagger: stagger,
    randomness: randomness,
    angle: angle,
    invert: invert,
    fadeStrength: fadeStrength,
    clipOverflow: clipOverflow,
    seed: seed,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedOrigin,
    required EcTransitionGridRevealShape shape,
    required double tileSize,
    required double stagger,
    required double randomness,
    required double angle,
    required bool invert,
    required double fadeStrength,
    required double clipOverflow,
    required int seed,
    required Widget child,
  }) => _EcGridRevealTransitionWidget(
    animation: animation,
    origin: resolvedOrigin,
    shape: shape,
    tileSize: tileSize,
    stagger: stagger,
    randomness: randomness,
    angle: angle,
    invert: invert,
    fadeStrength: fadeStrength,
    clipOverflow: clipOverflow,
    seed: seed,
    child: child,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcGridRevealTransition &&
          shape == other.shape &&
          tileSize == other.tileSize &&
          stagger == other.stagger &&
          randomness == other.randomness &&
          angle == other.angle &&
          invert == other.invert &&
          fadeStrength == other.fadeStrength &&
          clipOverflow == other.clipOverflow &&
          seed == other.seed;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    shape,
    tileSize,
    stagger,
    randomness,
    angle,
    invert,
    fadeStrength,
    clipOverflow,
    seed,
  );
}

// =============================================================================
// Perforated / grid-array mask geometry & nonZero winding ClipPath renderer
// =============================================================================

final class _GridRevealCell {
  const _GridRevealCell({
    required this.cx,
    required this.cy,
    required this.hw,
    required this.hh,
    required this.delayFactor,
  });

  final double cx;
  final double cy;
  final double hw;
  final double hh;
  final double delayFactor;
}

final class _GridRevealGrid {
  const _GridRevealGrid({
    required this.size,
    required this.clipOverflow,
    required this.shape,
    required this.tileSize,
    required this.origin,
    required this.randomness,
    required this.seed,
    required this.isHorizontalBlind,
    required this.cells,
  });

  final Size size;
  final double clipOverflow;
  final EcTransitionGridRevealShape shape;
  final double tileSize;
  final Alignment origin;
  final double randomness;
  final int seed;
  final bool isHorizontalBlind;
  final List<_GridRevealCell> cells;

  bool matches({
    required Size size,
    required double clipOverflow,
    required EcTransitionGridRevealShape shape,
    required double tileSize,
    required Alignment origin,
    required double randomness,
    required int seed,
  }) =>
      this.size == size &&
      this.clipOverflow == clipOverflow &&
      this.shape == shape &&
      this.tileSize == tileSize &&
      this.origin == origin &&
      this.randomness == randomness &&
      this.seed == seed;

  static _GridRevealGrid build({
    required Size size,
    required double clipOverflow,
    required EcTransitionGridRevealShape shape,
    required double tileSize,
    required Alignment origin,
    required double randomness,
    required int seed,
  }) {
    final minX = -clipOverflow;
    final minY = -clipOverflow;
    final boxW = math.max(1.0, size.width + 2.0 * clipOverflow);
    final boxH = math.max(1.0, size.height + 2.0 * clipOverflow);
    final boundsCx = minX + boxW * 0.5;
    final boundsCy = minY + boxH * 0.5;
    final maxRadial = math.max(
      1.0,
      math.sqrt((boxW * 0.5) * (boxW * 0.5) + (boxH * 0.5) * (boxH * 0.5)),
    );
    final originMag = math.sqrt(origin.x * origin.x + origin.y * origin.y);
    final isHorizontalBlind =
        shape == EcTransitionGridRevealShape.blinds &&
        origin.y.abs() > origin.x.abs();

    final cells = <_GridRevealCell>[];

    void addCell({
      required double cx,
      required double cy,
      required double hw,
      required double hh,
      required int row,
      required int col,
    }) {
      final nx = ((cx - minX) / boxW).clamp(0.0, 1.0);
      final ny = ((cy - minY) / boxH).clamp(0.0, 1.0);
      final double directionalFactor;
      if (originMag < 1e-6) {
        final dx = cx - boundsCx;
        final dy = cy - boundsCy;
        directionalFactor = (math.sqrt(dx * dx + dy * dy) / maxRadial).clamp(
          0.0,
          1.0,
        );
      } else {
        final ux = origin.x / originMag;
        final uy = origin.y / originMag;
        final dot = (nx - 0.5) * ux + (ny - 0.5) * uy;
        final maxProj = 0.5 * (ux.abs() + uy.abs());
        directionalFactor = (0.5 - dot / (2.0 * maxProj)).clamp(0.0, 1.0);
      }
      final randDelay = _shatterHash(row, col, 31, seed);
      final delayFactor =
          ((1.0 - randomness) * directionalFactor + randomness * randDelay)
              .clamp(0.0, 1.0);
      cells.add(
        _GridRevealCell(
          cx: cx,
          cy: cy,
          hw: hw,
          hh: hh,
          delayFactor: delayFactor,
        ),
      );
    }

    switch (shape) {
      case EcTransitionGridRevealShape.circle:
      case EcTransitionGridRevealShape.square:
      case EcTransitionGridRevealShape.roundedSquare:
        final effectiveTile = math.max(
          tileSize,
          math.max(boxW / 18.0, boxH / 18.0),
        );
        final cols = (boxW / effectiveTile).round().clamp(2, 18);
        final rows = (boxH / effectiveTile).round().clamp(2, 18);
        final cellW = boxW / cols;
        final cellH = boxH / rows;
        final hw = cellW * 0.5;
        final hh = cellH * 0.5;
        for (var r = 0; r < rows; r++) {
          final cy = minY + (r + 0.5) * cellH;
          for (var c = 0; c < cols; c++) {
            final cx = minX + (c + 0.5) * cellW;
            addCell(cx: cx, cy: cy, hw: hw, hh: hh, row: r, col: c);
          }
        }
      case EcTransitionGridRevealShape.hexagon:
        final sqrt3 = math.sqrt(3.0);
        final minR = math.max(boxW / (1.5 * 16.0), boxH / (sqrt3 * 16.0));
        final rHex = math.max(10.0, math.max(tileSize * 0.58, minR));
        final dx = 1.5 * rHex;
        final dy = sqrt3 * rHex;
        final hh = dy * 0.5;
        final maxCol = (boxW / dx).ceil() + 1;
        final maxRow = (boxH / dy).ceil() + 1;
        for (var col = -1; col <= maxCol; col++) {
          final cx = minX + col * dx;
          final yOff = col.isOdd ? hh : 0.0;
          for (var row = -1; row <= maxRow; row++) {
            final cy = minY + row * dy + yOff;
            if (cx + rHex < minX ||
                cx - rHex > minX + boxW ||
                cy + hh < minY ||
                cy - hh > minY + boxH) {
              continue;
            }
            addCell(
              cx: cx,
              cy: cy,
              hw: rHex,
              hh: hh,
              row: row + 2,
              col: col + 2,
            );
          }
        }
      case EcTransitionGridRevealShape.diamond:
        final h = math.max(
          10.0,
          math.max(tileSize * 0.72, math.max(boxW, boxH) / 16.0),
        );
        final maxR = (boxH / h).ceil() + 1;
        final maxC = (boxW / (2.0 * h)).ceil() + 1;
        for (var r = -1; r <= maxR; r++) {
          final cy = minY + r * h;
          final xOff = r.isOdd ? h : 0.0;
          for (var c = -1; c <= maxC; c++) {
            final cx = minX + c * 2.0 * h + xOff;
            if (cx + h < minX ||
                cx - h > minX + boxW ||
                cy + h < minY ||
                cy - h > minY + boxH) {
              continue;
            }
            addCell(cx: cx, cy: cy, hw: h, hh: h, row: r + 2, col: c + 2);
          }
        }
      case EcTransitionGridRevealShape.blinds:
        if (isHorizontalBlind) {
          final count = (boxH / tileSize).round().clamp(3, 24);
          final step = boxH / count;
          final cx = minX + boxW * 0.5;
          final hw = boxW * 0.5;
          final hh = step * 0.5;
          for (var r = 0; r < count; r++) {
            addCell(
              cx: cx,
              cy: minY + (r + 0.5) * step,
              hw: hw,
              hh: hh,
              row: r,
              col: 0,
            );
          }
        } else {
          final count = (boxW / tileSize).round().clamp(3, 24);
          final step = boxW / count;
          final cy = minY + boxH * 0.5;
          final hw = step * 0.5;
          final hh = boxH * 0.5;
          for (var c = 0; c < count; c++) {
            addCell(
              cx: minX + (c + 0.5) * step,
              cy: cy,
              hw: hw,
              hh: hh,
              row: 0,
              col: c,
            );
          }
        }
    }

    return _GridRevealGrid(
      size: size,
      clipOverflow: clipOverflow,
      shape: shape,
      tileSize: tileSize,
      origin: origin,
      randomness: randomness,
      seed: seed,
      isHorizontalBlind: isHorizontalBlind,
      cells: cells,
    );
  }
}

void _addQuad(
  ui.Path path,
  double cx,
  double cy,
  double hw,
  double hh,
  double rotRad, {
  required bool ccw,
}) {
  if (hw <= 1e-4 || hh <= 1e-4) return;
  if (rotRad.abs() < 1e-5) {
    final l = cx - hw;
    final r = cx + hw;
    final t = cy - hh;
    final b = cy + hh;
    if (ccw) {
      path
        ..moveTo(l, t)
        ..lineTo(l, b)
        ..lineTo(r, b)
        ..lineTo(r, t)
        ..close();
    } else {
      path
        ..moveTo(l, t)
        ..lineTo(r, t)
        ..lineTo(r, b)
        ..lineTo(l, b)
        ..close();
    }
    return;
  }

  final cosR = math.cos(rotRad);
  final sinR = math.sin(rotRad);
  void moveRot(double lx, double ly) =>
      path.moveTo(cx + lx * cosR - ly * sinR, cy + lx * sinR + ly * cosR);
  void lineRot(double lx, double ly) =>
      path.lineTo(cx + lx * cosR - ly * sinR, cy + lx * sinR + ly * cosR);

  if (ccw) {
    moveRot(-hw, -hh);
    lineRot(-hw, hh);
    lineRot(hw, hh);
    lineRot(hw, -hh);
  } else {
    moveRot(-hw, -hh);
    lineRot(hw, -hh);
    lineRot(hw, hh);
    lineRot(-hw, hh);
  }
  path.close();
}

void _addRoundedRectPoly(
  ui.Path path,
  double cx,
  double cy,
  double hw,
  double hh,
  double radius,
  double rotRad, {
  required bool ccw,
}) {
  if (hw <= 1e-4 || hh <= 1e-4) return;
  final r = radius.clamp(0.0, math.min(hw, hh)).toDouble();
  if (r <= 1e-3) {
    _addQuad(path, cx, cy, hw, hh, rotRad, ccw: ccw);
    return;
  }
  if (!ccw && rotRad.abs() < 1e-5) {
    path.addRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy),
          width: hw * 2.0,
          height: hh * 2.0,
        ),
        Radius.circular(r),
      ),
    );
    return;
  }

  const segs = 4;
  final ix = hw - r;
  final iy = hh - r;
  // Clockwise corner centers and starting angles in screen coordinates (+Y down).
  final cornerCx = [ix, ix, -ix, -ix];
  final cornerCy = [-iy, iy, iy, -iy];
  const cornerStart = [-math.pi * 0.5, 0.0, math.pi * 0.5, math.pi];
  final pts = <(double, double)>[];
  for (var corner = 0; corner < 4; corner++) {
    final ocx = cornerCx[corner];
    final ocy = cornerCy[corner];
    final a0 = cornerStart[corner];
    for (var s = 0; s <= segs; s++) {
      final a = a0 + (math.pi * 0.5) * (s / segs);
      pts.add((ocx + r * math.cos(a), ocy + r * math.sin(a)));
    }
  }

  final cosR = math.cos(rotRad);
  final sinR = math.sin(rotRad);
  final total = pts.length;
  for (var i = 0; i < total; i++) {
    final pt = ccw ? pts[total - 1 - i] : pts[i];
    final wx = cx + pt.$1 * cosR - pt.$2 * sinR;
    final wy = cy + pt.$1 * sinR + pt.$2 * cosR;
    if (i == 0) {
      path.moveTo(wx, wy);
    } else {
      path.lineTo(wx, wy);
    }
  }
  path.close();
}

void _addHexagon(
  ui.Path path,
  double cx,
  double cy,
  double r,
  double rotRad, {
  required bool ccw,
}) {
  if (r <= 1e-4) return;
  for (var i = 0; i < 6; i++) {
    final k = ccw ? 5 - i : i;
    final a = rotRad + k * (math.pi / 3.0);
    final x = cx + r * math.cos(a);
    final y = cy + r * math.sin(a);
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();
}

void _addDiamond(
  ui.Path path,
  double cx,
  double cy,
  double h,
  double rotRad, {
  required bool ccw,
}) {
  if (h <= 1e-4) return;
  final cosR = math.cos(rotRad);
  final sinR = math.sin(rotRad);
  void moveRot(double lx, double ly) =>
      path.moveTo(cx + lx * cosR - ly * sinR, cy + lx * sinR + ly * cosR);
  void lineRot(double lx, double ly) =>
      path.lineTo(cx + lx * cosR - ly * sinR, cy + lx * sinR + ly * cosR);

  moveRot(0.0, -h);
  if (ccw) {
    lineRot(-h, 0.0);
    lineRot(0.0, h);
    lineRot(h, 0.0);
  } else {
    lineRot(h, 0.0);
    lineRot(0.0, h);
    lineRot(-h, 0.0);
  }
  path.close();
}

/// Traces a CCW circle strictly clipped to `[cx - hw, cx + hw] × [cy - hh, cy + hh]`
/// so neighboring cells never double-subtract each other under `nonZero` fill.
void _addCcwClippedCircle(
  ui.Path path,
  double cx,
  double cy,
  double r,
  double hw,
  double hh,
) {
  if (r <= 1e-4) return;
  final ax = r > hw ? math.acos((hw / r).clamp(0.0, 1.0)) : 0.0;
  final ay = r > hh ? math.asin((hh / r).clamp(0.0, 1.0)) : math.pi * 0.5;
  final sweep = -(ay - ax);
  if (sweep >= -1e-6) return;

  final rect = Rect.fromCircle(center: Offset(cx, cy), radius: r);
  path
    ..moveTo(cx + r * math.cos(ay), cy + r * math.sin(ay))
    ..arcTo(rect, ay, sweep, false)
    ..lineTo(cx + r * math.cos(-ax), cy + r * math.sin(-ax))
    ..arcTo(rect, -ax, sweep, false)
    ..lineTo(cx + r * math.cos(-math.pi + ay), cy + r * math.sin(-math.pi + ay))
    ..arcTo(rect, -math.pi + ay, sweep, false)
    ..lineTo(cx + r * math.cos(math.pi - ax), cy + r * math.sin(math.pi - ax))
    ..arcTo(rect, math.pi - ax, sweep, false)
    ..close();
}

final class _EcGridRevealTransitionWidget
    extends SingleChildRenderObjectWidget {
  const _EcGridRevealTransitionWidget({
    required this.animation,
    required this.origin,
    required this.shape,
    required this.tileSize,
    required this.stagger,
    required this.randomness,
    required this.angle,
    required this.invert,
    required this.fadeStrength,
    required this.clipOverflow,
    required this.seed,
    super.child,
  });

  final Animation<double> animation;
  final Alignment origin;
  final EcTransitionGridRevealShape shape;
  final double tileSize;
  final double stagger;
  final double randomness;
  final double angle;
  final bool invert;
  final double fadeStrength;
  final double clipOverflow;
  final int seed;

  @override
  _RenderEcGridRevealTransition createRenderObject(BuildContext context) =>
      _RenderEcGridRevealTransition(
        animation: animation,
        origin: origin,
        shape: shape,
        tileSize: tileSize,
        stagger: stagger,
        randomness: randomness,
        angle: angle,
        invert: invert,
        fadeStrength: fadeStrength,
        clipOverflow: clipOverflow,
        seed: seed,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderEcGridRevealTransition renderObject,
  ) {
    renderObject
      ..animation = animation
      ..updateConfig(
        origin: origin,
        shape: shape,
        tileSize: tileSize,
        stagger: stagger,
        randomness: randomness,
        angle: angle,
        invert: invert,
        fadeStrength: fadeStrength,
        clipOverflow: clipOverflow,
        seed: seed,
      );
  }
}

final class _RenderEcGridRevealTransition extends _RenderEcTransitionBox {
  _RenderEcGridRevealTransition({
    required super.animation,
    required this._origin,
    required this._shape,
    required this._tileSize,
    required this._stagger,
    required this._randomness,
    required this._angle,
    required this._invert,
    required this._fadeStrength,
    required this._clipOverflow,
    required this._seed,
  });

  Alignment _origin;
  EcTransitionGridRevealShape _shape;
  double _tileSize;
  double _stagger;
  double _randomness;
  double _angle;
  bool _invert;
  double _fadeStrength;
  double _clipOverflow;
  int _seed;

  final LayerHandle<ClipPathLayer> _clipLayer = LayerHandle<ClipPathLayer>();
  final LayerHandle<OpacityLayer> _opacityLayer = LayerHandle<OpacityLayer>();
  final ui.Path _maskPath = ui.Path()..fillType = ui.PathFillType.nonZero;

  _GridRevealGrid? _grid;
  bool _hasActiveMaskPath = false;
  Size _maskPathSize = .zero;

  void updateConfig({
    required Alignment origin,
    required EcTransitionGridRevealShape shape,
    required double tileSize,
    required double stagger,
    required double randomness,
    required double angle,
    required bool invert,
    required double fadeStrength,
    required double clipOverflow,
    required int seed,
  }) {
    _origin = origin;
    _shape = shape;
    _tileSize = tileSize;
    _stagger = stagger;
    _randomness = randomness;
    _angle = angle;
    _invert = invert;
    _fadeStrength = fadeStrength;
    _clipOverflow = clipOverflow;
    _seed = seed;
    markConfigChanged();
  }

  @override
  bool get isAtRest => _animation.value >= 1.0;

  @override
  bool computeNeedsCompositing() {
    if (isAtRest) return false;
    final t = _animation.value.clamp(0.0, 1.0);
    if (t <= 0.0) return false;
    final alpha = ui.Color.getAlphaFromOpacity(
      _computeFadeOpacity(_fadeStrength, 1.0 - t),
    );
    return alpha > 0;
  }

  @override
  void clearLayers() {
    _clipLayer.layer = null;
    _opacityLayer.layer = null;
    _hasActiveMaskPath = false;
    _maskPathSize = .zero;
    _grid = null;
  }

  _GridRevealGrid _ensureGrid(Size targetSize) {
    final cached = _grid;
    if (cached != null &&
        cached.matches(
          size: targetSize,
          clipOverflow: _clipOverflow,
          shape: _shape,
          tileSize: _tileSize,
          origin: _origin,
          randomness: _randomness,
          seed: _seed,
        )) {
      return cached;
    }
    final built = _GridRevealGrid.build(
      size: targetSize,
      clipOverflow: _clipOverflow,
      shape: _shape,
      tileSize: _tileSize,
      origin: _origin,
      randomness: _randomness,
      seed: _seed,
    );
    _grid = built;
    return built;
  }

  /// Populates `_maskPath` for [t] and returns:
  /// - `-1` when completely hidden (skip painting),
  /// - `0` when completely solid (skip clipping),
  /// - `1` when `_maskPath` contains the active clip region.
  int _buildMaskForProgress(Size targetSize, double t) {
    final grid = _ensureGrid(targetSize);
    final cells = grid.cells;
    final lifespan = 1.0 - _stagger;
    final angleRad = _angle * (math.pi / 180.0);

    var anyVisible = false;
    var allFull = true;
    for (var i = 0; i < cells.length; i++) {
      final localT = ((t - cells[i].delayFactor * _stagger) / lifespan).clamp(
        0.0,
        1.0,
      );
      if (localT > 1e-4) anyVisible = true;
      if (localT < 1.0 - 1e-4) allFull = false;
    }
    if (!anyVisible) {
      _hasActiveMaskPath = false;
      _maskPathSize = .zero;
      return -1;
    }
    if (allFull) {
      _hasActiveMaskPath = false;
      _maskPathSize = .zero;
      return 0;
    }

    _maskPath
      ..reset()
      ..fillType = ui.PathFillType.nonZero;

    if (!_invert) {
      for (var i = 0; i < cells.length; i++) {
        final c = cells[i];
        final localT = ((t - c.delayFactor * _stagger) / lifespan).clamp(
          0.0,
          1.0,
        );
        if (localT <= 1e-4) continue;
        final rot = angleRad * (1.0 - localT);
        switch (_shape) {
          case EcTransitionGridRevealShape.circle:
            final rMax = math.sqrt(c.hw * c.hw + c.hh * c.hh) + 0.5;
            _maskPath.addOval(
              Rect.fromCircle(
                center: Offset(c.cx, c.cy),
                radius: rMax * localT,
              ),
            );
          case EcTransitionGridRevealShape.square:
            _addQuad(
              _maskPath,
              c.cx,
              c.cy,
              (c.hw + 0.45) * localT,
              (c.hh + 0.45) * localT,
              rot,
              ccw: false,
            );
          case EcTransitionGridRevealShape.roundedSquare:
            final rx = (c.hw + 0.45) * localT;
            final ry = (c.hh + 0.45) * localT;
            final roundT = ((1.0 - localT) / 0.35).clamp(0.0, 1.0);
            _addRoundedRectPoly(
              _maskPath,
              c.cx,
              c.cy,
              rx,
              ry,
              math.min(rx, ry) * roundT,
              rot,
              ccw: false,
            );
          case EcTransitionGridRevealShape.hexagon:
            _addHexagon(
              _maskPath,
              c.cx,
              c.cy,
              (c.hw + 0.55) * localT,
              rot,
              ccw: false,
            );
          case EcTransitionGridRevealShape.diamond:
            _addDiamond(
              _maskPath,
              c.cx,
              c.cy,
              (c.hw + 0.55) * localT,
              rot,
              ccw: false,
            );
          case EcTransitionGridRevealShape.blinds:
            final hw = grid.isHorizontalBlind
                ? c.hw + 0.45
                : (c.hw + 0.45) * localT;
            final hh = grid.isHorizontalBlind
                ? (c.hh + 0.45) * localT
                : c.hh + 0.45;
            _addQuad(_maskPath, c.cx, c.cy, hw, hh, 0.0, ccw: false);
        }
      }
    } else {
      for (var i = 0; i < cells.length; i++) {
        final c = cells[i];
        final localT = ((t - c.delayFactor * _stagger) / lifespan).clamp(
          0.0,
          1.0,
        );
        final hScale = 1.0 - localT;
        if (hScale >= 1.0 - 1e-4) continue;

        final seamPad = hScale <= 1e-4 ? 0.45 : 0.45 * (1.0 - hScale);
        switch (_shape) {
          case EcTransitionGridRevealShape.hexagon:
            _addHexagon(_maskPath, c.cx, c.cy, c.hw + seamPad, 0.0, ccw: false);
          case EcTransitionGridRevealShape.diamond:
            _addDiamond(_maskPath, c.cx, c.cy, c.hw + seamPad, 0.0, ccw: false);
          case EcTransitionGridRevealShape.circle:
          case EcTransitionGridRevealShape.square:
          case EcTransitionGridRevealShape.roundedSquare:
          case EcTransitionGridRevealShape.blinds:
            _addQuad(
              _maskPath,
              c.cx,
              c.cy,
              c.hw + seamPad,
              c.hh + seamPad,
              0.0,
              ccw: false,
            );
        }
        if (hScale <= 1e-4) continue;

        final spinT = ((0.7 - hScale) / 0.7).clamp(0.0, 1.0);
        final rot = angleRad * spinT;
        switch (_shape) {
          case EcTransitionGridRevealShape.circle:
            final rMax = math.sqrt(c.hw * c.hw + c.hh * c.hh) + 0.5;
            _addCcwClippedCircle(
              _maskPath,
              c.cx,
              c.cy,
              rMax * hScale,
              c.hw,
              c.hh,
            );
          case EcTransitionGridRevealShape.square:
            _addQuad(
              _maskPath,
              c.cx,
              c.cy,
              c.hw * hScale,
              c.hh * hScale,
              rot,
              ccw: true,
            );
          case EcTransitionGridRevealShape.roundedSquare:
            final rx = c.hw * hScale;
            final ry = c.hh * hScale;
            final roundT = ((1.0 - hScale) / 0.35).clamp(0.0, 1.0);
            _addRoundedRectPoly(
              _maskPath,
              c.cx,
              c.cy,
              rx,
              ry,
              math.min(rx, ry) * roundT,
              rot,
              ccw: true,
            );
          case EcTransitionGridRevealShape.hexagon:
            _addHexagon(_maskPath, c.cx, c.cy, c.hw * hScale, rot, ccw: true);
          case EcTransitionGridRevealShape.diamond:
            _addDiamond(_maskPath, c.cx, c.cy, c.hw * hScale, rot, ccw: true);
          case EcTransitionGridRevealShape.blinds:
            final hw = grid.isHorizontalBlind ? c.hw : c.hw * hScale;
            final hh = grid.isHorizontalBlind ? c.hh * hScale : c.hh;
            _addQuad(_maskPath, c.cx, c.cy, hw, hh, 0.0, ccw: true);
        }
      }
    }

    _hasActiveMaskPath = true;
    _maskPathSize = targetSize;
    return 1;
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
    final alpha = ui.Color.getAlphaFromOpacity(
      _computeFadeOpacity(_fadeStrength, 1.0 - t),
    );
    if (t <= 0.0 || alpha == 0) {
      clearLayers();
      return;
    }

    final maskState = _buildMaskForProgress(size, t);
    if (maskState == -1) {
      clearLayers();
      return;
    }

    void paintContent(PaintingContext ctx, Offset off) {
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

    if (maskState == 0) {
      _clipLayer.layer = null;
      paintContent(context, offset);
      return;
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
      _maskPath,
      paintContent,
      oldLayer: _clipLayer.layer,
    );
  }

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (isAtRest) {
      return super.hitTest(result, position: position);
    }
    final t = _animation.value.clamp(0.0, 1.0);
    final alpha = ui.Color.getAlphaFromOpacity(
      _computeFadeOpacity(_fadeStrength, 1.0 - t),
    );
    if (t <= 0.0 || alpha == 0) return false;
    if (_hasActiveMaskPath &&
        _maskPathSize == _cachedSize &&
        !_maskPath.contains(position)) {
      return false;
    }
    return super.hitTest(result, position: position);
  }
}
