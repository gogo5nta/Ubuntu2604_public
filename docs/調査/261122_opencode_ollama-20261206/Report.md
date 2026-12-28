# Ollama + OpenCode + Open WebUI + Langfuse 連携構築ガイド

OllamaをローカルLLMの実行基盤とし、OpenCode（CLIエージェント）とOpen WebUI（チャットUI）の操作ログ・トークン消費量をLangfuse（v3系スタック）に集約して可視化・トレースするDocker Compose構成のドキュメントです。

**バージョン:** 0.0.1  
**作成日:** 2026/12/16  
**更新歴:**
| version | 日付 | 内容 |
| :--- | :--- | :--- |
| 0.0.1 | 2026/12/16 | レポート初版作成 |

---

## 1. 全体アーキテクチャ

クライアント（OpenCode / Open WebUI）ごとにLangfuseへのトレース送信ルートを分ける設計です。

```text
[OpenCode (ホストPC)] ──(1. Ollama接続: localhost:11434)──> [Ollama (Docker)]
       │
       └──(2. 公式プラグイン: localhost:3000)──────┐
                                                   ├──> [Langfuse v3 (Docker)]
[Open WebUI (Docker)] ──(3. Filter機能: langfuse-web:3000)─┘
       │
       └──(4. Ollama接続: ollama:11434)────────────> [Ollama (Docker)]
```

* **OpenCode**: `@langfuse/opencode-observability-plugin` を使用し、ホスト側から `localhost:3000` へトレースを送信。
* **Open WebUI**: Filter機能（Valve設定）を使用し、Docker内部ネットワーク経由で `http://langfuse-web:3000` へトレースを送信。

---

## 2. ディレクトリ構成

作業用ディレクトリを作成し、以下の2ファイルを配置します。

```text
llm-stack/
├── docker-compose.yml
└── .env
```

---

## 3. 環境変数ファイル (`.env`)

`openssl rand -hex 32` 等でランダムな文字列を生成し、シークレットキーを設定してください。

```env
# PostgreSQL
POSTGRES_USER=postgres
POSTGRES_PASSWORD=postgres_password_change_me
POSTGRES_DB=langfuse

# ClickHouse
CLICKHOUSE_USER=clickhouse
CLICKHOUSE_PASSWORD=clickhouse_password_change_me

# Redis
REDIS_AUTH=redis_password_change_me

# MinIO (S3互換ストレージ)
MINIO_ROOT_USER=minio
MINIO_ROOT_PASSWORD=minio_password_change_me

# Langfuse 認証・暗号化キー (openssl rand -hex 32 等で生成)
NEXTAUTH_SECRET=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
SALT=fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210
ENCRYPTION_KEY=0000000000000000000000000000000000000000000000000000000000000000
```

---

## 4. `docker-compose.yml`

Ollama、Open WebUI、およびLangfuse v3（Web / Worker / PostgreSQL / ClickHouse / MinIO / Redis）を一括起動する定義ファイルです。

```yaml
services:
  # ==========================================
  # 1. Ollama (ローカルLLMエンジン)
  # ==========================================
  ollama:
    image: ollama/ollama:latest
    container_name: ollama
    restart: unless-stopped
    ports:
      - "11434:11434"
    volumes:
      - ollama_data:/root/.ollama
    # NVIDIA GPUを使う場合は以下のコメントアウトを解除
    # deploy:
    #   resources:
    #     reservations:
    #       devices:
    #         - driver: nvidia
    #           count: all
    #           capabilities: [gpu]

  # ==========================================
  # 2. Open WebUI (チャットUI)
  # ==========================================
  open-webui:
    image: ghcr.io/open-webui/open-webui:main
    container_name: open-webui
    restart: unless-stopped
    ports:
      - "8080:8080"
    environment:
      - OLLAMA_BASE_URL=http://ollama:11434
      - WEBUI_AUTH=true
    volumes:
      - open_webui_data:/app/backend/data
    depends_on:
      - ollama

  # ==========================================
  # 3. Langfuse v3 (Web UI & Worker)
  # ==========================================
  langfuse-web:
    image: docker.io/langfuse/langfuse:3
    container_name: langfuse-web
    restart: unless-stopped
    ports:
      - "3000:3000"
    environment: &langfuse-env
      DATABASE_URL: postgresql://${POSTGRES_USER}:${POSTGRES_PASSWORD}@postgres:5432/${POSTGRES_DB}
      NEXTAUTH_URL: http://localhost:3000
      NEXTAUTH_SECRET: ${NEXTAUTH_SECRET}
      SALT: ${SALT}
      ENCRYPTION_KEY: ${ENCRYPTION_KEY}
      TELEMETRY_ENABLED: "false"
      CLICKHOUSE_MIGRATION_URL: clickhouse://clickhouse:9000
      CLICKHOUSE_URL: http://clickhouse:8123
      CLICKHOUSE_USER: ${CLICKHOUSE_USER}
      CLICKHOUSE_PASSWORD: ${CLICKHOUSE_PASSWORD}
      CLICKHOUSE_CLUSTER_ENABLED: "false"
      LANGFUSE_S3_EVENT_UPLOAD_BUCKET: langfuse
      LANGFUSE_S3_EVENT_UPLOAD_REGION: auto
      LANGFUSE_S3_EVENT_UPLOAD_ACCESS_KEY_ID: ${MINIO_ROOT_USER}
      LANGFUSE_S3_EVENT_UPLOAD_SECRET_ACCESS_KEY: ${MINIO_ROOT_PASSWORD}
      LANGFUSE_S3_EVENT_UPLOAD_ENDPOINT: http://minio:9000
      LANGFUSE_S3_EVENT_UPLOAD_FORCE_PATH_STYLE: "true"
      REDIS_HOST: redis
      REDIS_PORT: 6379
      REDIS_AUTH: ${REDIS_AUTH}
    depends_on:
      postgres:
        condition: service_healthy
      clickhouse:
        condition: service_healthy
      minio:
        condition: service_healthy
      redis:
        condition: service_healthy

  langfuse-worker:
    image: docker.io/langfuse/langfuse-worker:3
    container_name: langfuse-worker
    restart: unless-stopped
    environment:
      <<: *langfuse-env
    depends_on:
      postgres:
        condition: service_healthy
      clickhouse:
        condition: service_healthy
      minio:
        condition: service_healthy
      redis:
        condition: service_healthy

  # ==========================================
  # 4. Langfuse 依存ミドルウェア群
  # ==========================================
  postgres:
    image: docker.io/postgres:17
    restart: unless-stopped
    environment:
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
      POSTGRES_DB: ${POSTGRES_DB}
    volumes:
      - postgres_data:/var/lib/postgresql/data
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U ${POSTGRES_USER}"]
      interval: 3s
      timeout: 3s
      retries: 10

  clickhouse:
    image: docker.io/clickhouse/clickhouse-server:latest
    restart: unless-stopped
    user: "101:101"
    environment:
      CLICKHOUSE_DB: default
      CLICKHOUSE_USER: ${CLICKHOUSE_USER}
      CLICKHOUSE_PASSWORD: ${CLICKHOUSE_PASSWORD}
    volumes:
      - clickhouse_data:/var/lib/clickhouse
      - clickhouse_logs:/var/log/clickhouse-server
    healthcheck:
      test: wget --no-verbose --tries=1 --spider http://localhost:8123/ping || exit 1
      interval: 5s
      timeout: 5s
      retries: 10

  minio:
    image: docker.io/minio/minio:latest
    restart: unless-stopped
    entrypoint: sh
    command: -c 'mkdir -p /data/langfuse && minio server --address ":9000" --console-address ":9001" /data'
    environment:
      MINIO_ROOT_USER: ${MINIO_ROOT_USER}
      MINIO_ROOT_PASSWORD: ${MINIO_ROOT_PASSWORD}
    volumes:
      - minio_data:/data
    healthcheck:
      test: ["CMD", "mc", "ready", "local"]
      interval: 1s
      timeout: 5s
      retries: 5

  redis:
    image: docker.io/redis:7
    restart: unless-stopped
    command: --requirepass ${REDIS_AUTH}
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
      interval: 3s
      timeout: 10s
      retries: 10

volumes:
  ollama_data:
  open_webui_data:
  postgres_data:
  clickhouse_data:
  clickhouse_logs:
  minio_data:
```

---

## 5. 起動と初期セットアップ手順

### Step 1: コンテナの起動とモデルの取得
OpenCodeは長いコンテキスト（64k以上推奨）を扱うため、対応モデルをダウンロードします。

```bash
docker compose up -d
docker exec -it ollama ollama pull qwen3.5
```

### Step 2: LangfuseのAPIキー発行
1. ブラウザで `http://localhost:3000` にアクセスし、アカウントとプロジェクトを作成します。
2. **Project Settings > API Keys** から以下のキーを発行します。
   * Public Key (`pk-lf-...`)
   * Secret Key (`sk-lf-...`)

### Step 3: Open WebUI の連携設定 (`http://localhost:8080`)
1. Open WebUIの「管理者パネル > Functions（またはPipelines）」からLangfuse用のFilter Functionを追加・有効化します。
2. FilterのValve設定に以下を入力します。
   * **Public Key / Secret Key**: Step 2で発行したキー
   * **Host**: **`http://langfuse-web:3000`**（※Dockerコンテナ間通信のため `localhost` ではなくサービス名を指定）
3. トークン数を正確に記録するため、モデル設定の **Capabilities > Usage** にチェックを入れます。

### Step 4: OpenCode の連携設定（ホストPC側）
ホストPCの `~/.config/opencode/` 配下に2つの設定ファイルを作成・編集します。

* **`~/.config/opencode/opencode.json`**
  ```json
  {
    "$schema": "https://opencode.ai/config.json",
    "plugin": ["@langfuse/opencode-observability-plugin@latest"],
    "provider": {
      "ollama": {
        "npm": "@ai-sdk/openai-compatible",
        "options": {
          "baseURL": "http://localhost:11434/v1"
        },
        "models": {
          "qwen3.5": {
            "name": "qwen3.5"
          }
        }
      }
    }
  }
  ```

* **`~/.config/opencode/opencode-langfuse.json`**
  ```json
  {
    "publicKey": "pk-lf-xxxxxxxx",
    "secretKey": "sk-lf-xxxxxxxx",
    "baseUrl": "http://localhost:3000",
    "environment": "opencode-local"
  }
  ```

---

## 6. 運用のポイント

* **環境・タグでの分離**: OpenCode側（`environment: "opencode-local"`）とOpen WebUI側（タグや別プロジェクトキー）を分けておくことで、Langfuse上で「CLI開発のトレース」と「Webチャットのトレース」を明確にフィルタリングできます。
* **プロキシ導入の選択肢**: 将来的に複数モデルのルーティングやレート制限を一元管理したくなった場合は、前段に **LiteLLM** を追加し、LiteLLMからOllamaへの転送とLangfuseへのログ送信をまとめて行う構成へ発展させることも可能です。
