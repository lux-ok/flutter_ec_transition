# flutter_ec_transition TODO (Next Release)

> 本檔案已列於 `.pubignore`，不會打包至 pub.dev。

## 效果與渲染問題（Next Release 待評估／修復）

- [ ] **1. 裁剪類效果（`wipe`、parallax `wipe`、`pillReveal`、`curtain`）在淺色背景下的圓角與陰影瑕疵**
  - **現象**：在日間模式（淺色背景）才明顯看到，動畫接近結束出現圓角時，卡片圓角外側角落看得到矩形邊界內的陰影／底色，直到 `t == 1.0` 完整 `BoxShadow` 出現後才恢復正常。
  - **對照**：`circularReveal` 較不明顯，僅看到圓形邊界，圓角處沒有異常（因圓形遮罩連同邊緣陰影一併漸進裁切）。
  - **初步技術備註**：`pushClipRect` / `pushClipRRect` 目前裁切邊界嚴格限制在 `0..size.width × 0..size.height`，會截斷超出 `size` 的 `BoxShadow`，並把圓角外的矩形角落陰影硬切出來，到 `isAtRest`（`t == 1.0`）移除 clip 時整圈陰影突然彈出。
- [ ] **2. Dual-Side Card 的 3D Cube 陰影殘片**
  - **現象**：3D Cube 翻轉到最後階段時，陰影跟著 3D 透視變換，在接近 90° 側邊會看到薄片狀的陰影。
  - **方向**：屬 3D 翻轉疊加 2D `BoxShadow` 的固有物理限制，評估在 demo 的 Dual-Side Card（或 Cube 模式）取消 `BoxShadow` 或提供開關。
- [ ] **3. 全面評估 Decoration（`BoxShadow`、`BorderRadius`）瑕疵歸屬**
  - 系統性盤點哪些瑕疵是 demo 卡片擺放／decoration（如陰影溢出 `size`、padding 不足）造成，哪些是轉場效果本身的裁切邊界設計限制（例如是否需要 `clipOverflow` / 裁切 padding 或於文件補充最佳實踐）。

## Demo 需求

- [ ] **1. 增加日夜模式**（Light / Dark theme toggle）
- [ ] **2. Dual-Side Card 互動提示**：在卡片上加上 `Hover me` 提示，並將滑鼠游標設為手指（`SystemMouseCursors.click`）
- [ ] **3. Dual-Side Card 自由組合說明（或自訂選擇器）**：`EcTransitionCrossFade` 支援任意搭配 `firstTransition` 與 `secondTransition`（不限於 demo 的 5 組預設），至少在 5 個預設選項下方清楚標示可自由組合任何 `EcTransition`，或進一步提供自由組合選項。
