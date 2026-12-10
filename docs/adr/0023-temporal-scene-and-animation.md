# ADR-0023: 時刻・アニメーション・連番評価の土台と履歴破棄条件の拡張

- 状態: 採用
- 日付: 2026-12-10

## 背景

M8（REQ-ACC-005、REQ-QA-003）で動画の Temporal 再利用・Motion Blur・輪郭線安定化を扱うには、Scene IR に時刻と前フレーム状態の概念が必要であり、同時に施策の効果を測るための評価シーン・連番出力・基準値（履歴なし・OIDN のみ）が先に必要である。

## 決定

### 1. Scene IR の時刻と前フレーム状態（`verion-scene`）

- `FrameTime { frame, time, shutter_open, shutter_close }` を `Scene` に持たせる（既定は `frame = 0, time = 0.0, shutter = [0.0, 0.0]` の静止画）。
- `Scene::advance_frame(next: FrameTime)` は、現フレームの `frame_time`・`Camera`・各 `Instance` の `Transform` を `PrevFrame` として保存してから `frame_time` を進める。カットや不連続シーク時は `Scene::reset_temporal_history()` で前フレームを破棄する。
- Python（`verion-py`）および C ABI（`verion-capi`）の両方に `set_frame_time` / `advance_frame` / `reset_temporal_history` を最初から揃え、Blender 連番同期と将来の DCC プラグインが同じ契約で時刻を渡せるようにする。

### 2. 履歴破棄条件の拡張（ADR-0017 の拡張）

- ADR-0017 の「編集で履歴を捨てる」方針を、動画向けに「動きとして再投影できる変化」と「履歴を捨てる変化」へ分ける。
- `Changes` に `instance_materials: bool`（インスタンスのマテリアル差し替え）を追加し、`Changes::temporal_reprojectable(&self) -> bool` を定義する:
  - **再投影可能（`true`）**: `camera`、`instances`（Transform 変更のみ）、`deformed`（頂点数・トポロジ不変の変形）のみの変更。
  - **履歴破棄（`false`）**: `geometry`（形状追加・トポロジ変更）、`instance_materials`、`materials`（物理材質変更）、`lights`（ライト・環境光変更）。

### 3. アニメーションの入口

- **glTF `animations`**（`verion-render-io`）: `Import` に `animation: Option<SceneAnimation>` を追加し、ノードの TRS（`translation` / `rotation` / `scale`、Step / Linear / CubicSpline）と Morph Target `weights` による頂点変形、さらにカメラ・ライトノードの追従をサポートする。`SceneAnimation::apply(&mut scene, time)` は変化した要素だけを `Scene::set_*` で更新するため、既存の差分更新パス（`Changes`）がそのまま動く。
- **連番出力**（`render-cli`）: `--frames START..END` / `--fps` / `--time` / `--shutter` を追加し、1 つの `Renderer` と `Denoiser` を再利用しながらフレームごとに差分更新して連番 EXR を書き出す。

### 4. 時間的安定性の評価指標と基準値（M8 項目 1）

- 評価シーン（`scripts/gen_video_scene.py`）に、カメラの移動、剛体（金属球・Toon 球）の移動と回転、ポイントライトの移動、キャラ相当の Morph Target 変形（Toon + Outline 柱）をすべて含める。
- 評価ツール（`crates/verion-render-io/examples/video_eval.rs`、`scripts/eval_video.sh`）で、連続フレーム $(t-1, t)$ の時間差分と高 spp 参照の時間差分の差 $\Delta_{\text{test},t} - \Delta_{\text{ref},t}$ の輝度 RMS（`flicker_rms`）を測る。シーンの真の動きを差し引くため、ノイズ・線の跳ね・Toon 境界の点滅だけを純粋に測れる。参照の空間勾配でエッジ領域（`edge_flicker`）と平坦領域（`flat_flicker`）も分離して測る。

## 基準値の測定（履歴なし・OIDN のみ）

Apple M4 Pro・512×384・8 フレーム（24 fps）・16 spp vs 256 spp 参照（`sh scripts/eval_video.sh`）:

| モード / 条件 | `spatial_mae` | `flicker_rms` | `rel_flicker` | `edge_flicker` | `flat_flicker` |
|---|---:|---:|---:|---:|---:|
| Reference / Raw (16 spp) | 0.0903 | 0.21391 | 0.6939 | 0.30104 | 0.20840 |
| Reference / OIDN のみ (16 spp) | 0.0337 | 0.06202 | 0.2012 | 0.16602 | 0.05116 |
| Stylized / Raw (16 spp) | 0.0780 | 0.21357 | 0.6014 | 0.27313 | 0.20910 |
| Stylized / OIDN Input (16 spp) | 0.0288 | 0.06187 | 0.1742 | 0.14571 | 0.05191 |
| Stylized / OIDN Output (16 spp) | 0.0297 | 0.06210 | 0.1749 | 0.14991 | 0.05143 |

OIDN のみでも平坦部のちらつき（`flat_flicker`）は約 1/4 に下がる一方、輪郭線や Toon 境界を含むエッジ領域（`edge_flicker`）は平坦部の約 3 倍（0.146〜0.166）のちらつきが残る。M8 の Motion Vector（項目 3）・Temporal 再利用（項目 4）・輪郭線安定化（項目 10）は、この基準値を下回ることを目標とする。
