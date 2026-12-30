# Docker Compose × Makefile 完全説明資料（全調査・チャットQ&A統合版）

**作成日:** 2026-12-30  
**対象スタック:** OpenCode / Ollama / Open WebUI / Langfuse v3（PostgreSQL, ClickHouse, Redis, MinIO）  
**対象OS:** Ubuntu（Linux） / Docker Compose v2  

本資料は、これまでの Web 調査結果・ソースドキュメント（`README.md` / `README_PROXY.md` / `261229_DockerCompose_Makefile.md` / `261229_makefile_env.md`）・およびチャットでの全質問と回答内容を網羅的に統合した保存版リファレンスです。

---

## 1. はじめに：なぜ Docker Compose に Makefile を組み合わせるのか

コンテナ数や環境（自宅の標準環境、会社のプロキシ環境、GPU 有無など）が増えると、`docker compose -f ... --env-file ... up -d` のようなコマンドは長大化し、打ち間違いや環境設定の取り違えが起きやすくなります。

Ubuntu などの Linux 環境で標準的に使える **GNU Make（`Makefile`）** をタスクランナー兼「実行可能な仕様書」として導入することで、以下のメリットが得られます。

1. **操作の標準化と省力化**: 複雑な `docker compose` コマンドを `make up` や `make logs S=ollama` のような短いコマンドに統一できます。
2. **「実行できる仕様書」としての機能**: `.DEFAULT_GOAL := help` と `##` コメントからの自動ヘルプ生成により、ドキュメントと実装の乖離を防ぎます。
3. **環境切り替えの一元化**: `make up`（自宅用）と `make up ENV=proxy`（社内プロキシ用）のように、同じ `Makefile` で安全に環境を切り替えられます。
4. **AI コーディングエージェントとの高い親和性**: OpenCode や Claude Code などの自律型エージェントに対しても、`make <target>` だけを案内・許可することで、安全かつ一貫した操作を行わせることができます。

---

## 2. Ubuntu での前提環境準備

Ubuntu 環境では `make` が未導入の場合があるため、必要に応じてインストールします（GitHub Actions の `ubuntu-latest` 等には標準搭載されています）。

```bash
# make のみインストールする場合
sudo apt update && sudo apt install -y make

# ビルドツール一式（gcc, make 等）を入れる場合
sudo apt update && sudo apt install -y build-essential
```

また、現在の標準はハイフンなしの Docker Compose v2（`docker compose`）です。

- 参考: [docker compose - マルチコンテナアプリを定義・実行する (Bash道)](https://bashdo.com/post/docker-compose/)

---

## 3. 全体アーキテクチャとプロキシ通信の考え方（自宅 / 社内プロキシ）

OpenCode・Ollama・Open WebUI・Langfuse を連携させる構成では、**自宅環境（プロキシなし）**と**社内プロキシ環境**で以下の違いを押さえる必要があります。

- **自宅用（標準構成）**: Docker Compose の共通ネットワーク上で Ollama・Open WebUI・Langfuse を起動し、OpenCode からはローカルエンドポイント（`http://localhost:11434/v1` / `http://localhost:3000`）へ直接接続します。OpenCode 側は `@langfuse/opencode-observability-plugin` を用いてプロンプトやツール呼び出し・トークン消費量を Langfuse へ送信します。
- **会社のプロキシ環境**: Docker デーモンへのプロキシ設定（`/etc/systemd/system/docker.service.d/http-proxy.conf`）に加え、**コンテナ間・ローカル内部通信が社内プロキシへ迂回されないよう `NO_PROXY` を各コンテナおよびホストに明示的に設定すること**が最重要です。

### 3.1 通信経路とプロキシ要否の一覧

| 通信元 → 通信先 | 用途 | 社内プロキシ経由 |
| :--- | :--- | :--- |
| **Docker Daemon** → Docker Hub / GHCR | コンテナイメージの取得 | **必要** |
| **Ollama** → Ollama Registry (`registry.ollama.ai`) | モデルのダウンロード（`ollama pull`） | **必要** |
| **Open WebUI** → PyPI / HuggingFace | プラグイン依存関係・埋め込みモデル取得 | **必要** |
| **OpenCode** → npm レジストリ | `@langfuse/opencode-observability-plugin` 取得 | **必要** |
| **OpenCode（ホスト）** → `localhost:11434` / `localhost:3000` | Ollama 推論 / Langfuse トレース送信 | **不要（`NO_PROXY` 必須）** |
| **Open WebUI（コンテナ）** → `ollama:11434` / `langfuse-web:3000` | Ollama 推論 / Langfuse トレース送信 | **不要（`NO_PROXY` 必須）** |
| **Langfuse Web/Worker** → `postgres` / `clickhouse` / `minio` / `redis` | 内部 DB・ストレージ通信 | **不要（`NO_PROXY` 必須）** |

Open WebUI や OpenCode から Ollama・Langfuse への内部通信が誤ってプロキシサーバーへ送られると、**403 / 502 / 504 エラー**の原因になります。

---

## 4. ディレクトリ構成と Compose 分割・環境切り替えパターン

### 4.1 推奨ディレクトリ構成（環境変数ファイル切り替え方式）

作業用ディレクトリ（`llm-stack/`）に共通の `docker-compose.yml` と `Makefile` を配置し、環境ごとの差異を `.env` と `.env.proxy` に分離します。

```text
llm-stack/
├── Makefile
├── docker-compose.yml
├── .env                 # 自宅環境用
├── .env.proxy           # 社内プロキシ環境用
└── company-root-ca.crt  # (任意) 社内プロキシのルート証明書
```

### 4.2 構成規模に応じた 2 つの設計パターン

#### パターンA：環境変数ファイル（`--env-file`）で切り替える設計（本構成の推奨）
- `ENV ?= home` をデフォルトとし、`ENV=proxy` 指定時に `ifeq` で `.env.proxy` を選択して `docker compose --env-file $(ENV_FILE)` を実行します。
- 必要に応じて `-f compose.yaml -f compose.proxy.yaml` のように Override ファイルを併用することもできます。

#### パターンB：責務ごとに Compose ファイルを分割する設計
サービスが増えてきた場合、`infra`（DB や Ollama 等の基盤）と `app`（Open WebUI や Langfuse 等のアプリ）のように Compose ファイルを分割し、外部ネットワーク（`external: true`）で接続します。`Makefile` 側でネットワーク作成の冪等性を担保できます。

```makefile
NETWORK = ai-network
INFRA   = docker-compose.infra.yaml
APP     = docker-compose.app.yaml

.PHONY: network infra-up app-up all-up all-down

network: ## 共通 Docker ネットワークを作成（未作成時のみ）
	docker network inspect $(NETWORK) >/dev/null 2>&1 || docker network create $(NETWORK)

infra-up: network ## 基盤系コンテナ（Ollama, DB等）を起動
	docker compose -f $(INFRA) up -d

app-up: network ## アプリ系コンテナ（Open WebUI, Langfuse等）を起動
	docker compose -f $(APP) up -d

all-up: infra-up app-up ## すべてのスタックを起動

all-down: ## すべてのスタックを停止
	docker compose -f $(APP) down
	docker compose -f $(INFRA) down
```

- 参考: [Docker Composeを責務で分割する実践設計 (Qiita)](https://qiita.com/mtkoh9/items/f7371c28f991e8eeb42e)
- 参考: [Docker Compose 実践ガイド — 環境分離・変数管理・よくあるハマりどころまで (Zenn)](https://zenn.dev/76hata/articles/docker-compose-practical-guide)

---

## 5. Makefile の実装解説と具体的な記述例（テンプレート）

### 5.1 実務で押さえるべき Makefile の設計要素

- **`SHELL := /bin/bash` の明記**: Ubuntu の既定シェル `/bin/sh`（`dash`）では `read -p` などの bash 構文がエラーになるため、冒頭で指定します。
- **`.DEFAULT_GOAL := help` と `##` コメント自動抽出**: 引数なしで `make` を実行したときに、コメント付きのターゲット一覧を見やすく表示します。
- **`.PHONY` 宣言**: ファイル生成を目的としないターゲット名と同名のディレクトリやファイルが存在しても、確実にコマンドが実行されるようにします。
- **`ifndef` による必須引数チェック**: サービス指定が必要なターゲットで引数が抜けた場合に、使い方を含めてエラー終了させます。
- **破壊的操作の実行前ガード**: ボリューム削除（`down -v`）の前に確認プロンプトを挟み、データ消失を防ぎます。

### 5.2 AI スタック向け `Makefile` 完全テンプレート（自宅 / プロキシ両対応）

> ⚠️ **注意:** `Makefile` のレシピ行（コマンド部分）は、半角スペースではなく**必ずタブ（Tab）文字**でインデントしてください。

```makefile
SHELL := /bin/bash
.DEFAULT_GOAL := help

# 環境の切り替え（デフォルト: home / プロキシ環境: ENV=proxy）
ENV ?= home
ifeq ($(ENV),proxy)
	ENV_FILE := .env.proxy
else
	ENV_FILE := .env
endif

COMPOSE := docker compose --env-file $(ENV_FILE)
MODEL ?= qwen3.5

.PHONY: help up down restart ps logs logs-service config pull model-status health update-ca clean

help: ## 利用可能なコマンド一覧を表示
	@grep -hE '^[a-zA-Z0-9_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-16s\033[0m %s\n", $$1, $$2}'

up: ## コンテナをバックグラウンドで起動 (例: make up ENV=proxy)
	@echo "Using env file: $(ENV_FILE)"
	$(COMPOSE) up -d

down: ## コンテナを停止・削除
	$(COMPOSE) down

restart: ## コンテナを再起動
	$(COMPOSE) restart

ps: ## 起動中のコンテナ一覧と状態を表示
	$(COMPOSE) ps

logs: ## 全サービスまたは指定サービスのログを表示 (例: make logs S=ollama)
	$(COMPOSE) logs -f $(S)

logs-service: ## 必須引数付きで特定サービスのログを表示 (例: make logs-service svc=langfuse-web)
ifndef svc
	$(error 引数 svc が指定されていません。例: make logs-service svc=ollama)
endif
	$(COMPOSE) logs -f $(svc)

config: ## 展開後の docker compose 設定を確認
	$(COMPOSE) config

pull: ## Ollamaモデルを取得 (例: make pull MODEL=qwen3.5)
	docker exec -it ollama ollama pull $(MODEL)

model-status: ## Ollamaにロード・保存されているモデル一覧を確認
	docker exec -it ollama ollama list

health: ## 各サービス (Ollama / Open WebUI / Langfuse) の疎通確認
	@echo "--- Ollama (11434) ---"
	@curl -sf http://localhost:11434/api/tags >/dev/null && echo "OK" || echo "NG"
	@echo "--- Open WebUI (8080) ---"
	@curl -sf http://localhost:8080 >/dev/null && echo "OK" || echo "NG"
	@echo "--- Langfuse (3000) ---"
	@curl -sf http://localhost:3000/api/public/health >/dev/null && echo "OK" || echo "NG"

update-ca: ## [プロキシ環境向け] Ollamaコンテナ内の社内ルート証明書を更新して再起動
	docker exec -it ollama update-ca-certificates
	$(COMPOSE) restart ollama

clean: ## コンテナとボリュームを完全削除（確認あり）
	@read -p "すべてのコンテナとデータ(Ollama/DB等)を削除しますか？ [y/N]: " ans; \
	if [ "$$ans" = "y" ] || [ "$$ans" = "Y" ]; then \
		$(COMPOSE) down -v; \
	else \
		echo "キャンセルしました。"; \
	fi
```

### 5.3 基本的な実行コマンド例

```bash
# コマンド一覧を確認
make

# 自宅環境で起動し、モデルをダウンロードして疎通確認
make up
make pull
make health

# 会社のプロキシ環境で起動（設定展開結果の確認も含む）
make config ENV=proxy
make up ENV=proxy

# 別モデルを取得・一覧確認
make pull MODEL=llama3.2
make model-status

# 特定サービス（例: langfuse-web）のログだけ確認
make logs S=langfuse-web
```

---

## 6. `.env` と `.env.proxy` の差分テンプレート全文と設定ポイント

自宅環境向けの **`.env`** と社内プロキシ環境向けの **`.env.proxy`** の差分は、**プロキシ関連の環境変数（`HTTP_PROXY` / `HTTPS_PROXY` / `NO_PROXY`）の有無**にあります。DB・ストレージ・Langfuse の認証および暗号化キーの設定項目は両環境で共通です。

### 6.1 主な差分一覧

| 設定項目 | `.env`（自宅用） | `.env.proxy`（社内プロキシ環境用） |
| :--- | :--- | :--- |
| **`HTTP_PROXY` / `HTTPS_PROXY`** | 不要（または空文字 `""`） | 社内プロキシの URL を指定 |
| **`NO_PROXY`** | 不要（または空文字 `""`） | `localhost`, `127.0.0.1` および全コンテナ名を指定 |
| **PostgreSQL / ClickHouse / Redis / MinIO** | 共通 | 共通 |
| **Langfuse 認証・暗号化キー** | 共通（`openssl rand -hex 32` 等で生成） | 共通（`openssl rand -hex 32` 等で生成） |

### 6.2 `.env`（自宅用テンプレート全文）

`NEXTAUTH_SECRET`・`SALT`・`ENCRYPTION_KEY` は `openssl rand -hex 32` 等で生成したランダムな文字列に書き換えて使用します。

```env
# ==========================================
# PostgreSQL
# ==========================================
POSTGRES_USER=postgres
POSTGRES_PASSWORD=postgres_password_change_me
POSTGRES_DB=langfuse

# ==========================================
# ClickHouse
# ==========================================
CLICKHOUSE_USER=clickhouse
CLICKHOUSE_PASSWORD=clickhouse_password_change_me

# ==========================================
# Redis
# ==========================================
REDIS_AUTH=redis_password_change_me

# ==========================================
# MinIO (S3互換ストレージ)
# ==========================================
MINIO_ROOT_USER=minio
MINIO_ROOT_PASSWORD=minio_password_change_me

# ==========================================
# Langfuse 認証・暗号化キー (openssl rand -hex 32 等で生成)
# ==========================================
NEXTAUTH_SECRET=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
SALT=fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210
ENCRYPTION_KEY=0000000000000000000000000000000000000000000000000000000000000000
```

### 6.3 `.env.proxy`（社内プロキシ環境用テンプレート全文）

上記の共通設定の先頭に、プロキシ設定とコンテナ間通信を除外するための `NO_PROXY` を追加した構成です。

```env
# ==========================================
# 社内プロキシ設定（環境に合わせて書き換え）
# ==========================================
HTTP_PROXY=http://<プロキシホスト>:<ポート>
HTTPS_PROXY=http://<プロキシホスト>:<ポート>

# コンテナ名・ローカルアドレスをプロキシ対象から除外
NO_PROXY=localhost,127.0.0.1,ollama,open-webui,langfuse-web,langfuse-worker,postgres,clickhouse,minio,redis

# ==========================================
# PostgreSQL
# ==========================================
POSTGRES_USER=postgres
POSTGRES_PASSWORD=postgres_password_change_me
POSTGRES_DB=langfuse

# ==========================================
# ClickHouse
# ==========================================
CLICKHOUSE_USER=clickhouse
CLICKHOUSE_PASSWORD=clickhouse_password_change_me

# ==========================================
# Redis
# ==========================================
REDIS_AUTH=redis_password_change_me

# ==========================================
# MinIO (S3互換ストレージ)
# ==========================================
MINIO_ROOT_USER=minio
MINIO_ROOT_PASSWORD=minio_password_change_me

# ==========================================
# Langfuse 認証・暗号化キー (openssl rand -hex 32 等で生成)
# ==========================================
NEXTAUTH_SECRET=0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef
SALT=fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210
ENCRYPTION_KEY=0000000000000000000000000000000000000000000000000000000000000000
```

### 6.4 設定時の注意点

- **認証が必要なプロキシの場合**: URL を `http://<ユーザー名>:<パスワード>@<プロキシホスト>:<ポート>` の形式で記述します（パスワードに `@` や `:` などの記号が含まれる場合は URL エンコードが必要です）。
- **`NO_PROXY` の漏れに注意**: Open WebUI から Ollama・Langfuse への通信や、Langfuse 内部の DB 通信までプロキシ経由になると 502 / 504 / 403 エラーの原因になるため、コンテナ名を漏れなく `NO_PROXY` に含めることが重要です。
- **1 つの `docker-compose.yml` を両環境で共有する場合**: プロキシ対応版の `docker-compose.yml` では `HTTP_PROXY: ${HTTP_PROXY}` のように変数を参照するため、自宅用の `.env` 側にも `HTTP_PROXY=` / `HTTPS_PROXY=` / `NO_PROXY=` を空欄で定義しておくと切り替え時の未定義警告を防げます。
- **Open WebUI の Langfuse 接続先**: Filter（Valve 設定）の Host には `http://langfuse-web:3000` を指定します。`NO_PROXY` に `langfuse-web` を含めることで、プロキシを経由せず直接コンテナ間通信します。

---

## 7. 運用時のトラブルシューティング & Ubuntu / Make ハマりどころ

### 7.1 Ubuntu / Make 特有のハマりどころ

| 症状 / エラー | 原因 | 対処法 |
| :--- | :--- | :--- |
| `*** missing separator. Stop.` | レシピ行の字下げが半角スペースになっている | **必ず Tab 文字**でインデントする（`.editorconfig` に `[Makefile]` `indent_style = tab` を記載すると安全） |
| `make: 'test' is up to date.` | ターゲット名と同名のファイルやディレクトリが存在する | 該当ターゲットを `.PHONY:` に追加する |
| `cd` が次の行に引き継がれない | Make はレシピの 1 行ごとに別シェルを起動する | `cd dir && command` のように `&&` や `\` で 1 行に繋ぐ |
| `$HOME` などの環境変数が消える | Make が `$H` として変数展開してしまう | シェルに渡す `$` は `$$HOME` のように `$$` とエスケープする |
| bash 独自の構文がエラーになる | Ubuntu の既定シェルが `/bin/sh` (`dash`) になっている | `Makefile` 冒頭に `SHELL := /bin/bash` を明記する |
| 変更後の展開結果を確認したい | 実行前に変数の展開結果だけ見たい | `make -n <target>`（dry-run）で実行コマンドを確認する |

### 7.2 プロキシ環境特有のトラブルシューティング

1. **Docker イメージの `pull` が `EOF` 等で失敗する**
   - Docker デーモン自体にプロキシ設定が必要です。`/etc/systemd/system/docker.service.d/http-proxy.conf` に `HTTP_PROXY` / `HTTPS_PROXY` / `NO_PROXY` を設定し、`sudo systemctl daemon-reload && sudo systemctl restart docker` を実行します。
2. **`ollama pull` や OpenCode プラグイン取得で SSL/TLS 証明書エラーが出る**
   - 社内プロキシの SSL インスペクションによる独自ルート証明書が未登録です。
   - **ホスト（OpenCode）側**: `~/.bashrc` 等で `export NODE_EXTRA_CA_CERTS="/path/to/company-root-ca.crt"` を指定します。
   - **コンテナ（Ollama / Open WebUI）側**: 証明書を `/usr/local/share/ca-certificates/*.crt` へマウントし、`make update-ca` で反映・再起動します。Open WebUI で Python の SSL エラーが出る場合は `REQUESTS_CA_BUNDLE` や `SSL_CERT_FILE` に `/etc/ssl/certs/ca-certificates.crt` を指定します。
---

## 8. 付録：チャットでの質問と回答（Q&A 完全収録）

本セクションでは、これまでのチャットで質問された内容と回答をすべて収録しています。

### Q1. `.md` ファイルをノートブックに追加したい

**回答:**
Gemini Notebook では、**`.md`（Markdown）ファイルを直接ソースとして追加**することができます（1 ソースあたり最大 50 万文字または 200MB まで対応）。

- **追加手順:**
  1. 「ソース」パネル（モバイルアプリの場合は画面下部の「ソース」タブ）を開きます。
  2. 「ソースを追加」（または「+」アイコン）を選択します。
  3. 「ファイル」（または「アップロード」/「Google ドライブ」）から `.md` ファイルを選んでアップロードします。
- **代替手段:** ファイル内のテキストをコピーして「テキストの貼り付け」から直接ソースとして追加することも可能です。
- **公式ヘルプ:** [Gemini Notebook ソース追加ヘルプガイド](https://support.google.com/notebooklm/answer/16215270)

---

### Q2. Google Drive のファイルがソースに追加できない

**回答:**
Google Drive のファイルがソースに追加できない場合、主な原因と回避策は以下のとおりです。

- **主な原因と確認事項:**
  1. **アクセス権限・アカウントの不一致**: ログイン中の Google アカウントと Drive ファイルの権限が一致しているか、「閲覧権限」以上が付与されているか、Google Workspace 管理者の制限で外部連携がブロックされていないか確認します。
  2. **対応形式・サイズ制限**: 対応形式（Google ドキュメント、スライド 100 枚まで、スプレッドシート 10 万トークンまで、PDF、TXT、`.md`、`.docx`、`.pptx`、CSV 等）に該当するか、1 ソース上限（50 万文字 / 200MB）を超えていないか確認します。暗号化・保護された PDF 等は追加できません。
- **回避策:**
  1. 一度 PDF や `.docx` / `.pptx` 等としてローカルにダウンロードし、「ソースを追加」＞「ファイル」からアップロードする。
  2. ファイル内のテキストをコピーし、「テキストの貼り付け」から追加する。
- **公式ヘルプ:** [Gemini Notebook ヘルプセンターガイド](https://support.google.com/notebooklm/answer/16215270)

---

### Q3. 指定した Google ドキュメント（`README.md` / `README_PROXY.md`）をソースに追加

**回答:**
ご指定の 2 つの Google ドキュメント（`README.md`：自宅環境向けの OpenCode + Ollama + Open WebUI + Langfuse v3 Docker Compose 構成ガイド、`README_PROXY.md`：社内プロキシ環境向けの同構成ガイド）をノートブックのソースに追加しました。

---

### Q4. OpenCode・Ollama・Open WebUI・Langfuse を Docker で連携する方法（自宅用・会社プロキシ環境）の Web 調査

**回答:**
自宅用（標準環境）および会社のプロキシ環境の 2 事例について Web 調査を実施しました。
- **自宅用（標準構成）**: `docker-compose.yml` で Ollama、Open WebUI、Langfuse を一元起動し、OpenCode からローカルエンドポイント（`http://localhost:11434/v1` / `http://localhost:3000`）経由でモデル実行・トレース収集を行います。
- **会社のプロキシ環境対応**: `/etc/systemd/system/docker.service.d/http-proxy.conf` による Docker デーモンの `HTTP_PROXY` 設定と、コンテナ内の `NO_PROXY` 設定による内部通信エラー（403/502）の回避策が重要です。
- **OpenCode & Langfuse プラグイン連携**: `@langfuse/opencode-observability-plugin` を利用して、ターミナル上のエージェントのプロンプト・ツール呼び出し・トークン消費量を Langfuse へ送信・監視します。

---

### Q5. Docker Compose などを Ubuntu の Makefile などで管理・実行する実例の Web 調査

**回答:**
Ubuntu での `make` 導入手順、`.DEFAULT_GOAL := help` と `##` コメントによるヘルプ自動生成、`.PHONY` 指定、破壊的操作ガード、`ifndef` による必須引数チェック、ヘルスチェック統合、責務ごとの Compose ファイル分割と外部ネットワーク自動作成、`ENV=proxy` による環境切り替え、AI・LLM 開発環境での活用、Ubuntu/Make ハマりどころ対策を調査し、`261229_.md`（ソース名: `261229_DockerCompose_Makefile.md`）として出力・追加しました。

---

### Q6. Makefile の具体的な記述例

**回答:**
[第5章（5.2 AI スタック向け `Makefile` 完全テンプレート）](#52-ai-スタック向け-makefile-完全テンプレート自宅--プロキシ両対応) に記載のとおり、`ENV=proxy` による `.env` / `.env.proxy` 切り替え、`make pull`、`make health`、`make update-ca`、`make clean`、`make help` 自動生成を備えた実践 `Makefile` を提示しました。

---

### Q7. `.env` や `.env.proxy` の具体的な差分テンプレート

**回答:**
[第6章（`.env` と `.env.proxy` の差分テンプレート全文と設定ポイント）](#6-env-と-envproxy-の差分テンプレート全文と設定ポイント) に記載のとおり、両ファイルの差分一覧、`.env` / `.env.proxy` の全文テンプレート、認証プロキシ・`NO_PROXY`・空欄定義の注意点を提示し、`261229_makefile_env.md` として出力・追加しました。

---

## 9. 参考リンク一覧（URL 付き）

### Makefile × Docker Compose 実践ガイド
1. [Makefile で開発コマンドを整理する ― help 自動生成から CI 共通化まで (Qiita)](https://qiita.com/Akinori901/items/5e3f991bc86610ad7cc6)
2. [Makefile作成のすゝめ #Docker (Qiita)](https://qiita.com/Kounan/items/6ebaf60e3c2254765043)
3. [Docker Composeを責務で分割する実践設計 (Qiita)](https://qiita.com/mtkoh9/items/f7371c28f991e8eeb42e)
4. [MakefileでDocker開発を効率化する (Qiita)](https://qiita.com/uno_ha07/items/a5d97067952163cbc83e)
5. [Makefile で環境構築を確実に一瞬で終わらせる話 (Zenn)](https://zenn.dev/lovegraph/articles/d8736faadc0ecc)
6. [Docker Compose 実践ガイド — 環境分離・変数管理・よくあるハマりどころまで (Zenn)](https://zenn.dev/76hata/articles/docker-compose-practical-guide)
7. [5分で作る「Makefile」 for docker-compose (BuildersIO)](https://build.yoku.co.jp/articles/ilc0lk0wl4)
8. [docker compose - マルチコンテナアプリを定義・実行する (Bash道)](https://bashdo.com/post/docker-compose/)

### AI・LLM 開発環境 × Docker Compose / Makefile
9. [A Complete Guide to Building an AI Assistant Environment with Docker Compose (wakatchi.dev)](https://wakatchi.dev/en/docker-compose-ai-assistant-environment/)
10. [Claude Codeが自律的に開発を進めるための環境構築ガイド (note)](https://note.com/brave_quince241/n/n92bec46b5716)
11. [OpenCode × Ollama でローカル完結のセルフホスト型コーディングエージェントを構築する (Qiita)](https://qiita.com/kai_kou/items/16362b2eacb9d597f3d4)
12. [【MOA】社内向けAI Web UI構築ガイド：open webui + pipeline + langfuse (Zenn)](https://zenn.dev/sunwood_ai_labs/articles/moa-internal-ai-web-ui-guide-open-webui-pipeline)
13. [openwebui-langfuse integration repository (GitHub)](https://github.com/karaketir16/openwebui-langfuse)

### Langfuse 公式ドキュメント
14. [Langfuse Integration with OpenWebUI (Langfuse Documentation)](https://langfuse.com/integrations/no-code/openwebui)
15. [OpenCode tracing with Langfuse (Langfuse Documentation)](https://langfuse.com/integrations/developer-tools/opencode)
16. [Ollama Observability and Tracing for Local LLMs (Langfuse Documentation)](https://langfuse.com/integrations/model-providers/ollama)
17. [Docker Compose Deployment (Self-Hosted) (Langfuse Documentation)](https://langfuse.com/self-hosting/deployment/docker-compose)

### プロキシ環境構築・トラブルシューティング
18. [邪悪なプロキシ環境下でローカルLLMを構築した話 (Qiita)](https://qiita.com/akmt-ishii/items/8b30d8d3625dcda19122)
19. [Ollama + Open WebUI を NVIDIA GPU + プロキシ環境下で動かす手順まとめ (Qiita)](https://qiita.com/kiwsdiv/items/4141367fd588df5754ee)

### Gemini Notebook 公式ヘルプ
20. [Add or discover new sources for your notebook (Gemini Notebook Help Center)](https://support.google.com/notebooklm/answer/16215270)
