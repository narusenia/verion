# ADR-0025: ReSTIR PT は採用せず、ReSTIR は DI + GI（Motion Vector 時間再投影込み）で完了とする

- 状態: 採用（`REQ-ACC-002` の書き換えは利用者確認後に反映）
- 日付: 2026-12-11

## 背景

ADR-0016 で M5 から保留し、M7（ADR-0022）を経て M8 項目 8 へ移した ReSTIR PT（Lin et al. 2022、経路全体の Hybrid Shift Mapping による再利用）について、M8 項目 5（ReSTIR DI+GI の Motion Vector 時間再投影）の実測結果および多バウンス室内シーンの実測と並べて採否を判断する。

## 実測比較（Apple M4 Pro・512×384）

### 1. 動画シーン（`target/video-eval/video.gltf`、8 フレーム・24 fps・16 spp vs 256 spp 参照）

| 条件 | `spatial_mae` | `flicker_rms` | `edge_flicker` | `flat_flicker` | GPU 時間（8F 合計） |
|---|---:|---:|---:|---:|---:|
| Reference Raw (16 spp) | 0.0903 | 0.21391 | 0.30104 | 0.20840 | 0.45 s |
| Reference + OIDN (16 spp) | 0.0337 | 0.06202 | 0.16600 | 0.05116 | 0.45 s (+OIDN) |
| Interactive ReSTIR DI+GI Raw (16 spp) | 0.0556 (-38%) | 0.11698 (-45%) | 0.25628 | 0.10483 (-50%) | 0.61 s |
| Interactive ReSTIR DI+GI + OIDN (16 spp) | 0.0424 | 0.06258 | 0.16599 | 0.05187 | 0.61 s (+OIDN) |

### 2. 多バウンス室内＋金属・ガラス球（`scenes/cornell_box.gltf`、16 spp vs 512 spp 参照）

| 条件 | `mae/mean` | `PSNR` | GPU 時間 | ReSTIR VRAM |
|---|---:|---:|---:|---:|
| Reference Raw (16 spp) | 0.1056 | 40.7 dB | 75.8 ms | 0 MB |
| Interactive ReSTIR DI+GI Raw (16 spp) | 0.0843 | 41.6 dB | 119.0 ms (+57%) | 60 MB（320 B/px） |
| Reference + OIDN (16 spp) | 0.0422 | 48.1 dB | 85.8 ms | 0 MB |
| Interactive ReSTIR DI+GI + OIDN (16 spp) | 0.0465 | 48.0 dB | 122.1 ms | 60 MB |

## 判断理由

1. **OIDN 併用時の改善余地が小さい**: 動画（16 spp）では既存の ReSTIR DI+GI＋OIDN および Reference＋OIDN がすでに `flicker_rms ~ 0.062`・Cornell Box で `48.0 dB` に到達しており、さらに高コストな全経路シフト写像（ReSTIR PT）を導入して得られる動画安定性の純増は限定的である。
2. **計算コスト・VRAM・角の数値安定性の負担が大きい**:
   - 現行 ReSTIR DI+GI でも 1 画素 320 B（1080p で約 663 MB）、1 サンプルあたり GPU 時間 +35〜60% を要する。ReSTIR PT は経路の再接続頂点・乱数再生シード・接頭辞/接尾辞の放射輝度・Hybrid Shift 状態を保持するため、VRAM が約 2〜3 倍、シフト時の再追跡レイにより 1 サンプルあたり GPU 時間がさらに大幅に増える。
   - M8 項目 5 の検証でも、GI に対して厳密な不偏可視性/ヤコビアン `zNorm` を入れると壁・天井の角で重み `W` の連鎖増幅と OIDN 後のモヤ、さらに GPU 時間 +10〜17% 増を招いた。全経路シフト写像は Megakernel・Wavefront の両積分器と Metal・Vulkan の両 Backend で維持する複雑さが非常に高い。
3. **Verion の主軸である Stylized PBR と両立しない**:
   - Stylized モードは一次ヒットでの光源スロット別・成分別（Diffuse / Specular / Shadow）分離（`LightingAovs`）が必須であり、経路全体を 1 つの Reservoir 重みへ畳み込む ReSTIR PT は Stylized Pass の入力に使えない（ADR-0016 で ReSTIR GI が Stylized から外れたのと同じ構造的制約）。
   - 物理リファレンス用途（Reference モード）では ReSTIR 自体が非物理として禁止される（REQ-CORE-006）。

## 決定

- **ReSTIR PT は Verion へ導入しない。** ReSTIR の対象範囲は **DI + GI（Motion Vector 時間再投影・クロスフレーム時間再利用分離・DI 不偏可視性 MIS・GI 有界 `m` 正規化）** で完了とする。
- `REQ-ACC-002` の説明文・受入条件から ReSTIR PT 導入検討の記述を更新する件は、利用者の確認を得てから `docs/requirements/REQ-ACC.md` へ反映する。
