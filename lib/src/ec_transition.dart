// ec_transition.dart

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

part 'render_ec_transition.dart';
part 'transitions/core_transitions.dart';
part 'transitions/slide_transitions.dart';
part 'transitions/transform_3d_transitions.dart';
part 'transitions/reveal_transitions.dart';
part 'transitions/dynamic_transitions.dart';
part 'transitions/shatter_transition.dart';
part 'transitions/shatter3d_transition.dart';
part 'transitions/grid_reveal_transition.dart';

/// Fragment geometry used by [EcTransition.shatter].
enum EcShatterShape {
  /// Axis-aligned square/tile fragments (2 triangles moving as a single block).
  square,

  /// Grid cells split along alternating diagonals into independent triangles.
  triangle,

  /// Deterministically jittered irregular triangular glass-like shards.
  shard,
}

/// Facet geometry used by [EcTransition.shatter3d].
///
/// Shapes that extend beyond the widget bounds ([slice], [hexagon], and
/// [diamond]) are clipped flush to the widget rectangle using
/// Sutherland–Hodgman convex-polygon clipping so resting/intact edges stay
/// perfectly aligned with zero gaps.
enum EcTransitionShatter3dShape {
  /// Grid cells split along alternating diagonals into triangles.
  triangle,

  /// Axis-aligned square/tile blocks flipping in 3D space.
  square,

  /// Deterministically jittered irregular triangular glass-like shards.
  shard,

  /// Parallel 3D louver strips oriented along the motion `origin`.
  strip,

  /// Irregular variable-width slanted strips clipped flush to the bounds.
  slice,

  /// Flat-top regular honeycomb hexagons clipped flush along the border.
  hexagon,

  /// 45° diamond lattice facets clipped flush along the border.
  diamond,
}

/// Cell geometry used by [EcTransition.gridReveal].
///
/// Unlike [EcTransitionShatter3dShape] (which requires strictly seamless
/// tiling for flying 3D facets), [EcTransitionGridRevealShape] supports both
/// perforated halftone grids ([circle], [roundedSquare]) and regular lattice
/// reveals ([square], [hexagon], [diamond], [blinds]) that scale in place.
enum EcTransitionGridRevealShape {
  /// 2D grid of circles whose max radius `hypot(cellW/2, cellH/2)` seals each
  /// cell at rest and shrinks through halftone perforations to pinpoints.
  circle,

  /// 2D grid of axis-aligned square/tile cells scaling in place (supports
  /// `angle` spin).
  square,

  /// 2D grid of flush squares that smoothly morph into rounded squares and
  /// circles as they shrink.
  roundedSquare,

  /// Flat-top honeycomb lattice of regular hexagons scaling in place.
  hexagon,

  /// Staggered 45° diamond lattice scaling in place.
  diamond,

  /// Parallel louver slats oriented from `origin` (vertical for horizontal
  /// and center origins, horizontal for vertical origins).
  blinds,
}

/// Signature for a custom widget transition driven by a standard Flutter
/// [Animation] (`0.0` = closed/dismissed, `1.0` = open/completed) and a 2D
/// [AlignmentGeometry] [origin].
typedef EcTransitionBuilder = Widget Function(
  BuildContext context,
  Animation<double> animation,
  AlignmentGeometry origin,
  double? distance,
  Widget child,
);

/// Reusable, const-constructible widget transition configuration and static
/// transition builder collection.
///
/// Works directly with Flutter's standard [Animation<double>] and
/// [AlignmentGeometry] origins (4 edges, center, 4 corners, arbitrary 2D
/// coordinates, or RTL-aware [AlignmentDirectional]), with no subclassing
/// required. Built-in transitions drive specialized [RenderProxyBox] objects
/// directly from [Animation] listeners without per-frame `setState` or widget
/// rebuilds, and short-circuit to zero compositing/layer overhead at rest
/// (`animation.value == 1.0`).
sealed class EcTransition {
  const EcTransition();

  // ---------------------------------------------------------------------------
  // Core / Meta transitions
  // ---------------------------------------------------------------------------

  /// A no-op transition that returns [child] unchanged.
  const factory EcTransition.none() = _EcNoneTransition;

  /// Custom transition backed by an [EcTransitionBuilder].
  const factory EcTransition.custom(EcTransitionBuilder builder) =
      _EcCustomTransition;

  /// Composes multiple [transitions] into a single nested pipeline.
  ///
  /// The first element in [transitions] wraps the outermost layer and the last
  /// wraps [child] directly.
  const factory EcTransition.compose(List<EcTransition> transitions) =
      _EcComposeTransition;

  // ---------------------------------------------------------------------------
  // Slide / Scale / Fade transitions
  // ---------------------------------------------------------------------------

  /// Directional slide transition along [origin] with optional fade.
  ///
  /// * [translateFactor]: Translation multiplier relative to the child's own
  ///   size (when `distance` is `null`) or to `distance` (when provided).
  ///   Defaults to `1.0`.
  /// * [fadeStrength]: Fade intensity (`0.0` to `1.0`). `0.0` disables fading.
  const factory EcTransition.slide({
    double translateFactor,
    double fadeStrength,
  }) = _EcSlideTransition;

  /// Floating scale transition anchored to [anchor] (defaults to [origin]),
  /// with optional directional translation and fade.
  ///
  /// * [scale]: Target scale when `animation.value == 0.0`. Defaults to `0.9`.
  ///   Pass values `> 1.0` to drop in from the foreground, or pass
  ///   `origin: Alignment.center` / `anchor: Alignment.center` for a centered
  ///   zoom effect.
  /// * [anchor]: Scale pivot override. Defaults to the resolved [origin].
  /// * [translateFactor]: Translation multiplier. When `null`, defaults to
  ///   `1.0` when `distance` is provided and `0.0` when `distance` is `null`.
  /// * [fadeStrength]: Fade intensity (`0.0` to `1.0`). `0.0` disables fading.
  const factory EcTransition.float({
    double scale,
    AlignmentGeometry? anchor,
    double? translateFactor,
    double fadeStrength,
  }) = _EcFloatTransition;

  /// Opacity fade transition from [minOpacity] (`0.0`) to `1.0`.
  const factory EcTransition.fade({double minOpacity}) = _EcFadeTransition;

  /// Axis-aware scale transition along [origin], with optional translation and
  /// fade.
  ///
  /// Scales horizontally on left/right origins, vertically on top/bottom
  /// origins, and uniformly in 2D on center or diagonal corner origins.
  ///
  /// * [anchor]: Scale pivot override. Defaults to the resolved [origin].
  /// * [translateFactor]: Translation multiplier. When `null`, defaults to
  ///   `1.0` when `distance` is provided and `0.0` when `distance` is `null`.
  const factory EcTransition.stretch({
    double minScale,
    AlignmentGeometry? anchor,
    double? translateFactor,
    double fadeStrength,
  }) = _EcStretchTransition;

  // ---------------------------------------------------------------------------
  // 3D & 2D Spatial transitions
  // ---------------------------------------------------------------------------

  /// 3D perspective rotation transition hinged on [anchor] (defaults to
  /// [origin], or `-origin` when [oppositeOrigin] is `true`), with optional
  /// scaling, translation, back-face culling, and fade.
  ///
  /// When [rotationAxis] is `null`, left/right (and center) origins rotate
  /// around the Y axis, top/bottom origins rotate around the X axis, and
  /// diagonal origins rotate around the perpendicular in-plane 3D axis. Set
  /// [rotationAxis] to override the axis explicitly (e.g., `Axis.horizontal`
  /// for pitch/tilt on all sides). Pass a negative [angle] to invert the
  /// rotation direction.
  ///
  /// * [hideBack]: When `true`, skips painting and hit-testing while the
  ///   rotation angle magnitude is `>= 90°` (useful for card flips).
  const factory EcTransition.perspective({
    double scale,
    double angle,
    double perspective,
    AlignmentGeometry? anchor,
    bool oppositeOrigin,
    Axis? rotationAxis,
    bool hideBack,
    double translateFactor,
    double fadeStrength,
  }) = _EcPerspectiveTransition;

  /// 2D Z-axis rotation transition with optional scaling, translation, and
  /// fade.
  ///
  /// Pass a negative [angle] to invert the rotation direction.
  const factory EcTransition.rotate({
    double scale,
    double angle,
    AlignmentGeometry? anchor,
    double translateFactor,
    double fadeStrength,
  }) = _EcRotateTransition;

  // ---------------------------------------------------------------------------
  // Clip & Reveal transitions
  // ---------------------------------------------------------------------------

  /// Rectangular clip reveal expanding from [origin] (edge, center, or corner),
  /// with optional inner-content parallax offset, fade, and overflow margin.
  ///
  /// * [parallaxFactor]: Inner translation multiplier relative to the child's
  ///   size (when `distance` is `null`) or to `distance` (when provided).
  ///   Defaults to `0.0` (pure wipe with no inner shift).
  /// * [clipOverflow]: Extra padding (in logical pixels) added around all four
  ///   sides of the clip region so overflowing `BoxShadow` decorations are not
  ///   hard-clipped or popped in at rest. Defaults to `0.0`.
  const factory EcTransition.wipe({
    double parallaxFactor,
    double fadeStrength,
    double clipOverflow,
  }) = _EcWipeTransition;

  /// Expanding circular reveal clipped from [anchor] (defaults to [origin])
  /// out to the farthest corner.
  ///
  /// * [clipOverflow]: Extra padding (in logical pixels) added around the
  ///   child bounds so overflowing `BoxShadow` decorations are included in the
  ///   circular reveal. Defaults to `0.0`.
  const factory EcTransition.circularReveal({
    AlignmentGeometry? anchor,
    double minRadius,
    double fadeStrength,
    double clipOverflow,
  }) = _EcCircularRevealTransition;

  /// Rounded-pill morph reveal expanding from [anchor] (defaults to [origin])
  /// to the full bounds.
  ///
  /// * [endRadius]: Corner radius at `animation.value == 1.0`. Defaults to
  ///   `0.0`. Match the child's corner radius to prevent corner shadows from
  ///   flashing inside the clip.
  /// * [clipOverflow]: Extra padding (in logical pixels) added around all four
  ///   sides of the clip region so overflowing `BoxShadow` decorations are not
  ///   hard-clipped. Defaults to `0.0`.
  const factory EcTransition.pillReveal({
    double startRadius,
    double endRadius,
    double crossAxisScale,
    AlignmentGeometry? anchor,
    double fadeStrength,
    double clipOverflow,
  }) = _EcPillRevealTransition;

  /// Center-out split rectangular reveal along [axis] (when `null`, splits
  /// horizontally on left/right origins, vertically on top/bottom origins, and
  /// expands in 2D from the center on center/corner origins).
  ///
  /// * [clipOverflow]: Extra padding (in logical pixels) added around all four
  ///   sides of the clip region so overflowing `BoxShadow` decorations are not
  ///   hard-clipped. Defaults to `0.0`.
  const factory EcTransition.curtain({
    Axis? axis,
    double fadeStrength,
    double clipOverflow,
  }) = _EcCurtainTransition;

  /// Perforated / grid-array mask reveal transition supporting 6 geometries
  /// via [shape] (defaulting to [EcTransitionGridRevealShape.circle]).
  ///
  /// Renders all cells (or inverted perforation holes when [invert] is `true`)
  /// inside a single `ClipPath` with `PathFillType.nonZero` winding — zero
  /// `saveLayer` overhead and zero hairline overlap artifacts.
  ///
  /// * [shape]: Cell geometry ([EcTransitionGridRevealShape.circle],
  ///   [EcTransitionGridRevealShape.square],
  ///   [EcTransitionGridRevealShape.roundedSquare],
  ///   [EcTransitionGridRevealShape.hexagon],
  ///   [EcTransitionGridRevealShape.diamond], or
  ///   [EcTransitionGridRevealShape.blinds]). Defaults to
  ///   [EcTransitionGridRevealShape.circle].
  /// * [tileSize]: Approximate cell span in logical pixels (`> 0.0`). Defaults
  ///   to `36.0`.
  /// * [stagger]: Fraction of animation duration spent staggering cell start
  ///   times (`0.0` to `0.85`). Defaults to `0.50`.
  /// * [randomness]: Blend between directional wave (`0.0`) and deterministic
  ///   hash scatter (`1.0`). Defaults to `0.18`.
  /// * [angle]: Maximum per-cell spin angle in degrees while scaling. Defaults
  ///   to `0.0`.
  /// * [invert]: When `true`, cuts shrinking perforation holes out of each cell
  ///   so the background reveals through a lattice grid. Defaults to `false`.
  /// * [fadeStrength]: Optional global fade intensity (`0.0` to `1.0`).
  ///   Defaults to `0.0`.
  /// * [clipOverflow]: Extra padding in logical pixels around the child bounds
  ///   so overflowing shadows are preserved (`>= 0.0`). Defaults to `0.0`.
  /// * [seed]: Deterministic seed controlling randomized cell delays.
  const factory EcTransition.gridReveal({
    EcTransitionGridRevealShape shape,
    double tileSize,
    double stagger,
    double randomness,
    double angle,
    bool invert,
    double fadeStrength,
    double clipOverflow,
    int seed,
  }) = _EcGridRevealTransition;

  // ---------------------------------------------------------------------------
  // Optical & Kinetic transitions
  // ---------------------------------------------------------------------------

  /// Gaussian focus blur transition resolving to sharp at rest, with optional
  /// scale, translation along [origin], and fade.
  ///
  /// Uses [ui.ImageFilter.blur] on the child itself (not a `BackdropFilter`).
  ///
  /// * [translateFactor]: Translation multiplier. When `null`, defaults to
  ///   `1.0` when `distance` is provided and `0.0` when `distance` is `null`.
  const factory EcTransition.blur({
    double sigma,
    double scale,
    double? translateFactor,
    double fadeStrength,
    ui.TileMode tileMode,
  }) = _EcBlurTransition;

  /// Kinetic velocity shear transition peaking mid-flight and settling to zero
  /// at rest.
  const factory EcTransition.skew({
    double skew,
    double translateFactor,
    double fadeStrength,
  }) = _EcSkewTransition;

  /// Parabolic arc flight transition combining translation along [origin] with
  /// a perpendicular sine curve and optional Z rotation.
  const factory EcTransition.arc({
    double arcOffset,
    double translateFactor,
    double angle,
    double fadeStrength,
  }) = _EcArcTransition;

  /// Snapshot-based fragment shatter transition that splits the child into
  /// square, triangular, or irregular shard pieces flying at varying speeds,
  /// delays, rotations, and target scales in a single `drawVertices` call.
  ///
  /// Captures a single `ui.Image` snapshot when leaving rest (`value < 1.0`)
  /// and disposes it immediately upon returning to rest (`value >= 1.0`),
  /// detaching, or disposing. Falls back to an opacity fade when the child
  /// does not support rasterization (e.g., `PlatformView`).
  ///
  /// When [origin] resolves to `Alignment.center`, fragments burst radially
  /// outward from the center in 360° with zero directional drift.
  ///
  /// * [shape]: Fragment geometry ([EcShatterShape.square],
  ///   [EcShatterShape.triangle], or [EcShatterShape.shard]).
  /// * [tileSize]: Approximate edge length of each grid cell in logical pixels
  ///   (`> 0.0`). Defaults to `40.0`.
  /// * [scatter]: Maximum outward radial scatter distance in logical pixels
  ///   (`>= 0.0`). Defaults to `120.0`.
  /// * [minScale] / [maxScale]: Range of per-piece target scales when
  ///   dismissed (`0.0 <= minScale <= maxScale`). Values `< 1.0` recede while
  ///   values `> 1.0` fly toward the viewer. Defaults to `0.2` and `1.35`.
  /// * [rotation]: Maximum per-piece rotation in degrees. Defaults to `45.0`.
  /// * [stagger]: Fraction of animation duration spent staggering piece start
  ///   times (`0.0` to `0.85`). Defaults to `0.45`.
  /// * [translateFactor]: Directional drift multiplier. Defaults to `0.6`.
  /// * [fadeStrength]: Fade intensity (`0.0` to `1.0`). Defaults to `1.0`.
  /// * [clipOverflow]: Extra padding captured around the child bounds so
  ///   overflowing `BoxShadow` decorations are preserved in the snapshot.
  ///   Defaults to `24.0`.
  /// * [scrimColor]: Optional tint overlay applied **only to non-transparent
  ///   fragment pixels** (`BlendMode.srcATop` inside the single `drawVertices`
  ///   call) to give fragments visible edges when the source and destination
  ///   share the same background color — for example, full-screen `Scaffold`
  ///   transitions in `EcTransitionPageRoute`. Opacity is modulated smoothly by
  ///   `sin(remaining * π)` (peaking mid-flight, `0.0` at rest and dismissal),
  ///   and enables subtle per-fragment facet shading while active. Transparent
  ///   pixels outside rounded corners remain untouched (zero black box).
  ///   Defaults to `null` (exact untinted child pixels). Recommended settings:
  ///   a low-alpha dark color for light surfaces (e.g. `Color(0x26000000)` or
  ///   `colorScheme.onSurface.withValues(alpha: 0.18)`), or a low-alpha light
  ///   color for dark surfaces (e.g. `Color(0x22FFFFFF)` or
  ///   `colorScheme.onSurface.withValues(alpha: 0.16)`). Pair with
  ///   `EcTransitionPageRoute.barrierColor` for full-screen routes.
  /// * [seed]: Deterministic seed controlling fragment layout and motion.
  const factory EcTransition.shatter({
    EcShatterShape shape,
    double tileSize,
    double scatter,
    double minScale,
    double maxScale,
    double rotation,
    double stagger,
    double translateFactor,
    double fadeStrength,
    double clipOverflow,
    Color? scrimColor,
    int seed,
  }) = _EcShatterTransition;

  /// Wave-dissolving 3D Z-axis triangle shatter transition with automatic
  /// surface-color/gradient sampling and studio facet lighting.
  ///
  /// Unlike [EcTransition.shatter] (which cuts a full-resolution bitmap
  /// snapshot of text and widgets into 2D shards), `shatter3d` keeps intact
  /// content sharp behind a dynamic clip mask while triangles along the wave
  /// front rapidly solidify into the child's local sampled color (or an
  /// explicit [color]/[secondaryColor] gradient) and launch in 3D space with
  /// perspective projection, Z-depth sorting, backface shading, and specular
  /// glint.
  ///
  /// Supports all 9 standard 2D origins (edges, corners, `Alignment.center`
  /// radial burst) as well as arbitrary coordinates and RTL-aware
  /// `AlignmentDirectional`.
  ///
  /// * [shape]: Facet geometry ([EcTransitionShatter3dShape.triangle],
  ///   [EcTransitionShatter3dShape.square], [EcTransitionShatter3dShape.shard],
  ///   [EcTransitionShatter3dShape.strip], [EcTransitionShatter3dShape.slice],
  ///   [EcTransitionShatter3dShape.hexagon], or
  ///   [EcTransitionShatter3dShape.diamond]). Defaults to
  ///   [EcTransitionShatter3dShape.triangle].
  /// * [tileSize]: Approximate edge length of each facet cell in logical
  ///   pixels (`> 0.0`). Defaults to `44.0`.
  /// * [scatter]: Maximum outward radial scatter distance in logical pixels
  ///   (`>= 0.0`). Defaults to `110.0`.
  /// * [depth]: Maximum Z-axis travel amplitude in logical pixels (`>= 0.0`).
  ///   Defaults to `220.0`.
  /// * [perspective]: Perspective strength (`1 / focalLength`, `>= 0.0`).
  ///   Defaults to `0.0012`.
  /// * [minScale] / [maxScale]: Range of per-piece target scales when
  ///   dismissed (`0.0 <= minScale <= maxScale`). Defaults to `0.35` and `1.25`.
  /// * [rotation]: Maximum per-piece 3D tumble rotation in degrees. Defaults to
  ///   `160.0`.
  /// * [stagger]: Fraction of animation duration spent staggering piece wave
  ///   start times (`0.0` to `0.85`). Defaults to `0.50`.
  /// * [solidifyRatio]: Fraction of each piece's local timeline spent
  ///   cross-fading flush into its sampled color before detaching into 3D
  ///   flight (`0.0` to `0.5`). Defaults to `0.18`.
  /// * [translateFactor]: Directional drift multiplier. Defaults to `0.65`.
  /// * [fadeStrength]: Fade intensity (`0.0` to `1.0`). Defaults to `1.0`.
  /// * [clipOverflow]: Extra padding kept around the intact child bounds so
  ///   overflowing shadows remain visible until detached (`>= 0.0`). Defaults
  ///   to `48.0`.
  /// * [color]: Optional explicit facet base color. When `null`, captures a
  ///   tiny synchronous snapshot to sample each facet's smooth local color.
  /// * [secondaryColor]: Optional gradient end color used when [color] is
  ///   non-null.
  /// * [seed]: Deterministic seed controlling facet layout and 3D motion.
  const factory EcTransition.shatter3d({
    EcTransitionShatter3dShape shape,
    double tileSize,
    double scatter,
    double depth,
    double perspective,
    double minScale,
    double maxScale,
    double rotation,
    double stagger,
    double solidifyRatio,
    double translateFactor,
    double fadeStrength,
    double clipOverflow,
    Color? color,
    Color? secondaryColor,
    int seed,
  }) = _EcShatter3dTransition;

  // ---------------------------------------------------------------------------
  // Instance API
  // ---------------------------------------------------------------------------

  /// Whether this transition is a no-op that performs no wrapping.
  bool get isNone => false;

  /// Wraps [child] with the configured transition driven by [animation],
  /// [origin], and an optional fixed pixel [distance].
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AlignmentGeometry origin,
    double? distance,
    required Widget child,
  });

  // ---------------------------------------------------------------------------
  // Static builders (direct invocation)
  // ---------------------------------------------------------------------------

  /// Builds a directional slide transition directly from [animation].
  static Widget buildSlide({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    double translateFactor = 1.0,
    double fadeStrength = 0.0,
    double? distance,
    required Widget child,
  }) {
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    return _EcSlideTransition._buildWidget(
      animation: animation,
      resolvedOrigin: _resolveOriginWithoutContext(origin),
      translateFactor: translateFactor,
      fadeStrength: fadeStrength,
      distance: distance,
      child: child,
    );
  }

  /// Builds a floating scale transition directly from [animation].
  static Widget buildFloat({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    double scale = 0.9,
    AlignmentGeometry? anchor,
    double? translateFactor,
    double fadeStrength = 0.0,
    double? distance,
    required Widget child,
  }) {
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    final resolvedOrigin = _resolveOriginWithoutContext(origin);
    return _EcFloatTransition._buildWidget(
      animation: animation,
      resolvedOrigin: resolvedOrigin,
      scale: scale,
      resolvedAnchor: _resolveAnchorWithoutContext(anchor, resolvedOrigin),
      translateFactor: translateFactor,
      fadeStrength: fadeStrength,
      distance: distance,
      child: child,
    );
  }

  /// Builds an opacity fade transition directly from [animation].
  static Widget buildFade({
    required Animation<double> animation,
    double minOpacity = 0.0,
    required Widget child,
  }) {
    assert(
      minOpacity >= 0.0 && minOpacity <= 1.0,
      'minOpacity must be between 0.0 and 1.0.',
    );
    return _EcFadeTransition._buildWidget(
      animation: animation,
      minOpacity: minOpacity,
      child: child,
    );
  }

  /// Builds an axis-aware stretch transition directly from [animation].
  static Widget buildStretch({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    double minScale = 0.0,
    AlignmentGeometry? anchor,
    double? translateFactor,
    double fadeStrength = 0.0,
    double? distance,
    required Widget child,
  }) {
    assert(minScale >= 0.0, 'minScale must be >= 0.0.');
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    final resolvedOrigin = _resolveOriginWithoutContext(origin);
    return _EcStretchTransition._buildWidget(
      animation: animation,
      resolvedOrigin: resolvedOrigin,
      minScale: minScale,
      resolvedAnchor: _resolveAnchorWithoutContext(anchor, resolvedOrigin),
      translateFactor: translateFactor,
      fadeStrength: fadeStrength,
      distance: distance,
      child: child,
    );
  }

  /// Builds a 3D perspective rotation transition directly from [animation].
  static Widget buildPerspective({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    double scale = 1.0,
    double angle = 15.0,
    double perspective = 0.001,
    AlignmentGeometry? anchor,
    bool oppositeOrigin = false,
    Axis? rotationAxis,
    bool hideBack = false,
    double translateFactor = 1.0,
    double fadeStrength = 0.0,
    double? distance,
    required Widget child,
  }) {
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    final resolvedOrigin = _resolveOriginWithoutContext(origin);
    final fallback = oppositeOrigin ? -resolvedOrigin : resolvedOrigin;
    return _EcPerspectiveTransition._buildWidget(
      animation: animation,
      resolvedOrigin: resolvedOrigin,
      scale: scale,
      angle: angle,
      perspective: perspective,
      resolvedAnchor: _resolveAnchorWithoutContext(anchor, fallback),
      rotationAxis: rotationAxis,
      hideBack: hideBack,
      translateFactor: translateFactor,
      fadeStrength: fadeStrength,
      distance: distance,
      child: child,
    );
  }

  /// Builds a 2D Z-axis rotation transition directly from [animation].
  static Widget buildRotate({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    double scale = 1.0,
    double angle = 4.5,
    AlignmentGeometry? anchor,
    double translateFactor = 1.0,
    double fadeStrength = 0.0,
    double? distance,
    required Widget child,
  }) {
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    final resolvedOrigin = _resolveOriginWithoutContext(origin);
    return _EcRotateTransition._buildWidget(
      animation: animation,
      resolvedOrigin: resolvedOrigin,
      scale: scale,
      angle: angle,
      resolvedAnchor: _resolveAnchorWithoutContext(
        anchor,
        _rotateDefaultAnchor(resolvedOrigin),
      ),
      translateFactor: translateFactor,
      fadeStrength: fadeStrength,
      distance: distance,
      child: child,
    );
  }

  /// Builds a rectangular wipe clip reveal directly from [animation].
  static Widget buildWipe({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    double parallaxFactor = 0.0,
    double fadeStrength = 0.0,
    double clipOverflow = 0.0,
    double? distance,
    required Widget child,
  }) {
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');
    return _EcWipeTransition._buildWidget(
      animation: animation,
      resolvedOrigin: _resolveOriginWithoutContext(origin),
      parallaxFactor: parallaxFactor,
      fadeStrength: fadeStrength,
      clipOverflow: clipOverflow,
      distance: distance,
      child: child,
    );
  }

  /// Builds an expanding circular reveal directly from [animation].
  static Widget buildCircularReveal({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    AlignmentGeometry? anchor,
    double minRadius = 0.0,
    double fadeStrength = 0.0,
    double clipOverflow = 0.0,
    required Widget child,
  }) {
    assert(minRadius >= 0.0, 'minRadius must be >= 0.0.');
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');
    final resolvedOrigin = _resolveOriginWithoutContext(origin);
    return _EcCircularRevealTransition._buildWidget(
      animation: animation,
      resolvedAnchor: _resolveAnchorWithoutContext(anchor, resolvedOrigin),
      minRadius: minRadius,
      fadeStrength: fadeStrength,
      clipOverflow: clipOverflow,
      child: child,
    );
  }

  /// Builds a rounded-pill morph reveal directly from [animation].
  static Widget buildPillReveal({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    double startRadius = 48.0,
    double endRadius = 0.0,
    double crossAxisScale = 0.4,
    AlignmentGeometry? anchor,
    double fadeStrength = 0.0,
    double clipOverflow = 0.0,
    required Widget child,
  }) {
    assert(startRadius >= 0.0, 'startRadius must be >= 0.0.');
    assert(endRadius >= 0.0, 'endRadius must be >= 0.0.');
    assert(
      crossAxisScale >= 0.0 && crossAxisScale <= 1.0,
      'crossAxisScale must be between 0.0 and 1.0.',
    );
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');
    final resolvedOrigin = _resolveOriginWithoutContext(origin);
    return _EcPillRevealTransition._buildWidget(
      animation: animation,
      resolvedOrigin: resolvedOrigin,
      startRadius: startRadius,
      endRadius: endRadius,
      crossAxisScale: crossAxisScale,
      resolvedAnchor: _resolveAnchorWithoutContext(anchor, resolvedOrigin),
      fadeStrength: fadeStrength,
      clipOverflow: clipOverflow,
      child: child,
    );
  }

  /// Builds a center-out curtain clip reveal directly from [animation].
  static Widget buildCurtain({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    Axis? axis,
    double fadeStrength = 0.0,
    double clipOverflow = 0.0,
    required Widget child,
  }) {
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');
    return _EcCurtainTransition._buildWidget(
      animation: animation,
      resolvedOrigin: _resolveOriginWithoutContext(origin),
      axis: axis,
      fadeStrength: fadeStrength,
      clipOverflow: clipOverflow,
      child: child,
    );
  }

  /// Builds a Gaussian focus blur transition directly from [animation].
  static Widget buildBlur({
    required Animation<double> animation,
    AlignmentGeometry origin = Alignment.centerLeft,
    double sigma = 12.0,
    double scale = 1.0,
    double? translateFactor,
    double fadeStrength = 1.0,
    double? distance,
    ui.TileMode tileMode = ui.TileMode.decal,
    required Widget child,
  }) {
    assert(sigma >= 0.0, 'sigma must be >= 0.0.');
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    return _EcBlurTransition._buildWidget(
      animation: animation,
      resolvedOrigin: _resolveOriginWithoutContext(origin),
      sigma: sigma,
      scale: scale,
      translateFactor: translateFactor,
      fadeStrength: fadeStrength,
      distance: distance,
      tileMode: tileMode,
      child: child,
    );
  }

  /// Builds a kinetic shear skew transition directly from [animation].
  static Widget buildSkew({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    double skew = 0.25,
    double translateFactor = 1.0,
    double fadeStrength = 0.0,
    double? distance,
    required Widget child,
  }) {
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    return _EcSkewTransition._buildWidget(
      animation: animation,
      resolvedOrigin: _resolveOriginWithoutContext(origin),
      skew: skew,
      translateFactor: translateFactor,
      fadeStrength: fadeStrength,
      distance: distance,
      child: child,
    );
  }

  /// Builds a parabolic arc flight transition directly from [animation].
  static Widget buildArc({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    double arcOffset = 48.0,
    double translateFactor = 1.0,
    double angle = 0.0,
    double fadeStrength = 0.0,
    double? distance,
    required Widget child,
  }) {
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    return _EcArcTransition._buildWidget(
      animation: animation,
      resolvedOrigin: _resolveOriginWithoutContext(origin),
      arcOffset: arcOffset,
      translateFactor: translateFactor,
      angle: angle,
      fadeStrength: fadeStrength,
      distance: distance,
      child: child,
    );
  }

  /// Builds a snapshot-based fragment shatter transition directly from
  /// [animation].
  static Widget buildShatter({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    EcShatterShape shape = EcShatterShape.square,
    double tileSize = 40.0,
    double scatter = 120.0,
    double minScale = 0.2,
    double maxScale = 1.35,
    double rotation = 45.0,
    double stagger = 0.45,
    double translateFactor = 0.6,
    double fadeStrength = 1.0,
    double clipOverflow = 24.0,
    Color? scrimColor,
    int seed = 0,
    double? distance,
    double devicePixelRatio = 1.0,
    required Widget child,
  }) {
    assert(tileSize > 0.0, 'tileSize must be > 0.0.');
    assert(scatter >= 0.0, 'scatter must be >= 0.0.');
    assert(minScale >= 0.0, 'minScale must be >= 0.0.');
    assert(maxScale >= minScale, 'maxScale must be >= minScale.');
    assert(
      stagger >= 0.0 && stagger <= 0.85,
      'stagger must be between 0.0 and 0.85.',
    );
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');
    assert(devicePixelRatio > 0.0, 'devicePixelRatio must be > 0.0.');
    return _EcShatterTransition._buildWidget(
      animation: animation,
      resolvedOrigin: _resolveOriginWithoutContext(origin),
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
  }

  /// Builds a wave-dissolving 3D Z-axis polygon shatter transition directly
  /// from [animation].
  static Widget buildShatter3d({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    EcTransitionShatter3dShape shape = EcTransitionShatter3dShape.triangle,
    double tileSize = 44.0,
    double scatter = 110.0,
    double depth = 220.0,
    double perspective = 0.0012,
    double minScale = 0.35,
    double maxScale = 1.25,
    double rotation = 160.0,
    double stagger = 0.50,
    double solidifyRatio = 0.18,
    double translateFactor = 0.65,
    double fadeStrength = 1.0,
    double clipOverflow = 48.0,
    Color? color,
    Color? secondaryColor,
    int seed = 0,
    double? distance,
    required Widget child,
  }) {
    assert(tileSize > 0.0, 'tileSize must be > 0.0.');
    assert(scatter >= 0.0, 'scatter must be >= 0.0.');
    assert(depth >= 0.0, 'depth must be >= 0.0.');
    assert(perspective >= 0.0, 'perspective must be >= 0.0.');
    assert(minScale >= 0.0, 'minScale must be >= 0.0.');
    assert(maxScale >= minScale, 'maxScale must be >= minScale.');
    assert(
      stagger >= 0.0 && stagger <= 0.85,
      'stagger must be between 0.0 and 0.85.',
    );
    assert(
      solidifyRatio >= 0.0 && solidifyRatio <= 0.5,
      'solidifyRatio must be between 0.0 and 0.5.',
    );
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');
    return _EcShatter3dTransition._buildWidget(
      animation: animation,
      resolvedOrigin: _resolveOriginWithoutContext(origin),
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
  }

  /// Builds a perforated / grid-array mask reveal transition directly from
  /// [animation].
  static Widget buildGridReveal({
    required Animation<double> animation,
    required AlignmentGeometry origin,
    EcTransitionGridRevealShape shape = EcTransitionGridRevealShape.circle,
    double tileSize = 36.0,
    double stagger = 0.50,
    double randomness = 0.18,
    double angle = 0.0,
    bool invert = false,
    double fadeStrength = 0.0,
    double clipOverflow = 0.0,
    int seed = 0,
    required Widget child,
  }) {
    assert(tileSize > 0.0, 'tileSize must be > 0.0.');
    assert(
      stagger >= 0.0 && stagger <= 0.85,
      'stagger must be between 0.0 and 0.85.',
    );
    assert(
      randomness >= 0.0 && randomness <= 1.0,
      'randomness must be between 0.0 and 1.0.',
    );
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    assert(clipOverflow >= 0.0, 'clipOverflow must be >= 0.0.');
    return _EcGridRevealTransition._buildWidget(
      animation: animation,
      resolvedOrigin: _resolveOriginWithoutContext(origin),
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
  }
}

// -----------------------------------------------------------------------------
// Shared pure math helpers
// -----------------------------------------------------------------------------

Alignment _resolveOrigin(AlignmentGeometry origin, BuildContext context) =>
    origin is Alignment
    ? origin
    : origin.resolve(Directionality.maybeOf(context) ?? .ltr);

Alignment _resolveOriginWithoutContext(AlignmentGeometry origin) =>
    origin is Alignment ? origin : origin.resolve(.ltr);

Alignment _resolveAnchor(
  AlignmentGeometry? anchor,
  Alignment fallback,
  BuildContext context,
) {
  if (anchor == null) return fallback;
  if (anchor is Alignment) return anchor;
  return anchor.resolve(Directionality.maybeOf(context) ?? .ltr);
}

Alignment _resolveAnchorWithoutContext(
  AlignmentGeometry? anchor,
  Alignment fallback,
) {
  if (anchor == null) return fallback;
  if (anchor is Alignment) return anchor;
  return anchor.resolve(.ltr);
}

bool _hasOriginMotion(Alignment origin) =>
    origin.x.abs() >= 1e-6 || origin.y.abs() >= 1e-6;

double _originSign(Alignment origin) {
  if (origin.x.abs() >= origin.y.abs()) {
    return origin.x.abs() < 1e-6 ? 1.0 : (origin.x < 0.0 ? -1.0 : 1.0);
  }
  return origin.y < 0.0 ? -1.0 : 1.0;
}

Alignment _rotateDefaultAnchor(Alignment origin) {
  final hasX = origin.x.abs() >= 1e-6;
  final hasY = origin.y.abs() >= 1e-6;
  if (!hasX && !hasY) return Alignment.center;
  if (hasX && !hasY) return Alignment(origin.x, 1.0);
  if (!hasX && hasY) return Alignment(-1.0, origin.y);
  return origin;
}

Offset _computeTranslationOffset(
  Size size,
  Alignment origin,
  double remaining,
  double translateFactor,
  double? distance,
) {
  if (translateFactor == 0.0 || remaining == 0.0) return .zero;
  final mag = math.sqrt(origin.x * origin.x + origin.y * origin.y);
  if (mag < 1e-6) return .zero;
  if (distance != null) {
    final delta = remaining * distance * translateFactor;
    if (delta == 0.0) return .zero;
    return Offset((origin.x / mag) * delta, (origin.y / mag) * delta);
  }
  final factor = remaining * translateFactor;
  return Offset(
    origin.x * size.width * factor,
    origin.y * size.height * factor,
  );
}

void _applyPerspectiveRotation(
  Matrix4 local,
  Alignment origin,
  Axis? rotationAxis,
  double radians,
) {
  switch (rotationAxis) {
    case .horizontal:
      local.rotateX(origin.y < 0.0 ? radians : -radians);
    case .vertical:
      local.rotateY(origin.x < 0.0 ? -radians : radians);
    case null:
      final hasX = origin.x.abs() >= 1e-6;
      final hasY = origin.y.abs() >= 1e-6;
      final mag = math.sqrt(origin.x * origin.x + origin.y * origin.y);
      if (mag < 1e-6) {
        local.rotateY(radians);
      } else if (hasX && !hasY) {
        local.rotateY(origin.x < 0.0 ? -radians : radians);
      } else if (!hasX && hasY) {
        local.rotateX(origin.y < 0.0 ? radians : -radians);
      } else {
        // Rodrigues rotation around the perpendicular in-plane axis (-oy, ox, 0) / mag.
        final ux = -origin.y / mag;
        final uy = origin.x / mag;
        final c = math.cos(radians);
        final s = math.sin(radians);
        final k = 1.0 - c;
        final rot = Matrix4.identity()
          ..setEntry(0, 0, c + ux * ux * k)
          ..setEntry(0, 1, ux * uy * k)
          ..setEntry(0, 2, uy * s)
          ..setEntry(1, 0, ux * uy * k)
          ..setEntry(1, 1, c + uy * uy * k)
          ..setEntry(1, 2, -ux * s)
          ..setEntry(2, 0, -uy * s)
          ..setEntry(2, 1, ux * s)
          ..setEntry(2, 2, c);
        local.multiply(rot);
      }
  }
}

double _computeFadeOpacity(double fadeStrength, double remaining) {
  if (fadeStrength <= 0.0) return 1.0;
  return (1.0 - fadeStrength * remaining).clamp(0.0, 1.0);
}

Matrix4 _applyAnchorAndOffset(
  Matrix4 localMatrix,
  Alignment anchor,
  Size size, {
  Offset offset = Offset.zero,
}) {
  final pivot = anchor.alongSize(size);
  return Matrix4.translationValues(
      pivot.dx + offset.dx,
      pivot.dy + offset.dy,
      0.0,
    )
    ..multiply(localMatrix)
    ..translateByDouble(-pivot.dx, -pivot.dy, 0.0, 1.0);
}
