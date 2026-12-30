# `flutter_ec_transition` 架構與技術設計文件

本文件對應 `lib/` 現行實作，記錄去重後的正交轉場 API、高效能零逐幀重建引擎、`const` 宣告式設計與純 `widgets` 高階薄殼組件。

---

## 1. 模組定位與檔案結構

對外匯出入口為 `lib/flutter_ec_transition.dart`，核心實作採 **`sealed class EcTransition` + `part` 模組化架構**，所有私有子類皆不污染公開命名空間，且**零第三方依賴**（僅使用 `dart:math`、`dart:ui`、`flutter/foundation.dart`、`flutter/rendering.dart`、`flutter/widgets.dart`，與 `flutter_ec_backdrop` 的依賴邊界完全一致）：

```text
lib/
├── flutter_ec_transition.dart         # 套件對外唯一匯出入口
└── src/
    ├── ec_transition.dart             # 公開 sealed class EcTransition、const factory、static build* 與共用數學函式
    ├── render_ec_transition.dart      # 六大零重建 RenderProxyBox 渲染引擎
    ├── transitions/
    │   ├── core_transitions.dart      # none, custom, compose
    │   ├── slide_transitions.dart     # slide, float, fade, stretch
    │   ├── transform_3d_transitions.dart  # perspective, rotate
    │   ├── reveal_transitions.dart    # wipe, circularReveal, pillReveal, curtain
    │   └── dynamic_transitions.dart   # blur, skew, arc
    └── widgets/
        ├── ec_animated_transition.dart    # 條件顯隱隱式動畫包裝（EcAnimatedTransition）
        ├── ec_transition_cross_fade.dart  # 雙面切換 / 翻牌容器（EcTransitionCrossFade）
        └── ec_transition_page_route.dart  # 頁面轉場路由（EcTransitionPageRoute）
```

* **標準 Flutter 介面驅動**：統一接收 `Animation<double>`（`0.0` = 關閉／退場、`1.0` = 開啟／就位）、`AxisDirection`（`left` / `right` / `up` / `down`）與可選的 `double? distance`。
* **雙重使用模式**：
  1. 宣告式設定：透過 `const EcTransition.*(...)` 建立設定物件，再呼叫 `transition.build(context: ..., animation: ..., direction: ..., distance: ..., child: ...)`。
  2. 靜態直呼：直接呼叫對應的 `EcTransition.build*` 方法（`buildSlide`、`buildFloat`、`buildFade`、`buildStretch`、`buildPerspective`、`buildRotate`、`buildWipe`、`buildCircularReveal`、`buildPillReveal`、`buildCurtain`、`buildBlur`、`buildSkew`、`buildArc`）。
* **完整值相等性**：所有內建子類皆實作 `operator ==` 與 `hashCode`（`compose` 使用 `listEquals` 與 `Object.hashAll`），可安全用於 `didUpdateWidget` 比對與 `ThemeExtension`。

---

## 2. 六大零重建 `RenderProxyBox` 引擎（`lib/src/render_ec_transition.dart`）

所有內建轉場皆繼承共同基底 `_RenderEcTransitionBox`，直接在 RenderObject 層監聽 `Animation<double>`，只呼叫 `markNeedsPaint()` 與 `markNeedsSemanticsUpdate()`：

| 引擎類別 | 負責轉場 | Layer / 渲染策略 |
| :--- | :--- | :--- |
| `_RenderEcMatrixTransition` | `slide`, `float`, `perspective`, `rotate`, `stretch`, `skew`, `arc` | 純平移走 `offset` 快路徑（零 `TransformLayer`）；矩陣變換使用 `LayerHandle<TransformLayer>`；`rotate` 旋轉角非零時使用 `ImageFilterLayer(ui.ImageFilter.matrix(..., filterQuality: .low))` 抑制鋸齒；可選外層 `OpacityLayer` |
| `_RenderEcOpacityTransition` | `fade` | 僅使用 `LayerHandle<OpacityLayer>`；`alpha == 255` 直通、`alpha == 0` 跳過繪製 |
| `_RenderEcClipRectTransition` | `wipe`, `curtain` | 使用 `LayerHandle<ClipRectLayer>` + 可選內層視差平移（`wipe.parallaxFactor`）與 `OpacityLayer`；`hitTest` 先判定 `clipRect.contains(position)` |
| `_RenderEcClipRRectTransition` | `pillReveal` | 使用 `LayerHandle<ClipRRectLayer>` + 可選 `OpacityLayer`；`hitTest` 先判定 `rrect.contains(position)` |
| `_RenderEcClipPathTransition` | `circularReveal` | 使用 `LayerHandle<ClipPathLayer>` + 快取 `Path`（僅在 `(t, size, alignment, minRadius)` 變動時重建，靜止期釋放）；`hitTest` 採 `dx² + dy² <= r²` 快速圓形判定 |
| `_RenderEcBlurTransition` | `blur` | 使用 `LayerHandle<ImageFilterLayer>`（`ui.ImageFilter.blur`）+ 可選縮放／平移（`scale`、`translateFactor`、`distance`）與 `OpacityLayer` |

---

## 3. 正交轉場全覽（16 種建構子）

每個建構子皆代表一個不可相互取代的視覺維度，不重複建立別名型別。定義 `remaining = 1.0 - animation.value`（`1.0` 為完全退場、`0.0` 為完全就位）、`t = animation.value.clamp(0.0, 1.0)`。

### 3.1 核心與組合（3）
| 建構子 | 核心參數（預設值） | 行為說明 |
| :--- | :--- | :--- |
| `EcTransition.none()` | 無 | 直接回傳原 `child`，零包裝，`isNone == true` |
| `EcTransition.custom(builder)` | `EcTransitionBuilder` | 委派自訂建構函式 `(context, animation, direction, distance, child)` |
| `EcTransition.compose(transitions)` | `List<EcTransition>` | 依序嵌套組合（索引 `0` 在最外層，最後一個緊包 `child`）；自動略過 `isNone` 項目 |

### 3.2 位移、縮放與透明（4）
| 建構子 | 核心參數（預設值） | 視覺行為與數學模型 |
| :--- | :--- | :--- |
| `EcTransition.slide(...)` | `translateFactor = 1.0`, `fadeStrength = 0.0` | 沿 `direction` 主軸平移（無 `distance` 時依自身尺寸比例，有 `distance` 時依固定像素距離） |
| `EcTransition.float(...)` | `scale = 0.9`, `alignment = null`, `translateFactor = null`, `fadeStrength = 0.0` | 縮放 `1 - (1 - scale) * remaining`，預設錨定 `direction` 對應邊緣（傳 `Alignment.center` 即為中心景深縮放）；`translateFactor` 為 `null` 時，無 `distance` 預設 `0.0`、有 `distance` 預設 `1.0` |
| `EcTransition.fade(...)` | `minOpacity = 0.0` | 線性透明度插值：`minOpacity + (1 - minOpacity) * animation.value` |
| `EcTransition.stretch(...)` | `minScale = 0.0`, `alignment = null`, `translateFactor = null`, `fadeStrength = 0.0` | 沿進場主軸單軸拉伸（水平只縮放 X、垂直只縮放 Y）；縮放 `<= 0.0` 時標記 `hidden` 避免奇異矩陣；支援 `translateFactor` / `distance` |

### 3.3 3D 與 2D 空間（2）
| 建構子 | 核心參數（預設值） | 視覺行為與數學模型 |
| :--- | :--- | :--- |
| `EcTransition.perspective(...)` | `scale = 1.0`, `angle = 15.0`, `perspective = 0.001`, `alignment = null`, `oppositeEdge = false`, `rotationAxis = null`, `hideBack = false`, `translateFactor = 1.0`, `fadeStrength = 0.0` | 3D 透視旋轉。預設錨定貼邊（`oppositeEdge: true` 改為對側邊緣樞紐）；`rotationAxis` 為 `null` 時水平繞 Y 軸、垂直繞 X 軸，可顯式指定 `Axis.horizontal` / `Axis.vertical`；`hideBack: true` 時於 `|remaining * angle| >= 90°` 跳過繪製與命中測試 |
| `EcTransition.rotate(...)` | `scale = 1.0`, `angle = 4.5`, `alignment = null`, `translateFactor = 1.0`, `fadeStrength = 0.0` | 2D Z 軸旋轉（預設取方向邊角為樞紐）；旋轉角非 `0` 時啟用 `filterQuality: .low`，歸零時關閉 |

### 3.4 裁切與揭露（4）
| 建構子 | 核心參數（預設值） | 視覺行為與數學模型 |
| :--- | :--- | :--- |
| `EcTransition.wipe(...)` | `parallaxFactor = 0.0`, `fadeStrength = 0.0` | 沿 `direction` 以 `ClipRect` 捲簾擦除揭露；設定非零 `parallaxFactor` 時內層內容同步偏移 `remaining * parallaxFactor`（支援 `distance`）產生視差質感 |
| `EcTransition.circularReveal(...)` | `alignment = null`, `minRadius = 0.0`, `fadeStrength = 0.0` | 以 `alignment`（預設貼邊中心）為圓心，半徑由 `minRadius` 擴散至最遠角落 |
| `EcTransition.pillReveal(...)` | `startRadius = 48.0`, `crossAxisScale = 0.4`, `alignment = null`, `fadeStrength = 0.0` | 由圓角膠囊（`ClipRRect`）沿主軸與副軸平滑展開至完整邊界 |
| `EcTransition.curtain(...)` | `axis = null`, `fadeStrength = 0.0` | 從中心線向兩側對開裁切揭露（預設取 `axisDirectionToAxis(direction)`） |

### 3.5 光學與動態幾何（3）
| 建構子 | 核心參數（預設值） | 視覺行為與數學模型 |
| :--- | :--- | :--- |
| `EcTransition.blur(...)` | `sigma = 12.0`, `scale = 1.0`, `translateFactor = null`, `fadeStrength = 1.0`, `tileMode = decal` | 對子樹自身套用高斯模糊聚焦（`ui.ImageFilter.blur`，非 `BackdropFilter`），支援 `scale` 與 `translateFactor` / `distance`，靜止期完全移除濾鏡層 |
| `EcTransition.skew(...)` | `skew = 0.25`, `translateFactor = 1.0`, `fadeStrength = 0.0` | 中段峰值剪切傾斜 `sin(clampedRemaining * π) * skew`，配合 `direction` 主軸位移，落位自然歸零 |
| `EcTransition.arc(...)` | `arcOffset = 48.0`, `translateFactor = 1.0`, `angle = 0.0`, `fadeStrength = 0.0` | 沿主軸平移時於副軸疊加拋物弧線 `sin(clampedRemaining * π) * arcOffset`，並可選配 Z 軸旋轉 |

---

## 4. 常見進階效果表達範例

```dart
// 1. 中心景深縮放
const EcTransition.float(scale: 0.85, alignment: Alignment.center, fadeStrength: 1.0);

// 2. 3D 立方體翻面（對側邊緣樞紐保持接縫貼合）
const EcTransition.perspective(angle: -90.0, perspective: 0.0012, oppositeEdge: true);

// 3. 3D 翻牌（超過 90° 隱藏背面）
const EcTransition.perspective(
  angle: 180.0,
  alignment: Alignment.center,
  translateFactor: 0.0,
  hideBack: true,
);

// 4. 立體俯仰升起（四向統一繞 X 軸前傾）
const EcTransition.perspective(
  angle: 24.0,
  scale: 0.94,
  rotationAxis: .horizontal,
  alignment: Alignment.bottomCenter,
  translateFactor: 0.25,
  fadeStrength: 1.0,
);

// 5. 視差捲簾揭露
const EcTransition.wipe(parallaxFactor: 0.35);

// 6. 模糊 + 中心縮放組合
const EcTransition.compose([
  EcTransition.blur(sigma: 8.0, fadeStrength: 0.0),
  EcTransition.float(scale: 0.92, alignment: Alignment.center, fadeStrength: 1.0),
]);
```

---

## 5. `distance` 參數語義

* **`distance == null`（比例進場模式）**：位移量相對於元件自身寬／高（例如 `slide` 從畫面外滑入）。
* **`distance != null`（固定像素距離模式）**：位移量固定為 `remaining * distance * translateFactor`（像素）。
* **可選位移的預設行為**：`float`、`stretch`、`blur` 的 `translateFactor` 為 `null` 時，無 `distance` 預設 `0.0`（原地特效），有 `distance` 預設 `1.0`（自動跟隨像素距離退讓）。
* **主內容退讓搭配 `ReverseAnimation`**：在抽屜等場景下，對主內容傳入 `ReverseAnimation(animation)` 與負 `distance`（例如 `-drawerWidth`），即可讓主內容在 `animation: 0 → 1` 時從靜止位置（`0`）平滑退讓指定像素距離，完全複用同一套 `EcTransition`。

---

## 6. 高效能架構與不變量

1. **零 `setState`、零逐幀 Widget 重建**：所有內建轉場皆透過 `_RenderEcTransitionBox` 直接監聽 `Animation<double>`，每幀僅觸發 `markNeedsPaint()` 與 `markNeedsSemanticsUpdate()`，不重建任何 Widget 或 `Element`，也不觸發 `performLayout()`。
2. **靜止期零開銷（Fast Path）**：當 `animation.value == 1.0`（純裁切類為 `>= 1.0`；`fade` 為 `alpha == 255`）時：
   * `paint()` 清空所有 `LayerHandle`（設為 `null`）並釋放快取 `Path`，直接呼叫 `super.paint(context, offset)`。
   * `alwaysNeedsCompositing` 回傳 `false`（僅在狀態切換時呼叫 `markNeedsCompositingBitsUpdate()`）。
   * `hitTestChildren()` 與 `applyPaintTransform()` 直接短路返回。
3. **零 Element Reparenting**：`SingleChildRenderObjectWidget` 在 `0.0 ↔ 1.0` 全程保持掛載於相同樹位，不會在動畫結束時抽換包裝層，確保無 `GlobalKey` 的有狀態子元件不遺失 `State`。
4. **Relayout 安全的 HitTest**：`_RenderEcTransitionBox` 在 `performLayout()` 快取 `_cachedSize = size`，並於 `hitTest` / `hitTestChildren` / `applyPaintTransform` 一律讀取 `_cachedSize`，避免子樹（如 `EcResizableBox`）在指標事件派發期間觸發 `markNeedsLayout()` 後被 `MouseTracker` 查詢而拋出 `!debugNeedsLayout`。
5. **過衝曲線安全夾限**：
   * 透明度一律 `.clamp(0.0, 1.0)`；
   * 裁切進度（`wipe` / `curtain` / `pillReveal` / `circularReveal`）一律 `.clamp(0.0, 1.0)`；
   * `blur` 的 `sigma` 取 `math.max(0.0, sigma * remaining)`；
   * `skew` / `arc` 的 `sin` 輸入夾限於 `[0.0, 1.0]`，避免過衝曲線（如 `Curves.easeOutBack`）造成異常反向擺動或負半徑例外。

---

## 7. 薄殼高階組件與路由（`lib/src/widgets/`）

在底層 `EcTransition` 引擎之上提供三個純 `widgets`（零 `material_ui` 依賴）薄殼元件，內部皆直接將 `CurvedAnimation` / `ReverseAnimation` 餵給 `EcTransition.build(...)`，維持**零逐幀 `setState`、零子樹重建與零 Element Reparenting**。

| 元件 | 核心定位 | 關鍵特性 |
| :--- | :--- | :--- |
| `EcAnimatedTransition` | 任意轉場版的 `AnimatedOpacity` | 以 `visible: bool` 驅動進退場；支援 `animateOnInit`、`reverseDuration`、`reverseCurve`、`maintainState`（預設 `false` 關閉即卸載）與 `onEnd` |
| `EcTransitionCrossFade` | 任意轉場版的 `AnimatedCrossFade` | 單一 `AnimationController` 同時驅動 `ReverseAnimation`（正面）與正向動畫（背面），保證 `a + b == 1.0` 幀級對稱；支援 `oppositeDirection`（預設 `true`）、兩面各自指定不同 `EcTransition`、自動停用非當前側的指標事件與 `maintainState`（預設 `true`） |
| `EcTransitionPageRoute<T>` | 純 `widgets` `PageRoute<T>` | 支援 `transition`（進退場）與 `secondaryTransition`（被新頁面覆蓋時退讓）；快取並於 `dispose()` 自動釋放 `CurvedAnimation` 防止洩漏 |
