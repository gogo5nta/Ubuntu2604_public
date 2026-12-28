# 【社内プロキシ環境対応】Ollama + OpenCode + Open WebUI + Langfuse 連携構築ガイド

会社のプロキシ環境下において、OllamaをローカルLLMの実行基盤とし、OpenCode（CLIエージェント）とOpen WebUI（チャットUI）の操作ログ・トークン消費量をLangfuse（v3系スタック）に集約・可視化するDocker Compose構成のドキュメントです。

**バージョン:** 0.0.1  
**作成日:** 2026/12/16  
**更新歴:**
| version | 日付 | 内容 |
| :--- | :--- | :--- |
| 0.0.1 | 2026/12/16 | レポート初版作成 |

---

## 1. プロキシ環境下で最も重要なポイント（`no_proxy` の徹底）

この構成では、ツール間の通信が**すべてローカル（`localhost`）またはDocker内部ネットワーク（コンテナ名）で完結**します。
プロキシ設定（`HTTP_PROXY` / `HTTPS_PROXY`）を有効にしたままにすると、ローカル通信まで社内プロキシへ転送されて接続エラーになるため、**`NO_PROXY` の除外設定が必須**です。

### 通信経路とプロキシ要否の一覧

| 通信元 → 通信先 | 用途 | プロキシ経由 |
| :--- | :--- | :--- |
| **Docker Daemon** → Docker Hub / GHCR | コンテナイメージの取得 | **必要** |
| **Ollama** → Ollama Registry (`registry.ollama.ai`) | モデルのダウンロード (`ollama pull`) | **必要** |
| **Open WebUI** → PyPI / HuggingFace | プラグイン依存関係・埋め込みモデル取得 | **必要** |
| **OpenCode** → npm レジストリ | `@langfuse/opencode-observability-plugin` 取得 | **必要** |
| **OpenCode (ホスト)** → `localhost:11434` / `localhost:3000` | Ollama推論 / Langfuseトレース送信 | **不要 (`NO_PROXY`必須)** |
| **Open WebUI (コンテナ)** → `ollama:11434` / `langfuse-web:3000` | Ollama推論 / Langfuseトレース送信 | **不要 (`NO_PROXY`必須)** |
| **Langfuse Web/Worker** → `postgres` / `clickhouse` / `minio` / `redis` | 内部DB・ストレージ通信 | **不要 (`NO_PROXY`必須)** |

---

## 2. 事前準備：ホストPC側のプロキシ・証明書設定

### ① Docker Engine（デーモン）のプロキシ設定
`docker compose up` でイメージをプルできるよう、Dockerデーモンにプロキシを設定します（Linux systemd環境の場合の例。Docker Desktopの場合はGUIの「Settings > Resources > Proxies」から設定してください）。

```bash
sudo mkdir -p /etc/systemd/system/docker.service.d
cat <<EOF | sudo tee /etc/systemd/system/docker.service.d/http-proxy.conf
[Service]
Environment="HTTP_PROXY=http://<プロキシホスト>:<ポート>"
Environment="HTTPS_PROXY=http://<プロキシホスト>:<ポート>"
Environment="NO_PROXY=localhost,127.0.0.1,.local"
EOF

sudo systemctl daemon-reload
sudo systemctl restart docker
```

### ② ホストPCのシェル環境変数（OpenCode用）
`~/.bashrc` や `~/.zshrc` に以下を追記します。

```bash
export HTTP_PROXY="http://<プロキシホスト>:<ポート>"
export HTTPS_PROXY="http://<プロキシホスト>:<ポート>"
export http_proxy="$HTTP_PROXY"
export https_proxy="$HTTPS_PROXY"

# ローカル通信は必ずプロキシから除外する
export NO_PROXY="localhost,127.0.0.1,::1"
export no_proxy="$NO_PROXY"

# 【重要】社内プロキシがSSLインスペクション（HTTPS復号）を行っている場合
# 社内ルート証明書(.pem / .crt)をNode.js / BunベースのOpenCodeに認識させる
export NODE_EXTRA_CA_CERTS="/path/to/company-root-ca.crt"
```

---

## 3. ディレクトリ構成と `.env` ファイル

作業ディレクトリ `llm-stack/` を作成し、`.env` と `docker-compose.yml` を配置します。

```text
llm-stack/
├── docker-compose.yml
└── .env
```

### `.env` の作成
プロキシ設定とコンテナ間通信用の `NO_PROXY` をまとめて定義します。

```env
# ==========================================
# 社内プロキシ設定（環境に合わせて書き換え）
# ==========================================
HTTP_PROXY=http://<プロキシホスト>:<ポート>
HTTPS_PROXY=http://<プロキシホスト>:<ポート>
# コンテナ名・ローカルアドレスをプロキシ対象から除外
NO_PROXY=localhost,127.0.0.1,ollama,open-webui,langfuse-web,langfuse-worker,postgres,clickhouse,minio,redis

# ==========================================
# Langfuse v3 データベース・ミドルウェア設定
# ==========================================
POSTGRES_USER=postgres
POSTGRES_PASSWORD=postgres_password_change_me
POSTGRES_DB=langfuse

CLICKHOUSE_USER=clickhouse
CLICKHOUSE_PASSWORD=clickhouse_password_change_me

REDIS_AUTH=redis_password_change_me

MINIO_ROOT_USER=minio
MINIO_ROOT_PASSWORD=minio_password_change_me

# Langfuse 認証・暗号化キー (openssl rand -hex 32 等で生成)
NEXTAUTH_SECRET=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
SALT=fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210
ENCRYPTION_KEY=0000000000000000000000000000000000000000000000000000000000000000
```

---

## 4. `docker-compose.yml`（プロキシ環境対応版）

外部通信を行う `ollama`・`open-webui`・`langfuse` にプロキシ環境変数（および `NO_PROXY`）を渡す構成です。
※社内プロキシで自己署名ルート証明書が必要な場合は、コメントアウト部分のボリュームマウントを有効にしてください。

```yaml
x-proxy-env: &proxy-env
  HTTP_PROXY: ${HTTP_PROXY}
  HTTPS_PROXY: ${HTTPS_PROXY}
  http_proxy: ${HTTP_PROXY}
  https_proxy: ${HTTPS_PROXY}
  NO_PROXY: ${NO_PROXY}
  no_proxy: ${NO_PROXY}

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
    environment:
      <<: *proxy-env
    volumes:
      - ollama_data:/root/.ollama
      # 社内ルート証明書が必要な場合はマウントして update-ca-certificates を実行
      # - ./company-root-ca.crt:/usr/local/share/ca-certificates/company-root-ca.crt:ro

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
      <<: *proxy-env
      OLLAMA_BASE_URL: http://ollama:11434
      WEBUI_AUTH: "true"
      # 社内プロキシでSSLエラーが出る場合のPython向け証明書指定
      # REQUESTS_CA_BUNDLE: /etc/ssl/certs/ca-certificates.crt
      # SSL_CERT_FILE: /etc/ssl/certs/ca-certificates.crt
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
      <<: *proxy-env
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
  # 4. Langfuse 依存ミドルウェア群（外部通信不要）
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

### Step 1: コンテナの起動とモデルのダウンロード
`ollama` コンテナにプロキシ環境変数が渡っているため、社内プロキシ経由でモデルを取得できます。

```bash
docker compose up -d
docker exec -it ollama ollama pull qwen3.5
```
※SSL証明書エラー（`x509: certificate signed by unknown authority`）が出る場合は、社内ルート証明書をコンテナ内の `/usr/local/share/ca-certificates/` に配置し、`docker exec -it ollama update-ca-certificates` 実行後にコンテナを再起動してください。

### Step 2: LangfuseのAPIキー発行
1. ブラウザで `http://localhost:3000` にアクセスし、アカウントとプロジェクトを作成します（ブラウザのプロキシ設定でも `localhost` が除外されていることを確認してください）。
2. **Project Settings > API Keys** から以下のキーを発行します。
   * Public Key (`pk-lf-...`)
   * Secret Key (`sk-lf-...`)

### Step 3: Open WebUI の連携設定 (`http://localhost:8080`)
1. Open WebUIの「管理者パネル > Functions（またはPipelines）」からLangfuse用のFilter Functionを追加・有効化します。
2. FilterのValve設定に以下を入力します。
   * **Public Key / Secret Key**: Step 2で発行したキー
   * **Host**: **`http://langfuse-web:3000`**（`.env` の `NO_PROXY` に `langfuse-web` を含めているため、プロキシを経由せず直接コンテナ間通信します）
3. トークン数を正確に記録するため、モデル設定の **Capabilities > Usage** にチェックを入れます。

### Step 4: OpenCode の連携設定（ホストPC側）
初回起動時に `@langfuse/opencode-observability-plugin` がnpm経由で自動インストールされるため、ホスト側のシェルで `HTTP_PROXY` / `HTTPS_PROXY` および `NO_PROXY=localhost,127.0.0.1` が有効な状態で `opencode` を起動します。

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

## 6. プロキシ環境特有のトラブルシューティング

* **Open WebUI や OpenCode から Ollama / Langfuse に接続できない（502 / 504 / 403 エラー）**
  * **原因**: `localhost` やコンテナ名（`ollama`, `langfuse-web`）がプロキシサーバーへ送られています。
  * **対策**: `.env` およびホストの `NO_PROXY` / `no_proxy`（大文字・小文字の両方）にすべてのコンテナ名と `localhost,127.0.0.1` が記載されているか確認してください。
* **`ollama pull` や OpenCode のプラグイン取得で SSL/TLS 証明書エラーが出る**
  * **原因**: 社内プロキシのSSLインスペクションによる独自ルート証明書が未登録です。
  * **対策**:
    * ホスト（OpenCode）側: `NODE_EXTRA_CA_CERTS` に社内ルート証明書のパスを指定。
    * コンテナ（Ollama / Open WebUI）側: 証明書を `/usr/local/share/ca-certificates/*.crt` にマウントして `update-ca-certificates` を実行。
* **プロキシにID/パスワード認証が必要な場合**
  * URLを `http://<ユーザー名>:<パスワード>@<プロキシホスト>:<ポート>` の形式で記述してください（パスワードに `@` や `:` 等の記号が含まれる場合はURLエンコードが必要です）。
