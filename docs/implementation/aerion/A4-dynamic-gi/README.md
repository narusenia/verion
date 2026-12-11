# Aerion A4: Lumen 的 Hybrid Dynamic GI & Reflections

目標: **Screen-Space Trace（近傍 GI・SSR）＋ Hardware RayQuery（画面外・遮蔽裏・鏡面補完）＋ 空間ハッシュグリッド型 World-Space Radiance Cache（UV 不要・変形キャラ・動的ライト追従の多バウンス GI）** を構築し、A3 の 2D テクスチャ SVGF・Joint-Bilateral Upsample・Verion `stylize.slang` へ直結する。

前提: Aerion A0〜A3 完了（`aerion-core`, `aerion-metal`, `shaders/aerion/*`）。Slang 単一ソース（ADR-0002）・新規外部依存なし。

## パイプライン（A4）

```mermaid
flowchart LR
    R[resolve_direct @ Internal] --> GI[gi_trace: Screen-Space Trace + Hardware RayQuery + Hash Cache]
    GI --> HC[gi_cache_resolve: 262K Spatial Hash Grid Decay & Multi-Bounce Resolve]
    GI --> T[svgf_temporal @ Internal]
    T --> A[svgf_atrous @ Internal]
    A --> U[upsample_lighting -> Native]
    U --> ST[Verion stylize.slang + postprocess.slang @ Native]
```

## 表

| # | Phase | 項目 | 状態 |
|---|---|---|---|
| 1 | A4 | `GiOptions` 定義と World-Space Spatial Hash Grid Radiance Cache（適応 LOD セル・6 方向法線量子化・固定小数点アトミック蓄積＋`gi_cache_resolve.slang` 時間減衰） | 完了 |
| 2 | A4 | `gi_trace.slang`（Screen-Space 深度レイマーチ＋Hardware RayQuery フォールバック＋多バウンス Hash Cache 参照/注入＋Glossy 鏡面反射） | 完了 |
| 3 | A4 | `AerionRenderer` と `verion-viewer` への A4 GI 統合（シーン変更 `lighting_rev` 連動のキャッシュ即時追従・UI トグル） | 完了 |
| 4 | A4 | Cornell Box 多バウンス色移り（Verion Reference 比較）・動的ライト/移動オブジェクト追従・1080p 実測（A/B）および ADR-0029 記録 | 完了 |

## 完了条件

- [x] `scenes/cornell_box.gltf` で赤壁・緑壁からの多バウンス間接光（色移り・天井/箱側面への照り返し）が Verion Path Tracer Reference へ近づく（MAE `0.1195 -> 0.0659`・1.81× 改善、左天井 `[0.238, 0.176, 0.157]` vs Reference `[0.287, 0.217, 0.179]`）
- [x] ライト移動・マテリアル変更時に Spatial Hash Grid Radiance Cache が追従更新し、ゴーストが残らない（全消灯で `[0.0000, 0.0000, 0.0000]`）
- [x] 1080p（`0.67×` 内部 GI + SVGF → 1080p 出力）でリアルタイム目標（Physical 12.25 ms / 82 FPS、Stylized 18.59 ms / 54 FPS）を達成し、A/B 実測を ADR-0029 に記録した
