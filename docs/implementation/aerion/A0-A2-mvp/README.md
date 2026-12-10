# Aerion A0〜A2（MVP）: Metal Visibility Buffer + RT Direct Lighting + Verion 共通 Stylized PBR

目標: Verion の `Scene` / `Material` / `Stylization` IR・BLAS/TLAS・`TexHeap`・`shaders/stylize.slang` を直接再利用し、**Visibility Buffer（Raster）＋ Hardware RayQuery Direct Shadows ＋ Verion 共通 Stylized PBR** で 1080p 60 FPS のリアルタイム描画を実現する。

前提: Verion M1〜M8（`verion-scene`, `verion-gpu-metal`, `shaders/stylize.slang`, `shaders/postprocess.slang`, `verion-viewer`）。方針: Metal 先行（ADR-0001）、Slang 単一シェーダー（ADR-0002）、RT 搭載 GPU 前提（M3+ / Vulkan RT）。

## パイプライン（A0〜A2）

```mermaid
flowchart LR
    S[Verion Scene + Changes] --> R[RenderScene GPU Tables + BLAS/TLAS]
    R --> V[Raster Visibility Buffer: Depth + InstanceID/PrimID]
    V --> G[Compute Resolve: G-Buffer + Motion Vector + RayQuery Direct Shadows]
    G --> L[LightingAovs + G-Buffer]
    L --> ST[Verion shaders/stylize.slang + postprocess.slang]
    ST --> P[Present in Viewer / Viewport]
```

## 表

| # | Phase | 項目 | 状態 |
|---|---|---|---|
| 1 | A0 | `crates/aerion-core` / `crates/aerion-metal` の骨組みと Render Graph（Pass DAG・リソース寿命・GPU タイムスタンプ計測） | 未着手 |
| 2 | A0 | Verion `Scene` / `Changes` からの `RenderScene` 同期（頂点・インデックス・インスタンス・材質・`TexHeap`・BLAS/TLAS の差分更新共有） | 未着手 |
| 3 | A1 | Raster Visibility Buffer パス（Depth Prepass 兼用、`R32G32_UINT` へ `instanceId, primId` を描画、背面カリング＋アルファテスト対応） | 未着手 |
| 4 | A1 | Compute Resolve パス（Slang: 三角形重心座標・画面空間微分ミップ・Normal / Albedo / Roughness / Metallic / UV / FaceSDF / Tangent / Motion Vector 展開） | 未着手 |
| 5 | A1 | Hardware RayQuery 直接光・影＋Clustered Light 評価（Point / Directional / Area / HDRI 環境光、シャドウアクネなし・Verion と一致する影境界） | 未着手 |
| 6 | A2 | `LightingAovs`（`direct_diffuse` / `indirect_diffuse` / `specular` / `light_u[4]` / `light_s[4]`）出力と Verion `shaders/stylize.slang`・`postprocess.slang` の直接接続 | 未着手 |
| 7 | A2 | `verion-viewer` へのエンジン切替（`Verion PT` / `Aerion`）追加、および 1080p 60 FPS・Verion Stylized ルック一致の検証 | 未着手 |

## 完了条件

- [ ] `scenes/cornell_box.gltf` と `video.gltf`（Toon + Outline + FaceShadow + HairHighlight）を Apple M4 Pro 上 1080p で 60 FPS（GPU 時間 < 16.67 ms）以上で描画できる
- [ ] Pass 別 GPU 時間（V-Buffer / Resolve+DirectRT / Stylize / Post）が計測・表示される
- [ ] 同一 glTF の直接光・Toon 境界・顔影・髪ハイライト・輪郭線が Verion Stylized と破綻なく一致し、Viewer で即時切替できる
