# Docker Compose 基本的な使い方

[Docker Compose](https://docs.docker.com/compose/) は、`compose.yaml`（または `docker-compose.yml`）に記述した構成をもとに、複数コンテナの起動・ネットワーク作成・停止をまとめて扱う公式ツールです。現在はスペース区切りの V2（`docker compose`）が標準であり、旧 V1（`docker-compose`）はサポートが終了しています。

---

## 1. 設定ファイル（`compose.yaml`）の作成

プロジェクトのルートディレクトリに `compose.yaml` を作成します。V2 ではファイル先頭の `version:` の記述は不要です。

```yaml
services:
  web:
    image: nginx
    ports:
      - "8080:80"
    depends_on:
      - cache
  cache:
    image: redis:7-alpine
```

### 主な設定項目

* **`services`**: コンテナ単位の定義です。ここで指定したサービス名（例: `web`, `cache`）が、Compose が自動生成する内部ネットワーク上のホスト名になります。
* **`image` / `build`**: Docker Hub などの既存イメージを指定する（`image`）か、ローカルの `Dockerfile` からビルドする（`build`）かを指定します。
* **`ports`**: `"ホスト側ポート:コンテナ側ポート"` の形式でポートを公開します。数値変換による意図しない挙動を防ぐため、ダブルクォーテーションで囲むのが安全です。
* **`volumes`**: データの永続化やホスト側ディレクトリのマウント（名前付きボリュームやバインドマウント）を設定します。
* **`environment` / `env_file`**: コンテナ内に渡す環境変数を直接記述（`environment`）または外部ファイルから読み込み（`env_file`）ます。
* **`depends_on`**: コンテナの起動順序を指定します。アプリケーションの起動完了まで待機させたい場合は、`healthcheck` と併用する必要があります。

---

## 2. よく使う基本コマンド

`compose.yaml` が存在するディレクトリで以下のコマンドを実行します。

| コマンド | 用途 |
| :--- | :--- |
| `docker compose up -d` | ネットワークの作成とコンテナのバックグラウンド起動 |
| `docker compose up -d --build` | イメージを再ビルドしてからバックグラウンド起動 |
| `docker compose ps` | 管理中のコンテナの一覧と状態確認 |
| `docker compose logs -f` | コンテナの標準出力ログをリアルタイムで追跡表示 |
| `docker compose exec web sh` | 起動中の指定コンテナ（`web`）に入ってシェル操作 |
| `docker compose stop` | コンテナのみを一時停止（削除はしない） |
| `docker compose down` | コンテナとネットワークを停止・削除（名前付きボリュームは保持） |
| `docker compose down -v` | コンテナ・ネットワークに加えて名前付きボリュームもまとめて削除 |

---

## 3. つまずきやすいポイント

* **差分更新の仕組み**: `compose.yaml` の内容を編集したあと、再度 `docker compose up -d` を実行すると、変更があったコンテナだけが自動的に再作成・反映されます。
* **`.env` ファイルの役割**: プロジェクトルートに `.env` を配置すると、`compose.yaml` 内の `${変数名}` の展開に自動利用されます。コンテナ内部へ環境変数として渡したい場合は `environment` または `env_file` を明示的に指定します。
* **適用範囲**: Docker Compose は単一ホスト（1台のマシン）での開発や小規模運用向けです。複数サーバーにまたがる分散配置や自動スケーリングには Kubernetes などのオーケストレーターが適しています。

---

## 参考リンク

* [Docker Compose 公式ドキュメント（英語）](https://docs.docker.com/compose/)
* [Docker 公式ドキュメント：Compose の使用（日本語）](https://docs.docker.jp/get-started/08_using_compose.html)
* [Compose File リファレンス（英語）](https://docs.docker.com/reference/compose-file/)
* [Zenn：Docker Compose 入門](https://zenn.dev/engineer_k/articles/3adb75c36d5f6c)
