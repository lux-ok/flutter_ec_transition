# EcTransition Design Guide

> Language: English | [繁體中文](ec_transition_design_guide.zh-Hant.md)

Every new or refactored `EcTransition` effect or shell component must comply with all rules below. PRs that violate zero-rebuild rendering, resting fast-path guarantees, relayout safety, or dependency boundaries will not be accepted.

## 1. Rendering & Zero-Rebuild Architecture

- **No per-frame `setState()` or `AnimatedBuilder`**: Built-in transitions must drive a specialized `_RenderEcTransitionBox` (`RenderProxyBox`) subclass directly via `Animation<double>` listeners.
- **Paint-only animation ticks**: Animation listener callbacks may call `markNeedsPaint()` and `markNeedsSemanticsUpdate()` (and `markNeedsCompositingBitsUpdate()` only when compositing status flips) — never `markNeedsLayout()` or widget rebuilds.
- **Isolate layer handles**: Manage every pushed layer (`OpacityLayer`, `ClipRectLayer`, `ClipRRectLayer`, `ClipPathLayer`, `ImageFilterLayer`) via `LayerHandle<T>` and clear unused handles to `null` immediately and in `dispose()`.
- **Smooth rasterization during active motion**: Matrix/translation transforms (`slide`, `float`, `perspective`, `rotate`, `stretch`, `skew`, `arc`, parallax `wipe`, and moving/scaling `blur`) rasterize through `ImageFilterLayer` with `ui.ImageFilter.matrix(..., filterQuality: .low)` while `!isAtRest` so Skia/FreeType does not jitter glyphs by re-hinting text every frame on desktop renderers. All filter layers are cleared immediately at rest (`animation.value == 1.0`) for native sharp text and zero GPU overhead.
- **Snapshot-based fragment transitions**: Effects that split the child into independent pieces (`shatter`) capture a single `ui.Image` snapshot via `OffsetLayer.toImageSync` on leaving rest, render all fragments in a single `Canvas.drawVertices` call using pre-allocated typed arrays (`Float32List` / `Int32List`), check `supportsRasterization()` with a clean opacity fallback for non-rasterizable children (e.g. `PlatformView`), and immediately call `image.dispose()` at rest (`value >= 1.0`), `detach()`, and `dispose()`.

## 2. Zero Resting Overhead (Idle Fast Path)

- At rest (`animation.value == 1.0`; `>= 1.0` for pure clip effects without inner offset; `alpha == 255` for `fade`):
  - Clear all `LayerHandle`s to `null` and release any cached `Path` objects.
  - Short-circuit `paint()` straight to `super.paint(context, offset)` with zero extra layers.
  - Return `alwaysNeedsCompositing == false` (update via `markNeedsCompositingBitsUpdate()` only when transitioning between active and resting states).
  - Short-circuit `hitTestChildren()` and `applyPaintTransform()` directly to their identity/super behavior.

## 3. Element Stability, Relayout-Safe Hit-Testing & Overshoot Safety

- **Zero Element reparenting**: Keep the `SingleChildRenderObjectWidget` mounted in the exact same tree slot across `0.0 ↔ 1.0` so stateful children without a `GlobalKey` never lose their `State`.
- **Relayout-safe hit-testing**: Cache `_cachedSize = size` inside `performLayout()` and read `_cachedSize` (never the `size` getter) inside `hitTest()`, `hitTestChildren()`, and `applyPaintTransform()` so child relayouts triggered during pointer dispatch (e.g., resizable panels) cannot throw `!debugNeedsLayout`.
- **Overshoot curve safety**: Curves such as `Curves.easeOutBack` produce values outside `[0.0, 1.0]`.
  - Clamp opacity to `[0.0, 1.0]`.
  - Clamp clip progress (`wipe`, `curtain`, `pillReveal`, `circularReveal`) to `[0.0, 1.0]`.
  - Clip transitions accept `clipOverflow >= 0.0` (and `pillReveal.endRadius >= 0.0`) so overflowing `BoxShadow` decorations are not hard-clipped or popped in at rest.
  - Clamp blur `sigma` with `math.max(0.0, ...)`.
  - Clamp `math.sin` phase inputs (`skew`, `arc`) to `[0.0, 1.0]`.
  - Allow geometric transforms (`slide`, `float`, `rotate`, `perspective`) to overshoot naturally.
- **Singular matrix avoidance**: Mark frames `hidden: true` whenever scale collapses to `<= 0.0` (e.g., `stretch(minScale: 0.0)`) or back-face culling activates (`perspective(hideBack: true)` with `|angle| >= 90°`).

## 4. Orthogonal API & `distance` Contract

- **No redundant aliases**: Every `EcTransition` factory must represent a distinct orthogonal visual dimension. Express parameter presets (centered zoom, 3D cube, card flip, tilt, parallax wipe) via optional properties on existing constructors or `EcTransition.compose`.
- **Modular sealed hierarchy**: Keep `sealed class EcTransition` in `lib/src/ec_transition.dart` with private subclasses in `part` files under `lib/src/transitions/`. Every built-in transition must expose a `const factory`, matching `static build*` helper, and value-based `operator ==` / `hashCode` (`listEquals` + `Object.hashAll` for `compose`).
- **Consistent `distance` semantics**:
  - `distance == null`: fractional translation relative to the child's own width/height.
  - `distance != null`: fixed pixel translation `remaining * distance * translateFactor`.
  - Effects with optional translation (`float`, `stretch`, `blur`) accept `double? translateFactor` defaulting to `1.0` when `distance != null` and `0.0` when `distance == null`.
- **Shell component discipline**: High-level wrappers (`EcTransitionAnimated`, `EcTransitionCrossFade`, `EcTransitionSwitcher`, `EcTransitionPageRoute`, `EcTransitionPage`) must wire `CurvedAnimation` / `ReverseAnimation` directly into `EcTransition.build(...)` with zero per-frame `setState`, isolate pointer events on inactive children, and dispose every created `AnimationController` / `CurvedAnimation` in `dispose()`.

## 5. Dependency Boundaries, Demo, Docs & Testing

- **Dependency boundaries**: Core files (`lib/ec_transition_flutter.dart`, `lib/src/**`) may only import Dart SDK libraries and Flutter `foundation` / `rendering` / `widgets` layers — never third-party packages, `package:material_ui/material_ui.dart`, or `package:flutter/material.dart`. Only `example/` and `demo/` may import `package:material_ui/material_ui.dart`.
- **Interactive demo**: Keep `example/` as a minimal `pub.dev` usage snippet (no platform runners) and showcase all effects, recipes, and shell widgets in the 6-platform `demo/` app (deployed to GitHub Pages).
- **Dartdoc & const-safe assertions**: Document all public classes, typedefs, factories, and parameters with `///` comments (including defaults and valid ranges). Keep constructor `assert` clauses strictly `const`-compatible.
- **Required tests**: Every new or modified effect must include pure-`widgets` tests covering:
  1. Zero per-frame child rebuilds (`buildCount == 1` across `0.0 → 1.0 → 0.0`).
  2. Child `State` preservation without a `GlobalKey`.
  3. Zero resting compositing (`alwaysNeedsCompositing == false`) and identity transform at `value == 1.0`.
  4. All 9 `Alignment` origins (4 edges, center, 4 corners), RTL `AlignmentDirectional`, and overshoot values (`-0.15`, `1.15`).
  5. Effect-specific geometry and clip hit-testing.
  6. Value equality (`==` / `hashCode`) and parameter assertion checks.
