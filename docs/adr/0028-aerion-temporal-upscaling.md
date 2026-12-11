# ADR-0028: Aerion A3 の分離 Temporal 安定化（SVGF）と内部解像度アップスケーリング設計

- 日付: 2026-12-11
- 状態: 採用
- 関連: [docs/implementation/aerion/roadmap.md](../implementation/aerion/roadmap.md), [docs/implementation/aerion/A3-temporal-upscaling/README.md](../implementation/aerion/A3-temporal-upscaling/README.md)

## 背景

Aerion A0〜A2 では Raster Visibility Buffer + Hardware RayQuery 直接光 + Verion 共通 `shaders/stylize.slang` / `postprocess.slang` を 1080p 110 FPS で接続した。しかし 1 フレーム当たりのサンプル数が少ないエリアライト影や、続く A4 の 1 ray/px 動的 GI ではフレーム間ノイズとちらつきが課題となる。また、高負荷シーン・GI 導入時に 1080p 60 FPS を維持するには内部解像度スケーリングが必要である。

## 検討した選択肢

1. **案 A（MetalFX Temporal Upscaler を最終 RGB に適用）**
   - `stylize.slang` / `postprocess.slang` の後段に MetalFX を挿す構成。
   - 課題: (1) `objc2-metal-fx` 等の追加依存が必要で Metal 専用（Vulkan と乖離する）、(2) 輪郭線や硬い Toon 階調境界の後に時間補間・アップスケールをかけるとアニメ調の線が滲み・二重化しやすい。
2. **案 B（Slang 単一実装の 2D テクスチャ SVGF + ネイティブ V-Buffer 分離 Joint-Bilateral アップサンプル → ネイティブ Stylize/Outline）**
   - V-Buffer（0.07 ms）と G-Buffer・`stylize.slang`・`postprocess.slang` は常にネイティブ出力解像度で実行する。
   - 照明成分（`Direct` / `Indirect` / `Specular` + `Moments`）だけを内部解像度（`render_scale ∈ [0.5, 1.0]`）の 2D タイル `RGBA16Float` テクスチャ上で SVGF（Motion Vector 再投影＋法線・深度・ID 遮蔽棄却＋log-radiance 3×3 分散クランプ＋Edge-Avoiding À-Trous）で安定化し、ネイティブ解像度の G-Buffer をガイドとした Joint-Bilateral アップサンプル後に `stylize.slang` / `postprocess.slang` へ渡す。

## 実測結果（Apple M4 Pro・`crates/aerion-metal/tests/a3_temporal.rs`）

1. **時間安定性（`scenes/cornell_box.gltf` 256×256・エリアライト 2 サンプル）**:
   - Temporal OFF フレーム間ちらつき: `0.01707`
   - SVGF Temporal + À-Trous ON: `0.00043`（**39.6× 低減**）
   - 移動カメラ時の未安定化参照との差分 MAE: `0.0128`（ゴーストなし）
2. **メモリレイアウト最適化の効果（`scenes/toon_compare.gltf` 1080p Stylized + SVGF）**:
   - 当初の 65-float AoS バッファ直接フィルタ: Native 1080p **46.22 ms (22 FPS)** / 0.67×→1080p **37.10 ms (27 FPS)**（ストライド 260 B によるキャッシュライン増幅が支配的）
   - **2D タイル `RGBA16Float` テクスチャ化 + `StorageModePrivate` + 専用 `resolve_gbuffer` + 非アクティブライトスロットスキップ後**:
     - Native 1080p (`1.0×`): **16.02 ms (62 FPS)**（`V:0.07 R:6.04 T:1.84 A:1.61 U:3.05 S:2.75 P:0.67`）
     - Decoupled `0.67×→1080p` (`1280×720` 照明 → `1920×1080` Stylize/Outline): **15.86 ms (63 FPS)**（`V:0.07 G:3.49 R:3.26 T:0.85 A:0.73 U:3.99 S:2.79 P:0.68`）
     - Native とのルック差分: **`MAE = 0.0009`**、ネイティブ `object_id` / `material_id` は **100% 一致**（輪郭線・Toon 境界のにじみゼロ）

## 決定

**案 B（Slang 2D テクスチャ SVGF + 分離 Joint-Bilateral アップサンプル）を採用する。**

- 新規外部クレート不要で、将来 A5 の Vulkan バックエンドでも同一 Slang シェーダーがそのまま動く。
- 2D タイル `RGBA16Float` テクスチャで SVGF 全体（Temporal + À-Trous）が 720p で **1.58 ms**、1080p でも **3.45 ms** に収まり、A4 の 1 ray/px 動的 GI のデノイズ基盤としてそのまま再利用できる。
- MetalFX の評価は、将来フォトリアル専任モードで超高倍率（0.5× 未満）アップスケールが必要になった際の Research 項目へ送る。
