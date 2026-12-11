# Aerion A5: GPU-driven 拡張（Indirect Draw / Frustum・Hi-Z Culling / Adaptive Quality）＋ Vulkan Backend

目標:
- **前半（Mac / Metal 先行・コア共通）**: GPU-driven Compute Frustum & Hi-Z Occlusion Culling ＋ `MTLDrawIndexedPrimitivesIndirectArguments`（Vulkan `VkDrawIndexedIndirectCommand` 互換 20 B レイアウト）による Indirect Draw、および Frame Budget 連動 `AdaptiveQualityScheduler` を実装し、大量インスタンス時でも 1080p 60 FPS 予算を維持する。
- **後半（RTX 3080 / Windows・Linux）**: 同一 Slang シェーダーから SPIR-V を生成し、`crates/aerion-vulkan` で A1〜A5 を稼働させて Metal との画像一致・性能を実測する。

前提: Aerion A0〜A4・A6 完了。

## パイプライン（A5 前半）

```mermaid
flowchart LR
    C[cull_indirect: Frustum 6-Plane + Prev-Frame Hi-Z Occlusion] --> V[visibility: GPU Indirect Draw]
    V --> HZ[hiz_downsample: R32Float Max-Depth Mip Pyramid]
    V --> R[resolve_direct + gi_trace + SVGF + upsample_lighting]
    R --> AQ[AdaptiveQualityScheduler: EMA Frame Time -> Scale / A-Trous]
```

## 表

| # | Phase | 項目 | 状態 |
|---|---|---|---|
| 1 | A5 前半 | `aerion-core`: `InstanceBounds`, `CullStats`, `CameraMatrices::frustum_planes`, `AdaptiveQualityOptions`, `AdaptiveQualityScheduler`＋単体テスト | 完了 |
| 2 | A5 前半 | `shaders/aerion/cull_indirect.slang`・`hiz_downsample.slang`（Frustum 6 平面＋前フレーム Hi-Z 深度ピラミッド遮蔽カリング・20 B Indirect 引数出力） | 完了 |
| 3 | A5 前半 | `MetalRenderScene`（ワールド AABB・GPU DrawItem 同期）・`AerionRenderer`（Indirect Draw・Hi-Z 構築・カリング統計）・`verion-viewer`（Auto 60 FPS Quality UI） | 完了 |
| 4 | A5 前半 | `a5_culling.rs` 検証（500 インスタンス Frustum カリング MAE=0・200 インスタンス Hi-Z 遮蔽カリング MAE=0・1,000 インスタンス 1080p 負荷計測） | 完了 |
| 5 | A5 後半 | `crates/aerion-vulkan`（RTX 3080 実機での SPIR-V パイプライン・Metal 一致確認） | 未着手（RTX 3080 環境待ち） |

## 完了条件（A5 前半）

- [x] 500 インスタンスのフラスタム外オブジェクトを GPU Compute でカリングし、非カリング時と **MAE `0.000000`** で一致する（`frustum_culled=260/500`, `0.009 ms`）
- [x] 遮蔽壁の背後にある 200 インスタンスを前フレーム Hi-Z ピラミッドで遮蔽カリングし、非カリング時と **MAE `0.000000`** で一致する（`hiz_culled=200/200`, `visible=1/201`）
- [x] `AdaptiveQualityScheduler` が目標フレーム時間（60 FPS = 16.67 ms）超過時に `render_scale` / `atrous_iterations` を段階縮小し、余裕時に滑らかに復帰する
- [x] 1,000 インスタンスの 1080p シーンがリアルタイム予算内で安定描画される（**7.98 ms / 125 FPS**、`cull_indirect 0.01 ms` / `visibility 0.08 ms` / `hiz_downsample 0.17 ms`）
