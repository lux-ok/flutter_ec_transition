# flutter_ec_transition

[![CI](https://github.com/lux-ok/flutter_ec_transition/actions/workflows/ci.yml/badge.svg)](https://github.com/lux-ok/flutter_ec_transition/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://github.com/lux-ok/flutter_ec_transition/blob/main/LICENSE)

High-performance, zero-rebuild declarative widget transitions, dual-side cross-fade/flip switchers, and page routes for Flutter — with **zero third-party dependencies** (pure `widgets` layer).

## Features

- **Zero per-frame widget rebuilds**: Built-in transitions drive specialized `RenderProxyBox` engines directly from `Animation<double>` listeners (`markNeedsPaint` / `markNeedsSemanticsUpdate` only).
- **Zero resting overhead**: At `animation.value == 1.0`, all `LayerHandle`s and cached `Path`s are cleared, `alwaysNeedsCompositing` returns `false`, and `paint` / `hitTest` short-circuit straight to the child.
- **Relayout-safe hit-testing**: Cached layout size prevents `!debugNeedsLayout` assertions when child widgets trigger relayouts during pointer dispatch.
- **16 orthogonal `const` constructors (`sealed class EcTransition`)**:
  - Core & meta: `none`, `custom`, `compose`
  - Slide / scale / fade: `slide`, `float` (with optional `alignment`), `fade`, `stretch`
  - 3D / 2D spatial: `perspective` (with `alignment`, `oppositeEdge`, `rotationAxis`, `hideBack`), `rotate`
  - Clip & reveal: `wipe` (with optional `parallaxFactor`), `circularReveal`, `pillReveal`, `curtain`
  - Optical & kinetic: `blur` (child `ImageFilter.blur`, not `BackdropFilter`), `skew`, `arc`
- **Pure-`widgets` shell components**:
  - `EcAnimatedTransition`: Implicit `visible: bool` show/hide wrapper for any `EcTransition`.
  - `EcTransitionCrossFade`: Single-controller dual-side switcher (`a + b == 1.0`) for 3D flip cards, cube cards, and mixed transitions.
  - `EcTransitionPageRoute<T>`: Pure-`widgets` `PageRoute` with cached `CurvedAnimation` lifecycle management and optional `secondaryTransition`.

## Installation

### From Git

```yaml
dependencies:
  flutter_ec_transition:
    git:
      url: https://github.com/lux-ok/flutter_ec_transition.git
      ref: v0.1.0
```

Then import:

```dart
import 'package:flutter_ec_transition/flutter_ec_transition.dart';
```

## Quick Usage

### 1. Conditional show / hide (`EcAnimatedTransition`)

```dart
EcAnimatedTransition(
  visible: isOpen,
  transition: const EcTransition.wipe(parallaxFactor: 0.35),
  child: const MyPanel(),
)
```

### 2. 3D Flip Card (`EcTransitionCrossFade`)

```dart
EcTransitionCrossFade(
  showSecond: isFlipped,
  firstTransition: const EcTransition.perspective(
    angle: 180.0,
    alignment: Alignment.center,
    translateFactor: 0.0,
    hideBack: true,
  ),
  firstChild: const FrontCard(),
  secondChild: const BackCard(),
)
```

### 3. Page route (`EcTransitionPageRoute`)

```dart
Navigator.of(context).push(
  EcTransitionPageRoute<void>(
    transition: const EcTransition.slide(),
    secondaryTransition: const EcTransition.slide(translateFactor: 0.3),
    builder: (_) => const DetailPage(),
  ),
);
```

### 4. Direct integration with an existing `Animation<double>`

```dart
const EcTransition.compose([
  EcTransition.blur(sigma: 8.0, fadeStrength: 0.0),
  EcTransition.float(scale: 0.92, alignment: Alignment.center, fadeStrength: 1.0),
]).build(
  context: context,
  animation: animation,
  direction: .left,
  distance: drawerWidth, // optional fixed pixel distance
  child: child,
)
```

## Contributing

- **Direct commits to `main` are blocked** by branch protection rules.
- Base all feature branches and Pull Requests on **`dev`**.
- See [CONTRIBUTING.md](CONTRIBUTING.md) and [EcTransition Design](doc/ec_transition_design.md) for architecture details and verification commands.

## License

MIT License — see [LICENSE](LICENSE) for details.
