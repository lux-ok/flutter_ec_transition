## 0.8.2

* **Breaking change**: Renamed package and repository from `flutter_ec_transition` to `ec_transition_flutter` (`package:ec_transition_flutter/ec_transition_flutter.dart`), including example, demo app, 6-platform runners, documentation, and GitHub Pages / CI workflows.

## 0.8.1

* Added `EcTransition.shatter(...)` and `EcShatterShape` (`square`, `triangle`, `shard`) — a snapshot-based fragment transition (`OffsetLayer.toImageSync` + single `Canvas.drawVertices` call) with varying fragment speed, directional stagger, rotation, per-piece scale depth (`minScale`–`maxScale`), and optional `scrimColor` (`BlendMode.srcATop` fragment tint with subtle facet shading for same-background routes). Disposes GPU snapshot memory immediately at rest, detach, and dispose, with a clean opacity fallback for non-rasterizable children.
* Added `clipOverflow` to `wipe`, `circularReveal`, `pillReveal`, and `curtain`, plus `endRadius` to `pillReveal`, preventing hard-clipped overflowing `BoxShadow` decorations and corner shadow pop-in.
* Demo upgrades: added Light / Dark theme toggle, `Shatter: Square / Triangle / Shard` presets, `clipOverflow` / `endRadius` / shatter sliders, Dual-Side Card `Hover me` badge with click cursor, automatic shadow disable for 3D Cube (with manual toggle), and `Custom (Mix & Match)` dual-transition selectors with an explanatory note.

## 0.8.0

* Added `EcTransitionPage<T>` (`Page<T>`) for Navigator 2.0 and `go_router`'s `GoRoute.pageBuilder`.
* Rasterized active matrix/translation transitions via `ImageFilter.matrix(..., filterQuality: .low)` to prevent Skia/FreeType subpixel text hinting jitter during motion while preserving zero overhead at rest.
* Added bilingual normative design guides (`doc/ec_transition_design_guide.md` and `doc/ec_transition_design_guide.zh-Hant.md`).
* Replaced `doc/ec_transition_design.md` by consolidating feature overview, recipes, and usage docs into `README.md` with pub.dev-safe links and the live GitHub Pages demo URL.
* Added a 6-platform interactive `demo/` gallery app showcasing all 19 transition presets across Playground, Dual-Side Card, `EcAnimatedTransition`, and `EcTransitionPageRoute`.

## 0.1.0

* Initial release of `flutter_ec_transition` extracted from `flutter_ec_layout`.
* Zero-rebuild `RenderProxyBox` transition engine with zero resting layer/compositing overhead (`EcTransition` with 16 orthogonal constructors including `compose`).
* Pure-`widgets` shell components: `EcAnimatedTransition`, `EcTransitionCrossFade`, and `EcTransitionPageRoute`.
