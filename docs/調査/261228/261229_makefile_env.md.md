# 261229_makefile_env.md

Makefile・.env・.env.proxy テンプレート集（自宅用 / 社内プロキシ環境両対応）

対象スタック: OpenCode / Ollama / Open WebUI / Langfuse v3 (PostgreSQL, ClickHouse, Redis, MinIO)
作成日: 2026-12-29


--------------------------------------------------------------------------------

1. ディレクトリ構成

作業用ディレクトリ（llm-stack/）に、共通の docker-compose.yml と Makefile、および環境別の .env / .env.proxy を配置します。


--------------------------------------------------------------------------------

2. Makefile の具体的な記述例

⚠️ 注意: Makefile のレシピ行（コマンド部分）は、半角スペースではなく必ずタブ（Tab）文字でインデントしてください。

## この Makefile のポイント

自宅用とプロキシ環境の切り替え（ENV=proxy）: make up（.env 使用）と make up ENV=proxy（.env.proxy 使用）だけで環境を切り替えられます。

Ollama モデルの取得（make pull）: デフォルトで qwen3.5 を取得し、make pull MODEL=llama3.2 のように上書き可能です。

プロキシ環境特有の SSL 証明書エラー対策（make update-ca）: 社内プロキシの SSL インスペクションによる x509: certificate signed by unknown authority エラーが出た際、コンテナにマウントしたルート証明書を反映して再起動します。

疎通確認（make health）: Ollama（11434）、Open WebUI（8080）、Langfuse Web（3000）の 3 つのエンドポイントへ一括でヘルスチェックを行います（※ホスト側の NO_PROXY に localhost,127.0.0.1 が設定されている前提）。

ヘルプの自動生成（make / make help）: 各ターゲット行の ## 以降のコメントを自動で一覧表示します。

## よく使うコマンド例


--------------------------------------------------------------------------------

3. .env と .env.proxy の差分テンプレート

## 主な差分一覧


--------------------------------------------------------------------------------

## .env（自宅用テンプレート）

NEXTAUTH_SECRET・SALT・ENCRYPTION_KEY は openssl rand -hex 32 等で生成したランダムな文字列に書き換えて使用します。


--------------------------------------------------------------------------------

## .env.proxy（社内プロキシ環境用テンプレート）

上記の共通設定の先頭に、プロキシ設定とコンテナ間通信を除外するための NO_PROXY を追加した構成です。


--------------------------------------------------------------------------------

## 設定時の注意点

認証が必要なプロキシの場合: URL を http://<ユーザー名>:<パスワード>@<プロキシホスト>:<ポート> の形式で記述します（パスワードに @ や : などの記号が含まれる場合は URL エンコードが必要です）。

NO_PROXY の漏れに注意: Open WebUI から Ollama・Langfuse への通信や、Langfuse 内部の DB 通信までプロキシ経由になると 502 / 504 / 403 エラーの原因になるため、コンテナ名を漏れなく NO_PROXY に含めることが重要です。

1つの docker-compose.yml を両環境で共有する場合: プロキシ対応版の docker-compose.yml では HTTP_PROXY: ${HTTP_PROXY} のように変数を参照するため、自宅用の .env 側にも HTTP_PROXY= / HTTPS_PROXY= / NO_PROXY= を空欄で定義しておくと切り替え時の警告を防げます。


--------------------------------------------------------------------------------

4. 参考リンク一覧

Langfuse Integration with OpenWebUI (Langfuse Documentation)

OpenCode tracing with Langfuse (Langfuse Documentation)

Docker Compose 実践ガイド — 環境分離・変数管理・よくあるハマりどころまで (Zenn)

Makefile で開発コマンドを整理する ― help 自動生成から CI 共通化まで (Qiita)

邪悪なプロキシ環境下でローカルLLMを構築した話 (Qiita)

Ollama + Open WebUI を NVIDIA GPU + プロキシ環境下で動かす手順まとめ (Qiita)

A Complete Guide to Building an AI Assistant Environment with Docker Compose (wakatchi.dev)
