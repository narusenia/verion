# ADR-0024: 剛体・変形メッシュの Motion Blur と加速構造スパイク結果

- 状態: 採用
- 日付: 2026-12-11

## 背景

M8 項目 7（REQ-ACC-005、REQ-GPU-006）では、物理的なカメラ Motion Blur に加えて、剛体 Transform 移動および頂点変形メッシュの Motion Blur を扱う方式を最小スパイクで検証し、Metal / Vulkan の機能差と Slang 単一実装方針（ADR-0002、REQ-GPU-007）を満たす設計を決める必要がある。

## スパイク検証結果

### 1. Slang 2026.21 と各 GPU API のモーション加速構造対応

| 層 / Backend | モーション加速構造・時刻付き RayQuery の状況 |
|---|---|
| **Slang 2026.21 (`RayQuery`)** | `RayQuery::TraceRayInline` は 4 引数のみ。時刻 `time` を渡す API は Metal / SPIR-V のいずれでも未提供 |
| **Metal (`objc2-metal 0.3.2` / M4 Pro)** | `MTLAccelerationStructureMotionTriangleGeometryDescriptor`（変形 BLAS）と `MTLAccelerationStructureMotionInstanceDescriptor`（剛体 TLAS）を構築可能。ネイティブ MSL の `intersector<..., primitive_motion, instance_motion>` で `t ∈ [0, 1]` の連続補間交差が動作 |
| **Vulkan (`VK_KHR_ray_query`)** | ベンダー共通のモーション AS 拡張なし。`VK_NV_ray_tracing_motion_blur` は NVIDIA 専用かつ `VK_KHR_ray_tracing_pipeline` 専用であり、コンピュートシェーダーの `RayQuery` では利用不可 |

### 2. Metal ネイティブ Motion AS 実測（`crates/verion-gpu-metal/tests/motion_blur_spike.rs`）

Apple M4 Pro 上で 2 キーフレームの変形 BLAS（頂点 +Y 変形）＋剛体 TLAS（+X 並進）を構築し、`t = 0.0 / 0.5 / 1.0` の連続交差を検証:

- 静的 BLAS: `472 B`（2 三角形）
- 2 キーフレーム Motion BLAS: `856 B`（静的比 1.81 倍、構築 8.1 ms）
- 2 キーフレーム Motion TLAS: `480 B`（構築 3.2 ms）
- `t = 0.0 / 0.5 / 1.0` で剛体移動と頂点変形の合成位置へ誤差 `< 1e-4` で正確に交差することを確認

### 3. ポータブル時間スライス蓄積（`--shutter-steps`）の実測

`target/video-eval/video.gltf`（カメラ移動＋剛体金属球・Toon 球＋Morph 変形柱＋移動ポイントライト、512×384、64 spp、Reference モード）で、シャッター区間 `[t - shutter/2, t + shutter/2]` を `N` 個の層化時刻へ分割して同一フレームへ蓄積する方式を計測:

| 条件 | `gpu_s` | `render_s`（AS 再構築込み） | `gpu_peak_bytes` |
|---|---:|---:|---:|
| シャッターなし（64 spp） | 0.215 s | 0.227 s | 31.90 MB |
| `--shutter 1.0 --shutter-steps 16`（64 spp） | 0.216 s (+0.5%) | 0.248 s (+21 ms) | 31.95 MB (+49 KB) |

## 決定

1. **既定の剛体・変形・ライト Motion Blur 方式として「層化時間スライス蓄積（`--shutter-steps`, 既定 8）」を採用する。**
   - Slang 単一シェーダー（ADR-0002）と Metal / Vulkan の完全画像一致（REQ-GPU-007）を崩さず、剛体移動・頂点変形・移動光源の影・カメラ移動をすべて Reference モード（物理）で扱える。
   - 追加 VRAM が実質ゼロで、既存の差分更新パス（`renderer.update`）をそのまま利用できる。
   - M5 / M8 の受入条件に従い、`shutter > 0` のときは ReSTIR と Temporal 蓄積を自動で Fallback（無効化）する。
2. **カメラのみのインタラクティブ Motion Blur（Viewer / 単一フレーム）は既存のレイ単位連続シャッター補間（`params[86..98]`）を維持する。**
3. **Metal ネイティブ Motion AS は本スパイク（`tests/motion_blur_spike.rs`）で動作確認済みだが、Slang の `RayQuery` モーション対応または Vulkan 側の共通拡張が整うまでは本番パスへは組み込まない。** 将来的に極低 spp かつ高速移動シーンで時間スライスの離散段差が問題になった場合に、Metal 専用最適化として再検討する。
