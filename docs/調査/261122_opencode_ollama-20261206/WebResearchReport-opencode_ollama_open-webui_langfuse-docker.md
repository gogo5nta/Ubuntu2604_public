# WEB調査レポート: OpenCode・Ollama・Open WebUI・Langfuse Docker連携

WEB調査レポート：DockerによるOpenCode・Ollama・Open WebUI・Langfuse連携構成

OpenCode（CLIコーディングエージェント）、Ollama（ローカルLLM推論）、Open WebUI（チャットUI）、Langfuse（LLMトレーシング/可視化）をDocker Composeで連携・一元管理する方法について、**「自宅用（標準環境）」と「会社のプロキシ環境」**の2つの事例に分けて調査を実施・集約しました。

**バージョン:** 0.0.1  
**作成日:** 2026/12/16  
**更新歴:**
| version | 日付 | 内容 |
| :--- | :--- | :--- |
| 0.0.1 | 2026/12/16 | レポート初版作成 |

---

1. システム連携の基本構造

各コンポーネントは役割ごとにDockerコンテナ化（またはホスト実行）され、同一のDockerネットワーク内で連携します。

Ollama: ローカルモデル（Qwen2.5-CoderやLlama 3等）を実行し、OpenAI互換APIエンドポイント（ポート 11434）を提供。

Open WebUI: ブラウザベースのChatGPTライクなチャットUI。OLLAMA_BASE_URL=http://ollama:11434 でOllamaと接続。

OpenCode: ターミナル上で動作するAIコーディングエージェント。opencode.json でOllamaエンドポイントを指定し、@langfuse/opencode-observability-plugin 経由でLangfuseにトレースを送信。

Langfuse: LLMのプロンプト、応答、ツール呼び出し、トークン消費量、費用を監視・追跡するオープンソースの可視化プラットフォーム（Web UI: ポート 3000）。


--------------------------------------------------------------------------------

2. 事例1：自宅・ローカル標準環境（プロキシなし）

自宅環境では外部インターネットへの接続制限がないため、Docker Composeで全コンテナを立ち上げ、内部ネットワーク名（サービス名）で通信させます。

## 構成の特徴

Docker Bridgeネットワーク: ai-network などの共通ネットワークを定義し、コンテナ名（http://ollama:11434, http://langfuse-server:3000）で相互通信。

GPUパルスルー: NVIDIA GPUを使用する場合、ollama コンテナに対して deploy.resources.reservations.devices で driver: nvidia, capabilities: [gpu] を設定。

OpenCode連携: ローカルの opencode.json にてOllamaのOpenAI互換API（http://localhost:11434/v1）とLangfuseのAPIキー（LANGFUSE_PUBLIC_KEY, LANGFUSE_SECRET_KEY, LANGFUSE_HOST=http://localhost:3000）を設定。


--------------------------------------------------------------------------------

3. 事例2：会社のプロキシ環境（社内プロキシ・SSL/TLS対応）

社内プロキシ環境では、**「外部（モデル取得・イメージプル）」と「内部（コンテナ間・ローカル通信）」**のトラフィックを明確に分離する設定が必要です。

## 主要な設定ポイント

① Dockerデーモン自体のプロキシ設定

Dockerイメージのプルやビルドでエラーが発生しないよう、Dockerサービスにプロキシ設定を追加します。

/etc/systemd/system/docker.service.d/http-proxy.conf に以下を設定：

HTTP_PROXY=http://proxy.company.com:8080

HTTPS_PROXY=http://proxy.company.com:8080

NO_PROXY=localhost,127.0.0.1,::1,.company.com

② docker-compose.yml 内の NO_PROXY 設定（最も重要なトラブル回避策）

Ollamaが外部からモデル（ollama pull）を取得する際には HTTP_PROXY が必要ですが、Open WebUIやOpenCodeからOllama・Langfuseへの内部リクエストがプロキシに送られると接続エラー（403/502/拒否）になります。

そのため、各サービスの environment または .env で NO_PROXY を厳格に指定します：

③ OpenCodeおよびLangfuseプラグインのプロキシ回避

OpenCodeのプラグイン（@langfuse/opencode-observability-plugin）がローカルのLangfuse（http://localhost:3000）へトレースを送る際も、NO_PROXY に localhost,127.0.0.1 が含まれていることを確認します。


--------------------------------------------------------------------------------

4. 収集ソース一覧

## 🔧 Technical & Specs

## 📄 Articles & Tutorials


--------------------------------------------------------------------------------

調査実施日: 2026年11月22日
