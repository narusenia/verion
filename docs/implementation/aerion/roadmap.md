# Aerion ロードマップ（DCC 向け Real-Time Hybrid / Dynamic GI エンジン）

Verion（高品質 GPU パストレーサー）と対になるリアルタイム・ハイブリッドレンダラー **Aerion** の確定マイルストーン計画（2026-12-11 `/grill-me` にて設計合意済み）。初期構想は [docs/drafts/aerion_architecture.md](../../drafts/aerion_architecture.md) を参照。

## 位置づけと確定アーキテクチャ方針

- **主用途・最終像**: Verion の対となる **DCC 向けリアルタイム・ルックデブ / ビューポート・IPR エンジン**。最終的には **DCC に寄った Unreal Engine Lumen 的なリアルタイム動的 GI＋Stylized PBR エンジン**（大量動的インスタンス、キャラ変形・ライト移動への即時追従、1080p 60 FPS）を目指す。ゲーム用 ECS・物理エンジン・スクリプト層は作らず、描画とシーン同期の品質・速度に集中する。
- **リポジトリ構成**: 初期（A0〜A3）は同一 Cargo workspace に `crates/aerion-*` として同居させ、`verion-scene`・`verion-render-io`・`shaders/stylize.slang`・`shaders/postprocess.slang` を直接共有する。将来独立できるよう疎結合な境界（GPU-driven な `RenderScene`）を保つ。
- **GPU Backend・シェーダー**: Verion と同じく **Slang 単一シェーダー（ADR-0002）＋ Native Metal（`objc2-metal`）先行 → Native Vulkan（`ash`）後続（ADR-0001）**。**Hardware RT 搭載 GPU（Apple M3 以降 / Vulkan RT・RTX クラス）を標準前提**とする。
- **一次可視性**: **Visibility Buffer**（Depth + `uint64_t (instanceId, primId)` のみラスタライズ → Compute Resolve）。Verion と完全に同じ頂点・インスタンス・材質・`TexHeap` バッファから Normal / Albedo / UV / FaceSDF / Tangent / Motion Vector を展開でき、将来の GPU-driven Indirect Draw / Meshlet 化にも直結する。
- **直接光・影**: **Hardware RayQuery Shadows**（＋多光源 Clustered Light / 将来 ReSTIR DI）。シャドウマップのアクネやカスケード継ぎ目を排し、Toon 影境界を Verion Reference と一致させる。
- **動的 GI（Lumen 的コア）**: **Screen-Space Hi-Z Trace ＋ Hardware RayQuery ＋ 空間ハッシュグリッド型 World-Space Radiance Cache**。UV 未展開メッシュや変形キャラ・DCC の即時編集に強く、1 ray/px で多バウンス GI を 60 FPS で回す。
- **Stylized PBR × Temporal / Upscaling**: **内部解像度で照明成分（Diffuse / GI / Shadow）を Temporal 安定化・デノイズ → 出力解像度で Verion 共通 `shaders/stylize.slang`（Toon / FaceShadow / HairHighlight）と輪郭線・ポスト処理を実行**する分離パイプライン（Verion の Input Stage 設計と統一し、Toon 境界・輪郭線のにじみを防ぐ）。

## Verion から直接再利用する資産

| 資産 | Verion の既存クレート / シェーダー | Aerion での役割 |
|---|---|---|
| Scene / Material / Animation IR | `verion-scene`, `verion-render-io` | Mesh・Instance・Transform・Morph・Camera・Light・Stylization レイヤー・`Changes` 差分更新 |
| RT 加速構造・テクスチャ | `verion-gpu-metal::{accel, texture}`, `verion-gpu-vulkan::{accel, texture}` | Hardware RayQuery 用 BLAS/TLAS、`TexHeap`（`Texture2D`＋ミップマップ） |
| GPU Stylization & PostProcess | `shaders/stylize.slang`, `shaders/postprocess.slang`, `verion-gpu::stylize` | ToonRamp・ShadowPalette・FaceShadow・HairHighlight・滑らか輪郭線・ブルーム・色収差・トーンマップ |
| DCC 入口・動画評価土台 | `verion-py`, `verion-capi`, `plugins/blender`, `scripts/eval_video.sh` | Viewer / Blender 切替、Verion Reference とのルック差分・時間安定性評価 |

## マイルストーン一覧（`A0`〜`A6`）

| Phase | 内容 | 完了条件（実測基準） | 状態 |
|---|---|---|---|
| **A0**（土台・Render Graph） | `crates/aerion-core` / `crates/aerion-metal` の境界設計、Pass DAG ベースの Frame Graph と GPU タイムスタンプ計測、`verion-scene` / `Changes` からの GPU-driven `RenderScene` 同期 | 空シーン＋Cornell Box を 1080p 120 FPS 以上で回し、Pass 別 GPU 時間を計測できる | 完了 |
| **A1**（MVP 1: V-Buffer + RT Direct Lighting） | Metal Rasterizer による Visibility Buffer（Depth + Instance/Prim ID）、Compute Resolve（属性・Motion Vector・微分ミップ展開）、Hardware RayQuery による直接光・影＋Clustered Light | `video.gltf`・Cornell Box の直接光＋鮮明な影を 1080p 60 FPS（< 16.67 ms）で安定描画 | 完了 |
| **A2**（MVP 2: Verion 共通 Stylized PBR 統合） | V-Buffer Compute Resolve から `LightingAovs` を出力し、Verion の `shaders/stylize.slang` / `postprocess.slang` を直接接続。`verion-viewer` に `Verion PT / Aerion` 切替を追加 | 同一 glTF で Verion Stylized と主要ルック（Toon・顔影・髪ハイライト・輪郭線）が一致し、1080p 60 FPS を維持 | 完了 |
| **A3**（分離 Temporal 安定化 + Upscaling） | Halton ジッター、照明成分（Diffuse/GI/Shadow）への Motion Vector 時空間安定化（SVGF 系）→ 出力解像度 Stylization＋輪郭線。MetalFX Spatial/Temporal Upscaler の A/B 実測 | 動くカメラ・変形キャラで 1080p 出力の `video_eval` ちらつきが基準以下、Toon 境界・輪郭線が滲まない | 完了 |
| **A4**（Lumen 的 Hybrid Dynamic GI & Reflections） | Screen-Space Hi-Z Trace（近傍 GI・SSR）＋ Hardware RayQuery（画面外・鏡面・遮蔽裏・ガラス多段屈折補完）＋ 空間ハッシュグリッド型 World-Space Radiance Cache ＋ 短距離マルチバウンス GTAO / Specular Occlusion | 室内シーン・動的ライト・変形キャラで間接光・反射が 1080p 60 FPS（重シーン 30 FPS）で Verion Reference へ近づき、A/B 計測を ADR に記録 | 完了 |
| **A5**（Vulkan Backend + GPU-driven 拡張） | 前半: GPU-driven Indirect Draw / Frustum・Hi-Z Occlusion Culling・Frame Budget 連動 `AdaptiveQualityScheduler`。後半: 同一 Slang シェーダーによる `crates/aerion-vulkan`（RTX 3080） | 大量インスタンス時の目標フレーム時間達成（1,000 インスタンス 1080p 7.98 ms / 125 FPS）。RTX 3080 で A1〜A4 が動作し Metal と一致 | 前半完了（後半 RTX 3080 待ち） |
| **A6**（DCC 統合・Verion 往復ワークフロー） | Blender ビューポート / IPR 統合（編集中は Aerion → 静止・最終出力は Verion PT へ自動切替）、C API 統一、薄レンズ Bokeh DoF・シネマティックポストプロセス・FXAA 3.11・マルチレイヤー透過合成・SSS・Beer-Lambert 水吸収・3D 頂点ディスプレイスメント | Blender 4.5 / 5.2 実機と本番スプラッシュシーン（`splash32.blend`）で EEVEE / Cycles と並ぶ品質・往復動作を確認 | 完了 |
| **Research** | Meshlet / Mesh Shader パイプライン、多光源向け ReSTIR DI、フル不均一ボリュームのハイブリッド統合 | 実測で 1080p 60 FPS 予算内の純増がある機能のみ採用 | 未着手 |

## 実行順序（2026-12-11 確定）

1. Verion 技術解説文書（`docs/guide/rendering-techniques.md`）の作成
2. Verion M8 の Mac 側残タスク完了（Viewer Temporal・Blender 連番・M8 最終評価 ADR・`REQ-ACC-002` / `004` 更新）
3. **Aerion `A0`〜`A2`（MVP）** へ着手（詳細: [A0-A2-mvp/README.md](A0-A2-mvp/README.md)）
