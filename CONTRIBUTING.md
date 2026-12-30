# Contributing to `flutter_ec_transition`

Thank you for contributing. This repository follows a strict `dev` → `main` release flow so that `main` always reflects stable releases.

## Branching & Release Workflow

- **Direct commits to `main` are blocked** by branch protection rules.
- **`dev` is the nightly / beta integration branch.** Create feature branches from **`dev`** and open all Pull Requests targeting **`dev`**.
- **Release merges go `dev` → `main` via Pull Request.** The CI workflow enforces that PRs targeting `main` originate from `dev` in this repository.
- Tagging a release commit on `main` (`vX.Y.Z`) triggers the automated publish check in `.github/workflows/publish.yml`.

## Architecture & Conventions

Before making changes, review the design document under `doc/`:

- [EcTransition Design](doc/ec_transition_design.md)

Key expectations:

- **Zero third-party dependencies in core**: `lib/` may only depend on Dart SDK libraries and Flutter's `foundation` / `rendering` / `widgets` layers (no `material_ui` or `flutter/material.dart`).
- Maintain zero per-frame `setState` / widget rebuilds, zero resting compositing/layer overhead, and relayout-safe hit-testing (`_cachedSize`).
- Keep `example/` as a minimal `pub.dev` usage example (no platform runners); full 6-platform interactive showcases belong in `demo/` when added (deployed to GitHub Pages).
- Include tests for new behavior, performance invariants, equality, and edge cases.

## Pre-PR Verification Commands

Run these locally before opening a PR (matches `.github/workflows/ci.yml`):

```bash
dart format --output=none --set-exit-if-changed lib/ test/ example/lib/ example/test/
flutter analyze
flutter test
(cd example && flutter analyze && flutter test)
```
