# ec_transition_flutter TODO (0.8.1 Resolved)

> 本檔案已列於 `.pubignore`，不會打包至 pub.dev。

## 效果與渲染問題

- [x] **1. 裁剪類效果（`wipe`、parallax `wipe`、`pillReveal`、`curtain`）在淺色背景下的圓角與陰影瑕疵**
  - **原因確認**：`pushClipRect` / `pushClipRRect` 原先嚴格裁切於 `0..size.width × 0..size.height`，會截斷超出 `size` 的 `BoxShadow` 並把圓角外側的矩形陰影角落硬切出來；到 `isAtRest`（`t == 1.0`）移除 clip 時陰影才突然彈出。
  - **解決方案**：在 `wipe`、`circularReveal`、`pillReveal`、`curtain` 新增可選 `clipOverflow`（預設 `0.0` 維持零回歸），並為 `pillReveal` 新增 `endRadius` 對齊子卡片圓角；demo 預設開啟 `clipOverflow: 32.0` 與 `endRadius: 20.0`。
- [x] **2. Dual-Side Card 的 3D Cube 陰影殘片**
  - **原因確認**：2D `BoxShadow` 隨 3D 透視投影旋轉至近 90° 時會呈現薄片狀投影，屬 3D 翻轉疊加平面陰影的物理限制。
  - **解決方案**：demo Dual-Side Card 在選擇 `3D Cube` 時自動關閉卡片陰影，並提供 `Show card shadow` 開關供手動切換比較。
- [x] **3. 全面評估 Decoration（`BoxShadow`、`BorderRadius`）瑕疵歸屬**
  - **評估結論**：
    - 裁切邊界截斷溢出陰影屬**引擎裁切範圍設計限制** → 已由可選 `clipOverflow` 與 `pillReveal.endRadius` 從核心解決，且不破壞無陰影子樹（如滿版抽屜／頁面）的預設緊密裁切。
    - 3D Cube 側邊薄片陰影屬**2D 陰影與 3D 透視投影的視覺取捨**（demo decoration 層問題）→ 已於 demo 預設關閉並於文件標示。
    - 已同步更新中英文設計指南記錄相關最佳實踐。
- [x] **4. 新增碎片飛散轉場 `EcTransition.shatter`**
  - 支援 `EcShatterShape.square` / `triangle` / `shard`，單次 `OffsetLayer.toImageSync` 快照＋單次 `Canvas.drawVertices` 繪製，含不同速度、方向錯開延遲、旋轉與不同目標 `scale` 高度消失。

## Demo 需求

- [x] **1. 增加日夜模式**：`AppBar` 右上角新增 Light / Dark 切換按鈕。
- [x] **2. Dual-Side Card 互動提示**：卡片右上角加上 `Hover me` 徽章，並將滑鼠游標設為 `SystemMouseCursors.click`。
- [x] **3. Dual-Side Card 自由組合說明與選擇器**：在預設選項下方清楚標示可自由組合任意 `EcTransition`，並新增 `Custom (Mix & Match)` 模式可即時任選 `firstTransition` 與 `secondTransition`。

## 文件與素材

- [x] **在 `README.md` 加入少量輕量動圖（GIF / 動態 WebP）**：已產生 4 張動態 WebP 預覽（`shatter_square.webp`、`shatter_triangle.webp`、`dual_3d_cube.webp`、`dual_shatter_circle.webp`）置於 `doc/media/` 並於 `.pubignore` 排除（pub.dev 零體積增加），透過 GitHub raw URL 嵌入 `README.md`。

## 長期優化（待多版本實戰評估）

- [ ] **依平台條件啟用動畫光柵化（Skia 桌面 vs Web / Impeller）**
  - **背景**：文字逐幀 hinting 跳動問題僅出現在 Linux 桌面（Skia + 系統 FreeType/`fontconfig`），Web（CanvasKit / SkWasm）與 Impeller（iOS / Android / macOS）並無此現象。
  - **方向**：長期評估在 `render_ec_transition.dart` 僅於桌面 Skia 平台預設啟用 `ImageFilter.matrix(..., filterQuality: .low)`，或提供可選參數讓使用者控制，使 Web 與 Impeller 兼顧文字全程銳利度並減少一層離屏光柵化開銷。
