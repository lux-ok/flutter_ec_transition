# `ec_sim_dart` 多入口抽象與遷移備忘錄

> [!NOTE]
> **內部架構規劃備忘（繁體中文）** — 僅供作者與後續另開話題執行遷移時參考；倉庫副本位於 `ec_transition_flutter/doc/ec_sim_migration_memo.md`，已由 `.pubignore` 排除，不會發佈至 pub.dev。

- **整理日期**：2027-01-02
- **適用 SDK 基線**：Dart `^3.14.0` / Flutter `>=3.50.0`

## 涉及倉庫清單與現況總覽

### 既有倉庫（7 個）

| 倉庫 | 可見性 | 現行版本 / 分支重點 | SDK / 定位 | 在本架構中的角色 |
| --- | --- | --- | --- | --- |
| `lux-ok/ec_sim_dart` | public | `v0.1.0`（目前僅 `main`） | `sdk: ^3.14.0` | **純 Dart 共用數學與模擬底座**（未來改採多入口匯出） |
| `lux-ok/ec_backdrop_flutter` | public | 既有 | Flutter | 動態背景渲染殼，依賴 `ec_sim_dart` |
| `lux-ok/ec_backdrop_jaspr` | public | 既有 | Jaspr | 動態背景 Web 渲染殼，依賴 `ec_sim_dart` |
| `lux-ok/ec_transition_flutter` | public | `0.0.1-alpha.1`、`publish_to: none`（`dev`） | `sdk: ^3.14.0` / `flutter: >=3.50.0` | Flutter 轉場原語與殼組件（19 個正交效果，含 `shatter3d`、`gridReveal`） |
| `lux-ok/ec_transition_jaspr` | public | `v0.0.1-alpha.1`（`dev` @ `7f71cfb`） | `sdk: ^3.14.0` / `jaspr: ^0.23.0` | Jaspr Web 轉場原語與殼組件（18 個正交效果，SSR 安全） |
| `lux-ok/ec_layout_flutter` | private | 既有 | Flutter | 佈局系統，依賴 `ec_transition_flutter` |
| `lux-ok/ec_layout_material_flutter` | private | 既有 | Flutter | Material 3 預設樣式層，依賴 `ec_layout_flutter` / `ec_transition_flutter` |

### 規劃中倉庫（3 個）

| 倉庫（預定名稱） | 框架 | 預期依賴 | 定位 |
| --- | --- | --- | --- |
| `ec_layout_jaspr` | Jaspr | `ec_transition_jaspr`（可選 `ec_sim_dart/core.dart`） | Web 端對稱佈局系統 |
| `ec_toast_flutter` | Flutter | `ec_transition_flutter` | 無頭 Wrapper + 鏈式 `Inherited` Scope 非阻斷 Toast |
| `ec_toast_jaspr` | Jaspr | `ec_transition_jaspr`（可選 `ec_sim_dart/core.dart`） | Web 端對稱無頭 Wrapper + `InheritedComponent` Scope Toast |

---

## 一、架構決策摘要：為何收斂進多入口 `ec_sim_dart`

原本只有 16 個基礎 CSS / Matrix 轉場時，雙端可共用演算法幾乎為 0 行；但在加入 `shatter3d`（7 種形狀）與 `gridReveal`（6 種形狀）後，雙端完全一致的純 Dart 幾何演算法已達 **~850–900 行**（佔合計 ~12,200 行約 7.5%），且規劃上很快會擴充至**數十款轉場特效**。核心風險不再只是程式碼重複，而是**雙端 API、Enum、預設值與演算法容易忘記同步而分裂**。

將共用層收斂進既有公開套件 `ec_sim_dart`（而非另開 `ec_transition_dart`）的理由：

1. **用編譯器鎖死雙端不分裂**：所有跨端轉場專屬 Enum、預設常數、參數斷言範圍、雜訊 hash、裁切與波前演算法集中於單一來源。一旦 `ec_sim_dart` 新增一個形狀或模式，Flutter 與 Jaspr 的 exhaustive `switch` 會直接編譯報錯。
2. **跨家族基礎型別真正統一**：`ec_sim_dart` 原本就已存在 `EcSimAlignment`、`EcSimAxis`、`EcSimArgb`（零開銷 `extension type`），且三倉庫皆為 `sdk: ^3.14.0`，可同時服務 `ec_backdrop_*`、`ec_transition_*` 以及未來的 `ec_layout_jaspr`、`ec_toast_jaspr`。
3. **多入口隔離命名空間 ＋ Tree-Shaking 零體積負擔**：透過獨立入口 `package:ec_sim_dart/core.dart` 與 `package:ec_sim_dart/transition.dart`，轉場套件不會看到 `aurora`、`birds`、`matrix_rain` 等背景模擬 API；Flutter AOT / `dart2js` / `dart2wasm` Release 編譯會自動 tree-shake 掉未使用的引擎，實際打包體積增量為 **0 KB**。
4. **不增加新倉庫與 CI 維護成本**：省下多一個 Repo 的版本號、Action 與 pub.dev 維護成本；未來轉場若需要 `ec_math_noise` 或 `ec_math_marching_squares`，也在同套件內直接複用。
5. **唯一需要接受的取捨**：`ec_transition_flutter` 將從「零外部依賴」調整為「僅依賴自家純 Dart 零依賴套件 `ec_sim_dart`」，且每次正式發版多一道順序約束——**先發 `ec_sim_dart`，再發 Flutter / Jaspr**。

---

## 二、可抽象共用的元件與演算法清單（四層盤點）

### Layer A：跨家族基礎值型別

| 型別 | `ec_sim_dart` 現況 | 需要補強／新增項目 | 共用對象 |
| --- | --- | --- | --- |
| `EcSimAlignment` | 已存在（`lib/src/ec_sim_alignment.dart`）：`[-1.0, 1.0]` 九宮格常數、`alongSize(w, h)`、`toCssPosition()`、`==`/`hashCode` | 非破壞性補上：unary `operator -()`（將 `-0.0` 正規化為 `0.0`）、`normalizedX`、`normalizedY`（`[0.0, 1.0]`） | `ec_backdrop_*`、`ec_transition_jaspr`、`ec_transition_flutter`（內部轉接）、`ec_layout_jaspr`、`ec_toast_jaspr` |
| `EcSimAxis` | 已存在（`lib/src/ec_sim_axis.dart`）：`horizontal`、`vertical` | 已有完整語義，可直接取代 `EcTransitionAxis` | `ec_backdrop_*`、`ec_transition_jaspr`、`ec_layout_jaspr` |
| `EcSimArgb` | 已存在（`lib/src/ec_sim_argb.dart`）：零開銷 `extension type const EcSimArgb(int value) implements int`，含 `fromARGB`、`alpha/red/green/blue`、`withAlpha`、`scaleOpacity`、`toCssRgba()` | 可擴充：`luminance`（感知亮度 `[0, 1]`）、`lerp(other, t)`、純 Dart CSS 色彩解析（`transparent`、`#rgb`/`#rrggbb`/`#rrggbbaa`、`rgb(...)`、`rgba(...)`、`rgb(r g b / a)`），解決 Jaspr `Color` 缺乏通道運算與補間的問題 | `ec_backdrop_*`、`ec_transition_jaspr`（`Shatter3dPalette`）、`ec_toast_jaspr` |
| `EcSimCurve` | 尚未獨立（`ec_math_common.dart` 已有零配置 `ecMathCubicBezier` 與 `ecMathEaseOut`） | 新抽象：收斂 `ec_transition_jaspr` 現有的 15 條 `EcTransitionCurve`（`linear`、`ease*`、`fastOutSlowIn`、`flipped`、自訂曲線），底層直接呼叫 `ecMathCubicBezier`；未來可一次補齊非貝茲數學曲線（`elasticOut`、`bounceOut`） | `ec_transition_jaspr`、`ec_backdrop_*`、`ec_layout_jaspr`、`ec_toast_jaspr` |

> [!NOTE]
> `EcSimMotion`（`lib/src/ec_sim_motion.dart`）屬於持續運行的 `running/paused/stopped` 模擬狀態機，語義與確定性 `f(progress)` 轉場不同，**保留在 `backdrop` 入口，不併入 `core` 或 `transition`**。

### Layer B：通用底層數學與幾何原語（`lib/src/math/`）

| 檔案 | 狀態 | 內容與用途 |
| --- | --- | --- |
| `ec_math_common.dart` | 既有 | `ecMathLerp`、`ecMathClamp`、`ecMathSmoothstep`、`ecMathQuinticSmoothstep`、`ecMathCubicBezier`、`ecMathEaseOut` |
| `ec_math_buffers.dart` | 既有 | `ecMathScalePoints2D`、`EcMathViewport2D`、`EcMathSegmentBuffer` |
| `ec_math_noise.dart` | 既有 | 程序化雜訊場（未來可作為 `progress` 驅動的 Noise Dissolve / 燒蝕溶解高度場） |
| `ec_math_marching_squares.dart` | 既有 | 等值線向量輪廓萃取（未來搭配 `ec_math_noise` 可實作液態／斑塊溶解遮罩） |
| `ec_math_spatial_hash.dart` | 既有 | 空間雜湊查詢 |
| `ec_math_hash.dart` | **新增** | 統一 31-bit 跨 Dart VM / JS 確定性 hash（取代分散在 Flutter `_shatterHash`、Jaspr `shatter3dHash`、`gridRevealHash` 的三份相同實作） |
| `ec_math_polygon_clip.dart` | **新增** | Sutherland–Hodgman 半平面與矩形裁切、有號面積計算、面積加權質心、頂點去重與 CW/CCW 繞向正規化 |
| `ec_math_wave_field.dart` | **新增** | 9 方向線性投影 ＋ `center` 徑向擴散波前公式，與 `randomness` 混合延遲場計算 |

### Layer C：轉場契約、Enum、預設常數與純演算法（`lib/src/transition/`）

1. **轉場專屬 Enum（單一真相來源）**
   - `EcTransitionShatter3dShape`：`triangle`、`square`、`shard`、`strip`、`slice`、`hexagon`、`diamond`（7 種）
   - `EcTransitionGridRevealShape`：`circle`、`square`、`roundedSquare`、`hexagon`、`diamond`、`blinds`（6 種）
   - 未來新增數十款轉場時的所有形狀／模式／對稱 Enum 統一於此定義，雙端直接 `export`。
2. **共用預設常數與參數驗證函式**
   - 集中管理 `tileSize`、`scatter`、`depth`、`perspective`、`minScale`/`maxScale`、`rotation`、`stagger`、`solidifyRatio`、`randomness`、`fadeStrength`、`clipOverflow` 等預設值與合法範圍斷言 helper，杜絕雙端預設手感飄移。
3. **無框架基礎轉場公式**
   - `fadeOpacity`、`skewPhase`、`arcOffset`、`wipeFactors`、`curtainSplit`、`rotateDefaultAnchor`
   - 未來預計新增的時間子區間重映射 `interval` 原語數學（`begin`/`end` 邊界夾緊與重映射）
4. **重度幾何轉場引擎（維持零 GC buffer 介面）**
   - `shatter3d_engine.dart`：7 種凸多邊形網格建構（含 `strip` 方向判定與 `slice`/`hexagon`/`diamond` 裁切）、每片 3D 歐拉旋轉、透視投影、背面暗化、定向光照與高光係數。**重要約束**：每幀評估介面應允許呼叫端傳入可重用的 `Float32List` / `Float64List` 緩衝區，避免犧牲 Flutter 端的零 GC 效能。
   - `grid_reveal_engine.dart`：6 種格子佈局建構、快取 `matches(...)` 判斷，以及每格 `localT`、`hScale`、`spinT`、`roundT` 評估。
   - 未來可選擴充：基於 `ec_math_noise` ＋ `ec_math_marching_squares` 的確定性雜訊／液態溶解轉場引擎（注意：28 套開放時間軸 `sim/` 模擬器不滿足 `progress 0↔1` 可逆與密合條件，不可直接當轉場使用）。

### Layer D：明確保留在各自框架層（不可／不應抽象）

| 層級 | `ec_transition_flutter` 專屬 | `ec_transition_jaspr` 專屬 |
| --- | --- | --- |
| **原生型別與佈局** | `AlignmentGeometry`、RTL `AlignmentDirectional`、`Axis`、`Curve`、`Color`（公開 API 維持原生，僅內部轉接） | `universal_web` DOM 尺寸量測、`kIsWeb` 與 SSR 降級邏輯 |
| **繪製與合成引擎** | `RenderProxyBox`、`LayerHandle`、零重建監聽、`ui.Path`（CW/CCW 繞向與四象限裁切圓弧）、`ui.Vertices.raw`、`ui.ImageShader` 快照採樣、`Matrix4`、`ui.ImageFilter.blur` | CSS 字串組裝、`Shatter3dPalette` CSS `linear-gradient`/`radial-gradient` 解析、SVG `<mask>` 字串序列化、Canvas2D 繪製、`EcAnimationDriver`（`rAF` + SSR 立即完成） |
| **框架專屬功能** | Bitmap 快照 `EcTransition.shatter`（`EcShatterShape`）、`EcTransitionPageRoute`、`EcTransitionPage`、未來 `PopupRoute` Dialog | 固定定位 `fixed: true` 與 `mask-image` 樣式同步、`jaspr_router` `ShellRoute` 無依賴搭配指引 |
| **未來 Toast 殼層** | `Stack` + `IgnorePointer` + `InheritedWidget` 版 `EcToastHost` | `position: relative/fixed` + `pointer-events: none` + `InheritedComponent` 版 `EcToastHost` |

---

## 三、`ec_sim_dart` 未來架構樣貌

### 多入口目錄結構

```text
ec_sim_dart/
└── lib/
    ├── ec_sim_dart.dart               # 既有入口：維持原樣全匯出（100% 向後相容 ec_backdrop_*）
    ├── core.dart                      # 極簡入口：EcSimAlignment / EcSimAxis / EcSimArgb / EcSimCurve / 基礎數學
    ├── backdrop.dart                  # 語義別名入口：core + EcSimMotion + math/* + sim/*（28 套背景模擬）
    ├── transition.dart                # 轉場入口：core + math/*（hash/clip/wave/noise/ms）+ transition/*
    └── src/
        ├── ec_sim_alignment.dart      # 補 operator -() / normalizedX / normalizedY
        ├── ec_sim_axis.dart
        ├── ec_sim_argb.dart           # 補 luminance / lerp / parseCssColor
        ├── ec_sim_curve.dart          # 新：純 Dart 緩動曲線（複用 ecMathCubicBezier）
        ├── ec_sim_motion.dart         # 既有：僅由 ec_sim_dart.dart / backdrop.dart 匯出
        ├── math/
        │   ├── ec_math_common.dart
        │   ├── ec_math_buffers.dart
        │   ├── ec_math_noise.dart
        │   ├── ec_math_marching_squares.dart
        │   ├── ec_math_spatial_hash.dart
        │   ├── ec_math_hash.dart              # 新：確定性 31-bit hash
        │   ├── ec_math_polygon_clip.dart      # 新：Sutherland–Hodgman 裁切 / 面積 / 質心
        │   └── ec_math_wave_field.dart        # 新：9 方向波前與徑向延遲場
        ├── sim/                               # 既有 28 套背景程序化模擬（原封不動）
        └── transition/                        # 新：轉場單一真相核心
            ├── ec_transition_shapes.dart      # Shatter3dShape / GridRevealShape 及未來新 Enum
            ├── ec_transition_defaults.dart    # 跨端共用預設常數與驗證函式
            ├── ec_transition_formulas.dart    # fade / skew / arc / wipe / curtain / interval 等純公式
            ├── ec_transition_shatter3d.dart   # Shatter3dMesh + 零 GC 3D 評估引擎
            └── ec_transition_grid_reveal.dart # GridRevealMesh + 格子狀態評估引擎
```

### 跨倉庫依賴拓撲

```mermaid
flowchart TD
    SimCore["ec_sim_dart (core.dart)"]
    SimBackdrop["ec_sim_dart (ec_sim_dart.dart / backdrop.dart)"]
    SimTrans["ec_sim_dart (transition.dart)"]

    SimCore --> SimBackdrop
    SimCore --> SimTrans

    BdFlutter["ec_backdrop_flutter"]
    BdJaspr["ec_backdrop_jaspr"]
    TrFlutter["ec_transition_flutter"]
    TrJaspr["ec_transition_jaspr"]
    LayFlutter["ec_layout_flutter"]
    LayMatFlutter["ec_layout_material_flutter"]
    LayJaspr["ec_layout_jaspr (規劃中)"]
    ToastFlutter["ec_toast_flutter (規劃中)"]
    ToastJaspr["ec_toast_jaspr (規劃中)"]

    SimBackdrop --> BdFlutter
    SimBackdrop --> BdJaspr
    SimTrans --> TrFlutter
    SimTrans --> TrJaspr

    TrFlutter --> LayFlutter
    LayFlutter --> LayMatFlutter
    TrFlutter --> LayMatFlutter
    TrFlutter --> ToastFlutter

    TrJaspr --> LayJaspr
    TrJaspr --> ToastJaspr
```

### 公開 API 命名策略

- **Flutter 端（`ec_transition_flutter`）**：維持對外接受原生 `AlignmentGeometry`（保留 RTL `AlignmentDirectional`）、`Axis`、`Curve`、`Color`，只在內部轉成 `EcSimAlignment` / 數值傳入 `ec_sim_dart/transition.dart`；同時直接 `export` 所有轉場專屬 Enum（如 `EcTransitionShatter3dShape`、`EcTransitionGridRevealShape`）。
- **Jaspr 端（`ec_transition_jaspr`）**：二選一（詳見第四章 Phase 4 待拍板）：
  - **選項 A**：直接對外改用 `EcSimAlignment`、`EcSimAxis`、`EcSimCurve`（`ec_*_jaspr` 全生態統一一個型別名，目前 `0.0.1-alpha.1` 遷移成本最低）。
  - **選項 B**：保留 `typedef EcTransitionAlignment = EcSimAlignment;` / `typedef EcTransitionAxis = EcSimAxis;` / `typedef EcTransitionCurve = EcSimCurve;`（底層仍完全同一型別、可與 `ec_backdrop_jaspr` 直接互通，且現有呼叫端零修改）。

---

## 四、分階段遷移流程與跨倉庫日常工作流

### Phase 1：一次性遷移步驟（另開話題執行）

1. **準備 `ec_sim_dart`（先建立 `dev` 分支與 CI）**
   - 目前 `ec_sim_dart` 僅有 `main` 分支，先建立 `dev` 分支與一致的 PR 規則（`dev → main`）及 CI（`dart format` / `dart analyze` / `dart test` / `dart doc`）。
   - 非破壞性補強 `EcSimAlignment`、`EcSimArgb`，新增 `EcSimCurve` 與 `lib/src/math/{hash,polygon_clip,wave_field}.dart`。
   - 新增 `lib/src/transition/*` 與多入口檔案 `lib/{core,backdrop,transition}.dart`（保留 `lib/ec_sim_dart.dart` 原樣）。
   - 補齊純 Dart 單元測試（驗證 hash 確定性、裁切總面積誤差 < 1%、波前方向性、曲線端點與 `EcSimArgb` CSS 解析）。
2. **遷移 `ec_transition_flutter`（`feat/use-ec-sim-dart → dev`）**
   - `pubspec.yaml` 加入 `ec_sim_dart` 依賴，只 `import 'package:ec_sim_dart/transition.dart';`。
   - 移除重複定義的 `EcTransitionShatter3dShape`、`EcTransitionGridRevealShape` 改為 `export`；將 `_shatterHash`、裁切、`shatter3d` / `gridReveal` 網格建構改為呼叫 `ec_sim_dart`。
   - 驗證 root / `example/` / `demo/` 的 `flutter analyze`、`flutter test`、`dart doc`（0 warnings / 0 errors）與 GitHub Actions CI 全綠。
3. **遷移 `ec_transition_jaspr`（`feat/use-ec-sim-dart → dev`）**
   - `pubspec.yaml` 加入 `ec_sim_dart` 依賴，只 `import 'package:ec_sim_dart/transition.dart';`。
   - 依拍板的命名策略直接 `export`（或 `typedef`）共用型別與轉場 Enum；將 `_shatter3d_math.dart` / `_grid_reveal_math.dart` 內重複幾何與色彩解析收斂回 `ec_sim_dart`（僅保留 CSS 漸層解析與 SVG `<mask>` 輸出）。
   - 驗證 `dart format`、`dart analyze`（含 `demo`）、`dart test`（含 `demo`）、`jaspr build`、`dart doc`、CI 全綠，並重新部署 GitHub Pages。
4. **驗證 `ec_backdrop_flutter` / `ec_backdrop_jaspr` 零破壞相容**
   - 確認既有 `import 'package:ec_sim_dart/ec_sim_dart.dart';` 行為與公開符號完全不變。

### Phase 2：日後每新增一款轉場的固定 3 步閉環

1. **`ec_sim_dart`（`feat/<effect> → dev`）**：先定義新 Enum、預設常數／範圍斷言、純數學演算法與單元測試，通過 CI 後合併至 `dev`。
2. **`ec_transition_flutter`（`feat/<effect> → dev`）**：更新依賴 ref、`export` 新 Enum、實作薄 `RenderProxyBox` 渲染層 ＋ Demo ＋ Widget 測試，通過 CI 後合併至 `dev`。
3. **`ec_transition_jaspr`（`feat/<effect> → dev`）**：更新依賴 ref、`export` 新 Enum、實作薄 CSS / SVG `<mask>` / Canvas2D 殼 ＋ Demo ＋ 測試 ＋ 重新部署 Pages。

> [!TIP]
> 每次在 `ec_sim_dart` 擴充既有 Enum 的值並更新雙端依賴後，兩邊的 exhaustive `switch` 會立刻在編譯期列出所有待補齊的渲染分支，徹底杜絕雙端不同步。

### Phase 3：開發期與發版期依賴管理規範

| 階段 | `pubspec.yaml` 寫法 | 說明 |
| --- | --- | --- |
| **日常開發（CI 驗證）** | `git:` 指到 `https://github.com/lux-ok/ec_sim_dart.git` 的 `ref: dev`（或穩定 commit SHA） | 因 `ec_sim_dart` 為 public 倉庫，Flutter 與 Jaspr 兩邊的獨立 GitHub Actions CI 皆可直接拉取並跑綠 |
| **本機跨 3 庫聯調** | 在下游倉庫建立 **被 `.gitignore` 忽略** 的 `pubspec_overrides.yaml`，暫用 `path: ../ec_sim_dart` | 免去每次小修改都要先 push `ec_sim_dart` 才能在 Flutter/Jaspr 測試 |
| **正式發版** | **順序：① `ec_sim_dart` 合併 `dev → main` 並發佈 pub.dev → ② 下游將 `git:` 改回 `ec_sim_dart: ^0.x.0` → ③ 下游合併 `dev → main` 發版** | 確保 pub.dev 發佈檢查通過（pub.dev 不允許套件帶有 `git:` 或 `path:` 依賴） |

### Phase 4：開新話題動工前待拍板的 3 個問題

1. **`ec_transition_jaspr` 基礎型別命名**：採用**選項 A**（對外直接統一為 `EcSimAlignment` / `EcSimAxis` / `EcSimCurve`）還是**選項 B**（保留 `typedef EcTransition* = EcSim*;` 相容別名）？
2. **轉場專屬 Enum 前綴**：是否維持 `EcTransition*` 前綴（例如 `EcTransitionShatter3dShape`、`EcTransitionGridRevealShape`）以便在 `ec_sim_dart/transition.dart` 中一眼區分於背景模擬 Enum，抑或統一改為 `EcSim*`？
3. **發版節奏與 `ec_sim_dart` 版本號**：遷移完成後是否先將 `ec_sim_dart` 升至 `0.2.0`（非破壞性新增多入口與基礎方法），並在開發期間先讓兩個 transition 倉庫維持 `git:` ref 直到準備正式發版？
