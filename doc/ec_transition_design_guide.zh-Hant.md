# EcTransition Design Guide

> Language: [English](ec_transition_design_guide.md) | 繁體中文

新增或重構 `EcTransition` 轉場效果與薄殼組件時須遵守以下規範。違反零逐幀重建、靜止期零開銷、relayout 安全性或依賴邊界的 PR 將不會被接受。

## 1. 渲染架構與零逐幀重建

- **禁止每幀 `setState()` 或 `AnimatedBuilder`**：內建轉場須透過繼承 `_RenderEcTransitionBox`（`RenderProxyBox`）的專用 RenderObject，直接監聽 `Animation<double>`。
- **僅觸發繪製層更新**：動畫監聽回呼僅能呼叫 `markNeedsPaint()`、`markNeedsSemanticsUpdate()`（以及在合成狀態切換時呼叫 `markNeedsCompositingBitsUpdate()`），嚴禁每幀觸發 `markNeedsLayout()` 或重建 Widget。
- **圖層句柄管理**：所有推入的合成圖層（`OpacityLayer`、`ClipRectLayer`、`ClipRRectLayer`、`ClipPathLayer`、`ImageFilterLayer`）須透過 `LayerHandle<T>` 管理，不使用時及 `dispose()` 時立即設為 `null`。
- **動畫期間平滑光柵化防文字抖動**：所有位移／變換轉場（`slide`、`float`、`perspective`、`rotate`、`stretch`、`skew`、`arc`、帶視差的 `wipe` 與帶位移／縮放的 `blur`）在 `!isAtRest` 期間統一透過 `ImageFilterLayer` + `ui.ImageFilter.matrix(..., filterQuality: .low)` 整張光柵化變換，避免桌面渲染器（Skia / FreeType）逐幀重新 hinting 文字而產生跳動與錯位；一旦回到靜止期（`animation.value == 1.0`）立即清空所有濾鏡層，恢復原生銳利文字與零開銷。
- **快照碎片轉場生命週期**：需要拆分子樹的轉場（`shatter`）僅在離開靜止時透過 `OffsetLayer.toImageSync` 擷取單張 `ui.Image` 快照，以預配置型別陣列（`Float32List` / `Int32List`）於單次 `Canvas.drawVertices` 繪製所有碎片；須檢查 `supportsRasterization()` 並對無法光柵化的子樹（如 `PlatformView`）提供淡入淡出退路，且於靜止（`value >= 1.0`）、`detach()`、`dispose()` 時立即呼叫 `image.dispose()` 釋放顯存。

## 2. 靜止期零開銷（Idle Fast Path）

- 當動畫處於靜止狀態（`animation.value == 1.0`；無內層位移的純裁切效果為 `>= 1.0`；`fade` 為 `alpha == 255`）時：
  - 清空所有 `LayerHandle` 為 `null`，並釋放任何快取 `Path`。
  - `paint()` 直接短路呼叫 `super.paint(context, offset)`，零額外圖層。
  - `alwaysNeedsCompositing` 回傳 `false`（僅在啟用／靜止切換時呼叫 `markNeedsCompositingBitsUpdate()`）。
  - `hitTestChildren()` 與 `applyPaintTransform()` 直接短路返回。

## 3. Element 穩定性、Relayout 安全 HitTest 與過衝防護

- **零 Element Reparenting**：`SingleChildRenderObjectWidget` 在 `0.0 ↔ 1.0` 全程必須保持於相同樹位，確保未掛載 `GlobalKey` 的有狀態子樹不會遺失 `State`。
- **Relayout 安全的命中測試**：在 `performLayout()` 快取 `_cachedSize = size`，並於 `hitTest()`、`hitTestChildren()`、`applyPaintTransform()` 一律讀取 `_cachedSize`（避免直接讀取 `size` getter），防止子元件於指標事件派發期間呼叫 `markNeedsLayout()` 而拋出 `!debugNeedsLayout`。
- **過衝曲線安全夾限**：針對 `Curves.easeOutBack` 等會產生 `[0.0, 1.0]` 以外數值的曲線：
  - 透明度一律夾限至 `[0.0, 1.0]`。
  - 裁切進度（`wipe`、`curtain`、`pillReveal`、`circularReveal`）一律夾限至 `[0.0, 1.0]`。
  - 裁切類轉場提供 `clipOverflow >= 0.0`（以及 `pillReveal.endRadius >= 0.0`），確保超出子元件邊界的 `BoxShadow` 不會被硬切或於靜止期突然彈出。
  - 高斯模糊 `sigma` 以 `math.max(0.0, ...)` 防護負值。
  - `skew`、`arc` 的 `math.sin` 相位輸入夾限至 `[0.0, 1.0]`。
  - 幾何變換（`slide`、`float`、`rotate`、`perspective`）允許自然過衝。
- **避免奇異矩陣**：縮放 `<= 0.0`（如 `stretch(minScale: 0.0)`）或觸發背面隱藏（`perspective(hideBack: true)` 且 `|angle| >= 90°`）時，須回傳 `hidden: true` 跳過繪製與命中測試。

## 4. 正交 API 與 `distance` 契約

- **避免重複別名建構子**：每個 `EcTransition` factory 須代表不可相互取代的正交視覺維度；參數預設組合（如中心縮放、立方體翻面、翻牌、俯仰、視差捲簾）應透過既有建構子的可選屬性或 `EcTransition.compose` 表達。
- **模組化 sealed 架構**：維持 `lib/src/ec_transition.dart` 的 `sealed class EcTransition` 與 `lib/src/transitions/` 下的私有 `part` 子類；每個內建轉場須同時提供 `const factory`、對應的 `static build*` 與值相等性 `operator ==` / `hashCode`（`compose` 使用 `listEquals` + `Object.hashAll`）。
- **一致的 `distance` 語義**：
  - `distance == null`：位移量相對於元件自身寬／高比例。
  - `distance != null`：固定像素位移 `remaining * distance * translateFactor`。
  - 具可選位移的效果（`float`、`stretch`、`blur`）接受 `double? translateFactor`，`null` 時有 `distance` 預設 `1.0`、無 `distance` 預設 `0.0`。
- **薄殼組件規範**：高階包裝（`EcTransitionAnimated`、`EcTransitionCrossFade`、`EcTransitionSwitcher`、`EcTransitionPageRoute`、`EcTransitionPage`）須將 `CurvedAnimation` / `ReverseAnimation` 直接餵給 `EcTransition.build(...)`，保持零逐幀 `setState`、隔離非當前側指標事件，並於 `dispose()` 釋放所有自建的 `AnimationController` / `CurvedAnimation`。

## 5. 依賴邊界、Demo、文件與測試

- **依賴邊界**：核心套件（`lib/ec_transition_flutter.dart`、`lib/src/**`）僅允許依賴 Dart SDK 與 Flutter `foundation` / `rendering` / `widgets` 層，嚴禁引入任何第三方套件、`package:material_ui/material_ui.dart` 或 `package:flutter/material.dart`。只有 `example/` 與 `demo/` 可引入 `package:material_ui/material_ui.dart`。
- **互動 Demo**：`example/` 維持精簡的 `pub.dev` 最小範例（不含平台 runner）；完整 6 平台互動展示放在 `demo/`（自動部署至 GitHub Pages）。
- **Dartdoc 與安全 `const` 斷言**：所有公開類別、typedef、factory 與參數皆須撰寫 `///` 文件（含預設值與有效範圍），建構子 `assert` 須保持 `const` 相容。
- **必備測試**：每個新增或修改的轉場須包含純 `widgets` 測試，涵蓋：
  1. 零逐幀子樹重建（`0.0 → 1.0 → 0.0` 期間 `buildCount == 1`）。
  2. 無 `GlobalKey` 情況下完整保留子樹 `State`。
  3. 靜止期（`value == 1.0`）`alwaysNeedsCompositing == false` 且變換矩陣為單位矩陣。
  4. 九個 `Alignment` 起點（四邊、中心、四角）、RTL `AlignmentDirectional` 與過衝數值（`-0.15`、`1.15`）安全性。
  5. 效果專屬幾何定位與裁切 hit-test。
  6. `==` / `hashCode` 與參數範圍斷言。
