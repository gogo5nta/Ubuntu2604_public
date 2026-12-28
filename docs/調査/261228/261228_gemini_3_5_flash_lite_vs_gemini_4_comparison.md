# Gemini 3.5 Flash-Lite と Gemini 4 シリーズの比較

**Gemini 3.5 Flash-Lite は「圧倒的な安さと爆速処理」に特化した超軽量モデル**であるのに対し、**Gemini 4 シリーズ（Hydrogen / Neon / Argon / Carbon）は「高度な推論やコーディング・実務処理」をこなす次世代の主力モデル群**です。

大量の単純作業を低コストで高速にさばきたいなら **Gemini 3.5 Flash-Lite**、複雑なプログラミングや深い思考を伴うエージェント処理を行いたいなら **Gemini 4** を選ぶのが基本の使い分けになります。

---

## 主要スペック・料金の比較表

Gemini 4 は用途や性能別に複数のラインナップ（元素名のコードネーム）に分かれています。代表的なモデルと Gemini 3.5 Flash-Lite の比較は以下の通りです（API利用・100万トークンあたりの標準価格）。

| 比較項目 | Gemini 3.5 Flash-Lite | Gemini 4 Hydrogen | Gemini 4 Neon | Gemini 4 Argon / Carbon |
| :--- | :--- | :--- | :--- | :--- |
| **位置づけ** | 超軽量・最安・爆速 | G4世代の高速・実装特化 | G4世代の中上位・バランス型 | G4世代の主力 / 最上位（高推論） |
| **入力料金**（/100万トークン） | **\$0.30** | \$1.50 | \$3.00 | \$4.00 |
| **出力料金**（/100万トークン） | **\$2.50** | \$7.50 | \$15.00 | \$20.00 |
| **キャッシュ読取**（/100万トークン） | **\$0.03** | \$0.075 | — | \$0.20 |
| **API 無料枠** | **あり** | **あり** | なし | なし |
| **応答速度の目安**（レイテンシ p50） | **約0.46〜0.48秒** | 約2.38秒 | — | 約4.61秒（Argon）/ 約7.25秒（Carbon） |
| **生成速度**（スループット p50） | **約153〜193 tok/s** | 約110 tok/s | — | 約37 tok/s（Argon）/ 約33 tok/s（Carbon） |
| **コンテキスト長** | 約105万トークン | 約105万トークン | 約105万トークン | 約105万トークン |
| **コーディング性能**（FrontierCode-AA 2.0） | 6.0% | 39.0% | — | 25.7%（Argon）/ **40.6%**（Carbon） |

※[OpenRouterの比較データ](https://openrouter.ai/ja/compare/google/gemini-3.5-flash-lite/google/gemini-4-carbon)および[API公式価格情報](https://crystal-method.com/blog/gemini-3/)に基づく2026年12月時点の数値です。思考トークンも出力料金として課金されます。

---

## 3つの決定的な違いと選び方

* **コスト（約5倍〜13倍の価格差）**
  Gemini 3.5 Flash-Lite は入力 \$0.30 / 出力 \$2.50 と破格の安さです。Gemini 4 Hydrogen と比べても入力で5分の1、最上位の Carbon と比べると10分の1以下のコストで運用できます。さらに、3.5 Flash-Lite と 4 Hydrogen には API の無料枠が用意されています。
* **スピードとレイテンシ（体感速度）**
  Gemini 3.5 Flash-Lite は最初の文字が返ってくるまで **0.5秒未満** と非常に高速で、チャットボットの一次応答やリアルタイムのテキスト分類・要約に最適です。一方、Gemini 4 の上位モデル（Argon / Carbon）は回答前に「深く思考（推論）」するプロセスが入るため、応答開始まで数秒かかります。
* **コーディングと自律エージェント性能**
  ベンチマーク（FrontierCode-AA 2.0）を見ると、Gemini 3.5 Flash-Lite が 6.0% であるのに対し、Gemini 4 Hydrogen は 39.0%、Carbon は 40.6% と**開発・推論能力に圧倒的な差**があります。VS Code のエージェントモードや複雑なコード生成、論理的な分析には Gemini 4 系が不可欠です。

---

## おすすめの使い分け戦略

* **Gemini 3.5 Flash-Lite を選ぶべきケース**
  * 個人スクリプトでの大量データ処理、翻訳、簡単な要約、分類タスク
  * コストを極限まで抑えたい、または API 無料枠内で手軽に回したい場合
  * 待ち時間ゼロに近いレスポンス速度が求められる用途
* **Gemini 4 を選ぶべきケース**
  * **Gemini 4 Hydrogen**: コストと無料枠を維持しつつ、コーディングや実装タスクの精度を一気に引き上げたい場合
  * **Gemini 4 Argon**: 思考トークンを抑えつつ高い推論力を発揮するため、実務の調査やバランス重視のタスクに最適
  * **Gemini 4 Carbon**: 複雑なバグ修正、設計、高度な推論など、妥協のない最高精度が必要な場面

---

## 参考リンク

* [OpenRouter - Gemini 3.5 Flash Lite 対 Gemini 4 Carbon 比較](https://openrouter.ai/ja/compare/google/gemini-3.5-flash-lite/google/gemini-4-carbon)
* [Crystal Method - Gemini API 料金比較（3.5 Flash-Lite / Gemini 4）](https://crystal-method.com/blog/gemini-3/)
