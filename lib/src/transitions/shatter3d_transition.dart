// shatter3d_transition.dart

part of '../ec_transition.dart';

final class _EcShatter3dTransition extends EcTransition {
  const _EcShatter3dTransition({
    this.tileSize = 44.0,
    this.scatter = 110.0,
    this.depth = 220.0,
    this.perspective = 0.0012,
    this.minScale = 0.35,
    this.maxScale = 1.25,
    this.rotation = 160.0,
    this.stagger = 0.50,
    this.solidifyRatio = 0.18,
    this.translateFactor = 0.65,
    this.fadeStrength = 1.0,
    this.clipOverflow = 48.0,
    this.color,
    this.secondaryColor,
    this.seed = 0,
  }) : assert(tileSize > 0.0, 'tileSize must be > 0.0.'),
       assert(scatter >= 0.0, 'scatter must be >= 0.0.'),
       assert(depth >= 0.0, 'depth must be >= 0.0.'),
       assert(perspective >= 0.0, 'perspective must be >= 0.0.'),
       assert(minScale >= 0.0, 'minScale must be >= 0.0.'),
       assert(maxScale >= minScale, 'maxScale must be >= minScale.'),
       assert(
         stagger >= 0.0 && stagger <= 0.85,
         'stagger must be between 0.0 and 0.85.',
       ),
       assert(
         solidifyRatio >= 0.0 && solidifyRatio <= 0.5,
         'solidifyRatio must be between 0.0 and 0.5.',
       ),
       assert(
         fadeStrength >= 0.0 && fadeStrength <= 1.0,
         'fadeStrength must be between 0.0 and 1.0.',
       ),
       assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');

  final double tileSize;
  final double scatter;
  final double depth;
  final double perspective;
  final double minScale;
  final double maxScale;
  final double rotation;
  final double stagger;
  final double solidifyRatio;
  final double translateFactor;
  final double fadeStrength;
  final double clipOverflow;
  final Color? color;
  final Color? secondaryColor;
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
    tileSize: tileSize,
    scatter: scatter,
    depth: depth,
    perspective: perspective,
    minScale: minScale,
    maxScale: maxScale,
    rotation: rotation,
    stagger: stagger,
    solidifyRatio: solidifyRatio,
    translateFactor: translateFactor,
    fadeStrength: fadeStrength,
    clipOverflow: clipOverflow,
    color: color,
    secondaryColor: secondaryColor,
    seed: seed,
    distance: distance,
    child: child,
  );

  static Widget _buildWidget({
    required Animation<double> animation,
    required Alignment resolvedOrigin,
    required double tileSize,
    required double scatter,
    required double depth,
    required double perspective,
    required double minScale,
    required double maxScale,
    required double rotation,
    required double stagger,
    required double solidifyRatio,
    required double translateFactor,
    required double fadeStrength,
    required double clipOverflow,
    required Color? color,
    required Color? secondaryColor,
    required int seed,
    double? distance,
    required Widget child,
  }) => _EcShatter3dTransitionWidget(
    animation: animation,
    origin: resolvedOrigin,
    tileSize: tileSize,
    scatter: scatter,
    depth: depth,
    perspective: perspective,
    minScale: minScale,
    maxScale: maxScale,
    rotation: rotation,
    stagger: stagger,
    solidifyRatio: solidifyRatio,
    translateFactor: translateFactor,
    fadeStrength: fadeStrength,
    clipOverflow: clipOverflow,
    color: color,
    secondaryColor: secondaryColor,
    seed: seed,
    distance: distance,
    child: child,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is _EcShatter3dTransition &&
          tileSize == other.tileSize &&
          scatter == other.scatter &&
          depth == other.depth &&
          perspective == other.perspective &&
          minScale == other.minScale &&
          maxScale == other.maxScale &&
          rotation == other.rotation &&
          stagger == other.stagger &&
          solidifyRatio == other.solidifyRatio &&
          translateFactor == other.translateFactor &&
          fadeStrength == other.fadeStrength &&
          clipOverflow == other.clipOverflow &&
          color == other.color &&
          secondaryColor == other.secondaryColor &&
          seed == other.seed;

  @override
  int get hashCode => Object.hash(
    runtimeType,
    tileSize,
    scatter,
    depth,
    perspective,
    minScale,
    maxScale,
    rotation,
    stagger,
    solidifyRatio,
    translateFactor,
    fadeStrength,
    clipOverflow,
    color,
    secondaryColor,
    seed,
  );
}

// =============================================================================
// 3D wave-dissolving triangle mesh & renderer
// =============================================================================

// Pre-normalized studio directional light: normalize(-0.35, -0.55, 0.75).
const double _s3dLightX = -0.35224815547910035;
const double _s3dLightY = -0.553532815752872;
const double _s3dLightZ = 0.7548174760266436;

// Adaptive frosted slate fallback when child rasterization is unavailable.
const Color _s3dFallbackColor = Color(0xD894A3B8);

final class _Shatter3dPiece {
  const _Shatter3dPiece({
    required this.row,
    required this.col,
    required this.sub,
    required this.x0,
    required this.y0,
    required this.x1,
    required this.y1,
    required this.x2,
    required this.y2,
    required this.cx,
    required this.cy,
    required this.lx0,
    required this.ly0,
    required this.lx1,
    required this.ly1,
    required this.lx2,
    required this.ly2,
    required this.nx,
    required this.ny,
    required this.delayFactor,
    required this.targetScale,
    required this.speed,
    required this.scatterX,
    required this.scatterY,
    required this.targetZ,
    required this.rotX,
    required this.rotY,
    required this.rotZ,
    required this.fadeEnd,
  });

  final int row;
  final int col;
  final int sub;
  final double x0;
  final double y0;
  final double x1;
  final double y1;
  final double x2;
  final double y2;
  final double cx;
  final double cy;
  final double lx0;
  final double ly0;
  final double lx1;
  final double ly1;
  final double lx2;
  final double ly2;
  final double nx;
  final double ny;
  final double delayFactor;
  final double targetScale;
  final double speed;
  final double scatterX;
  final double scatterY;
  final double targetZ;
  final double rotX;
  final double rotY;
  final double rotZ;
  final double fadeEnd;
}

final class _Shatter3dMesh {
  _Shatter3dMesh({
    required this.size,
    required this.tileSize,
    required this.origin,
    required this.seed,
    required this.minScale,
    required this.maxScale,
    required this.rotation,
    required this.depth,
    required this.rows,
    required this.cols,
    required this.cellW,
    required this.cellH,
    required this.pieces,
    required this.order,
    required this.detached,
    required this.localRs,
    required this.worldZ,
  });

  final Size size;
  final double tileSize;
  final Alignment origin;
  final int seed;
  final double minScale;
  final double maxScale;
  final double rotation;
  final double depth;
  final int rows;
  final int cols;
  final double cellW;
  final double cellH;
  final List<_Shatter3dPiece> pieces;
  final List<int> order;
  final List<bool> detached;
  final Float64List localRs;
  final Float64List worldZ;

  bool matches({
    required Size size,
    required double tileSize,
    required Alignment origin,
    required int seed,
    required double minScale,
    required double maxScale,
    required double rotation,
    required double depth,
  }) =>
      this.size == size &&
      this.tileSize == tileSize &&
      this.origin == origin &&
      this.seed == seed &&
      this.minScale == minScale &&
      this.maxScale == maxScale &&
      this.rotation == rotation &&
      this.depth == depth;

  static _Shatter3dMesh build({
    required Size size,
    required double tileSize,
    required Alignment origin,
    required int seed,
    required double minScale,
    required double maxScale,
    required double rotation,
    required double depth,
  }) {
    final cols = (size.width / tileSize).round().clamp(2, 16);
    final rows = (size.height / tileSize).round().clamp(2, 16);
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final boundsCx = size.width * 0.5;
    final boundsCy = size.height * 0.5;
    final maxRadial = math.max(
      1.0,
      math.sqrt(boundsCx * boundsCx + boundsCy * boundsCy),
    );
    final maxRotRad = rotation * math.pi / 180.0;
    final scaleRange = math.max(0.001, maxScale - minScale);
    final originMag = math.sqrt(origin.x * origin.x + origin.y * origin.y);

    final pieces = <_Shatter3dPiece>[];

    _Shatter3dPiece makePiece({
      required int row,
      required int col,
      required int sub,
      required double x0,
      required double y0,
      required double x1,
      required double y1,
      required double x2,
      required double y2,
    }) {
      final cx = (x0 + x1 + x2) / 3.0;
      final cy = (y0 + y1 + y2) / 3.0;
      final nx = (cx / math.max(1.0, size.width)).clamp(0.0, 1.0);
      final ny = (cy / math.max(1.0, size.height)).clamp(0.0, 1.0);

      final hBase = sub * 17;
      final randDelay = _shatterHash(row, col, hBase + 3, seed);
      final randScale = _shatterHash(row, col, hBase + 4, seed);
      final randSpeed = _shatterHash(row, col, hBase + 5, seed);
      final randAngle = _shatterHash(row, col, hBase + 6, seed);
      final randRx = _shatterHash(row, col, hBase + 7, seed);
      final randRy = _shatterHash(row, col, hBase + 8, seed);
      final randRz = _shatterHash(row, col, hBase + 9, seed);
      final randZ = _shatterHash(row, col, hBase + 10, seed);
      final randFade = _shatterHash(row, col, hBase + 11, seed);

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

      final delayFactor = (0.72 * directionalFactor + 0.28 * randDelay).clamp(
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

      var rotX = (randRx * 2.0 - 1.0) * maxRotRad;
      var rotY = (randRy * 2.0 - 1.0) * maxRotRad;
      final rotZ = (randRz * 2.0 - 1.0) * maxRotRad * 0.45;
      final minTilt = 0.35 * maxRotRad;
      if (maxRotRad > 1e-4 && rotX.abs() + rotY.abs() < minTilt) {
        if (rotX.abs() > rotY.abs()) {
          rotX = rotX < 0.0 ? -minTilt : minTilt;
        } else {
          rotY = rotY < 0.0 ? -minTilt : minTilt;
        }
      }

      final targetZ = (randZ * 2.0 - 0.85) * depth;

      return _Shatter3dPiece(
        row: row,
        col: col,
        sub: sub,
        x0: x0,
        y0: y0,
        x1: x1,
        y1: y1,
        x2: x2,
        y2: y2,
        cx: cx,
        cy: cy,
        lx0: x0 - cx,
        ly0: y0 - cy,
        lx1: x1 - cx,
        ly1: y1 - cy,
        lx2: x2 - cx,
        ly2: y2 - cy,
        nx: nx,
        ny: ny,
        delayFactor: delayFactor,
        targetScale: targetScale,
        speed: speed,
        scatterX: scatterX,
        scatterY: scatterY,
        targetZ: targetZ,
        rotX: rotX,
        rotY: rotY,
        rotZ: rotZ,
        fadeEnd: 0.72 + 0.28 * randFade,
      );
    }

    for (var r = 0; r < rows; r++) {
      final yTop = r * cellH;
      final yBot = (r + 1) * cellH;
      for (var c = 0; c < cols; c++) {
        final xLeft = c * cellW;
        final xRight = (c + 1) * cellW;
        if ((r + c).isEven) {
          pieces.add(
            makePiece(
              row: r,
              col: c,
              sub: 0,
              x0: xLeft,
              y0: yTop,
              x1: xRight,
              y1: yTop,
              x2: xRight,
              y2: yBot,
            ),
          );
          pieces.add(
            makePiece(
              row: r,
              col: c,
              sub: 1,
              x0: xLeft,
              y0: yTop,
              x1: xRight,
              y1: yBot,
              x2: xLeft,
              y2: yBot,
            ),
          );
        } else {
          pieces.add(
            makePiece(
              row: r,
              col: c,
              sub: 0,
              x0: xLeft,
              y0: yTop,
              x1: xRight,
              y1: yTop,
              x2: xLeft,
              y2: yBot,
            ),
          );
          pieces.add(
            makePiece(
              row: r,
              col: c,
              sub: 1,
              x0: xRight,
              y0: yTop,
              x1: xRight,
              y1: yBot,
              x2: xLeft,
              y2: yBot,
            ),
          );
        }
      }
    }

    final count = pieces.length;
    return _Shatter3dMesh(
      size: size,
      tileSize: tileSize,
      origin: origin,
      seed: seed,
      minScale: minScale,
      maxScale: maxScale,
      rotation: rotation,
      depth: depth,
      rows: rows,
      cols: cols,
      cellW: cellW,
      cellH: cellH,
      pieces: pieces,
      order: List<int>.filled(count, 0),
      detached: List<bool>.filled(count, false),
      localRs: Float64List(count),
      worldZ: Float64List(count),
    );
  }
}

final class _EcShatter3dTransitionWidget extends SingleChildRenderObjectWidget {
  const _EcShatter3dTransitionWidget({
    required this.animation,
    required this.origin,
    required this.tileSize,
    required this.scatter,
    required this.depth,
    required this.perspective,
    required this.minScale,
    required this.maxScale,
    required this.rotation,
    required this.stagger,
    required this.solidifyRatio,
    required this.translateFactor,
    required this.fadeStrength,
    required this.clipOverflow,
    required this.color,
    required this.secondaryColor,
    required this.seed,
    required this.distance,
    super.child,
  });

  final Animation<double> animation;
  final Alignment origin;
  final double tileSize;
  final double scatter;
  final double depth;
  final double perspective;
  final double minScale;
  final double maxScale;
  final double rotation;
  final double stagger;
  final double solidifyRatio;
  final double translateFactor;
  final double fadeStrength;
  final double clipOverflow;
  final Color? color;
  final Color? secondaryColor;
  final int seed;
  final double? distance;

  @override
  _RenderEcShatter3dTransition createRenderObject(BuildContext context) =>
      _RenderEcShatter3dTransition(
        animation: animation,
        origin: origin,
        tileSize: tileSize,
        scatter: scatter,
        depth: depth,
        perspective: perspective,
        minScale: minScale,
        maxScale: maxScale,
        rotation: rotation,
        stagger: stagger,
        solidifyRatio: solidifyRatio,
        translateFactor: translateFactor,
        fadeStrength: fadeStrength,
        clipOverflow: clipOverflow,
        color: color,
        secondaryColor: secondaryColor,
        seed: seed,
        distance: distance,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderEcShatter3dTransition renderObject,
  ) {
    renderObject
      ..animation = animation
      ..updateConfig(
        origin: origin,
        tileSize: tileSize,
        scatter: scatter,
        depth: depth,
        perspective: perspective,
        minScale: minScale,
        maxScale: maxScale,
        rotation: rotation,
        stagger: stagger,
        solidifyRatio: solidifyRatio,
        translateFactor: translateFactor,
        fadeStrength: fadeStrength,
        clipOverflow: clipOverflow,
        color: color,
        secondaryColor: secondaryColor,
        seed: seed,
        distance: distance,
      );
  }
}

final class _RenderEcShatter3dTransition extends _RenderEcTransitionBox {
  _RenderEcShatter3dTransition({
    required super.animation,
    required this._origin,
    required this._tileSize,
    required this._scatter,
    required this._depth,
    required this._perspective,
    required this._minScale,
    required this._maxScale,
    required this._rotation,
    required this._stagger,
    required this._solidifyRatio,
    required this._translateFactor,
    required this._fadeStrength,
    required this._clipOverflow,
    required this._color,
    required this._secondaryColor,
    required this._seed,
    required this._distance,
  });

  Alignment _origin;
  double _tileSize;
  double _scatter;
  double _depth;
  double _perspective;
  double _minScale;
  double _maxScale;
  double _rotation;
  double _stagger;
  double _solidifyRatio;
  double _translateFactor;
  double _fadeStrength;
  double _clipOverflow;
  Color? _color;
  Color? _secondaryColor;
  int _seed;
  double? _distance;

  final LayerHandle<ClipPathLayer> _clipLayer = LayerHandle<ClipPathLayer>();
  final Paint _verticesPaint = Paint()..color = const Color(0xFFFFFFFF);
  final ui.Path _maskPath = ui.Path();

  ui.Image? _snapshot;
  ui.ImageShader? _snapshotShader;
  Size? _snapshotSize;
  bool _snapshotUnsupported = false;
  _Shatter3dMesh? _mesh;

  void updateConfig({
    required Alignment origin,
    required double tileSize,
    required double scatter,
    required double depth,
    required double perspective,
    required double minScale,
    required double maxScale,
    required double rotation,
    required double stagger,
    required double solidifyRatio,
    required double translateFactor,
    required double fadeStrength,
    required double clipOverflow,
    required Color? color,
    required Color? secondaryColor,
    required int seed,
    required double? distance,
  }) {
    final snapshotInvalid = color != null || _color != color;
    _origin = origin;
    _tileSize = tileSize;
    _scatter = scatter;
    _depth = depth;
    _perspective = perspective;
    _minScale = minScale;
    _maxScale = maxScale;
    _rotation = rotation;
    _stagger = stagger;
    _solidifyRatio = solidifyRatio;
    _translateFactor = translateFactor;
    _fadeStrength = fadeStrength;
    _clipOverflow = clipOverflow;
    _color = color;
    _secondaryColor = secondaryColor;
    _seed = seed;
    _distance = distance;
    if (snapshotInvalid) {
      _disposeSnapshot();
    }
    markConfigChanged();
  }

  @override
  bool get isAtRest => _animation.value >= 1.0;

  @override
  bool computeNeedsCompositing() => false;

  void _disposeSnapshot() {
    _snapshot?.dispose();
    _snapshot = null;
    _snapshotShader = null;
    _snapshotSize = null;
    _snapshotUnsupported = false;
  }

  @override
  void clearLayers() {
    _clipLayer.layer = null;
    _verticesPaint.shader = null;
    _disposeSnapshot();
    _mesh = null;
  }

  @override
  void detach() {
    _disposeSnapshot();
    super.detach();
  }

  bool _ensureSampleSnapshot() {
    if (_color != null) return false;
    if (_snapshot != null && _snapshotShader != null && _snapshotSize == size) {
      return true;
    }
    if (_snapshotUnsupported && _snapshotSize == size) {
      return false;
    }
    _disposeSnapshot();
    if (size.isEmpty || size.width <= 0.0 || size.height <= 0.0) return false;

    final layer = OffsetLayer();
    final bounds = Rect.fromLTWH(0.0, 0.0, size.width, size.height);
    final childContext = _EcSnapshotPaintingContext(layer, bounds);
    super.paint(childContext, Offset.zero);
    childContext.finishRecording();
    if (!layer.supportsRasterization()) {
      layer.dispose();
      _snapshotUnsupported = true;
      _snapshotSize = size;
      return false;
    }

    final maxDim = math.max(size.width, size.height);
    final minDim = math.max(1.0, math.min(size.width, size.height));
    final samplePixelRatio = math
        .max(16.0 / maxDim, 2.0 / minDim)
        .clamp(1e-4, 1.0);
    final image = layer.toImageSync(bounds, pixelRatio: samplePixelRatio);
    layer.dispose();
    if (image.width <= 0 || image.height <= 0) {
      image.dispose();
      _snapshotUnsupported = true;
      _snapshotSize = size;
      return false;
    }
    _snapshot = image;
    _snapshotShader = ui.ImageShader(
      image,
      ui.TileMode.clamp,
      ui.TileMode.clamp,
      Float64List.fromList(Matrix4.identity().storage),
      filterQuality: .medium,
    );
    _snapshotSize = size;
    return true;
  }

  Color _sampleExplicitColor(double nx, double ny) {
    final start = _color ?? _s3dFallbackColor;
    final end = _secondaryColor;
    if (end == null) return start;
    final ox = _origin.x;
    final oy = _origin.y;
    final mag = math.sqrt(ox * ox + oy * oy);
    final double t;
    if (mag < 1e-6) {
      t = ((nx + ny) * 0.5).clamp(0.0, 1.0);
    } else {
      final ux = ox / mag;
      final uy = oy / mag;
      final dot = (nx - 0.5) * ux + (ny - 0.5) * uy;
      final maxProj = 0.5 * (ux.abs() + uy.abs());
      t = (0.5 + dot / (2.0 * maxProj)).clamp(0.0, 1.0);
    }
    return Color.lerp(start, end, t) ?? start;
  }

  void _addExpandedTriangle(ui.Path path, _Shatter3dPiece p) {
    const pad = 0.4;
    void addVert(double x, double y, bool move) {
      final dx = x - p.cx;
      final dy = y - p.cy;
      final d = math.sqrt(dx * dx + dy * dy);
      final vx = d > 1e-4 ? x + (dx / d) * pad : x;
      final vy = d > 1e-4 ? y + (dy / d) * pad : y;
      if (move) {
        path.moveTo(vx, vy);
      } else {
        path.lineTo(vx, vy);
      }
    }

    addVert(p.x0, p.y0, true);
    addVert(p.x1, p.y1, false);
    addVert(p.x2, p.y2, false);
    path.close();
  }

  void _paintTriangles(
    Canvas canvas,
    Offset offset,
    _Shatter3dMesh mesh,
    int activeCount,
    bool useShader,
  ) {
    if (activeCount == 0) return;

    final order = mesh.order;
    final worldZ = mesh.worldZ;
    // Insertion sort ascending by worldZ (farthest -Z drawn first).
    for (var i = 1; i < activeCount; i++) {
      final keyIdx = order[i];
      final keyZ = worldZ[keyIdx];
      var j = i - 1;
      while (j >= 0 && worldZ[order[j]] > keyZ) {
        order[j + 1] = order[j];
        j--;
      }
      order[j + 1] = keyIdx;
    }

    final vertexCount = activeCount * 3;
    final pos = Float32List(vertexCount * 2);
    final cols = Int32List(vertexCount);
    final uvs = useShader ? Float32List(vertexCount * 2) : null;
    final img = useShader ? _snapshot! : null;
    final imgW = img?.width.toDouble() ?? 1.0;
    final imgH = img?.height.toDouble() ?? 1.0;
    final vpX = size.width * 0.5;
    final vpY = size.height * 0.5;
    final hasPerspective = _perspective > 1e-6;
    final focal = hasPerspective ? 1.0 / _perspective : 1.0;
    final maxZ = focal * 0.78;
    final pieces = mesh.pieces;
    final localRs = mesh.localRs;

    for (var k = 0; k < activeCount; k++) {
      final idx = order[k];
      final p = pieces[idx];
      final localR = localRs[idx];

      final double flyT;
      final double opacityMul;
      if (localR < _solidifyRatio && _solidifyRatio > 0.0) {
        flyT = 0.0;
        opacityMul = (localR / _solidifyRatio).clamp(0.0, 1.0);
      } else {
        flyT = _solidifyRatio < 1.0
            ? ((localR - _solidifyRatio) / (1.0 - _solidifyRatio)).clamp(
                0.0,
                1.0,
              )
            : 1.0;
        final fadeProgress = (flyT / p.fadeEnd).clamp(0.0, 1.0);
        opacityMul = (1.0 - _fadeStrength * fadeProgress).clamp(0.0, 1.0);
      }

      final flightCurve = flyT * (0.4 + 0.6 * flyT);
      final pieceScale = math.max(0.0, 1.0 + (p.targetScale - 1.0) * flyT);
      final drift = _computeTranslationOffset(
        size,
        _origin,
        flightCurve,
        _translateFactor,
        _distance,
      );
      final worldCx =
          p.cx +
          drift.dx * p.speed +
          p.scatterX * _scatter * p.speed * flightCurve;
      final worldCy =
          p.cy +
          drift.dy * p.speed +
          p.scatterY * _scatter * p.speed * flightCurve;
      final worldCz = p.targetZ * p.speed * flightCurve;

      final ax = p.rotX * flyT;
      final ay = p.rotY * flyT;
      final az = p.rotZ * flyT;
      final cosX = math.cos(ax);
      final sinX = math.sin(ax);
      final cosY = math.cos(ay);
      final sinY = math.sin(ay);
      final cosZ = math.cos(az);
      final sinZ = math.sin(az);

      // R = Rz * Ry * Rx applied to local basis vectors ex=(1,0,0), ey=(0,1,0), ez=(0,0,1).
      final exX = cosZ * cosY;
      final exY = sinZ * cosY;
      final exZ = -sinY;

      final eyX = cosZ * sinY * sinX - sinZ * cosX;
      final eyY = sinZ * sinY * sinX + cosZ * cosX;
      final eyZ = cosY * sinX;

      var normX = cosZ * sinY * cosX + sinZ * sinX;
      var normY = sinZ * sinY * cosX - cosZ * sinX;
      var normZ = cosY * cosX;

      final shadingBlend = (flyT * 4.0).clamp(0.0, 1.0);
      final double backTint;
      if (normZ < 0.0) {
        normX = -normX;
        normY = -normY;
        normZ = -normZ;
        backTint = 0.82;
      } else {
        backTint = 1.0;
      }
      final ndotl =
          (normX * _s3dLightX + normY * _s3dLightY + normZ * _s3dLightZ).clamp(
            0.0,
            1.0,
          );
      final litFactor =
          1.0 + shadingBlend * (((0.66 + 0.38 * ndotl) * backTint) - 1.0);
      final spec =
          shadingBlend *
          math.pow(ndotl, 10.0).toDouble() *
          0.22 *
          math.sin(flyT * math.pi);

      final int argb;
      if (useShader) {
        final baseR = (255.0 * litFactor + 255.0 * spec).round().clamp(0, 255);
        final baseG = (255.0 * litFactor + 255.0 * spec).round().clamp(0, 255);
        final baseB = (255.0 * litFactor + 255.0 * spec).round().clamp(0, 255);
        final a = (255.0 * opacityMul).round().clamp(0, 255);
        argb = (a << 24) | (baseR << 16) | (baseG << 8) | baseB;
      } else {
        final base = _sampleExplicitColor(p.nx, p.ny);
        final baseR = ((base.r * 255.0) * litFactor + 255.0 * spec)
            .round()
            .clamp(0, 255);
        final baseG = ((base.g * 255.0) * litFactor + 255.0 * spec)
            .round()
            .clamp(0, 255);
        final baseB = ((base.b * 255.0) * litFactor + 255.0 * spec)
            .round()
            .clamp(0, 255);
        final a = (base.a * 255.0 * opacityMul).round().clamp(0, 255);
        argb = (a << 24) | (baseR << 16) | (baseG << 8) | baseB;
      }

      final vBase = k * 3;
      final lxList = [p.lx0, p.lx1, p.lx2];
      final lyList = [p.ly0, p.ly1, p.ly2];
      final sampleU = useShader
          ? (p.nx * imgW).clamp(0.5, math.max(0.5, imgW - 0.5))
          : 0.0;
      final sampleV = useShader
          ? (p.ny * imgH).clamp(0.5, math.max(0.5, imgH - 0.5))
          : 0.0;

      for (var m = 0; m < 3; m++) {
        final sxLocal = lxList[m] * pieceScale;
        final syLocal = lyList[m] * pieceScale;
        final wx = worldCx + sxLocal * exX + syLocal * eyX;
        final wy = worldCy + sxLocal * exY + syLocal * eyY;
        final wz = worldCz + sxLocal * exZ + syLocal * eyZ;
        final double pScale;
        if (hasPerspective) {
          final zClamped = math.min(wz, maxZ);
          pScale = focal / (focal - zClamped);
        } else {
          pScale = 1.0;
        }
        final o = (vBase + m) * 2;
        pos[o] = vpX + (wx - vpX) * pScale;
        pos[o + 1] = vpY + (wy - vpY) * pScale;
        cols[vBase + m] = argb;
        if (uvs != null) {
          uvs[o] = sampleU.toDouble();
          uvs[o + 1] = sampleV.toDouble();
        }
      }
    }

    final vertices = ui.Vertices.raw(
      ui.VertexMode.triangles,
      pos,
      textureCoordinates: uvs,
      colors: cols,
    );
    _verticesPaint.shader = useShader ? _snapshotShader : null;
    if (offset != Offset.zero) {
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
    if (size.isEmpty || size.width <= 0.0 || size.height <= 0.0) {
      return;
    }

    final r = remaining.clamp(0.0, 1.0);
    if (r >= 1.0 && _fadeStrength >= 1.0) {
      _clipLayer.layer = null;
      return;
    }

    final useShader = _ensureSampleSnapshot();
    var mesh = _mesh;
    if (mesh == null ||
        !mesh.matches(
          size: size,
          tileSize: _tileSize,
          origin: _origin,
          seed: _seed,
          minScale: _minScale,
          maxScale: _maxScale,
          rotation: _rotation,
          depth: _depth,
        )) {
      mesh = _Shatter3dMesh.build(
        size: size,
        tileSize: _tileSize,
        origin: _origin,
        seed: _seed,
        minScale: _minScale,
        maxScale: _maxScale,
        rotation: _rotation,
        depth: _depth,
      );
      _mesh = mesh;
    }

    final lifespan = 1.0 - _stagger;
    final pieces = mesh.pieces;
    final detached = mesh.detached;
    final localRs = mesh.localRs;
    final worldZ = mesh.worldZ;
    final order = mesh.order;

    var detachedCount = 0;
    var intactCount = 0;
    var activeCount = 0;

    for (var i = 0; i < pieces.length; i++) {
      final p = pieces[i];
      final localR = ((r - p.delayFactor * _stagger) / lifespan).clamp(
        0.0,
        1.0,
      );
      localRs[i] = localR;
      final isDetached = localR >= _solidifyRatio;
      detached[i] = isDetached;
      if (isDetached) {
        detachedCount++;
      } else {
        intactCount++;
      }
      if (localR > 0.0) {
        final double flyT;
        if (localR < _solidifyRatio && _solidifyRatio > 0.0) {
          flyT = 0.0;
        } else {
          flyT = _solidifyRatio < 1.0
              ? ((localR - _solidifyRatio) / (1.0 - _solidifyRatio)).clamp(
                  0.0,
                  1.0,
                )
              : 1.0;
        }
        final flightCurve = flyT * (0.4 + 0.6 * flyT);
        worldZ[i] = p.targetZ * p.speed * flightCurve;
        order[activeCount++] = i;
      }
    }

    if (detachedCount == 0) {
      _clipLayer.layer = null;
      super.paint(context, offset);
    } else if (intactCount == 0) {
      _clipLayer.layer = null;
    } else {
      _maskPath.reset();
      const pad = 0.4;
      final maxW = size.width + _clipOverflow;
      final maxH = size.height + _clipOverflow;
      final minXY = -_clipOverflow;
      for (var rIdx = 0; rIdx < mesh.rows; rIdx++) {
        for (var cIdx = 0; cIdx < mesh.cols; cIdx++) {
          final i0 = (rIdx * mesh.cols + cIdx) * 2;
          final i1 = i0 + 1;
          final d0 = detached[i0];
          final d1 = detached[i1];
          if (!d0 && !d1) {
            final left = math.max(minXY, cIdx * mesh.cellW - pad);
            final top = math.max(minXY, rIdx * mesh.cellH - pad);
            final right = math.min(maxW, (cIdx + 1) * mesh.cellW + pad);
            final bottom = math.min(maxH, (rIdx + 1) * mesh.cellH + pad);
            _maskPath.addRect(Rect.fromLTRB(left, top, right, bottom));
          } else if (!d0) {
            _addExpandedTriangle(_maskPath, pieces[i0]);
          } else if (!d1) {
            _addExpandedTriangle(_maskPath, pieces[i1]);
          }
        }
      }
      _clipLayer.layer = context.pushClipPath(
        needsCompositing,
        offset,
        Rect.fromLTRB(minXY, minXY, maxW, maxH),
        _maskPath,
        super.paint,
        oldLayer: _clipLayer.layer,
      );
    }

    _paintTriangles(context.canvas, offset, mesh, activeCount, useShader);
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
