# Ubuntu 26.04 の Nautilus で `/root/.ollama` を管理者権限で開く方法

Ubuntu 26.04 のファイルマネージャー（Nautilus）で `root` 所有のディレクトリ（`/root/.ollama` など）にアクセスする際は、`sudo nautilus` ではなく GVfs の **`admin://` プロトコル** を利用するのが安全で標準的な手順です。

---

## 1. 方法1：Nautilus のアドレスバーから直接開く（推奨）

追加パッケージのインストール不要で、最も安全に利用できる方法です。

1. **Nautilus（ファイル）** を起動する
2. キーボードで **`Ctrl` + `L`** を押し、アドレスバーを入力モードに切り替える
3. 以下のパスを入力して **`Enter`** を押す
   ```text
   admin:///root/.ollama
   ```
   ※ `admin://` に続けてパス `/root/.ollama` を指定するため、スラッシュ `/` が3つ並びます。
4. 認証ダイアログが表示されたら、**sudo 権限を持つユーザー自身のパスワード** を入力する

* **隠しフォルダの表示**: `/root` ディレクトリを開いた際に `.ollama` が見えない場合は、**`Ctrl` + `H`** を押すと隠しファイル・フォルダが表示されます。

---

## 2. 方法2：端末（Terminal）から `admin://` 付きで起動する

ターミナル作業の流れから直接 GUI でフォルダを開きたい場合は、以下のコマンドを実行します。

```bash
nautilus admin:///root/.ollama
```

`sudo` は不要です。実行すると自動的に認証ダイアログが表示され、認証後に該当フォルダが開きます。

---

## 3. 方法3：右クリックメニューに「管理者として開く」を追加する

システムディレクトリや `/root` 配下を頻繁に操作する場合は、`nautilus-admin` パッケージを導入すると右クリックメニューから直接開けるようになります。

1. 端末で `nautilus-admin` をインストールする
   ```bash
   sudo apt update && sudo apt install nautilus-admin
   ```
2. Nautilus を再起動して設定を反映させる
   ```bash
   nautilus -q
   ```
3. 以降、任意のフォルダを右クリックすると **「管理者として開く（Open as Administrator）」** が選択可能になります。

---

## 4. 補足：Ollama のモデル保存先パスについて

Linux 環境で公式インストールスクリプトを用いて systemd サービスとして Ollama を導入した場合、標準のモデル保存先は `/root/.ollama` ではなく **`/usr/share/ollama/.ollama`**（モデル本体は `/usr/share/ollama/.ollama/models`）になります。

`/root/.ollama` が存在しない場合や中身が空の場合は、以下のパスでも同様に確認できます。

```text
admin:///usr/share/ollama/.ollama
```

---

## 5. 操作方法の比較まとめ

| 操作方法 | コマンド / 入力内容 | 特徴 |
| :--- | :--- | :--- |
| **アドレスバー入力（推奨）** | `Ctrl`+`L` → `admin:///root/.ollama` | 追加インストール不要で最も手軽・安全 |
| **端末から起動** | `nautilus admin:///root/.ollama` | ターミナルから直接該当ディレクトリを開ける |
| **右クリックメニュー追加** | `sudo apt install nautilus-admin` | 導入後は右クリックのみで管理者として開ける |
| **公式サービス標準パス** | `admin:///usr/share/ollama/.ollama` | systemd 経由の標準インストール時の保存先 |

---

## 6. 参考リンク

* [Ollama 公式ドキュメント：Local FAQ（モデル保存先の仕様）](https://docs.ollama.com/faq)
* [Ollama 公式ドキュメント：Linux インストールガイド](https://docs.ollama.com/linux)
* [Ubuntu Packages：`nautilus-admin`（Ubuntu 26.04 Resolute 対応情報）](https://packages.ubuntu.com/nautilus-admin)
* [Ask Ubuntu：How to open Nautilus as admin using `admin://`](https://askubuntu.com/questions/1171784/how-to-open-nautilus-as-admin-in-ubuntu-19-04)
* [gihyo.jp：第699回 「ファイル（Nautilus）」のさまざまな機能（GVfs の解説）](https://gihyo.jp/admin/serial/01/ubuntu-recipe/0699)
