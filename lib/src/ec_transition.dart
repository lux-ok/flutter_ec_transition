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

/// Fragment geometry used by [EcTransition.shatter].
enum EcShatterShape {
  /// Axis-aligned square/tile fragments (2 triangles moving as a single block).
  square,

  /// Grid cells split along alternating diagonals into independent triangles.
  triangle,

  /// Deterministically jittered irregular triangular glass-like shards.
  shard,
}

/// Signature for a custom widget transition driven by a standard Flutter
/// [Animation] (`0.0` = closed/dismissed, `1.0` = open/completed) and an
/// [AxisDirection].
typedef EcTransitionBuilder = Widget Function(
  BuildContext context,
  Animation<double> animation,
  AxisDirection direction,
  double? distance,
  Widget child,
);

/// Reusable, const-constructible widget transition configuration and static
/// transition builder collection.
///
/// Works directly with Flutter's standard [Animation<double>] and
/// [AxisDirection], with no subclassing required. Built-in transitions drive
/// specialized [RenderProxyBox] objects directly from [Animation] listeners
/// without per-frame `setState` or widget rebuilds, and short-circuit to zero
/// compositing/layer overhead at rest (`animation.value == 1.0`).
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

  /// Directional slide transition with optional fade.
  ///
  /// * [translateFactor]: Translation multiplier relative to the child's own
  ///   size (when `distance` is `null`) or to `distance` (when provided).
  ///   Defaults to `1.0`.
  /// * [fadeStrength]: Fade intensity (`0.0` to `1.0`). `0.0` disables fading.
  const factory EcTransition.slide({
    double translateFactor,
    double fadeStrength,
  }) = _EcSlideTransition;

  /// Floating scale transition anchored to [alignment] (defaults to
  /// [direction]'s edge), with optional directional translation and fade.
  ///
  /// * [scale]: Target scale when `animation.value == 0.0`. Defaults to `0.9`.
  ///   Pass values `> 1.0` to drop in from the foreground, or set
  ///   `alignment: Alignment.center` for a centered zoom effect.
  /// * [alignment]: Scale anchor. Defaults to the edge matching [direction].
  /// * [translateFactor]: Translation multiplier. When `null`, defaults to
  ///   `1.0` when `distance` is provided and `0.0` when `distance` is `null`.
  /// * [fadeStrength]: Fade intensity (`0.0` to `1.0`). `0.0` disables fading.
  const factory EcTransition.float({
    double scale,
    AlignmentGeometry? alignment,
    double? translateFactor,
    double fadeStrength,
  }) = _EcFloatTransition;

  /// Opacity fade transition from [minOpacity] (`0.0`) to `1.0`.
  const factory EcTransition.fade({double minOpacity}) = _EcFadeTransition;

  /// Single-axis scale transition along [direction]'s primary axis, with
  /// optional directional translation and fade.
  ///
  /// Scales horizontally for [AxisDirection.left]/[AxisDirection.right] and
  /// vertically for [AxisDirection.up]/[AxisDirection.down].
  ///
  /// * [translateFactor]: Translation multiplier. When `null`, defaults to
  ///   `1.0` when `distance` is provided and `0.0` when `distance` is `null`.
  const factory EcTransition.stretch({
    double minScale,
    AlignmentGeometry? alignment,
    double? translateFactor,
    double fadeStrength,
  }) = _EcStretchTransition;

  // ---------------------------------------------------------------------------
  // 3D & 2D Spatial transitions
  // ---------------------------------------------------------------------------

  /// 3D perspective rotation transition hinged on [alignment] (defaults to
  /// [direction]'s edge, or the opposite edge when [oppositeEdge] is `true`),
  /// with optional scaling, directional translation, back-face culling, and
  /// fade.
  ///
  /// When [rotationAxis] is `null`, horizontal directions (`left`/`right`)
  /// rotate around the Y axis and vertical directions (`up`/`down`) rotate
  /// around the X axis. Set [rotationAxis] to override the axis explicitly
  /// (e.g., `Axis.horizontal` for pitch/tilt on all sides). Pass a negative
  /// [angle] to invert the rotation direction.
  ///
  /// * [hideBack]: When `true`, skips painting and hit-testing while the
  ///   rotation angle magnitude is `>= 90°` (useful for card flips).
  const factory EcTransition.perspective({
    double scale,
    double angle,
    double perspective,
    AlignmentGeometry? alignment,
    bool oppositeEdge,
    Axis? rotationAxis,
    bool hideBack,
    double translateFactor,
    double fadeStrength,
  }) = _EcPerspectiveTransition;

  /// 2D Z-axis rotation transition with optional scaling, directional
  /// translation, and fade.
  ///
  /// Pass a negative [angle] to invert the rotation direction.
  const factory EcTransition.rotate({
    double scale,
    double angle,
    AlignmentGeometry? alignment,
    double translateFactor,
    double fadeStrength,
  }) = _EcRotateTransition;

  // ---------------------------------------------------------------------------
  // Clip & Reveal transitions
  // ---------------------------------------------------------------------------

  /// Directional rectangular clip reveal expanding from [direction]'s edge,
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

  /// Expanding circular reveal clipped from [alignment] (defaults to
  /// [direction]'s edge) out to the farthest corner.
  ///
  /// * [clipOverflow]: Extra padding (in logical pixels) added around the
  ///   child bounds so overflowing `BoxShadow` decorations are included in the
  ///   circular reveal. Defaults to `0.0`.
  const factory EcTransition.circularReveal({
    AlignmentGeometry? alignment,
    double minRadius,
    double fadeStrength,
    double clipOverflow,
  }) = _EcCircularRevealTransition;

  /// Rounded-pill morph reveal expanding from [alignment] to the full bounds.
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
    AlignmentGeometry? alignment,
    double fadeStrength,
    double clipOverflow,
  }) = _EcPillRevealTransition;

  /// Center-out split rectangular reveal along [axis] (defaults to the axis of
  /// [direction]).
  ///
  /// * [clipOverflow]: Extra padding (in logical pixels) added around all four
  ///   sides of the clip region so overflowing `BoxShadow` decorations are not
  ///   hard-clipped. Defaults to `0.0`.
  const factory EcTransition.curtain({
    Axis? axis,
    double fadeStrength,
    double clipOverflow,
  }) = _EcCurtainTransition;

  // ---------------------------------------------------------------------------
  // Optical & Kinetic transitions
  // ---------------------------------------------------------------------------

  /// Gaussian focus blur transition resolving to sharp at rest, with optional
  /// scale, directional translation, and fade.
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

  /// Parabolic arc flight transition combining directional translation with a
  /// perpendicular sine curve and optional Z rotation.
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

  // ---------------------------------------------------------------------------
  // Instance API
  // ---------------------------------------------------------------------------

  /// Whether this transition is a no-op that performs no wrapping.
  bool get isNone => false;

  /// Wraps [child] with the configured transition driven by [animation],
  /// [direction], and an optional fixed pixel [distance].
  Widget build({
    required BuildContext context,
    required Animation<double> animation,
    required AxisDirection direction,
    double? distance,
    required Widget child,
  });

  // ---------------------------------------------------------------------------
  // Static builders (direct invocation)
  // ---------------------------------------------------------------------------

  /// Builds a directional slide transition directly from [animation].
  static Widget buildSlide({
    required Animation<double> animation,
    required AxisDirection direction,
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
      direction: direction,
      translateFactor: translateFactor,
      fadeStrength: fadeStrength,
      distance: distance,
      child: child,
    );
  }

  /// Builds a floating scale transition directly from [animation].
  static Widget buildFloat({
    required Animation<double> animation,
    required AxisDirection direction,
    double scale = 0.9,
    AlignmentGeometry? alignment,
    double? translateFactor,
    double fadeStrength = 0.0,
    double? distance,
    required Widget child,
  }) {
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    return _EcFloatTransition._buildWidget(
      animation: animation,
      direction: direction,
      scale: scale,
      resolvedAlignment: _resolveAlignmentWithoutContext(
        alignment,
        _edgeAlignment(direction),
      ),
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

  /// Builds a single-axis stretch transition directly from [animation].
  static Widget buildStretch({
    required Animation<double> animation,
    required AxisDirection direction,
    double minScale = 0.0,
    AlignmentGeometry? alignment,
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
    return _EcStretchTransition._buildWidget(
      animation: animation,
      direction: direction,
      minScale: minScale,
      resolvedAlignment: _resolveAlignmentWithoutContext(
        alignment,
        _edgeAlignment(direction),
      ),
      translateFactor: translateFactor,
      fadeStrength: fadeStrength,
      distance: distance,
      child: child,
    );
  }

  /// Builds a 3D perspective rotation transition directly from [animation].
  static Widget buildPerspective({
    required Animation<double> animation,
    required AxisDirection direction,
    double scale = 1.0,
    double angle = 15.0,
    double perspective = 0.001,
    AlignmentGeometry? alignment,
    bool oppositeEdge = false,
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
    final fallback = oppositeEdge
        ? _oppositeEdgeAlignment(direction)
        : _edgeAlignment(direction);
    return _EcPerspectiveTransition._buildWidget(
      animation: animation,
      direction: direction,
      scale: scale,
      angle: angle,
      perspective: perspective,
      resolvedAlignment: _resolveAlignmentWithoutContext(alignment, fallback),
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
    required AxisDirection direction,
    double scale = 1.0,
    double angle = 4.5,
    AlignmentGeometry? alignment,
    double translateFactor = 1.0,
    double fadeStrength = 0.0,
    double? distance,
    required Widget child,
  }) {
    assert(
      fadeStrength >= 0.0 && fadeStrength <= 1.0,
      'fadeStrength must be between 0.0 and 1.0.',
    );
    return _EcRotateTransition._buildWidget(
      animation: animation,
      direction: direction,
      scale: scale,
      angle: angle,
      resolvedAlignment: _resolveAlignmentWithoutContext(
        alignment,
        _rotateCornerAlignment(direction),
      ),
      translateFactor: translateFactor,
      fadeStrength: fadeStrength,
      distance: distance,
      child: child,
    );
  }

  /// Builds a directional wipe clip reveal directly from [animation].
  static Widget buildWipe({
    required Animation<double> animation,
    required AxisDirection direction,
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
      direction: direction,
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
    required AxisDirection direction,
    AlignmentGeometry? alignment,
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
    return _EcCircularRevealTransition._buildWidget(
      animation: animation,
      resolvedAlignment: _resolveAlignmentWithoutContext(
        alignment,
        _edgeAlignment(direction),
      ),
      minRadius: minRadius,
      fadeStrength: fadeStrength,
      clipOverflow: clipOverflow,
      child: child,
    );
  }

  /// Builds a rounded-pill morph reveal directly from [animation].
  static Widget buildPillReveal({
    required Animation<double> animation,
    required AxisDirection direction,
    double startRadius = 48.0,
    double endRadius = 0.0,
    double crossAxisScale = 0.4,
    AlignmentGeometry? alignment,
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
    return _EcPillRevealTransition._buildWidget(
      animation: animation,
      direction: direction,
      startRadius: startRadius,
      endRadius: endRadius,
      crossAxisScale: crossAxisScale,
      resolvedAlignment: _resolveAlignmentWithoutContext(
        alignment,
        _edgeAlignment(direction),
      ),
      fadeStrength: fadeStrength,
      clipOverflow: clipOverflow,
      child: child,
    );
  }

  /// Builds a center-out curtain clip reveal directly from [animation].
  static Widget buildCurtain({
    required Animation<double> animation,
    required AxisDirection direction,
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
      axis: axis ?? axisDirectionToAxis(direction),
      fadeStrength: fadeStrength,
      clipOverflow: clipOverflow,
      child: child,
    );
  }

  /// Builds a Gaussian focus blur transition directly from [animation].
  static Widget buildBlur({
    required Animation<double> animation,
    AxisDirection direction = .left,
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
      direction: direction,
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
    required AxisDirection direction,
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
      direction: direction,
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
    required AxisDirection direction,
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
      direction: direction,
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
    required AxisDirection direction,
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
      direction: direction,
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
}

// -----------------------------------------------------------------------------
// Shared pure math helpers
// -----------------------------------------------------------------------------

Alignment _edgeAlignment(AxisDirection direction) => switch (direction) {
  .left => Alignment.centerLeft,
  .right => Alignment.centerRight,
  .up => Alignment.topCenter,
  .down => Alignment.bottomCenter,
};

Alignment _oppositeEdgeAlignment(AxisDirection direction) =>
    switch (direction) {
      .left => Alignment.centerRight,
      .right => Alignment.centerLeft,
      .up => Alignment.bottomCenter,
      .down => Alignment.topCenter,
    };

Alignment _rotateCornerAlignment(AxisDirection direction) =>
    switch (direction) {
      .left => Alignment.bottomLeft,
      .right => Alignment.bottomRight,
      .up => Alignment.topLeft,
      .down => Alignment.bottomLeft,
    };

Alignment _resolveAlignment(
  AlignmentGeometry? alignment,
  Alignment fallback,
  BuildContext context,
) {
  if (alignment == null) return fallback;
  if (alignment is Alignment) return alignment;
  return alignment.resolve(Directionality.maybeOf(context) ?? .ltr);
}

Alignment _resolveAlignmentWithoutContext(
  AlignmentGeometry? alignment,
  Alignment fallback,
) {
  if (alignment == null) return fallback;
  if (alignment is Alignment) return alignment;
  return alignment.resolve(.ltr);
}

Offset _computeTranslationOffset(
  Size size,
  AxisDirection direction,
  double remaining,
  double translateFactor,
  double? distance,
) {
  if (translateFactor == 0.0 || remaining == 0.0) return .zero;
  final double delta = distance != null
      ? remaining * distance * translateFactor
      : remaining *
            translateFactor *
            switch (direction) {
              .left || .right => size.width,
              .up || .down => size.height,
            };
  if (delta == 0.0) return .zero;
  return switch (direction) {
    .left => Offset(-delta, 0.0),
    .right => Offset(delta, 0.0),
    .up => Offset(0.0, -delta),
    .down => Offset(0.0, delta),
  };
}

double _computeFadeOpacity(double fadeStrength, double remaining) {
  if (fadeStrength <= 0.0) return 1.0;
  return (1.0 - fadeStrength * remaining).clamp(0.0, 1.0);
}

Matrix4 _applyAlignmentAndOffset(
  Matrix4 localMatrix,
  Alignment alignment,
  Size size, {
  Offset offset = Offset.zero,
}) {
  final origin = alignment.alongSize(size);
  return Matrix4.translationValues(
      origin.dx + offset.dx,
      origin.dy + offset.dy,
      0.0,
    )
    ..multiply(localMatrix)
    ..translateByDouble(-origin.dx, -origin.dy, 0.0, 1.0);
}
