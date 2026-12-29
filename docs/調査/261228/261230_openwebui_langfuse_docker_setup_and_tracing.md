# Open WebUI & Langfuse（Docker Compose環境）データ管理とトレース連携ガイド

## 1. Langfuseのデータ・アカウントの保存場所

添付の `docker-compose.yml` を実行した際、Langfuse のアカウントや各種データは **Compose ファイルを配置したディレクトリ（ホスト側）のサブフォルダ** にバインドマウントされて永続化されます。

| データ種別 | ホスト側の保存先ディレクトリ | コンテナ内のマウントパス | 担当サービス | 備考 |
| :--- | :--- | :--- | :--- | :--- |
| **アカウント情報・プロジェクト設定・APIキー・プロンプト等** | `./postgres_data` | `/var/lib/postgresql` | `postgres` | `PGDATA` が `/var/lib/postgresql/data/pgdata` に指定されているため、実体は `./postgres_data/data/pgdata` に格納されます。 |
| **トレース・ログ・評価データ（分析データ）** | `./clickhouse_data` | `/var/lib/clickhouse` | `clickhouse` | ログは `./clickhouse_logs` に保存されます。 |
| **大きなイベントペイロード・添付ファイル** | `./rustfs_data` | `/data` | `rustfs` | S3互換オブジェクトストレージ。ログは `./rustfs_logs`、初期バケット設定は `./rustfs-bootstrap/buckets.json` を参照します。 |
| **一時的なジョブキュー・キャッシュ** | 永続化なし（コンテナメモリ上） | — | `redis` | `down` 時に消去されますが、ログインや過去のトレースデータには影響しません。 |

---

## 2. `docker compose down` 後も同じアカウントでログインするための準備・注意点

すでにホスト側の `./postgres_data` 等にバインドマウントする構成になっているため、**通常の `docker compose down` であればデータは消えず、再起動（`docker compose up -d`）後も同じアカウントでログイン可能**です。

確実にデータを引き継ぐため、以下の4点に注意してください。

1. **`.env` ファイル（環境変数）を絶対に削除・変更しない**
   * `docker-compose.yml` 内の `${POSTGRES_USER}`、`${POSTGRES_PASSWORD}`、`${NEXTAUTH_SECRET}`、`${SALT}`、`${ENCRYPTION_KEY}` などが変数化されています。
   * 特に `NEXTAUTH_SECRET`・`SALT`・`ENCRYPTION_KEY` やデータベース接続パスワードが変更されると、既存データの復号や認証、DB接続ができなくなります。`.env` ファイルは必ずバックアップを取って保管してください。
2. **`-v`（`--volumes`）オプションを付けて `down` しない**
   * `docker compose down` のみであれば安全ですが、ボリューム削除オプションを付けて実行すると初期化されるリスクがあるため避けてください。
3. **永続化ディレクトリを削除しない・所有権限を変更しない**
   * 以下のディレクトリおよびファイルをそのまま維持してください（特に ClickHouse の `101:101` や RustFS の `10001:10001` などの所有者権限に注意）。
     * `./postgres_data`
     * `./clickhouse_data`
     * `./rustfs_data`
     * `./rustfs-bootstrap/buckets.json`
4. **PostgreSQL データディレクトリの生成確認**
   * 初回起動後、ホスト側に `./postgres_data/data/pgdata` が生成されていることを確認しておくと安心です。

---

## 3. Open WebUI と Langfuse を連携してチャット履歴を自動トレースする方法

現在の構成では `open-webui` と `langfuse-web` が同じ Docker ネットワーク内に存在するため、外部の Pipelines コンテナを追加せず、**Open WebUI 標準の「Functions（フィルター機能）」** に専用コードを登録するのが最もシンプルで推奨される方法です。

このフィルターを有効化すると、メッセージ送信時（`inlet`）に入力プロンプトとモデル情報を記録し、応答完了時（`outlet`）に AI の回答やトークン数・セッションIDを紐づけて Langfuse へ自動送信します。

### 手順 1：Langfuse 側で API キーを発行する
1. ブラウザで `http://localhost:3000` にアクセスし、Langfuse にログインします。
2. プロジェクトを作成（または既存のプロジェクトを選択）します。
3. 左メニューの **Settings** > **API Keys** から **Create new API keys** をクリックし、以下の2つを控えます。
   * **Public Key**（`pk-lf-...` で始まる文字列）
   * **Secret Key**（`sk-lf-...` で始まる文字列）

### 手順 2：Open WebUI に Langfuse フィルターを登録する
1. ブラウザで `http://localhost:8081` にアクセスし、管理者アカウントでログインします。
2. 左下のプロフィールアイコン > **管理者パネル（Admin Panel）** > **関数（Functions）** を開きます。
3. **「+」（新規作成）** > **New Function** をクリックします。
4. Open WebUI 公式ガイド（[Langfuse Integration with Open WebUI](https://docs.openwebui.com/tutorials/integrations/monitoring/langfuse/)）に掲載されているフィルターコードをそのまま貼り付けて **保存（Save）** します。
   * コード先頭に `requirements: langfuse~=3.11` と記述されているため、保存時に必要な Python SDK が自動インストールされます（完了まで数十秒かかります）。
   * ※Langfuse Python SDK v4 は Open WebUI 本体の OpenTelemetry パッケージと競合するため、公式ガイド通り v3 系（`langfuse~=3.11`）を使用します。

#### （参考）フィルターの基本構造
独自に処理を追加・カスタマイズしたい場合、Open WebUI のフィルターは以下の `inlet` と `outlet` の2つのメソッドで構成されます。

```python
class Filter:
    async def inlet(self, body: dict, __metadata__: dict) -> dict:
        # 送信前の body["messages"] やモデル・ユーザー情報を取得してトレースを開始
        return body

    async def outlet(self, body: dict, __metadata__: dict) -> dict:
        # 応答後の body["messages"][-1] やトークン数を保存してトレースを完了
        return body
```

### 手順 3：Valves（接続先・APIキー）と適用範囲を設定する
1. **関数（Functions）** 一覧で作成したフィルターの右側にある **歯車アイコン（Valves）** をクリックします。
2. 以下の3項目を入力して保存します。
   * **Public Key:** 手順 1 で取得した `pk-lf-...`
   * **Secret Key:** 手順 1 で取得した `sk-lf-...`
   * **Host:** `http://langfuse-web:3000`
     * ※`localhost:3000` ではなく、Compose ファイル内のサービス名 `langfuse-web` を指定するのがポイントです（クラウド版を利用する場合は `https://cloud.langfuse.com`）。
3. フィルターの **有効化スイッチをオン** にします。
4. トレースを適用する範囲を設定します。
   * **すべてのモデルで自動記録する場合:** フィルター右側の **`⋮` メニュー** から **グローバル（Global）** をオンにします。
   * **特定のモデルのみ記録する場合:** **ワークスペース（Workspace）** > **モデル（Models）** で対象モデルを編集し、`Filters` に追加します。

### 手順 4：Langfuse 画面でトレースを確認する
1. Open WebUI のチャット画面でメッセージを送信し、モデルから返信を得ます。
2. Langfuse（`http://localhost:3000`）の左メニュー **Tracing** を開くと、入力プロンプト配列・AI の出力結果・使用モデル名・応答時間・ユーザー情報が記録されていることを確認できます。
3. チャットのスレッド ID が `session_id` として自動付与されるため、同じ会話内のやり取りをセッション単位で追跡できます。

---

## 4. 参考公式ドキュメント・リンク集

* [Open WebUI 公式ドキュメント：Langfuse 連携ガイド（Filter 関数コード・セットアップ手順）](https://docs.openwebui.com/tutorials/integrations/monitoring/langfuse/)
* [Open WebUI 公式ドキュメント：Integrations 一覧](https://docs.openwebui.com/tutorials/integrations/)
* [Langfuse 公式ドキュメント：OpenWebUI 連携概要](https://langfuse.com/integrations/no-code/openwebui)
* [Langfuse 公式ドキュメント：Docker Compose セルフホストガイド（バックアップ・環境変数）](https://langfuse.com/self-hosting/deployment/docker-compose)
* [Langfuse 公式ドキュメント：セルフホスト概要（v4 / v3 構成）](https://langfuse.com/self-hosting)
* [Langfuse 公式エンジニアリングガイド：単一VM・Docker Compose 運用とバックアップ](https://langfuse.com/resources/engineering/self-host-langfuse-small-team-and-byo-clickhouse)
* [GitHub - langfuse/langfuse（公式 docker-compose.yml リポジトリ）](https://github.com/langfuse/langfuse/blob/main/docker-compose.yml)
