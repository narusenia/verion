# ADR-0027: M8 最終評価（動画の時間的安定性・性能・採用／既定 OFF の総括）

- 状態: 採用（Apple M4 Pro / Metal 実測確定。項目 14 の Windows / RTX 3080 Vulkan 実機確認のみ後日実施）
- 日付: 2026-12-11

## 背景

M8（REQ-ACC-005 / REQ-STY-009 / REQ-STY-011 / REQ-QA-003）では、「測ってから続ける」方針に従い、動画での時間的安定性・追加 GPU 時間・追加 VRAM・Reference との偏りを実測して各機能の既定値と採否を確定する。

## 総合実測（Apple M4 Pro・512×384・`video.gltf` 8 フレーム @ 24 fps・16 spp vs 256 spp 参照）

| 構成 | `spatial_mae` | `flicker_rms` | `edge_flicker` | `flat_flicker` | GPU 時間（8F） | 追加 VRAM |
|---|---:|---:|---:|---:|---:|---:|
| Reference Raw (`raw_phys`) | 0.0903 | 0.21391 | 0.30104 | 0.20840 | 0.45 s | 0 MB |
| Reference + OIDN (`oidn_phys`) | 0.0337 | 0.06202 | 0.16600 | 0.05116 | 0.45 s (+OIDN) | 0 MB |
| Interactive ReSTIR DI+GI (`restir_phys`) | **0.0556 (-38%)** | **0.11698 (-45%)** | 0.25628 | **0.10483 (-50%)** | 0.61 s | +60 MB |
| Interactive ReSTIR + OIDN (`restir_oidn`) | 0.0424 | 0.06258 | 0.16599 | 0.05187 | 0.61 s (+OIDN) | +60 MB |
| Interactive ReSTIR + OIDN + Temporal | 0.0469 | 0.07192 | 0.22975 | 0.05201 | 0.61 s (+OIDN) | +60 MB |
| Stylized Raw (`raw_sty`) | 0.0780 | 0.21365 | 0.27318 | 0.20919 | 0.45 s | 0 MB |
| Stylized + OIDN Input (`oidn_sty_in`) | **0.0288** | **0.06187** | **0.14574** | 0.05191 | 0.53 s (+OIDN) | 0 MB |
| Stylized + OIDN Input + Temporal | 0.0296 | 0.06213 | 0.14677 | 0.05205 | 0.53 s (+OIDN) | 0 MB |
| NRC 継続学習 (`nrc_cont`, `trust=0.5`) | 0.0854 | 0.20423 | 0.29274 | 0.19857 | 0.39 s (+0.33s 学習) | +9.2 MB |
| 物理 Motion Blur（64 spp・16 スライス） | — | — | — | — | +0.5% (+21ms AS) | +49 KB |

## 機能ごとの確定判断

1. **ReSTIR DI + GI の Motion Vector 時間再投影（項目 5）— 採用（Interactive 既定）**
   - 生出力（OIDN なし）の `spatial_mae` を -38%、`flicker_rms` を -45%、`flat_flicker` を -50% 低減。クロスフレーム初サンプルの時間専用分離と GI の有界 `m` 正規化により、移動物体でのエネルギー発散や Cornell Box 角の発光・モヤも解消済み。
2. **画面空間 Temporal 蓄積＋OIDN 後安定化（項目 4・6）— 実装済み・既定 OFF（選択式）**
   - 対数空間 `ln(1+x)` 分散クランプと OIDN 後・Stylize 前適用により HDR 鏡面残像を解消（`edge_flicker 2.06 → 0.23`）。一方、高速移動光源を含むシーンでは OIDN 単体が僅差で優位なため、既定 OFF・`--temporal` / Viewer・Blender チェックボックスでの任意有効とする。MetalFX は Apple 専用のため不採用。
3. **物理 Motion Blur（項目 7・ADR-0024）— 採用（Reference 含む全モード対応）**
   - カメラのみの連続シャッター補間＋剛体・変形・移動ライト対応の層化時間スライス蓄積（`--shutter-steps`）により、Slang 単一実装のまま Metal/Vulkan 互換と Reference 物理性を確保。ReSTIR・Temporal は自動 Fallback。
4. **ReSTIR PT（項目 8・ADR-0025）— 不採用**
   - 動画・室内とも OIDN 併用での純増が小さく、VRAM・計算費用・Stylized `LightingAovs` 非両立のため見送り（`REQ-ACC-002` 更新済み）。
5. **NRC 動画評価（項目 9・ADR-0026）— 継続学習のみ取り入れ、既定 OFF 維持**
   - 動きのみのフレーム更新で重みを保持する継続学習により学習時間を -68% 短縮。ただし動画改善は -5% 止まりのため既定 OFF（`REQ-ACC-004` 更新済み）。
6. **動画向け Stylization & PostProcess（項目 10〜12）— 採用（標準）**
   - 滑らか輪郭線（`smoothness`＋4×4 `coverage` AA＋距離減衰＋UV 線幅マスク）、`FaceShadow`（2D SDF＋頂点属性）、`HairHighlight`（UV `+V` 接線＋シフトマップ）、ソフトニーブルーム・色収差を CPU/GPU 両実装で誤差 `< 1e-4` 一致させ、サブ画素カメラ移動時の輪郭フリッカー低減をテストで確認。
7. **連携（項目 13）— Mac 側完了**
   - Viewer（DoF 独立フォーカス・Alt+クリック合焦・Motion Blur・glTF タイムライン再生・Temporal 安定化）および Blender（連番フレーム履歴維持・シャッター Motion Blur・IPR タイムライン同期）を実装済み。

## 残課題（Windows 実機待ち）

- **M8 項目 14（Vulkan RTX 3080 実機確認）**: すべての Slang シェーダー（`gbuffer` / `restir_reproject` / `stylize` / `postprocess` / `pathtrace` / `wf_shade`）と `verion-gpu-vulkan` ホストコードは実装・SPIR-V コンパイル・チェックサム検証済み。Windows 機（RTX 3080）で `mise run test:gpu` と Metal との画像一致確認のみ実施すれば M8 全項目完了となる。
