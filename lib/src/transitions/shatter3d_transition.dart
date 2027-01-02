// shatter3d_transition.dart

part of '../ec_transition.dart';

final class _EcShatter3dTransition extends EcTransition {
  const _EcShatter3dTransition({
    this.shape = EcTransitionShatter3dShape.triangle,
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

  final EcTransitionShatter3dShape shape;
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
    shape: shape,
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
    required EcTransitionShatter3dShape shape,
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
    shape: shape,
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
          shape == other.shape &&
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
    shape,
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
// 3D wave-dissolving convex polygon mesh & renderer
// =============================================================================

// Pre-normalized studio directional light: normalize(-0.35, -0.55, 0.75).
const double _s3dLightX = -0.35224815547910035;
const double _s3dLightY = -0.553532815752872;
const double _s3dLightZ = 0.7548174760266436;

// Adaptive frosted slate fallback when child rasterization is unavailable.
const Color _s3dFallbackColor = Color(0xD894A3B8);

List<(double, double)> _clipHalfPlane(
  List<(double, double)> input,
  bool Function(double x, double y) inside,
  (double, double) Function(double ax, double ay, double bx, double by)
  intersect,
) {
  if (input.isEmpty) return const [];
  final out = <(double, double)>[];
  var prev = input.last;
  var prevIn = inside(prev.$1, prev.$2);
  for (final curr in input) {
    final currIn = inside(curr.$1, curr.$2);
    if (currIn) {
      if (!prevIn) out.add(intersect(prev.$1, prev.$2, curr.$1, curr.$2));
      out.add(curr);
    } else if (prevIn) {
      out.add(intersect(prev.$1, prev.$2, curr.$1, curr.$2));
    }
    prev = curr;
    prevIn = currIn;
  }
  return out;
}

List<(double, double)> _clipPolygonToRect(
  List<(double, double)> poly,
  double width,
  double height,
) {
  var pts = _clipHalfPlane(poly, (x, _) => x >= 0.0, (ax, ay, bx, by) {
    final dx = bx - ax;
    final t = dx.abs() < 1e-9 ? 0.0 : -ax / dx;
    return (0.0, ay + (by - ay) * t);
  });
  pts = _clipHalfPlane(pts, (x, _) => x <= width, (ax, ay, bx, by) {
    final dx = bx - ax;
    final t = dx.abs() < 1e-9 ? 0.0 : (width - ax) / dx;
    return (width, ay + (by - ay) * t);
  });
  pts = _clipHalfPlane(pts, (_, y) => y >= 0.0, (ax, ay, bx, by) {
    final dy = by - ay;
    final t = dy.abs() < 1e-9 ? 0.0 : -ay / dy;
    return (ax + (bx - ax) * t, 0.0);
  });
  pts = _clipHalfPlane(pts, (_, y) => y <= height, (ax, ay, bx, by) {
    final dy = by - ay;
    final t = dy.abs() < 1e-9 ? 0.0 : (height - ay) / dy;
    return (ax + (bx - ax) * t, height);
  });
  if (pts.length < 3) return const [];

  final dedup = <(double, double)>[];
  for (final p in pts) {
    if (dedup.isEmpty ||
        (p.$1 - dedup.last.$1).abs() + (p.$2 - dedup.last.$2).abs() >= 1e-4) {
      dedup.add(p);
    }
  }
  if (dedup.length >= 2 &&
      (dedup.first.$1 - dedup.last.$1).abs() +
              (dedup.first.$2 - dedup.last.$2).abs() <
          1e-4) {
    dedup.removeLast();
  }
  if (dedup.length < 3) return const [];
  return dedup;
}

final class _Shatter3dPiece {
  const _Shatter3dPiece({
    required this.vx,
    required this.vy,
    required this.lx,
    required this.ly,
    required this.vertexCount,
    required this.cx,
    required this.cy,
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

  final Float64List vx;
  final Float64List vy;
  final Float64List lx;
  final Float64List ly;
  final int vertexCount;
  final double cx;
  final double cy;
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
    required this.shape,
    required this.tileSize,
    required this.origin,
    required this.seed,
    required this.minScale,
    required this.maxScale,
    required this.rotation,
    required this.depth,
    required this.pieces,
    required this.order,
    required this.detached,
    required this.localRs,
    required this.worldZ,
  });

  final Size size;
  final EcTransitionShatter3dShape shape;
  final double tileSize;
  final Alignment origin;
  final int seed;
  final double minScale;
  final double maxScale;
  final double rotation;
  final double depth;
  final List<_Shatter3dPiece> pieces;
  final List<int> order;
  final List<bool> detached;
  final Float64List localRs;
  final Float64List worldZ;

  bool matches({
    required Size size,
    required EcTransitionShatter3dShape shape,
    required double tileSize,
    required Alignment origin,
    required int seed,
    required double minScale,
    required double maxScale,
    required double rotation,
    required double depth,
  }) =>
      this.size == size &&
      this.shape == shape &&
      this.tileSize == tileSize &&
      this.origin == origin &&
      this.seed == seed &&
      this.minScale == minScale &&
      this.maxScale == maxScale &&
      this.rotation == rotation &&
      this.depth == depth;

  static _Shatter3dMesh build({
    required Size size,
    required EcTransitionShatter3dShape shape,
    required double tileSize,
    required Alignment origin,
    required int seed,
    required double minScale,
    required double maxScale,
    required double rotation,
    required double depth,
  }) {
    final width = size.width;
    final height = size.height;
    final boundsCx = width * 0.5;
    final boundsCy = height * 0.5;
    final maxRadial = math.max(
      1.0,
      math.sqrt(boundsCx * boundsCx + boundsCy * boundsCy),
    );
    final maxRotRad = rotation * math.pi / 180.0;
    final scaleRange = math.max(0.001, maxScale - minScale);
    final originMag = math.sqrt(origin.x * origin.x + origin.y * origin.y);
    final isHorizontalStrip =
        shape == EcTransitionShatter3dShape.strip &&
        origin.y.abs() > origin.x.abs();
    final isVerticalStrip =
        shape == EcTransitionShatter3dShape.strip && !isHorizontalStrip;

    final pieces = <_Shatter3dPiece>[];

    void addPolygonPiece({
      required List<(double, double)> rawPoly,
      required int row,
      required int col,
      required int sub,
      bool clipToBounds = false,
    }) {
      var pts = clipToBounds
          ? _clipPolygonToRect(rawPoly, width, height)
          : rawPoly;
      if (pts.length < 3) return;

      var signedArea2 = 0.0;
      var cxSum = 0.0;
      var cySum = 0.0;
      final n = pts.length;
      for (var i = 0; i < n; i++) {
        final a = pts[i];
        final b = pts[(i + 1) % n];
        final cross = a.$1 * b.$2 - b.$1 * a.$2;
        signedArea2 += cross;
        cxSum += (a.$1 + b.$1) * cross;
        cySum += (a.$2 + b.$2) * cross;
      }
      final area = signedArea2.abs() * 0.5;
      if (area < 1.0) return;
      if (signedArea2 < 0.0) {
        pts = pts.reversed.toList();
        signedArea2 = -signedArea2;
        cxSum = -cxSum;
        cySum = -cySum;
      }

      final cx = (cxSum / (3.0 * signedArea2)).clamp(0.0, width);
      final cy = (cySum / (3.0 * signedArea2)).clamp(0.0, height);
      final nx = (cx / math.max(1.0, width)).clamp(0.0, 1.0);
      final ny = (cy / math.max(1.0, height)).clamp(0.0, 1.0);

      final vx = Float64List(n);
      final vy = Float64List(n);
      final lx = Float64List(n);
      final ly = Float64List(n);
      for (var i = 0; i < n; i++) {
        final px = pts[i].$1;
        final py = pts[i].$2;
        vx[i] = px;
        vy[i] = py;
        lx[i] = px - cx;
        ly[i] = py - cy;
      }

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
      if (isVerticalStrip) {
        rotX *= 0.35;
        final stripTilt = 0.45 * maxRotRad;
        if (maxRotRad > 1e-4 && rotY.abs() < stripTilt) {
          rotY = rotY < 0.0 ? -stripTilt : stripTilt;
        }
      } else if (isHorizontalStrip) {
        rotY *= 0.35;
        final stripTilt = 0.45 * maxRotRad;
        if (maxRotRad > 1e-4 && rotX.abs() < stripTilt) {
          rotX = rotX < 0.0 ? -stripTilt : stripTilt;
        }
      } else if (maxRotRad > 1e-4 && rotX.abs() + rotY.abs() < minTilt) {
        if (rotX.abs() > rotY.abs()) {
          rotX = rotX < 0.0 ? -minTilt : minTilt;
        } else {
          rotY = rotY < 0.0 ? -minTilt : minTilt;
        }
      }

      final targetZ = (randZ * 2.0 - 0.85) * depth;

      pieces.add(
        _Shatter3dPiece(
          vx: vx,
          vy: vy,
          lx: lx,
          ly: ly,
          vertexCount: n,
          cx: cx,
          cy: cy,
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
        ),
      );
    }

    switch (shape) {
      case EcTransitionShatter3dShape.triangle:
        final cols = (width / tileSize).round().clamp(2, 16);
        final rows = (height / tileSize).round().clamp(2, 16);
        final cellW = width / cols;
        final cellH = height / rows;
        for (var r = 0; r < rows; r++) {
          final yTop = r * cellH;
          final yBot = (r + 1) * cellH;
          for (var c = 0; c < cols; c++) {
            final xLeft = c * cellW;
            final xRight = (c + 1) * cellW;
            if ((r + c).isEven) {
              addPolygonPiece(
                rawPoly: [(xLeft, yTop), (xRight, yTop), (xRight, yBot)],
                row: r,
                col: c,
                sub: 0,
              );
              addPolygonPiece(
                rawPoly: [(xLeft, yTop), (xRight, yBot), (xLeft, yBot)],
                row: r,
                col: c,
                sub: 1,
              );
            } else {
              addPolygonPiece(
                rawPoly: [(xLeft, yTop), (xRight, yTop), (xLeft, yBot)],
                row: r,
                col: c,
                sub: 0,
              );
              addPolygonPiece(
                rawPoly: [(xRight, yTop), (xRight, yBot), (xLeft, yBot)],
                row: r,
                col: c,
                sub: 1,
              );
            }
          }
        }
      case EcTransitionShatter3dShape.square:
        final cols = (width / tileSize).round().clamp(2, 16);
        final rows = (height / tileSize).round().clamp(2, 16);
        final cellW = width / cols;
        final cellH = height / rows;
        for (var r = 0; r < rows; r++) {
          final yTop = r * cellH;
          final yBot = (r + 1) * cellH;
          for (var c = 0; c < cols; c++) {
            final xLeft = c * cellW;
            final xRight = (c + 1) * cellW;
            addPolygonPiece(
              rawPoly: [
                (xLeft, yTop),
                (xRight, yTop),
                (xRight, yBot),
                (xLeft, yBot),
              ],
              row: r,
              col: c,
              sub: 0,
            );
          }
        }
      case EcTransitionShatter3dShape.shard:
        final cols = (width / tileSize).round().clamp(2, 16);
        final rows = (height / tileSize).round().clamp(2, 16);
        final cellW = width / cols;
        final cellH = height / rows;
        final gridCols = cols + 1;
        final gridX = Float64List((rows + 1) * gridCols);
        final gridY = Float64List((rows + 1) * gridCols);
        for (var r = 0; r <= rows; r++) {
          for (var c = 0; c <= cols; c++) {
            final idx = r * gridCols + c;
            var x = c * cellW;
            var y = r * cellH;
            if (r > 0 && r < rows && c > 0 && c < cols) {
              x += (_shatterHash(r, c, 1, seed) * 2.0 - 1.0) * 0.32 * cellW;
              y += (_shatterHash(r, c, 2, seed) * 2.0 - 1.0) * 0.32 * cellH;
            }
            gridX[idx] = x;
            gridY[idx] = y;
          }
        }
        for (var r = 0; r < rows; r++) {
          for (var c = 0; c < cols; c++) {
            final tl = r * gridCols + c;
            final tr = tl + 1;
            final bl = (r + 1) * gridCols + c;
            final br = bl + 1;
            final pTl = (gridX[tl], gridY[tl]);
            final pTr = (gridX[tr], gridY[tr]);
            final pBl = (gridX[bl], gridY[bl]);
            final pBr = (gridX[br], gridY[br]);
            if ((r + c).isEven) {
              addPolygonPiece(rawPoly: [pTl, pTr, pBr], row: r, col: c, sub: 0);
              addPolygonPiece(rawPoly: [pTl, pBr, pBl], row: r, col: c, sub: 1);
            } else {
              addPolygonPiece(rawPoly: [pTl, pTr, pBl], row: r, col: c, sub: 0);
              addPolygonPiece(rawPoly: [pTr, pBr, pBl], row: r, col: c, sub: 1);
            }
          }
        }
      case EcTransitionShatter3dShape.strip:
        if (isHorizontalStrip) {
          final count = (height / tileSize).round().clamp(3, 18);
          final step = height / count;
          for (var r = 0; r < count; r++) {
            final y0 = r * step;
            final y1 = (r + 1) * step;
            addPolygonPiece(
              rawPoly: [(0.0, y0), (width, y0), (width, y1), (0.0, y1)],
              row: r,
              col: 0,
              sub: 0,
            );
          }
        } else {
          final count = (width / tileSize).round().clamp(3, 18);
          final step = width / count;
          for (var c = 0; c < count; c++) {
            final x0 = c * step;
            final x1 = (c + 1) * step;
            addPolygonPiece(
              rawPoly: [(x0, 0.0), (x1, 0.0), (x1, height), (x0, height)],
              row: 0,
              col: c,
              sub: 0,
            );
          }
        }
      case EcTransitionShatter3dShape.slice:
        final double angle;
        if (originMag < 1e-6) {
          angle = 0.38;
        } else {
          final slant = (_shatterHash(0, 0, 19, seed) * 2.0 - 1.0) * 0.38;
          angle = math.atan2(origin.y, origin.x) + slant;
        }
        final ax = math.cos(angle);
        final ay = math.sin(angle);
        final px = -ay;
        final py = ax;
        final corners = [
          (0.0, 0.0),
          (width, 0.0),
          (width, height),
          (0.0, height),
        ];
        var minP = double.infinity;
        var maxP = double.negativeInfinity;
        for (final pt in corners) {
          final proj = pt.$1 * ax + pt.$2 * ay;
          if (proj < minP) minP = proj;
          if (proj > maxP) maxP = proj;
        }
        final span = math.max(1.0, maxP - minP);
        final count = (span / tileSize).round().clamp(3, 16);
        final step = span / count;
        final cuts = Float64List(count + 1);
        cuts[0] = minP - 1.0;
        cuts[count] = maxP + 1.0;
        for (var k = 1; k < count; k++) {
          final jitter =
              (_shatterHash(k, 0, 21, seed) * 2.0 - 1.0) * 0.34 * step;
          cuts[k] = minP + k * step + jitter;
        }
        final perpCenter = boundsCx * px + boundsCy * py;
        final big = math.max(width, height) * 2.5 + 100.0;
        for (var k = 0; k < count; k++) {
          final c0 = cuts[k];
          final c1 = cuts[k + 1];
          final q0 = perpCenter - big;
          final q1 = perpCenter + big;
          addPolygonPiece(
            rawPoly: [
              (c0 * ax + q0 * px, c0 * ay + q0 * py),
              (c1 * ax + q0 * px, c1 * ay + q0 * py),
              (c1 * ax + q1 * px, c1 * ay + q1 * py),
              (c0 * ax + q1 * px, c0 * ay + q1 * py),
            ],
            row: k,
            col: 0,
            sub: 0,
            clipToBounds: true,
          );
        }
      case EcTransitionShatter3dShape.hexagon:
        final sqrt3 = math.sqrt(3.0);
        final minR = math.max(width / (1.5 * 14.0), height / (sqrt3 * 14.0));
        final rHex = math.max(12.0, math.max(tileSize * 0.62, minR));
        final dx = 1.5 * rHex;
        final dy = sqrt3 * rHex;
        final maxCol = (width / dx).ceil() + 1;
        final maxRow = (height / dy).ceil() + 1;
        for (var col = -1; col <= maxCol; col++) {
          final cx = col * dx;
          final yOff = col.isOdd ? dy * 0.5 : 0.0;
          for (var row = -1; row <= maxRow; row++) {
            final cy = row * dy + yOff;
            final hex = <(double, double)>[
              for (var k = 0; k < 6; k++)
                (
                  cx + rHex * math.cos(k * math.pi / 3.0),
                  cy + rHex * math.sin(k * math.pi / 3.0),
                ),
            ];
            addPolygonPiece(
              rawPoly: hex,
              row: row + 2,
              col: col + 2,
              sub: 0,
              clipToBounds: true,
            );
          }
        }
      case EcTransitionShatter3dShape.diamond:
        final h = math.max(
          12.0,
          math.max(tileSize * 0.72, math.max(width, height) / 14.0),
        );
        final maxR = (height / h).ceil() + 1;
        final maxC = (width / (2.0 * h)).ceil() + 1;
        for (var r = -1; r <= maxR; r++) {
          final cy = r * h;
          final xOff = r.isOdd ? h : 0.0;
          for (var c = -1; c <= maxC; c++) {
            final cx = c * 2.0 * h + xOff;
            addPolygonPiece(
              rawPoly: [(cx, cy - h), (cx + h, cy), (cx, cy + h), (cx - h, cy)],
              row: r + 2,
              col: c + 2,
              sub: 0,
              clipToBounds: true,
            );
          }
        }
    }

    final count = pieces.length;
    return _Shatter3dMesh(
      size: size,
      shape: shape,
      tileSize: tileSize,
      origin: origin,
      seed: seed,
      minScale: minScale,
      maxScale: maxScale,
      rotation: rotation,
      depth: depth,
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
    required this.shape,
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
  final EcTransitionShatter3dShape shape;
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
        shape: shape,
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
        shape: shape,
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
    required this._shape,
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
  EcTransitionShatter3dShape _shape;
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
    required EcTransitionShatter3dShape shape,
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
    _shape = shape;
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

  void _addExpandedPolygon(ui.Path path, _Shatter3dPiece p) {
    const pad = 0.45;
    for (var i = 0; i < p.vertexCount; i++) {
      final x = p.vx[i];
      final y = p.vy[i];
      final dx = x - p.cx;
      final dy = y - p.cy;
      final d = math.sqrt(dx * dx + dy * dy);
      final vx = d > 1e-4 ? x + (dx / d) * pad : x;
      final vy = d > 1e-4 ? y + (dy / d) * pad : y;
      if (i == 0) {
        path.moveTo(vx, vy);
      } else {
        path.lineTo(vx, vy);
      }
    }
    path.close();
  }

  void _paintFacets(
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

    final pieces = mesh.pieces;
    var totalVerts = 0;
    for (var k = 0; k < activeCount; k++) {
      totalVerts += (pieces[order[k]].vertexCount - 2) * 3;
    }
    if (totalVerts <= 0) return;

    final pos = Float32List(totalVerts * 2);
    final cols = Int32List(totalVerts);
    final uvs = useShader ? Float32List(totalVerts * 2) : null;
    final img = useShader ? _snapshot! : null;
    final imgW = img?.width.toDouble() ?? 1.0;
    final imgH = img?.height.toDouble() ?? 1.0;
    final vpX = size.width * 0.5;
    final vpY = size.height * 0.5;
    final hasPerspective = _perspective > 1e-6;
    final focal = hasPerspective ? 1.0 / _perspective : 1.0;
    final maxZ = focal * 0.78;
    final localRs = mesh.localRs;

    var vCursor = 0;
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

      final n = p.vertexCount;
      final projX = Float64List(n);
      final projY = Float64List(n);
      for (var m = 0; m < n; m++) {
        final sxLocal = p.lx[m] * pieceScale;
        final syLocal = p.ly[m] * pieceScale;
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
        projX[m] = vpX + (wx - vpX) * pScale;
        projY[m] = vpY + (wy - vpY) * pScale;
      }

      final sampleU = useShader
          ? (p.nx * imgW).clamp(0.5, math.max(0.5, imgW - 0.5)).toDouble()
          : 0.0;
      final sampleV = useShader
          ? (p.ny * imgH).clamp(0.5, math.max(0.5, imgH - 0.5)).toDouble()
          : 0.0;

      // Fan-triangulate the convex polygon around vertex 0.
      for (var t = 1; t < n - 1; t++) {
        final tri = [0, t, t + 1];
        for (final vi in tri) {
          final o = vCursor * 2;
          pos[o] = projX[vi];
          pos[o + 1] = projY[vi];
          cols[vCursor] = argb;
          if (uvs != null) {
            uvs[o] = sampleU;
            uvs[o + 1] = sampleV;
          }
          vCursor++;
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
          shape: _shape,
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
        shape: _shape,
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
      for (var i = 0; i < pieces.length; i++) {
        if (!detached[i]) {
          _addExpandedPolygon(_maskPath, pieces[i]);
        }
      }
      final minXY = -_clipOverflow;
      _clipLayer.layer = context.pushClipPath(
        needsCompositing,
        offset,
        Rect.fromLTRB(
          minXY,
          minXY,
          size.width + _clipOverflow,
          size.height + _clipOverflow,
        ),
        _maskPath,
        super.paint,
        oldLayer: _clipLayer.layer,
      );
    }

    _paintFacets(context.canvas, offset, mesh, activeCount, useShader);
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
