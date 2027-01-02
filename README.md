# ec_transition_flutter

[![pub package](https://img.shields.io/pub/v/ec_transition_flutter.svg)](https://pub.dev/packages/ec_transition_flutter)
[![CI](https://github.com/lux-ok/ec_transition_flutter/actions/workflows/ci.yml/badge.svg)](https://github.com/lux-ok/ec_transition_flutter/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/lux-ok/ec_transition_flutter/blob/main/LICENSE)

Declarative animations, dual-side flips, page routes, and 1:1 gesture-driven transitions for Flutter — **zero third-party dependencies** (pure `widgets` layer).

> Work in progress (`publish_to: none`, `v0.0.1-alpha.1`). Development takes place on `dev` and releases merge `dev` → `main`.

### What You Can Build

- **Animated panels & banners**: Show or hide any widget with `EcTransitionAnimated` (optional `State` preservation when hidden).
- **Dual-side flip, cube & mixed cards**: Frame-locked (`a + b == 1.0`) 3D flips, 3D cubes, or any custom exit/enter pair with `EcTransitionCrossFade`.
- **Page routes & `go_router` navigation**: Drop-in `EcTransitionPageRoute<T>` and `EcTransitionPage<T>` with optional secondary parallax/cube transitions.
- **1:1 gesture-driven drawers & sheets**: Drive every effect directly from `(Animation<double>, AlignmentGeometry origin, double? distance)` for seamless drag scrubbing across 4 edges, center, 4 corners, arbitrary coordinates, or RTL-aware `AlignmentDirectional`.
- **19 composable effects**: Slide, float/zoom, fade, stretch, 3D perspective, rotate, wipe/parallax, circular reveal, pill reveal, curtain, **perforated / grid-array reveal** (`gridReveal`), blur, skew, arc, **fragment shatter** (`square` / `triangle` / `shard`), **wave-dissolving 3D polygon shatter** (`shatter3d`), plus `compose` and `custom`.

### Live Interactive Demo → [lux-ok.github.io/ec_transition_flutter](https://lux-ok.github.io/ec_transition_flutter/)

| Shatter · Square | Shatter · Triangle |
| :---: | :---: |
| ![Shatter Square](https://raw.githubusercontent.com/lux-ok/ec_transition_flutter/main/doc/media/shatter_square.webp) | ![Shatter Triangle](https://raw.githubusercontent.com/lux-ok/ec_transition_flutter/main/doc/media/shatter_triangle.webp) |

| Dual-Side 3D Cube | Mix & Match: Shard → Circle |
| :---: | :---: |
| ![Dual-Side 3D Cube](https://raw.githubusercontent.com/lux-ok/ec_transition_flutter/main/doc/media/dual_3d_cube.webp) | ![Shard Shatter to Circular Reveal](https://raw.githubusercontent.com/lux-ok/ec_transition_flutter/main/doc/media/dual_shatter_circle.webp) |

| Playground | Dual-Side Card | Widgets & Route |
| :---: | :---: | :---: |
| ![Playground](https://raw.githubusercontent.com/lux-ok/ec_transition_flutter/main/doc/screenshots/playground.webp) | ![Dual-Side Card](https://raw.githubusercontent.com/lux-ok/ec_transition_flutter/main/doc/screenshots/dual_side_card.webp) | ![Widgets & Route](https://raw.githubusercontent.com/lux-ok/ec_transition_flutter/main/doc/screenshots/widgets_and_route.webp) |

---

## Why `ec_transition_flutter`?

- **Zero per-frame widget rebuilds**: Unlike Flutter's `SlideTransition`, `ScaleTransition`, and `RotationTransition` (which extend `AnimatedWidget`), built-in `EcTransition` effects listen to `Animation<double>` directly inside `RenderProxyBox` (`markNeedsPaint()` / `markNeedsSemanticsUpdate()` only — zero layout passes per frame).
- **Zero resting GPU overhead**: At `animation.value == 1.0`, every `LayerHandle` and cached `Path` is cleared to `null`, `alwaysNeedsCompositing` returns `false`, and `paint()` / `hitTest()` short-circuit straight to the child.
- **Relayout-safe hit-testing**: Layout size is cached in `performLayout()` so pointer dispatch remains safe even when children trigger `markNeedsLayout()` mid-event (avoiding `!debugNeedsLayout` assertions).
- **Gesture-ready & declarative**: Every effect is driven purely by `(Animation<double>, AlignmentGeometry origin, double? distance)` — seamlessly supporting both 1:1 interactive drag scrubbing and declarative animations from any 2D origin (edge, center, corner, custom `(x, y)`, or `AlignmentDirectional`).
- **Element & `State` stability**: Transition wrappers stay mounted at the same tree slot across `0.0 ↔ 1.0` so stateful children keep their `State` without a `GlobalKey`.
- **Overshoot-safe & value-equal**: Opacity, clip progress, blur sigma, and sine phases clamp safely under curves like `Curves.easeOutBack`, and every constructor implements `operator ==` / `hashCode`.
- **Zero third-party dependencies**: The core library depends strictly on Flutter's `foundation`, `rendering`, and `widgets` layers — not even Material.

---

## Available Transitions (19 Orthogonal Constructors)

### Core & Composition (3)

| Factory | Purpose |
| --- | --- |
| `EcTransition.none()` | No-op pass-through (`isNone == true`) |
| `EcTransition.custom(builder)` | Delegate to an `EcTransitionBuilder` `(context, animation, origin, distance, child)` |
| `EcTransition.compose(transitions)` | Nest multiple transitions (index `0` outermost; skips `isNone` entries) |

### Slide, Scale & Opacity (4)

| Factory | Key Parameters | Effect |
| --- | --- | --- |
| `EcTransition.slide(...)` | `translateFactor = 1.0`, `fadeStrength = 0.0` | 2D offset fast path along `origin` (no `TransformLayer` unless fading; no-op at `center`) |
| `EcTransition.float(...)` | `scale = 0.9`, `anchor`, `translateFactor`, `fadeStrength = 0.0` | Scale anchored to `anchor` (defaults to `origin`; `Alignment.center` zooms in place) |
| `EcTransition.fade(...)` | `minOpacity = 0.0` | Linear opacity interpolation (`alpha == 255` fast path) |
| `EcTransition.stretch(...)` | `minScale = 0.0`, `anchor`, `translateFactor`, `fadeStrength = 0.0` | Single-axis scale on edge origins, uniform 2D scale on center/corner origins |

### 3D & 2D Spatial (2)

| Factory | Key Parameters | Effect |
| --- | --- | --- |
| `EcTransition.perspective(...)` | `scale`, `angle = 15.0`, `perspective = 0.001`, `anchor`, `oppositeOrigin`, `rotationAxis`, `hideBack`, `translateFactor = 1.0`, `fadeStrength = 0.0` | 3D perspective rotation supporting door hinge, cube seam (`oppositeOrigin`), diagonal 3D axis rotation, pitch/tilt (`rotationAxis`), and 180° card flip (`hideBack`) |
| `EcTransition.rotate(...)` | `scale = 1.0`, `angle = 4.5`, `anchor`, `translateFactor = 1.0`, `fadeStrength = 0.0` | 2D Z-axis rotation with automatic `FilterQuality.low` smoothing while rotating |

### Clip & Reveal (5)

| Factory | Key Parameters | Effect |
| --- | --- | --- |
| `EcTransition.wipe(...)` | `parallaxFactor = 0.0`, `fadeStrength = 0.0`, `clipOverflow = 0.0` | 2D `ClipRect` reveal expanding from edge, center, or corner with optional inner parallax offset & shadow overflow margin |
| `EcTransition.circularReveal(...)` | `anchor`, `minRadius = 0.0`, `fadeStrength = 0.0`, `clipOverflow = 0.0` | Expanding circular `ClipPath` with cached `Path` and fast squared-distance hit-testing |
| `EcTransition.pillReveal(...)` | `startRadius = 48.0`, `endRadius = 0.0`, `crossAxisScale = 0.4`, `anchor`, `fadeStrength = 0.0`, `clipOverflow = 0.0` | Morphing rounded-pill `ClipRRect` reveal expanding to full bounds |
| `EcTransition.curtain(...)` | `axis`, `fadeStrength = 0.0`, `clipOverflow = 0.0` | Center-out split `ClipRect` reveal (splits horizontally/vertically on edges, or 2D box split on center/corners) |
| `EcTransition.gridReveal(...)` | `shape = circle`, `tileSize = 36.0`, `stagger = 0.50`, `randomness = 0.18`, `angle = 0.0`, `invert = false`, `fadeStrength = 0.0`, `clipOverflow = 0.0`, `seed = 0` | Single-`ClipPath` (`nonZero` winding) perforated / grid-array mask reveal supporting 6 shapes via `EcTransitionGridRevealShape` (`circle`, `square`, `roundedSquare`, `hexagon`, `diamond`, `blinds`), spin `angle`, and inverted perforation holes (matches `ec_transition_jaspr`) |

### Optical & Kinetic (5)

| Factory | Key Parameters | Effect |
| --- | --- | --- |
| `EcTransition.blur(...)` | `sigma = 12.0`, `scale = 1.0`, `translateFactor`, `fadeStrength = 1.0`, `tileMode = decal` | Child Gaussian focus blur (`ui.ImageFilter.blur`, **not** `BackdropFilter`), removed at rest |
| `EcTransition.skew(...)` | `skew = 0.25`, `translateFactor = 1.0`, `fadeStrength = 0.0` | 2D velocity shear peaking mid-flight (`sin(clampedRemaining * π)`) and settling to zero |
| `EcTransition.arc(...)` | `arcOffset = 48.0`, `translateFactor = 1.0`, `angle = 0.0`, `fadeStrength = 0.0` | Parabolic perpendicular arc flight along any 2D `origin` with optional Z rotation |
| `EcTransition.shatter(...)` | `shape = square`, `tileSize = 40.0`, `scatter = 120.0`, `minScale = 0.2`, `maxScale = 1.35`, `rotation = 45.0`, `stagger = 0.45`, `clipOverflow = 24.0`, `scrimColor`, `seed = 0` | Single-`drawVertices` snapshot fragment shatter (`square`, `triangle`, `shard`) with 360° radial burst at `center` and projected wave on edges/corners |
| `EcTransition.shatter3d(...)` | `shape = triangle`, `tileSize = 44.0`, `scatter = 110.0`, `depth = 220.0`, `perspective = 0.0012`, `minScale = 0.35`, `maxScale = 1.25`, `rotation = 160.0`, `stagger = 0.50`, `solidifyRatio = 0.18`, `clipOverflow = 48.0`, `color`, `secondaryColor`, `seed = 0` | Wave-dissolving 3D Z-axis polygon shatter (`triangle`, `square`, `shard`, `strip`, `slice`, `hexagon`, `diamond` with Sutherland–Hodgman border clipping), automatic tiny-snapshot color sampling, and studio lighting (matches `ec_transition_jaspr`) |

### Pure-`widgets` Shell Components & Routing (5)

| Component | Role |
| --- | --- |
| `EcTransitionAnimated` | Implicit `visible: bool` show/hide wrapper for any `EcTransition` (supports `origin`, `animateOnInit`, `maintainState`, `reverseDuration`, `reverseCurve`, `onEnd`) |
| `EcTransitionCrossFade` | Single-controller dual-side switcher (`a + b == 1.0`) with `origin` & `oppositeOrigin` for 3D flip cards, cube cards, and distinct enter/exit transitions |
| `EcTransitionSwitcher` | Key-driven N-state switcher (`transitionKey` / `child.key`) with `origin`, `oppositeSecondaryOrigin`, forward/reverse z-order, and `secondaryTransition` (zero routing dependency) |
| `EcTransitionPageRoute<T>` | Pure-`widgets` `PageRoute<T>` with cached `CurvedAnimation` lifecycle management, `origin`, `oppositeSecondaryOrigin`, and optional `secondaryTransition` |
| `EcTransitionPage<T>` | Pure-`widgets` `Page<T>` for Navigator 2.0 and `go_router`'s `GoRoute.pageBuilder` |

Every built-in transition also provides a matching static builder (`EcTransition.buildSlide`, `buildFloat`, `buildFade`, `buildStretch`, `buildPerspective`, `buildRotate`, `buildWipe`, `buildCircularReveal`, `buildPillReveal`, `buildCurtain`, `buildGridReveal`, `buildBlur`, `buildSkew`, `buildArc`, `buildShatter`, `buildShatter3d`).

---

## Installation

`ec_transition_flutter` is currently in pre-release (`publish_to: none`, `v0.0.1-alpha.1`). Automated pub.dev publishing under the new package name is planned after `0.1.0` stabilizes.

### From Git (Current)

```yaml
dependencies:
  ec_transition_flutter:
    git:
      url: https://github.com/lux-ok/ec_transition_flutter.git
      ref: dev
```

Then import:

```dart
import 'package:ec_transition_flutter/ec_transition_flutter.dart';
```

---

## Quick Usage

### 1. Conditional show / hide (`EcTransitionAnimated`)

```dart
EcTransitionAnimated(
  visible: isOpen,
  transition: const EcTransition.wipe(parallaxFactor: 0.35),
  origin: Alignment.centerLeft,
  maintainState: false, // Unmounts after dismissal
  child: const MyPanel(),
)
```

### 2. Dual-side 3D flip & cube cards (`EcTransitionCrossFade`)

```dart
// 3D Card Flip
EcTransitionCrossFade(
  showSecond: isFlipped,
  firstTransition: const EcTransition.perspective(
    angle: 180.0,
    anchor: Alignment.center,
    translateFactor: 0.0,
    hideBack: true,
  ),
  firstChild: const FrontCard(),
  secondChild: const BackCard(),
)

// Distinct enter/exit transitions
EcTransitionCrossFade(
  showSecond: showDetail,
  firstTransition: const EcTransition.blur(sigma: 10.0),
  secondTransition: const EcTransition.circularReveal(anchor: Alignment.center),
  firstChild: const SummaryCard(),
  secondChild: const DetailCard(),
)
```

### 3. Key-driven N-state switcher (`EcTransitionSwitcher`)

```dart
EcTransitionSwitcher(
  transitionKey: currentTab, // Optional; falls back to child.key / runtimeType
  transition: const EcTransition.slide(),
  secondaryTransition: const EcTransition.slide(translateFactor: 0.3),
  origin: Alignment.centerRight,
  reverse: isGoingBack,
  child: buildTab(currentTab),
)
```

### 4. Page route & `go_router` (`EcTransitionPageRoute` / `EcTransitionPage`)

```dart
// Navigator 1.0
Navigator.of(context).push(
  EcTransitionPageRoute<void>(
    transition: const EcTransition.slide(),
    secondaryTransition: const EcTransition.slide(translateFactor: 0.3),
    builder: (_) => const DetailPage(),
  ),
);

// Navigator 2.0 / go_router
GoRoute(
  path: '/detail',
  pageBuilder: (context, state) => EcTransitionPage<void>(
    key: state.pageKey,
    transition: const EcTransition.slide(),
    secondaryTransition: const EcTransition.slide(translateFactor: 0.3),
    child: const DetailPage(),
  ),
)
```

### 5. Signature recipes & `distance` semantics

```dart
// Centered zoom
const EcTransition.float(scale: 0.85, anchor: Alignment.center, fadeStrength: 1.0);

// 3D Cube face (hinged on opposite origin so adjacent faces stay glued)
const EcTransition.perspective(angle: -90.0, perspective: 0.0012, oppositeOrigin: true);

// Surface-rise tilt on all origins
const EcTransition.perspective(
  angle: 24.0,
  scale: 0.94,
  rotationAxis: .horizontal,
  anchor: Alignment.bottomCenter,
  translateFactor: 0.25,
  fadeStrength: 1.0,
);

// Composed pipeline (index 0 wraps outermost)
const EcTransition.compose([
  EcTransition.blur(sigma: 8.0, fadeStrength: 0.0),
  EcTransition.float(scale: 0.92, anchor: Alignment.center, fadeStrength: 1.0),
]);

// Fragment shatter with independent triangles & varying depth scales
const EcTransition.shatter(
  shape: .triangle,
  tileSize: 36.0,
  scatter: 120.0,
  minScale: 0.2,
  maxScale: 1.35,
);

// Shadowed rounded card clip reveal without hard-clipped shadow pop-in
const EcTransition.pillReveal(
  startRadius: 48.0,
  endRadius: 20.0,
  clipOverflow: 32.0,
);
```

* When `distance` is `null`, translation scales relative to the child's own width and height (`origin.x * width`, `origin.y * height`).
* When `distance` is provided (e.g., a drawer's measured width in pixels), translation shifts by Euclidean distance along the normalized `origin` vector (`(ox / |o|, oy / |o|) * remaining * distance * translateFactor`).
* When `origin` resolves to `Alignment.center`, translation is safely `Offset.zero`.
* Pair `ReverseAnimation(animation)` with a negative `distance` to smoothly shift a main surface away from rest (`0.0`).
* Effects with optional translation (`float`, `stretch`, `blur`) default `translateFactor` to `1.0` when `distance != null` and `0.0` when `distance == null`.

---

## Running the Interactive Demo Locally

The full 6-platform interactive gallery lives in `demo/` (Android, iOS, macOS, Windows, Linux, and Web):

```bash
cd demo
flutter pub get
flutter run          # or specify a target: -d chrome, -d linux, -d macos, -d windows
```

For a minimal `pub.dev` usage snippet, see [`example/lib/main.dart`](example/lib/main.dart).

---

## Contributing

- **Direct commits to `main` are blocked** by branch protection rules.
- Base all feature branches and Pull Requests on **`dev`**.
- All new or refactored effects **must follow the [EcTransition Design Guide](doc/ec_transition_design_guide.md)** ([繁體中文](doc/ec_transition_design_guide.zh-Hant.md)).
- See [CONTRIBUTING.md](CONTRIBUTING.md) for the workflow and pre-PR verification commands.

## License

MIT License — see [LICENSE](LICENSE) for details.
