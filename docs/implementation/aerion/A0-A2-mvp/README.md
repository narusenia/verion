# Aerion A0〜A2（MVP）: Metal Rasterizer + Verion 共通 Stylized PBR

目標: Verion の `Scene` / `Material` / `Stylization` IR と `shaders/stylize.slang` をそのまま再利用し、Metal Rasterization（Deferred G-Buffer + Clustered Direct Lighting + Shadow Maps）で 1080p 60 FPS のリアルタイム Stylized PBR 描画を実現する。

前提: Verion M1〜M8 の `verion-scene`、`verion-render-io`、`shaders/stylize.slang`、`shaders/postprocess.slang`、`verion-viewer`。方針: Metal 先行（ADR-0001）、Slang 単一シェーダー（ADR-0002）。

## 表

| # | Phase | 項目 | 状態 |
|---|---|---|---|
| 1 | A0 | クレート構成（`aerion-core`, `aerion-metal`）と最小 Render Graph（Pass DAG・GPU タイムスタンプ計測） | 未着手 |
| 2 | A0 | Verion `Scene` / `Changes` からのメッシュ・インスタンス・テクスチャ同期（差分更新の共通利用） | 未着手 |
| 3 | A1 | Raster Depth Prepass + G-Buffer（Normal / Albedo / Roughness / Metallic / Depth / ObjectID / MaterialID / UV / FaceSDF / Tangent / Motion Vector） | 未着手 |
| 4 | A1 | Clustered Direct Lighting + Shadow Maps（Directional CSM・Point/Spot Shadow Atlas・PCF）と PBR 一次シェーディング | 未着手 |
| 5 | A2 | Lighting AOV 出力（`direct_diffuse` / `specular` / `light_u[4]` / `light_s[4]`）と Verion `shaders/stylize.slang` / `postprocess.slang` の直接接続 | 未着手 |
| 6 | A2 | `verion-viewer` へのエンジン切替スイッチ追加（`Verion PT` / `Aerion RT`）と、同一シーンでの Verion Stylized ルック差分・FPS 計測（1080p 60 FPS 目標） | 未着手 |

## 完了条件

- [ ] `scenes/cornell_box.gltf` と `video.gltf`（Toon + Outline + FaceShadow + HairHighlight）を 1080p で 60 FPS（GPU 時間 < 16.67 ms）以上で描画できる
- [ ] Pass 別 GPU 時間（G-Buffer / Shadow / Lighting / Stylize / Post）が計測・表示される
- [ ] 同一 glTF の Stylized ルックが Verion Stylized（直接光ベース）と破綻なく一致し、Viewer で即時切替できる
