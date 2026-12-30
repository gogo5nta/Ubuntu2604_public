# Ubuntu フォルダ圧縮・解凍コマンド早見表

作成日: 2026-12-30

Ubuntuのターミナルでフォルダ（ディレクトリ）を圧縮・解凍する際の基本コマンドと、実務でよく使うオプション・トラブル対策をまとめました。

---

## 1. 形式別の基本コマンド早見表

| 形式 | 圧縮コマンド | 解凍コマンド | 主な用途・特徴 |
| :--- | :--- | :--- | :--- |
| **`.tar.gz` / `.tgz`** | `tar -zcvf archive.tar.gz folder_name` | `tar -zxvf archive.tar.gz` | Linuxの標準形式。権限・所有者を保持し、速度と圧縮率のバランスが良い。 |
| **`.tar.xz`** | `tar -Jcvf archive.tar.xz folder_name` | `tar -Jxvf archive.tar.xz` | 高圧縮率重視。大規模バックアップや配布パッケージ向け。 |
| **`.tar.zst`** | `tar --zstd -cvf archive.tar.zst folder_name` | `tar --zstd -xvf archive.tar.zst` | 超高速かつ高圧縮。近年のUbuntu（24.04 / 26.04等）で標準サポート。 |
| **`.zip`** | `zip -r archive.zip folder_name` | `unzip archive.zip` | WindowsやmacOSとファイルをやり取りする際の標準形式。 |

---

## 2. tar コマンドの使い方（`.tar.gz` / `.tar.xz` / `.tar.zst`）

### 主なオプションの意味
* `-c` : アーカイブを新規作成（Create）
* `-x` : アーカイブを展開・解凍（Extract）
* `-v` : 処理中のファイル一覧を表示（Verbose）※大量ファイル時は省略すると高速化
* `-f` : ファイル名を指定（File）※**必ずオプションの最後に配置する**
* `-z` : gzip形式で圧縮・解凍（`.tar.gz`）
* `-J` : xz形式で圧縮・解凍（`.tar.xz`）
* `-t` : 解凍せずに中身の一覧だけ確認（List）

### よく使う操作例
* **圧縮（標準的な `.tar.gz`）**
  ```bash
  tar -zcvf backup.tar.gz target_folder
  ```
* **解凍（カレントディレクトリに展開）**
  ```bash
  tar -zxvf backup.tar.gz
  ```
  ※近年のGNU tarでは、解凍時に `-z` や `-J` を省略して `tar -xvf archive.tar.gz` としても形式を自動判別できます。
* **解凍先ディレクトリを指定して展開（`-C`）**
  ```bash
  mkdir -p /path/to/destination
  tar -zxvf backup.tar.gz -C /path/to/destination
  ```
* **解凍せずに中身を確認する（`-t`）**
  ```bash
  tar -ztvf backup.tar.gz
  ```
* **特定のフォルダ・ファイルを除外して圧縮（`--exclude`）**
  ```bash
  tar --exclude='target_folder/.git' --exclude='*.log' -zcvf backup.tar.gz target_folder
  ```

---

## 3. zip / unzip コマンドの使い方（`.zip`）

Ubuntuの最小構成（Minimal Install）やサーバー環境では、初期状態で未インストールの場合があります。

### インストール方法
```bash
sudo apt update && sudo apt install -y zip unzip
```

### よく使う操作例
* **フォルダごと再帰的に圧縮（`-r`）**
  ```bash
  zip -r archive.zip target_folder
  ```
* **解凍（カレントディレクトリに展開）**
  ```bash
  unzip archive.zip
  ```
* **解凍先ディレクトリを指定して展開（`-d`）**
  ```bash
  unzip archive.zip -d /path/to/destination
  ```
* **解凍せずに中身の一覧を確認（`-l`）**
  ```bash
  unzip -l archive.zip
  ```
* **特定ファイル・フォルダを除外して圧縮（`-x`）**
  ```bash
  zip -r archive.zip target_folder -x '*.log' 'target_folder/tmp/*'
  ```
* **パスワード付きZIPの作成（`-e`）**
  ```bash
  zip -e -r secret.zip target_folder
  ```
  ※ `-P password` はコマンド履歴（`history`）や `ps` にパスワードが残るため、対話入力の `-e` が推奨されます。

---

## 4. よくあるトラブル対策・小技

* **Windowsで作成したZIPの日本語ファイル名が文字化けする場合**
  Shift-JIS（CP932）指定で解凍します。
  ```bash
  unzip -O cp932 windows_archive.zip
  ```
* **権限エラー（`Permission denied`）が出る場合**
  システム領域（`/etc` や `/var` など）のバックアップ・展開を行う場合は、先頭に `sudo` を付けて実行します。
  ```bash
  sudo tar -zcvf etc_backup.tar.gz /etc
  ```
* **解凍時の上書き確認をスキップしたい場合（シェルスクリプト向け）**
  * すべて上書きする：`unzip -o archive.zip`
  * 既存ファイルは上書きせずスキップ：`unzip -n archive.zip`

---

## 5. 参考リンク・ドキュメント

* [Ubuntu Manpage: tar - archiving utility](https://manpages.ubuntu.com/manpages/noble/ja/man1/tar.1.html)
* [Ubuntu Manpage: zip - package and compress (archive) files](https://manpages.ubuntu.com/manpages/noble/man1/zip.1.html)
* [Ubuntu Manpage: unzip - list, test and extract compressed files in a ZIP archive](https://manpages.ubuntu.com/manpages/noble/man1/unzip.1.html)
* [tar 圧縮・解凍コマンド早見表｜形式別・OS別・エラー12種と実測（RJC）](https://www.r-jc.jp/news-blog/1347/tar%E3%82%B3%E3%83%9E%E3%83%B3%E3%83%89%E3%81%AE%E4%BD%BF%E3%81%84%E6%96%B9%E5%9C%A7%E7%B8%AE%E8%A7%A3%E5%87%8D%E3%81%AE%E5%BD%A2%E5%BC%8F%E5%88%A5%E6%97%A9%E8%A6%8B%E8%A1%A8%E3%81%A8%E9%80%9F%E5%BA%A6%E3%81%AE%E5%AE%9F%E6%B8%AC%E6%AF%94%E8%BC%83/)
* [zip・unzipコマンドの使い方｜圧縮・解凍・パスワード・文字化け（RJC）](https://www.r-jc.jp/news-blog/2237/zipunzip%E3%82%B3%E3%83%9E%E3%83%B3%E3%83%89%E3%81%AE%E4%BD%BF%E3%81%84%E6%96%B9%E5%9C%A7%E7%B8%AE%E8%A7%A3%E5%87%8D%E3%83%91%E3%82%B9%E3%83%AF%E3%83%BC%E3%83%89%E6%96%87%E5%AD%97%E5%8C%96%E3%81%91/)
* [【Linux】unzip で zip ファイルを解凍する方法｜zip -r での圧縮も（InfraDojo）](https://infradojo.dev/blog/zip-unzip-linux)
