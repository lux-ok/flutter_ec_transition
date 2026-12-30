## 0.1.1

* Added bilingual normative design guides (`doc/ec_transition_design_guide.md` and `doc/ec_transition_design_guide.zh-Hant.md`).
* Replaced `doc/ec_transition_design.md` by consolidating feature overview, recipes, and usage docs into `README.md` with pub.dev-safe links and the live GitHub Pages demo URL.
* Added a 6-platform interactive `demo/` gallery app showcasing `EcTransition`, `EcAnimatedTransition`, `EcTransitionCrossFade`, and `EcTransitionPageRoute`.

## 0.1.0

* Initial release of `flutter_ec_transition` extracted from `flutter_ec_layout`.
* Zero-rebuild `RenderProxyBox` transition engine with zero resting layer/compositing overhead (`EcTransition` with 16 orthogonal constructors including `compose`).
* Pure-`widgets` shell components: `EcAnimatedTransition`, `EcTransitionCrossFade`, and `EcTransitionPageRoute`.
