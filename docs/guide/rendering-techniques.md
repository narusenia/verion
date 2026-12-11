# Verion レンダリング技術解説（M1〜M8 総覧）

Verion で M1〜M8 にかけて実装・検証・採用／見送りを行ったレンダリング技術と GPU 最適化を、**「原理・実装箇所・実測結果・なぜ採用（または見送り）したか」** の観点でまとめた技術リファレンス。個別の意思決定記録は [docs/adr/](../adr/) を参照。

---

## 1. 設計の土台（クロスプラットフォーム・物理分離）

### 1.1 Slang 単一シェーダー＋Metal 先行 / Vulkan 後続（ADR-0001 / ADR-0002）
- **仕組み**: すべての GPU シェーダー（パストレーシング・G-Buffer・ReSTIR 再投影・NRC・Stylization・PostProcess）を [shaders/](../../shaders/) に **Slang** で 1 度だけ書き、`scripts/shaders.sh`（`mise run shaders`）で Metal（`.metal`）と Vulkan（`.spv`）の双方へコンパイルする。
- **検証**: `mise run shaders:check` がソースチェックサムと生成物の一致を検証し、Metal（Apple Silicon）と Vulkan（RTX 3080）で同一画像になることをテストで担保している。
- **効果**: シェーダーの二重保守を排し、Metal での新機能実装をほぼゼロ修正で Vulkan へ反映できる。

### 1.2 物理（Reference）と非物理（Interactive / Stylized）の厳格な分離（ADR-0008）
- **Reference モード**: 物理パストレーシングのみを許可。Stylization、ReSTIR、NRC、Adaptive Sampling、Temporal 蓄積、Indirect Clamp、ブルーム・色収差はすべて拒否する（`crates/verion-render/src/session.rs`）。
- **非物理メタデータ**: 非物理処理を通った EXR には `verion/physical = false` および使用機能（`restir`, `nrc`, `denoiser`, `temporal`, `adaptiveThreshold` 等）を必ず記録する（`crates/verion-render-io/`）。
- **意義**: 新手法の偏り（バイアス）や破綻を、常に同一エンジン内の Reference 出力（および M1 の Mitsuba 3 参照）と比較して定量評価できる。

---

## 2. 物理ベースパストレーシング（M1〜M2）

### 2.1 BSDF と多重散乱エネルギー補償（`shaders/include/pt_core.slang`）
- **構成**: Diffuse（Lambert）＋ GGX Microfacet Specular（金属・誘電体）＋ Clearcoat ＋ Sheen ＋ 屈折透過（Transmission）＋ 分光（Dispersion: 波長別 Cauchy 屈折率＋3 波長重点サンプリング）。
- **多重散乱補償**: 単散乱 GGX は高粗さでエネルギーが失われ暗くなる。事前計算した方向性アルベド LUT（[ggx_albedo.slang](../../shaders/include/ggx_albedo.slang)・[dielectric_albedo.slang](../../shaders/include/dielectric_albedo.slang)・[sheen_albedo.slang](../../shaders/include/sheen_albedo.slang)）を使い、Kulla-Conty / Turquin 型の多重散乱項を足すことで、粗い金属・粗いガラスの Furnace Test でエネルギー保存を達成している。
- **検証**: `crates/verion-gpu-metal/tests/pathtrace.rs` の Furnace Test 群と、Mitsuba 3 との比較テストで物理的正しさを確認（ADR-0007）。

### 2.2 光源サンプリング（NEE + MIS）と O(1) Alias Table
- **NEE + Power Heuristic MIS**: 面光源（Emissive 三角形）・点光源・スポット・平行光・HDRI 環境マップを Next Event Estimation で直接サンプリングし、BSDF サンプリングと Power Heuristic（$\beta = 2$）で結合する。
- **O(1) Alias Table**: HDRI テクスチャ（2D 輝度分布）および多数面光源のサンプリングを、従来の二分探索 $O(\log N)$ から Walker/Vose の **Alias Table** による $O(1)$ サンプリングへ移行済み（`crates/verion-gpu/src/pack.rs`、`pt_core.slang` の `sampleAlias`）。
- **透過スキップ最適化**: シーンに半透明マテリアルが存在しない場合は `params[81] == 0` でアルファ透過ループを完全にスキップし、`RAY_FLAG_FORCE_OPAQUE` でハードウェア RT の最速経路を通る。

---

## 3. GPU 実行アーキテクチャと最適化（M3〜M4 / M8 前段）

### 3.1 Megakernel vs Wavefront（ADR-0014）
- **実装**: [pt_core.slang](../../shaders/include/pt_core.slang) にパス追跡ロジックを集約し、Megakernel（[pathtrace.slang](../../shaders/pathtrace.slang)）と Wavefront（[wf_select.slang](../../shaders/wf_select.slang) → [wf_extend.slang](../../shaders/wf_extend.slang) → [wf_shade.slang](../../shaders/wf_shade.slang) ＋ 間接 Dispatch [wf_args.slang](../../shaders/wf_args.slang)）が同じ関数を呼ぶ構造。全シーンで両者の出力はビット一致する。
- **実測と結論**:
  - Apple Silicon（Metal）では Megakernel 1 スレッド最大 8 サンプル連続実行（`SAMPLES_PER_DISPATCH = 8`）が 7〜37% 高速で、Wavefront はパス状態のメモリ読み書き帯域が支配的になり **1.25〜2.71 倍遅い**。
  - RTX 3080（Vulkan）でもガラス以外のシーンでは Wavefront が **1.8〜4.2 倍遅い**（Ampere 世代では SER の並べ替えヒントが `NONE` で効果未発現）。
  - **判断**: **既定は Megakernel** とし、Wavefront は段別計測（`--stage-timing`）や将来の多材質・Ada 以降 SER 再評価用の選択肢として維持。

### 3.2 画素単位 Adaptive Sampling（ADR-0015）
- **原理**: 画素ごとにサンプル数 $n$・輝度和・輝度二乗和を記録し、最小サンプル数（既定 16）到達後、標準誤差 $\sqrt{\mathrm{Var}/n} \le \text{threshold} \times \max(\text{mean}, 0.05)$ で打ち切る（`pt_core.slang` の `pixelActive`）。
- **実測と結論**: 空や平坦面が多いシーン（`showcase` / `glass_compare`）では同 GPU 時間で **+2.2 dB PSNR** 向上。一方、画面全体が均一に重い室内（`cornell_box`）では SIMD 内の稼働率低下により逆に 1 dB 低下するため、**既定は OFF（`--adaptive` で選択有効）** とした。

### 3.3 M8 前段で行った主な GPU / CPU 最適化
- **G-Buffer 1 パス統合（[gbuffer.slang](../../shaders/gbuffer.slang)）**: 従来の Normal Pass と AOV Pass を 1 ディスパッチへ統合し、Normal・Albedo・Depth・ObjectID・MaterialID・4×4 Coverage・Motion Vector・UV・FaceSDF・HairTangent を一括出力。さらに `Accumulation` 上へ GPU キャッシュし、GPU Stylize 時の CPU 読み戻し（260 bytes/px）を廃止。
- **ハードウェア `Texture2D` 化（[tex_heap.slang](../../shaders/include/tex_heap.slang)）**: ソフトウェア補間の生配列読み込みから、`ParameterBlock<TexHeap>`（Metal `MTLTexture` + `MTLArgumentEncoder` + ハードウェアミップ生成 / Vulkan Descriptor Set 1 + `vkCmdBlitImage` ミップ生成）へ移行し、レイコーン幅に応じたハードウェア LOD フィルタを実現。
- **Metal BLAS 一括ビルド**: 全メッシュの BLAS 構築を 1 コマンドバッファへまとめ、GPU 同期回数を削減（`crates/verion-gpu-metal/src/accel.rs`）。
- **CPU 並列化 & OIDN バッファ再利用**: `verion-stylization`・`mip_chain`・`temporal.rs` をマルチスレッド化し、`verion-denoise` ではフィルタと補助バッファを再利用・ゼロ平面スキップを導入。

---

## 4. Art-Directable Stylized PBR & PostProcess（M2 / M8）

Verion の最大の差別化要素。物理パストレーシングの一次ヒットから **成分別・光源スロット別 Lighting AOV** を分離し、後段の Stylization Pass で物理とアニメ調を連続ブレンドする（ADR-0005 / ADR-0008）。

### 4.1 Lighting AOV 分離構造
- 一次ヒットの放射輝度を `direct_diffuse`・`indirect_diffuse`・`specular`・`transmission`・`emission`、さらに主要 4 光源スロット別の非遮蔽拡散 `light_u[4]`・遮蔽済み拡散 `light_s[4]`・方向 `light_dir[4]`・可視率 `light_lit[4]`・応答率 `light_response[4]` に分離。
- HDRI のみのシーンでも Toon 境界が安定するよう、環境マップの最大輝度領域から仮想主光源を自動抽出してスロット 3 に割り当てる（ADR-0020）。
- **OIDN との順序（ADR-0013）**: 既定の `DenoiseStage::Input` では **Stylize 前の Lighting AOV に OIDN を適用**してから Toon 境界を切るため、Toon 階段や輪郭線がデノイザでぼけない。

### 4.2 Stylization レイヤー群（CPU [verion-stylization](../../crates/verion-stylization/) ＆ GPU [stylize.slang](../../shaders/stylize.slang)）
CPU 参照実装と GPU コンピュート実装は `< 1e-4` の誤差範囲で一致テストを維持している。

| レイヤー | 役割・実装のポイント |
|---|---|
| **HybridSurface** | `diffuse` / `specular` / `shadow` / `outline` の 4 軸を `0..1` で連続混合 |
| **ToonRamp** | 閾値・Feather・パレット色・Light Wrap による多段トゥーン陰影（光源スロット別評価） |
| **ShadowPalette** | 遮蔽影領域のみの色相・明度グレーディング |
| **StylizedSpecular** | ハーフベクトル基準のハード／リング／楕円／テクスチャハイライト |
| **RimLight** | 視線フレネル＋光源方向マスク＋影連動リムライト |
| **FaceShadow (M8)** | 2D SDF テクスチャ（左右反転・回転対応）と頂点属性 `Mesh::face_sdf` の両対応による顔影制御。ライト・カメラ移動でも破綻しない |
| **HairHighlight (M8)** | UV `+V` から接線を自動導出し、Kajiya-Kay 型の異方性天使の輪（シフトマップ・セカンダリハイライト対応）を生成 |
| **MatCap** | ビュー空間法線からの MatCap テクスチャ合成 |
| **OutlineStyle (M8)** | Depth・Normal 折れ目・Object/Material ID に加え、**連続ランプ（`smoothness`）・4×4 `coverage` サブ画素 AA・距離減衰・UV 線幅マスク**で動画時のジャギー点滅を抑制（[postprocess.slang](../../shaders/postprocess.slang)） |
| **PostProcess (M8)** | ソフトニーブルーム（輝度閾値で動画が跳ねない滑らかな立ち上がり）、色収差（CA）、カラーグレーディング（露出・彩度・WB）、トーンマップ（AgX / ACES / PBR Neutral / Reinhard） |

---

## 5. 収束高速化技術の比較と採否（M5 / M7 / M8）

### 5.1 ReSTIR DI + GI と Motion Vector 時間再投影（ADR-0016 / M8 項目 5）
- **実装**: [pt_core.slang](../../shaders/include/pt_core.slang)（`restirDI`, `restirGIPrepare`, `giFinish`）＋ [restir_reproject.slang](../../shaders/restir_reproject.slang)。
- **仕組み**:
  - **DI**: 初期候補（既定 4）を Alias Table で引き、前サンプル（またはフレーム先頭では Motion Vector で再投影した前フレーム）の自画素＋円盤空間近傍 2 画素の Reservoir と再サンプリング。勝者の可視性チェックに加え、近傍ごとの可視性に基づく不偏 MIS 正規化（`zNorm`）で影境界の暗いハローを解消。スレッドローカル配列を排し、決定論的 `nrng` 再生でレジスタ圧を削減。
  - **GI**: 1 バウンス目のヒット点 `(x2, n2)` とそこから先の放射輝度 `l2` を Reservoir に保存し、立体角 Jacobian（`[1/5, 5]` 制限・`cos >= 0.05`）で近傍へ再接続。ガラス・鏡面・DoF・Motion Blur・Stylized（Lighting AOV 併用時）は自動 Fallback。
  - **動画での重要バグと教訓**:
    1. *角の発光＆モヤ問題*: `giFinish` に近傍の可視性・Jacobian 除外つき `zNorm` を入れると、壁・天井の角や開口部で「`wsum` には寄与したのに `zNorm` から外れる近傍」が生じ、重み `W` が連鎖増幅して真っ白な発光帯と OIDN 後の雲状モヤを発生させた。GI は **有界な `m` 正規化（追加シャドウレイ 0 本）** とすることで完全解消し、GPU 時間も 10〜17% 短縮。
    2. *移動物体でのフレーム間エネルギー発散*: クロスフレーム初サンプル（`sample 0`）で空間近傍再利用を行うと、移動・変形メッシュ上の古い `p_prev` が新メッシュ内部に埋もれて可視性判定が破綻し、`history=20` で 8 フレーム後に MAE が 6.4 倍へ発散した。初サンプルは **時間再投影（`k = 0`）のみ** に分離することで `MAE 6.395 → 0.062` へ完全安定化。
- **実測**:
  - 静止画室内（ADR-0016）: 多光源・間接光支配シーンで **1.8〜4.9 倍**（Metal）/ **1.6〜2.6 倍**（Vulkan RTX 3080）の同画質到達時間短縮。
  - 動画（`video.gltf` 16 spp・8F）: 通常 PT 比で **`spatial_mae` -38%（0.0903 → 0.0556）、`flicker_rms` -45%（0.2139 → 0.1170）、`flat_flicker` -50%**。

### 5.2 ReSTIR PT — 見送り判断（ADR-0025）
- **結論**: **不採用（ReSTIR は DI + GI で完了）**。
- **根拠**: OIDN 併用時に現行 DI+GI が動画 `flicker_rms 0.0626`・Cornell Box `48.0 dB` に達しており純増が小さい一方、全経路 Hybrid Shift は VRAM 2〜3 倍・GPU 時間大幅増・角の不安定性を伴い、しかも Stylized PBR の `LightingAovs` と本質的に両立しないため。

### 5.3 Neural Radiance Cache（NRC）— 既定 OFF・選択式（ADR-0021 / 0022 / 0026）
- **実装**: 空間ハッシュエンコーディング＋小型 MLP（[nrc_net.slang](../../shaders/include/nrc_net.slang) / [nrc_backward.slang](../../shaders/include/nrc_backward.slang) / [nrc_adam.slang](../../shaders/nrc_adam.slang)）、専用収集カーネル（[nrc_collect.slang](../../shaders/nrc_collect.slang)）、32×32 タイル信頼度検証＋物理 PT 自動 Fallback（[nrc_validate.slang](../../shaders/nrc_validate.slang)）。合計約 9.2 MB。
- **実測と結論**:
  - 静止画（ADR-0022）: 長経路室内（`indoor`）でのみ 1.55 倍（検証なしで 2.15 倍）、4 シーンすべてで ReSTIR GI に及ばず。
  - 動画（ADR-0026）: 動きだけのフレーム更新で重みを保持する **継続学習** により学習時間を **-68%**（`1.039s → 0.329s`）削減できたものの、動画のちらつき改善は `-5%` 止まりで総時間は通常 PT の 1.9 倍。
  - **判断**: 継続学習の改善は取り入れつつ、NRC は **既定 OFF の選択式（`--nrc`、長経路静止画室内向け）** として維持。

### 5.4 差分更新エンジン（ADR-0017 / ADR-0023）
- `Changes` ビットフラグにより、カメラ移動は AS 再構築ゼロ、Transform 移動は TLAS のみ再構築、頂点変形は対象メッシュの BLAS のみ再構築、材質・光源変更はバッファ差し替えのみで済ませる（`crates/verion-gpu/src/pack.rs` の `UpdatePlan`）。

---

## 6. 動画・時間的安定性・Motion Blur（M8）

### 6.1 動画評価基盤（ADR-0023）
- 評価シーン [scripts/gen_video_scene.py](../../scripts/gen_video_scene.py)（カメラ移動＋剛体金属球・Toon 球＋Morph 変形柱＋移動ポイントライト）と [video_eval.rs](../../crates/verion-render-io/examples/video_eval.rs)（[eval_video.sh](../../scripts/eval_video.sh)）により、高 spp 参照のフレーム差分を差し引いた純粋なちらつき RMS（全体 `flicker_rms`・エッジ部 `edge_flicker`・平坦部 `flat_flicker`）と `spatial_mae` を自動計測する。

### 6.2 Motion Vector AOV と画面空間 Temporal 安定化（M8 項目 3 / 4 / 6）
- **Motion Vector**: [gbuffer.slang](../../shaders/gbuffer.slang) で一次ヒット点の前フレーム頂点・前フレーム Transform を前フレームカメラへ投影し、画素単位の `(prev_x - cur_x, prev_y - cur_y)` を出力。
- **Temporal Denoise の検証と実装（[temporal.rs](../../crates/verion-render/src/temporal.rs)・[post.rs](../../crates/verion-render/src/post.rs)）**:
  - Intel OIDN 2.x（Apache-2.0・商用再配布可）には動画用の時間フィルタ API がなく、MetalFX Temporal Denoiser は Apple 専用で Vulkan 一致（REQ-GPU-007）を満たさないため不採用。
  - **2 つの重要な発見と修正**:
    1. *輝度結合 Reinhard クランプの 1000 倍発散*: 初期実装の `v / (1 + lum(v))` は高彩度 HDR エッジで逆変換が発散し、さらに `[10, 50]` の HDR 鏡面ジャンプを `[0.91, 0.98]` へ潰すため移動ハイライトで巨大な残像（`edge_flicker = 2.06`）を生んだ。**チャネル別対数空間 `ln(1 + x) / exp(y) - 1`** の分散クランプ＋適応アルファへ置換して発散と鏡面残像を解消（`edge_flicker 2.06 → 0.23`）。
    2. *OIDN 後・Stylize 前適用*: 生のノイズ画像ではなく **OIDN 後（かつ Stylized Input では Stylize 前の拡散照明 `LightingAovs` のみ）** に適用することで、Toon 境界・輪郭線・鏡面ハイライトを滲ませない構成へ改善。
  - **判断**: 高速移動光源シーンでは OIDN 単体（`0.0619`）がわずかに有利なため、`--temporal` は **既定 OFF の任意機能** とした。

### 6.3 物理 Motion Blur：Metal Motion AS スパイク vs 層化時間スライス（ADR-0024）
- **実機スパイク（[motion_blur_spike.rs](../../crates/verion-gpu-metal/tests/motion_blur_spike.rs)）**: Metal（M4 Pro）では 2 キーフレームの Motion BLAS（変形・1.81 倍サイズ）＋ Motion TLAS（剛体）＋ネイティブ MSL による連続時刻交差を確認。一方、Slang 2026.21 の `RayQuery` には `time` 引数がなく、Vulkan `VK_KHR_ray_query` にも共通モーション拡張が存在しない。
- **採用方式**:
  - **単一フレーム / Viewer のカメラ Motion Blur**: シェーダー内のレイ単位連続カメラ補間（`params[86..98]`）。
  - **剛体・変形・移動ライトを含む動画 Motion Blur**: `render-cli` の **層化時間スライス蓄積（`--shutter-steps`、既定 8）**。Slang 単一実装のまま Metal/Vulkan 完全一致・Reference（物理）対応・追加 VRAM ほぼゼロ（+49 KB）・16 スライスでも GPU 時間 +0.5% / 総時間 +21 ms で動作し、ReSTIR と Temporal は自動 Fallback する。

---

## 7. DCC 連携・I/O・エコシステム（M6 / M8）

- **Scene IR & glTF 拡張**: `verion-scene` は GPU API 非依存の純粋 Rust クレート。glTF 2.0 の独自拡張 `VERION_materials_stylization`（[gltf-stylization-extension.md](../specifications/gltf-stylization-extension.md)）と頂点属性 `_VERION_FACE_SDF`、および `animations`（TRS + Morph Targets）を入出力する。
- **Python / C ABI / Blender**: PyO3 バインディング（`verion-py`）と `cbindgen` 自動生成ヘッダ付き C ABI（`verion-capi`）を揃え、Blender アドオン（`plugins/blender/verion_blender/`）から IPR・最終レンダ・Stylization UI・AOV 出力を接続（ADR-0019）。
- **Viewer（`verion-viewer`）**: `winit` + `egui` ベース（ADR-0012）。AOV 切替、DoF（独立フォーカス距離・Alt+クリック合焦）、Motion Blur シャッター、glTF アニメーションタイムライン再生、Stylization リアルタイム編集を搭載。

---

## 8. 採用・既定 OFF・不採用の判断まとめ

| 技術 | 状態 | 主な理由（ADR） |
|---|---|---|
| Slang 単一シェーダー / Metal 先行→Vulkan 後続 | **採用（標準）** | 保守コスト最小化・画像一致（ADR-0001 / 0002） |
| GGX 多重散乱補償・分光 Dispersion・Alias Table | **採用（標準）** | Furnace 保存・Mitsuba 3 一致・O(1) 光源抽出（ADR-0007） |
| Megakernel（最大 8 spp/dispatch） | **採用（既定）** | Metal / Vulkan とも Wavefront より高速（ADR-0014） |
| Wavefront + Queue Compaction | **選択式（既定 OFF）** | 状態帯域が重く 1.25〜4.2 倍遅い。段別計測用に維持（ADR-0014） |
| 画素単位 Adaptive Sampling | **選択式（既定 OFF）** | 空の多い画で +2.2 dB だが均一室内で悪化（ADR-0015） |
| ReSTIR DI + GI（Motion Vector 再投影） | **採用（Interactive 既定）** | 室内 1.8〜4.9 倍、動画 raw 比 flicker -45%（ADR-0016） |
| ReSTIR PT（全経路シフト写像） | **不採用** | OIDN 併用で純増小・VRAM/計算重・Stylized 非両立（ADR-0025） |
| NRC（継続学習＋タイル信頼度検証） | **選択式（既定 OFF）** | 継続学習で学習 -68% だが動画改善 -5% 止まり（ADR-0022 / 0026） |
| Intel OIDN 2.x（Input Stage 既定） | **採用（商用可 Apache-2.0）** | Toon 境界をぼかさず平坦部ちらつき 1/4（ADR-0013 / 0018） |
| 画面空間 Temporal 蓄積（対数空間クランプ） | **選択式（既定 OFF）** | OIDN 後の鏡面残像は解消したが高速移動光源では OIDN 単体が僅差で優位 |
| MetalFX Temporal Denoiser | **不採用** | Apple 専用で Vulkan 画像一致（REQ-GPU-007）と両立不可 |
| 層化時間スライス Motion Blur（`--shutter-steps`） | **採用（標準）** | Slang/Vulkan 互換で剛体・変形・光源を物理ブラー（ADR-0024） |
| GPU Stylization & PostProcess（Slang Compute） | **採用（標準）** | 260 B/px の読み戻し削減・FaceSDF / 髪 / 滑らか輪郭線・ブルーム実装 |

---

## 9. Verion から Aerion へ繋がる設計

Verion M1〜M8 で確立した **Scene/Material/Stylization IR・`TexHeap`・BLAS/TLAS・GPU Stylization Pass（`stylize.slang` / `postprocess.slang`）・照明分離パイプライン** は、そのまま対となるリアルタイム・ハイブリッドエンジン **Aerion**（[docs/implementation/aerion/roadmap.md](../implementation/aerion/roadmap.md)）の土台として再利用される。
Aerion では一次レイを **Visibility Buffer（Raster）** に置き換え、直接光・影を **Hardware RayQuery**、多バウンス動的 GI を **Screen-Space Hi-Z Trace ＋ 空間ハッシュグリッド型 Radiance Cache** で補完することで、Verion と同一のルック契約を保ったまま 1080p 60 FPS の DCC リアルタイム体験を実現する。

### 9.1 GPU-Driven カリング・短距離 GTAO・アンチエイリアス・ポストプロセス

- **GPU Frustum / Hi-Z Occlusion Culling (`shaders/aerion/cull_indirect.slang`, `hiz_downsample.slang`)**: 前フレームの深度バッファから `R32Float` 最大深度 Hi-Z ピラミッドを構築し、6 平面フラスタム＋画面空間 AABB 遮蔽テストを GPU Compute で実行して 20 B Indirect Draw 引数を出力する。1,000 インスタンス 1080p Hybrid GI でも 8 ms 未満（125 FPS）を維持し、`AdaptiveQualityScheduler` で 60 FPS 予算を超えた際に内部スケールと A-Trous 回数を動的調整する。
- **短距離マルチバウンス GTAO (`shaders/aerion/gi_trace.slang`)**: L1 キャッシュ済みの `curGuide`（深度・法線）から時間回転 4 スライス×3 ステップの Horizon-Based GTAO を計算し、**Jimenez 2016 マルチバウンスカラー AO**（高アルベドの雪や白壁が黒く濁らない）と **Lagarde 2014 Specular Occlusion** で 1-spp GI では丸まりやすい微細な隙間・接地影を引き締める。
- **マルチレイヤー透過合成＆連続アルファ GI (`shaders/aerion/resolve_direct.slang`, `gi_trace.slang`)**: 半透明サーフェス（雲・霧・航跡・水面）に対してハードウェア RayQuery で最大 4 層の継続トレース（解析的 `SampleGrad` ミップマップ付き）＋部分透過シャドウを行い、手前透過層のアンビエント GI と背面ウェイトを `texIndirectOut.w` 経由で連続合成する。
- **Subsurface Scattering (SSS) ＆ Beer-Lambert 水ボリューム吸収 (`shaders/include/pt_core.slang`, `shaders/aerion/resolve_direct.slang`)**: `BaseBsdf`（GPU 32 words）に `subsurface` / `subsurface_radius` と `volume_absorption` / `volume_density` を組み込み、散乱半径比例の法線ソフト化＋エネルギー保存ラップディフューズで雪・肌などの柔らかな表面下散乱を表現し、水面では実距離 `stepT` に応じた太陽光シャドウ付き Beer-Lambert 減衰 `exp(-sigma_a * stepT)` で浅瀬の透けと深海の暗エメラルドを両立する。
- **薄レンズ Bokeh DoF・FXAA 3.11・シネマティックポストプロセス (`shaders/postprocess.slang`)**: Verion の薄レンズ CoC と一致する 24-tap Vogel spiral 深度認識 Bokeh DoF、知覚 HDR 輝度空間の FXAA 3.11（`postFlags & 2`）、0.18 ログピボット Contrast、Vignette、midtone 重み付き Film Grain、CAS-style Sharpen を共通パスで提供する（Verion Reference モードは引き続き純物理経路を維持）。
