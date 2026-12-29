# RTX 3060 × 2（VRAM 24GB）＋ RAM 64GB 環境向け Ollama モデル選定・最適化ガイド（2026年12月版）

本ドキュメントは、**NVIDIA GeForce RTX 3060（12GB版想定）× 2枚（合計VRAM 24GB）** および **メインメモリ（RAM）64GB** を搭載したデスクトップPC環境において、2026年12月時点で最適なローカルLLM（Ollama）のモデル候補、デュアルGPU＋メモリ最適化のための環境変数設定、モデル別の `Modelfile` サンプル、および参考リンクをまとめたガイドです。

---

## 1. ハードウェア構成の特性と運用のスイートスポット

* **VRAM 24GB（12GB × 2）の活かし方**
  * Ollamaは複数のGPUを自動認識し、モデルのレイヤーを分割配置します。
  * KVキャッシュ（会話やコードの文脈を保持するためのメモリ領域）の余裕を含めると、**モデルサイズ 14GB〜20GB前後（Q4量子化、24B〜32Bクラス）** がVRAM内に100%収まり、最も高速に動作するスイートスポットです。
  * ※もしお使いのRTX 3060が **8GB版 × 2枚（合計VRAM 16GB）** の場合は、**14B〜20Bクラス（約10〜14GB）** のモデルが快適ラインになります。
* **メインメモリ（RAM）64GBの恩恵**
  * VRAM 24GBを少し超える **35B〜70Bクラス** のモデルでも、収まりきらないレイヤーをメインメモリへオフロード（GPU＋CPU併用）することで動作可能です（生成速度は低下しますが、MoEモデルであれば実用的な速度を維持できます）。

---

## 2. 2026年12月時点のおすすめモデル候補

### ① 汎用・日本語性能重視

* **`qwen3.8:27b`**（サイズ目安：約18GB / 最大コンテキスト：256K）
  * マルチモーダル（画像入力）とツール呼び出し（Function Calling）に対応した万能バランス型モデルです。日本語の自然さと論理的推論のバランスに優れており、VRAM 24GB環境での第一候補になります。
* **`gemma4:26b` / `gemma4:31b`**（サイズ目安：約16〜20GB / 最大コンテキスト：256K）
  * Google製のオープンモデルシリーズで、日本語の文章作成・要約・翻訳に高い適性を持ちます。`31b` はVRAM 24GBギリギリのサイズとなるため、長いコンテキスト（`num_ctx`）を扱う場合は `26b` の方が安定します。
* **`llm-jp-4.2-8b-thinking`**（Hugging Face GGUF経由で利用）
  * 2026年12月25日に国立情報学研究所（NII）LLM研究開発センターから公開された最新の国産フルスクラッチモデルです。強化学習の導入によりSTEM分野やエージェント処理が強化されています。8Bと軽量なため非常に高速に動作します。

### ② コーディング・開発エージェント重視（VS Code / エディタ連携など）

* **`qwen3-coder:30b`**（サイズ目安：約19GB / 最大コンテキスト：256K）
  * 総パラメータ30B・活性パラメータ3.3BのMoE（混合専門家）モデルです。推論時に稼働するパラメータ数が少ないため、VRAM 24GB環境でも非常に高速にコード生成・補完を行います。
* **`devstral-small-2:24b`**（サイズ目安：約15〜17GB / 最大コンテキスト：384K）
  * Mistral AI製の開発エージェント特化モデルです。複数ファイルの横断編集やデバッグタスクに強く、モデルサイズがやや軽めなためコンテキスト長を広く確保しやすいのが特徴です。
* **`gpt-oss:20b`**（サイズ目安：約14GB / 最大コンテキスト：128K）
  * VRAM消費が約14GBと軽いため、コンテキスト長（`num_ctx`）を64K以上に大きく拡張して、エージェントモードなどの長文脈タスクを回したい場合にメモリ面の余裕を持てます。

### ③ 速度よりも賢さ・最新推論を優先（VRAM 24GB ＋ RAM 64GB 併用）

* **`qwen4:35b-a3b`**（サイズ目安：約36〜37GB / 最大コンテキスト：1M）
  * 2026年12月に登場した最新世代のMoEモデルです。VRAM 24GBには収まりきらず一部をメインメモリ（64GB RAM）にオフロードして動作しますが、活性パラメータが少ないMoE構造のため、RAM併用環境でも実用的な速度で高度な推論や長文処理が行えます。

### おすすめモデル比較一覧表

| モデル名（Ollamaタグ） | サイズ目安 | 最大コンテキスト | 主な得意分野 | 24GB VRAMでの動作感 |
| :--- | :--- | :--- | :--- | :--- |
| **`qwen3.8:27b`** | 約18GB | 256K | 汎用・日本語・画像入力・開発 | VRAM内に収まり快適（100% GPU） |
| **`gemma4:26b`** | 約16〜19GB | 256K | 日本語文章生成・要約・翻訳 | VRAM内に収まり快適（100% GPU） |
| **`llm-jp-4.2-8b-thinking`** | 約5〜6GB | — | 国産モデル・日本語知識・STEM推論 | 非常に軽量・爆速（100% GPU） |
| **`qwen3-coder:30b`** | 約19GB | 256K | コーディング全般（MoE高速生成） | VRAM内に収まり高速（100% GPU） |
| **`devstral-small-2:24b`** | 約15〜17GB | 384K | 開発エージェント・複数ファイル編集 | コンテキストに余裕あり（100% GPU） |
| **`gpt-oss:20b`** | 約14GB | 128K | ツール呼び出し・軽量エージェント | 非常に軽く長時間文脈向き |
| **`qwen4:35b-a3b`** | 約36〜37GB | 1M | 最新世代の推論・超長文処理 | VRAM＋RAM併用（速度はやや低下） |

---

## 3. デュアルGPU＋メモリ最適化のための環境変数設定

RTX 3060 × 2（VRAM 24GB）環境でレイヤーの偏りやVRAM溢れによる急激な速度低下を防ぐため、以下の環境変数を設定することを推奨します。

| 環境変数 | 推奨値 | 効果・設定する理由 |
| :--- | :--- | :--- |
| **`OLLAMA_SCHED_SPREAD`** | `1` | モデルのレイヤーを2枚のRTX 3060に均等に分散配置し、1枚目のGPUのメモリ溢れを防ぎます。 |
| **`OLLAMA_FLASH_ATTENTION`** | `1` | Flash Attentionを有効化し、計算の高速化とコンテキスト拡大時のVRAM消費削減を行います。 |
| **`OLLAMA_KV_CACHE_TYPE`** | `q8_0` | KVキャッシュを8bit量子化し、**品質をほぼ維持したままコンテキスト用VRAMを約半分に節約**します（さらに節約したい場合は `q4_0`）。 |
| **`OLLAMA_KEEP_ALIVE`** | `15m` | モデルをVRAM上に保持する時間（デフォルトは5分）。作業中のモデル再ロード待ちを減らします。 |
| **`OLLAMA_MAX_LOADED_MODELS`** | `1` | 24GBギリギリのモデル運用時にメモリ競合（意図しない複数モデル同時ロード）を防ぎます。 |

### Linux（Ubuntuなど）での適用手順（systemdサービス利用時）

1. 設定オーバーライドファイルを開きます。
   ```bash
   sudo systemctl edit ollama.service
   ```
2. エディタに以下を追記して保存します。
   ```ini
   [Service]
   Environment="OLLAMA_SCHED_SPREAD=1"
   Environment="OLLAMA_FLASH_ATTENTION=1"
   Environment="OLLAMA_KV_CACHE_TYPE=q8_0"
   Environment="OLLAMA_KEEP_ALIVE=15m"
   Environment="OLLAMA_MAX_LOADED_MODELS=1"
   ```
3. 設定を再読み込みし、Ollamaサービスを再起動します。
   ```bash
   sudo systemctl daemon-reload
   sudo systemctl restart ollama
   ```

※Docker Composeで運用している場合は、`docker-compose.yml` の `environment:` セクションに同じ環境変数を記述してコンテナを再作成してください。

---

## 4. コンテキスト長（`num_ctx`）の目安と確認コマンド

### モデルサイズ別の推奨 `num_ctx` 目安
※`OLLAMA_KV_CACHE_TYPE=q8_0` を有効化している場合の目安です。

* **14B〜20Bモデル（約14GB）：`num_ctx 32768` 〜 `65536`（32K〜64K）**
  * VRAMに約10GBの空きがあるため、エージェント開発や長文読解で64Kまで広げても100% GPUで高速に動作します。
* **24B〜27Bモデル（約16〜18GB）：`num_ctx 16384` 〜 `32768`（16K〜32K）**
  * 実用上最もバランスが良い設定です。32Kを超えると一部レイヤーがRAMに押し出されることがあります。
* **30B〜32Bモデル（約19〜20GB）：`num_ctx 8192` 〜 `16384`（8K〜16K）**
  * モデル本体でVRAMの8割以上を占有するため、16K以内に抑えることでRAMへの溢れによる速度低下を防ぎます。

### GPU配置状況の確認コマンド

モデルを実行中に別ターミナルで以下を実行し、`PROCESSOR` 列を確認します。

```bash
ollama ps
```

* **`100% GPU`** と表示されていれば、VRAM 24GB内にすべて収まり最高速で動作しています。
* **`80%/20% CPU/GPU`** のようにCPU比率が表示された場合は、VRAMから溢れてRAMを使用しているため、`num_ctx` を一段階下げると速度が大きく改善します。

---

## 5. おすすめモデル別 `Modelfile` サンプル集

用途に合わせて `num_ctx` や生成パラメータを固定化したカスタムモデルを作成しておくと、毎回オプションを指定する手間が省けます。

### ① `qwen3.8:27b`（汎用バランス重視・32K）

```dockerfile
FROM qwen3.8:27b

# 24GB VRAM + q8_0キャッシュで100% GPUに収まる上限目安（32K）
PARAMETER num_ctx 32768
PARAMETER temperature 0.7
PARAMETER top_p 0.8
```
* **作成コマンド:** `ollama create qwen3.8-27b-32k -f Modelfile.qwen38`

### ② `gemma4:26b`（日本語文章作成・要約向け・32K）

```dockerfile
FROM gemma4:26b

# 長文の要約や翻訳向けに32Kを確保
PARAMETER num_ctx 32768
PARAMETER temperature 0.7
PARAMETER repeat_penalty 1.1
```
* **作成コマンド:** `ollama create gemma4-26b-32k -f Modelfile.gemma4`

### ③ `llm-jp-4.2-8b-thinking`（最新国産・爆速推論向け・64K）
※Hugging FaceのGGUF形式モデルを直接指定する例です。

```dockerfile
FROM hf.co/llm-jp/llm-jp-4.2-8b-thinking-gguf:Q4_K_M

# 軽量モデルのため64Kまで広げてもVRAMに十分な余裕あり
PARAMETER num_ctx 65536
PARAMETER temperature 0.6
```
* **作成コマンド:** `ollama create llm-jp-4.2-8b-64k -f Modelfile.llmjp`

### ④ `qwen3-coder:30b`（高速コード生成向け・16K）

```dockerfile
FROM qwen3-coder:30b

# モデル本体が大きいため16Kに抑えて100% GPU動作を死守
PARAMETER num_ctx 16384
# コーディング向けにランダム性を抑えた設定
PARAMETER temperature 0.2
PARAMETER top_p 0.95
```
* **作成コマンド:** `ollama create qwen3-coder-16k -f Modelfile.coder`

### ⑤ `devstral-small-2:24b`（複数ファイル編集・デバッグ向け・32K）

```dockerfile
FROM devstral-small-2:24b

# 複数ファイルの文脈を保持しやすい32K設定
PARAMETER num_ctx 32768
PARAMETER temperature 0.15
```
* **作成コマンド:** `ollama create devstral-small-2-32k -f Modelfile.devstral`

### ⑥ `gpt-oss:20b`（エージェント・ツール呼び出し向け・64K）

```dockerfile
FROM gpt-oss:20b

# 軽量さを活かしてエージェント用途に64Kを確保
PARAMETER num_ctx 65536
PARAMETER temperature 0.2
```
* **作成コマンド:** `ollama create gpt-oss-20b-64k -f Modelfile.gptoss`

### ⑦ `qwen4:35b-a3b`（最新MoE推論・VRAM＋RAM併用・32K）

```dockerfile
FROM qwen4:35b-a3b

# VRAM 24GB + RAM 64GB併用環境での安定動作ライン（32K）
PARAMETER num_ctx 32768
PARAMETER temperature 0.6
```
* **作成コマンド:** `ollama create qwen4-35b-32k -f Modelfile.qwen4`

---

## 6. 参考ドキュメント・関連記事リンク

### 公式ドキュメント・リポジトリ
* [Ollama Library（公式モデル一覧）](https://ollama.com/library)
* [Ollama Documentation - Modelfile Reference（Modelfile公式仕様）](https://docs.ollama.com/modelfile)
* [Ollama Documentation - Context length（コンテキスト長の仕様と変更方法）](https://docs.ollama.com/context-length)
* [国立情報学研究所（NII）LLM-jp-4.2 モデルの公開ブログ](https://llmc.nii.ac.jp/llm-jp/blog/llm-jp-4-2-8b/)
* [Hugging Face - llm-jp/llm-jp-4.2-8b-thinking](https://huggingface.co/llm-jp/llm-jp-4.2-8b-thinking)

### 解説・検証記事（2026年関連）
* [Ollamaのおすすめモデル【2026年】日本語・コード・メモリ別（Lifrell Tech）](https://lifrell-tech.com/3052/)
* [Ollamaのエージェント向けモデル比較｜GPT-OSS・Qwen3.8・Nemotron（Aqua LLC）](https://www.aquallc.jp/ollama-agent-models-guide/)
* [Ollama最新バージョン2026＋おすすめ10モデル（PromptQuorum）](https://www.promptquorum.com/ja/local-llms/top-open-source-models-ollama)
* [Ollamaセットアップとモデル選び — 6モデル試した結果（Zenn）](https://zenn.dev/seeda_yuto/books/local-llm-discord-agent/viewer/02)
* [国産AIモデル「LLM-jp-4.2」の8Bモデルが無償公開される（GIGAZINE）](https://gigazine.net/news/20261225-llm-jp-4-2/)
* [Ollama Environment Variables: The Complete Reference (2026)（ModelPiper）](https://modelpiper.com/blog/ollama-environment-variables)
* [Ollamaで使える環境変数（Zenn）](https://zenn.dev/flosslabs/articles/de11c79a4be619)
* [Ollama Context Length: How to Set num_ctx（OllamaLab）](https://ollamalab.com/posts/ollama-context-length/)
