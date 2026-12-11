# Aerion A3: 分離 Temporal 安定化（SVGF）＋ 内部解像度アップスケーリング

目標: 照明成分（`directDiffuse` / `indirectDiffuse` / `specular` / `LightingAovs`）のみを **内部解像度で Motion Vector 再投影＋分散クランプ＋Edge-Avoiding À-Trous で安定化** し、**出力ネイティブ解像度へ Joint-Bilateral アップサンプルしてから Verion 共通 `stylize.slang`・`postprocess.slang` を実行**する分離パイプラインを実装・実測する。

前提: Aerion A0〜A2 完了（`aerion-core`, `aerion-metal`, `shaders/aerion/{vbuffer,resolve_direct}.slang`）。外部クレート追加は行わず、Metal / Vulkan 共通の Slang シェーダーで完結させる（ADR-0002・ADR-0028）。

## パイプライン（A3）

```mermaid
flowchart LR
    V[Raster V-Buffer @ Native] --> G[G-Buffer Resolve @ Native]
    V --> R[Direct RT Resolve @ Internal]
    R --> T[SVGF Temporal Reprojection + Log-Radiance Clamp @ Internal]
    T --> A[Edge-Avoiding A-Trous Filter @ Internal]
    A --> U[Joint-Bilateral Lighting Upsample -> Native]
    G --> U
    U --> ST[Verion stylize.slang + postprocess.slang @ Native]
```

## 表

| # | Phase | 項目 | 状態 |
|---|---|---|---|
| 1 | A3 | Halton(2, 3) サブピクセルジッターと非ジッター Motion Vector の整合（`aerion-core` / `vbuffer.slang` / `resolve_direct.slang`） | 完了 |
| 2 | A3 | SVGF 時空間安定化パス（`svgf_temporal.slang`：法線・深度・ID 遮蔽棄却＋log-radiance 3×3 クランプ＋輝度モーメント蓄積、`svgf_atrous.slang`：分散ガイド Edge-Avoiding À-Trous） | 完了 |
| 3 | A3 | 分離解像度パイプライン（ネイティブ G-Buffer Resolve＋`upsample_lighting.slang` Joint-Bilateral アップサンプル→ネイティブ `stylize.slang` / `postprocess.slang`） | 完了 |
| 4 | A3 | `verion-viewer` への Aerion Temporal / Render Scale UI 接続と、1080p 実測（Native vs 0.67× アップスケール、Temporal OFF vs ON、Toon 境界・輪郭線維持）および ADR-0028 記録 | 完了 |

## 完了条件

- [x] 動くカメラおよび静的エリアライト（Cornell Box）で SVGF Temporal + À-Trous によりフレーム間ノイズ・ちらつきが大幅に低減され（39.6× 低減）、ゴーストが出ない（移動 MAE 0.0128）
- [x] `render_scale = 0.67`（720p 照明 → 1080p ネイティブ Stylize/Outline）で 1080p 60 FPS 以上（15.86 ms / 63 FPS）を達成し、Toon 境界・輪郭線がネイティブ解像度で鮮明に維持される（MAE 0.0009・ID 100% 一致）
- [x] A/B 計測結果と MetalFX 比較の設計判断を ADR-0028 に記録し、`mise run check` が通る
