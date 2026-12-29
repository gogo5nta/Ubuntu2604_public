# Ubuntu 26.04 右クリックメニューから「geditで開く」（通常・管理者権限）を追加する手順

Ubuntu 26.04（GNOME環境 / ファイルマネージャー Nautilus）において、Windowsの「送る（Send To）」のように右クリックメニューからファイルを **gedit** で開く方法（通常権限および管理者権限）をまとめています。

Nautilus の [Nautilus scripts](https://wiki.ubuntu.com/Nautilus_scripts) 機能を利用することで、シンプルかつ確実にメニューを追加できます。

---

## 1. gedit のインストール確認

Ubuntu 26.04 では標準テキストエディタが `gnome-text-editor` になっているため、[gedit 公式サイト](https://gedit-text-editor.org/developer-docs/gedit/) で案内されているテキストエディタ `gedit` が未インストールの場合は、先に端末（ターミナル）からインストールします。

```bash
sudo apt update
sudo apt install gedit
```

---

## 2. 通常権限で「geditで開く」スクリプトの追加

選択したファイルを通常ユーザー権限で `gedit` に渡すシェルスクリプトを作成します。

### 手順

1. 端末を開き、Nautilus のスクリプト格納ディレクトリを作成して移動します。
   ```bash
   mkdir -p ~/.local/share/nautilus/scripts
   cd ~/.local/share/nautilus/scripts
   ```

2. メニューに表示したい名前（例：`geditで開く`）でスクリプトファイルを作成します。
   ```bash
   cat << 'EOF' > "geditで開く"
   #!/bin/bash
   gedit "$@" &
   EOF
   ```
   ※ 複数ファイルを同時に選択した場合もすべて開けるよう `"$@"` を指定しています。

3. 作成したスクリプトに実行権限を付与します。
   ```bash
   chmod +x "geditで開く"
   ```

---

## 3. 管理者権限（sudo相当）で「geditで開く」スクリプトの追加

Ubuntu 26.04 のデフォルトである Wayland セッション環境では、セキュリティ上 `sudo gedit` などの GUI アプリ直接起動がブロックされます。そのため、[GNOME GVfs ドキュメント](https://wiki.gnome.org/Projects/gvfs/doc) にある **`admin://` スキーム（GVfs バックエンド）** を使用するのが最も安全で確実な方法です。

### 手順

1. スクリプトフォルダへ移動します（未作成の場合は作成）。
   ```bash
   mkdir -p ~/.local/share/nautilus/scripts
   cd ~/.local/share/nautilus/scripts
   ```

2. 管理者権限用のスクリプトファイル（例：`管理者としてgeditで開く`）を作成します。
   ```bash
   cat << 'EOF' > "管理者としてgeditで開く"
   #!/bin/bash
   for file in "$@"; do
       # 相対パスやシンボリックリンクを絶対パスに変換
       abs_path=$(realpath "$file")
       # admin:// URI を指定して gedit で開く
       gedit "admin://${abs_path}" &
   done
   EOF
   ```

3. 実行権限を付与します。
   ```bash
   chmod +x "管理者としてgeditで開く"
   ```

---

## 4. 使い方と動作の流れ

### 通常ファイルを開く場合
1. ファイルマネージャー（Nautilus）で任意のファイルを右クリックします。
2. **「スクリプト」 ＞ 「geditで開く」** を選択します。

### システムファイル（`/etc/fstab` や `/etc/hosts` など）を開く場合
1. 対象のシステムファイルを右クリックします。
2. **「スクリプト」 ＞ 「管理者としてgeditで開く」** を選択します。
3. パスワード入力ダイアログ（PolicyKit）が表示されるため、自分のユーザーパスワードを入力します（認証後は一定時間連続して開けます）。
4. `gedit` が起動し、編集および上書き保存が可能になります。

※ メニューに「スクリプト」が表示されない場合は、一度ファイルマネージャーを閉じて開き直すか、`nautilus -q` で再起動してください。

---

## 5. 補足・まとめ

### `admin://` 方式を採用するメリット
* **ユーザー設定の破損防止**: `sudo gedit` と異なり、`~/.config` 配下の設定ファイル所有権が `root` に書き換わるトラブルを防ぎます。
* **Wayland 完全対応**: Ubuntu 26.04 の Wayland 環境でも権限エラーを起こさず正常に動作します。

### 標準の「別のアプリで開く」に gedit を表示したい場合
「スクリプト」サブメニューを挟まず「別のアプリで開く」の一覧に `gedit` を出したい場合は、デスクトップエントリをユーザー領域にコピーして `NoDisplay=true` を削除（または `false` に変更）します。

```bash
mkdir -p ~/.local/share/applications
cp /usr/share/applications/org.gnome.gedit.desktop ~/.local/share/applications/
```

| 用途 | スクリプト名（例） | 実行コマンドの仕組み | 特徴 |
| :--- | :--- | :--- | :--- |
| **通常編集** | `geditで開く` | `gedit "$@" &` | 一般ファイルの複数同時オープンに対応 |
| **管理者編集** | `管理者としてgeditで開く` | `gedit "admin://${abs_path}" &` | Wayland対応・PolicyKit認証で安全にシステムファイルを編集 |

## 参考リンク
* [Nautilus scripts - Ubuntu Wiki](https://wiki.ubuntu.com/Nautilus_scripts)
* [gedit Developer Documentation](https://gedit-text-editor.org/developer-docs/gedit/)
* [Projects/gvfs/doc - GNOME Wiki Archive](https://wiki.gnome.org/Projects/gvfs/doc)
