# Aerion A6: DCC 統合・Verion 往復ワークフロー

目標: **Blender ビューポート / IPR での Aerion リアルタイム描画（編集中は Aerion 60 FPS → 静止・最終出力 F12 は Verion Reference / Stylized へシームレス切替）** および **C4D / Maya 等 DCC 向け C API (`verion-capi`) での Verion / Aerion 統一制御** を構築する。

前提: Aerion A0〜A4 完了（`aerion-core`, `aerion-metal`, `shaders/aerion/*`）。Verion M6（Blender 連携）・M8（Temporal / Motion Blur）完了。

## アーキテクチャ（往復ワークフロー）

```mermaid
flowchart LR
    S[verion_scene::Scene] -->|take_changes + merge| VP[verion_pending]
    S -->|take_changes + merge| AP[aerion_pending]
    AP -->|編集中 60 FPS| AE[AerionRenderer: V-Buf + RT + GI + SVGF]
    VP -->|静止自動ハンドオフ / F12 最終| VE[Verion Session: PT Reference / Stylized]
    AE --> OUT[Blender Viewport / C API Frame]
    VE --> OUT
```

## 表

| # | Phase | 項目 | 状態 |
|---|---|---|---|
| 1 | A6 | `verion_scene::Changes::merge` と `verion_render::Session::apply_changes` による共有シーン二重差分同期 | 完了 |
| 2 | A6 | `verion-py` への Aerion エンジン統合（`engine="aerion"`, `aerion={...}`, `aerion_available()`, 同一 `Engine` での Aerion↔Verion 往復切替・`test_render.py` 検証） | 完了 |
| 3 | A6 | `verion-capi` への Aerion 統一 C API 統合（`VerionBackendEngine`, `VerionRenderSettings` 拡張, `verion_aerion_available()`, `verion.h` 更新, `capi.rs` 往復テスト） | 完了 |
| 4 | A6 | Blender アドオン統合（`viewport_engine`: `AUTO` / `AERION` / `VERION`、静止時自動 Verion ハンドオフ、Aerion GI/SVGF/GTAO UI、ステータスバー GPU 時間表示、F12 最終出力での Verion 切替、Blender 4.5 / 5.2 実機テスト） | 完了 |
| 5 | A6 | カメラ DoF（Aerion 24-tap Vogel spiral 薄レンズ Bokeh DoF ＋ Blender カメラビュー連動）・シネマティックポストプロセス（Contrast / Vignette / Film Grain / Sharpen）・Aerion FXAA 3.11 | 完了 |
| 6 | A6 | 実制作シーン品質引き上げ（`splash32.blend` で EEVEE / Cycles と直接比較検証）: NumPy 高速ノード評価（`ColorRamp` / `Mix` / `Math` Alpha 等）、`ShaderNodeBump`・3D 頂点ディスプレイスメント、`Generated`/`Mapping` UV 自動合成、ネイティブ SSS（`subsurface`, `subsurface_radius`）、シャドウ付き Beer-Lambert 水ボリューム吸収、Aerion マルチレイヤー透過合成・連続アルファ GI・短距離マルチバウンス GTAO | 完了 |

## 完了条件

- [x] `verion-py` で同一 `verion.Engine` 上で Aerion リアルタイム描画と Verion Reference / Stylized 描画を差分更新付きで往復できる（`scripts/py_test.sh` パス: Python 3.12 / Blender 4.5.15 LTS / Blender 5.2.3 LTS 各 10/10 OK）
- [x] `verion-capi` で C ABI 経由の Aerion 描画と Verion Reference 往復が動作し、`physical` メタデータ（Aerion=`false`、Verion Reference=`true`）が正しく分離される（`cargo test -p verion-capi` パス）
- [x] Blender 4.5 LTS / 5.2 上で `AUTO`（操作中 Aerion → 静止後 Verion PT ハンドオフ）・`AERION`（常時リアルタイム GI）・F12 最終出力（Verion PT）の往復が破綻なく動作する（`scripts/blender_test.sh` パス）
- [x] Blender 3.2 公式スプラッシュシーン（180 万ポリゴン・雲/鳥/航跡アルファ板・氷河ディスプレイスメント・雪 SSS・水ボリューム）で変換警告 0 件を達成し、EEVEE / Cycles GPU 基準と同等以上のルックを Verion PT・Aerion 双方で確認した
