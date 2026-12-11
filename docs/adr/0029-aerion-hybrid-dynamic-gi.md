# ADR-0029: Aerion A4 の Lumen 的 Hybrid Dynamic GI（Screen-Space + Hardware RayQuery + Spatial Hash Grid Radiance Cache）

- 日付: 2026-12-11
- 状態: 採用
- 関連: [docs/implementation/aerion/roadmap.md](../implementation/aerion/roadmap.md), [docs/implementation/aerion/A4-dynamic-gi/README.md](../implementation/aerion/A4-dynamic-gi/README.md), [ADR-0028](0028-aerion-temporal-upscaling.md)

## 背景

Aerion A0〜A3 で Visibility Buffer・Hardware RayQuery 直接光・Verion 共通 Stylized PBR・2D テクスチャ SVGF と分離アップスケーリングを構築した。DCC 向けリアルタイム・ルックデブで Verion Path Tracer Reference に近い室内・キャラクター照明を得るには、UV 未展開メッシュや変形キャラ・ライト移動に即時追従する多バウンス動的 GI と鏡面反射が必要である。

## 採用アーキテクチャ

1. **World-Space Spatial Hash Grid Radiance Cache（`gi_cache_resolve.slang`）**:
   - 262,144 セル（`2^18`・計約 20 MB・`StorageModePrivate`）、カメラ距離に応じた適応 LOD セルサイズ＋6 方向主軸法線量子化＋4 スロット線形探査。
   - 各フレームの 1 次ヒット点 `(p, n)` が受け取った間接入射輝度 `L_in(p, wi)` を固定小数点（`×1024`）でアトミック蓄積し、`gi_cache_resolve`（**0.035〜0.09 ms**）で時間 EMA 解決・未使用セル退避を行う。
   - 2 次ヒット点 `(q, nq)` で前フレームのキャッシュを参照して `albedo_q * (directIrr(q) + hashQuery(q, nq))` を返すことで、**1 GI ray/px のまま二重計上なしのエネルギー保存多バウンス GI** を実現する。
   - `MetalRenderScene::lighting_rev`（カメラ移動と分離したライト・材質・ジオメトリ変更リビジョン）の変化を検知すると 1 フレーム目の旧キャッシュ参照と SVGF 履歴をクリアし、残光ゼロで新照明へ即座に追従させる。
2. **Hybrid Screen-Space Trace + Hardware RayQuery Fallback（`gi_trace.slang`）**:
   - 近傍バウンス・鏡面反射はまず 8 ステップの Screen-Space 深度レイマーチ（現フレーム直接光＋前フレーム安定化間接光を参照、パララックスずれなし）を試し、画面外・背面・厚み抜け時は即座に Verion 共有 TLAS への Hardware `RayQuery` へフォールバックする。
   - 鏡面・金属・クリアコート面（`rough < 0.45 || metallic > 0.25 || coat > 0.1`）のみ GGX 反射レイを追加し、マット面では 1 diffuse GI ray/px に抑える。純ガラス・純金属ピクセル（`kD <= 1e-3`）は不要な拡散 GI レイを省略する。
   - 透過マテリアル（`transmission > 0`）には Snell の法則・正確な誘電体フレネル・全反射（TIR）・鏡面連鎖を含む最大 8 バウンスの `traceSpecularChain` を実行し、一次ヒット座標は `albedoDepth` の FP32 深度から復元して自己交差を防ぐ。カメラからガラス背面に遮蔽された壁面でのキャッシュミスは 1 バウンス GI で補完・登録する。
3. **A3 SVGF・分離アップサンプル・Verion `stylize.slang` への直結**:
   - `gi_trace` は内部解像度の 2D タイル `RGBA16Float` テクスチャ `texIndirectOut` / `texSpecOut` に直接書き込むため、A3 の SVGF Temporal + À-Trous + Joint-Bilateral Upsample + Verion `stylize.slang` が追加の変換なしでそのまま機能する。

## 実測結果（Apple M4 Pro・`crates/aerion-metal/tests/a4_gi.rs`）

1. **多バウンス GI・ガラス屈折精度（`scenes/cornell_box.gltf` 256×256・Verion PT 64 spp 基準）**:
   - Verion Reference に対する全体 MAE: Direct-Only `0.1195` → **A4 Hybrid GI `0.0436`（2.74× 改善）**
   - 左天井付近の赤壁色移り平均 RGB: Direct-Only `[0.106, 0.101, 0.096]` → **A4 Hybrid GI `[0.248, 0.186, 0.161]`**（Verion PT Reference: `[0.287, 0.217, 0.179]`）
   - ガラス球領域（3,508 px）平均 RGB: **A4 Hybrid GI `[0.229, 0.260, 0.206]`**（Verion PT Reference: `[0.284, 0.319, 0.241]`、MAE **`0.0555`**）
2. **動的照明追従（全光源オフへの差分更新）**:
   - 点灯時平均 `[0.446, 0.425, 0.367]` → 消灯後 **`[0.0000, 0.0000, 0.0000]`**（キャッシュ残光ゼロ）
3. **1080p リアルタイム性能（`scenes/cornell_box.gltf`・`render_scale = 0.67` → `1920×1080` 出力）**:
   - **Physical Hybrid GI + Hash Cache + SVGF (2 À-Trous)**: **10.46 ms（96 FPS）**（`V:0.24 G:1.00 R:2.15 GI:2.92 HC:0.13 T:1.15 A:1.69 U:1.18`）
   - **Stylized + Outlines + Hybrid GI + Hash Cache + SVGF (1 À-Trous)**: **19.31 ms（52 FPS）**（`V:0.06 G:4.29 R:3.51 GI:2.94 HC:0.03 T:0.73 A:0.68 U:4.29 S:2.54 P:0.23`）

## 決定

Screen-Space Trace + Hardware RayQuery + World-Space Spatial Hash Grid Radiance Cache の 3 層ハイブリッド GI を Aerion の標準動的 GI 基盤として採用し、`verion-viewer` の Aerion モードでデフォルト有効とする。
