# Aerion ロードマップ（Real-Time Hybrid Rendering Engine）

Verion（高品質 GPU パストレーサー）と対になるリアルタイム・ハイブリッドレンダラー **Aerion** のマイルストーン計画。初期構想は [docs/drafts/aerion_architecture.md](../../drafts/aerion_architecture.md) を参照。

Verion のマイルストーン（`M1`〜`M10`）と混同しないよう、Aerion は `A0`〜`A6` で管理する。基本方針は Verion と同じく **「Metal 先行・Vulkan 後続（ADR-0001）」「Slang 単一シェーダー（ADR-0002）」「測ってから続ける（実測で効かない機能は既定 OFF）」** とし、すでに Verion M1〜M8 で完成済みのデータ契約・GPU Stylization 資産を直接再利用する。

## Verion から直接再利用するもの（ゼロから作り直さない）

| 資産 | Verion の既存クレート / シェーダー | Aerion での役割 |
|---|---|---|
| Scene / Material / Animation IR | `verion-scene`, `verion-render-io` | Mesh・Instance・Transform・Morph・Camera・Light・Stylization レイヤー・`Changes` 差分更新を共通利用 |
| GPU Stylization & PostProcess | `shaders/stylize.slang`, `shaders/postprocess.slang`, `verion-gpu::stylize` | ToonRamp・ShadowPalette・FaceShadow・HairHighlight・輪郭線・ブルーム・色収差・トーンマップをそのまま共通利用 |
| テクスチャ・色管理 | `verion-gpu-metal::texture`, `verion-gpu-vulkan::texture` | `TexHeap`（ハードウェア `Texture2D`＋ミップマップ）・色空間変換を共通利用 |
| DCC 入口・評価土台 | `verion-py`, `verion-capi`, `plugins/blender`, `scripts/eval_video.sh` | Blender ビューポート / Viewer 切替、Verion Reference とのルック差分・時間安定性評価を共通利用 |

## マイルストーン一覧

| Phase | 内容 | 完了条件（実測基準） |
|---|---|---|
| **A0**（設計・土台） | クレート境界（`aerion-core` / `aerion-metal`）・Frame Graph（Pass DAG と GPU タイムスタンプ）・Verion `Scene` / `Changes` 接続・Viewer での Verion/Aerion 切替枠 | 空シーン＋Cornell Box 相当を 1080p で 120 FPS 以上で描画し、Pass 別 GPU 時間を計測できる |
| **A1**（MVP 1: Raster G-Buffer + Direct Lighting） | Metal Rasterizer（Depth Prepass + G-Buffer + Motion Vector）、Clustered Direct Lighting、Shadow Maps（Directional CSM / Spot / Point）、PBR 一次シェーディング | `video.gltf`・Cornell Box の直接光＋影を 1080p 60 FPS（< 16.67 ms）で安定描画 |
| **A2**（MVP 2: Stylized PBR 統合） | Verion の `shaders/stylize.slang` / `postprocess.slang` 接続（HybridSurface / ToonRamp / FaceShadow / HairHighlight / 輪郭線 / ブルーム・色収差）。Lighting AOV 規約の一致 | 同一 glTF シーンで Verion Stylized と主要ルック（Toon 境界・顔影・髪ハイライト・輪郭線）が一致し、1080p 60 FPS を維持 |
| **A3**（Temporal AA + Upscaling） | Halton サブ画素ジッター、Motion Vector 再投影 TAA（Toon 境界・輪郭線を滲ませない Reactive Mask 付き）、MetalFX Spatial/Temporal Upscaler 比較評価 | 動くカメラ・変形キャラで 1080p 出力のちらつきが Verion `video_eval` 基準以下、かつ輪郭線・Toon 境界が滲まない |
| **A4**（Hybrid GI & Reflections） | Screen-space GI / SSR を基本とし、画面外・鏡面・遮蔽裏を Metal Hardware RT（`RayQuery`）で選択補完。World-space Surface Radiance Cache（`Changes` 連動の差分無効化） | 室内シーン（Cornell Box 等）の間接光・鏡面反射を 1080p 60 FPS（重シーンは 30 FPS）で Verion Reference に近づけ、A/B 計測を記録 |
| **A5**（Vulkan Backend + Adaptive Quality） | 同一 Slang シェーダーによる `aerion-vulkan`（RTX 3080）実装、Metal/Vulkan 画像一致、Frame Budget 連動の Adaptive Quality Scheduler（解像度・RT 比率の自動調整） | RTX 3080 で A1〜A4 が動作し、Metal と同等のルック・目標フレーム時間を達成 |
| **A6**（DCC 統合・Verion 連携） | Blender ビューポート / IPR 統合（編集中は Aerion 60 FPS、静止・最終出力は Verion Reference/Stylized へシームレス切替）、C4D / Maya 向け C API 統一 | Blender 上で Aerion リアルタイム操作 → Verion 最終品質レンダの往復が破綻なく動作 |
| **Research** | Meshlet / Mesh Shader、ReSTIR DI（多光源向け選択機能）、Neural GI / Style-aware Upscaling | 実測で 1080p 60 FPS 予算内の純増がある機能のみ採用 |

- **MVP の範囲**: `A0`〜`A2`（Raster G-Buffer + Direct Lighting + Verion 共通 Stylized PBR が 1080p 60 FPS で動く最小実用版）。
- **着手時期の目安（要確認）**:
  - 案 A（推奨）: Verion **M8 完了**（残りの Blender 連番・Vulkan 実機確認・最終評価）の直後に `A0`〜`A2` を開始。`verion-scene` と `stylize.slang` の契約が固まった状態で重複作業を避けられる。
  - 案 B: `A0`（Frame Graph＋Raster G-Buffer スパイク）のみ M8 仕上げと並行着手。

## 要確認（利用者）

1. **着手タイミング**: Verion M8 完了後に `A0` を開始する（案 A）か、いま並行で `A0` に着手する（案 B）か。
2. **リポジトリ配置**: 同じ Cargo workspace 内に `crates/aerion-*` として同居させる（`verion-scene` とシェーダーを直接共有しやすい・推奨）か、別リポジトリに分けるか。
3. **ターゲット解像度・FPS の基準機**: Metal は手元の Apple M4 Pro（1080p 60 FPS）、Vulkan は RTX 3080（1080p 60 FPS）を基準にしてよいか。
