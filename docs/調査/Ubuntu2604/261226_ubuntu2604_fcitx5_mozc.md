# Ubuntu 26.04 で日本語入力環境を Windows 風にセットアップする（Fcitx5 + Mozc）

2026/12/05 0:32
                  Ubuntu 26.04 で日本語入力環境を Windows 風にセットアップする (Fcitx5 + Mozc)

## はじめに

こんにちは。

本記事は、Ubuntu Desktop 26.04 (GNOME) を対象にしています。

Ubuntu の日本語入力環境の設定を行っている記事は多くなく、今ある記事でもバージョンが古かったり、ゴリ押しで設定する方法

がとられていることもあり、比較的まともそうなセットアップ方法としてまとめることにしました。

この記事の設定をすることで、以下のような挙動となります。

| キー | 動作 |
|---|---|
| Shift + CapsLock / 左Shift + 右Shift | CapsLock 有効/無効 切り替え |
| CapsLock / 半角・全角 | IME 有効/無効 切り替え |
| ひらがな・カタカナ | IME 有効 |
| 無変換 | IME 無効 |

入力環境設定の1つの方法として、何かしらの参考になれば幸いです。

## Fcitx5 のインストールと設定

まず、Fcitx5 と fcitx5-mozc 、その設定ツールをインストールします。

```bash
sudo apt update

sudo apt install fcitx5 fcitx5-mozc fcitx5-configtool
```

インストールできたら、デフォルトの入力メソッドを Fcitx5 に設定し、反映させるために再起動します。

```bash
im-config -n fcitx5

reboot
```

さきほどインストールした fcitx5-configtool を開きます。

```bash
fcitx5-configtool
```

開くと、以下のような画面になっています。

[https://zenn.dev/stellanomia/articles/2a113fba1be225](https://zenn.dev/stellanomia/articles/2a113fba1be225)

ページ情報: 1 / 9

---

2026/12/05 0:32

以下の画像のように、一番上の「キーボード - 英語 (US)」を「キーボード - 日本語 - 日本語 (OADG 109A)」に入れ替えます。

日本語配列キーボードを利用している場合はこれで問題ないですが、US配列などを利用している場合は、お使いのキーボードに合

わせて選択してください。

[https://zenn.dev/stellanomia/articles/2a113fba1be225](https://zenn.dev/stellanomia/articles/2a113fba1be225)

![画像001.png](./261226_ubuntu2604_fcitx5_mozc_img/画像001.png)

ページ情報: 2 / 9

---

2026/12/05 0:32

## Kimpanel (gnome-shell-extension-kimpanel) のインストール

gnome-shell-extension-kimpanel は、Fcitx5 の変換候補ウィンドウを GNOME Shell 上に描画するための拡張機能です。

Gnome Shell 拡張機能マネージャー ( gnome-shell-extension-manager ) からインストールする方法があります。

gnome-shell-extension-manager は Ubuntu パッケージとしても配布されていますが、リポジトリの更新頻度を考慮し、本記事で

は最新版を利用しやすい Flatpak 版を使用します。

Flatpak をまだインストールしていない方は、以下の方法で行ってください。

com.mattjakeman.ExtensionManager をインストールします。

```bash
flatpak install flathub com.mattjakeman.ExtensionManager
```

インストールできたら、実行します。

```bash
flatpak run com.mattjakeman.ExtensionManager
```

「探す」から、「Input Method Panel」か「Kimpanel」で検索し、インストールします。

[https://zenn.dev/stellanomia/articles/2a113fba1be225](https://zenn.dev/stellanomia/articles/2a113fba1be225)

![画像002.png](./261226_ubuntu2604_fcitx5_mozc_img/画像002.png)

ページ情報: 3 / 9

---

2026/12/05 0:32

## GNOME Tweaks のインストールと設定

apt から gnome-tweaks をインストールします。

```bash
sudo apt install gnome-tweaks
```

インストールできたら、実行します。

```bash
gnome-tweaks
```

キーボードのタブを開きます。

[https://zenn.dev/stellanomia/articles/2a113fba1be225](https://zenn.dev/stellanomia/articles/2a113fba1be225)

![画像003.png](./261226_ubuntu2604_fcitx5_mozc_img/画像003.png)

ページ情報: 4 / 9

---

2026/12/05 0:32

「追加のレイアウトオプション」を開き、「Caps Lock behavior」から「Caps Lock acts as Shift with locking; Shift "pauses" Caps

Lock」を有効にします。

同様に、「Compatibility options」から「Both Shifts together enable Caps Lock」を有効にします。

[https://zenn.dev/stellanomia/articles/2a113fba1be225](https://zenn.dev/stellanomia/articles/2a113fba1be225)

![画像004.png](./261226_ubuntu2604_fcitx5_mozc_img/画像004.png)

![画像005.png](./261226_ubuntu2604_fcitx5_mozc_img/画像005.png)

ページ情報: 5 / 9

---

2026/12/05 0:32

これで、以下の挙動になります。
      キー

Shift + CapsLock / 左Shift + 右Shift

CapsLock が Shift として動作するので、物理的に Shift + CapsLock を押すと両方のShift同時押しと認識され、CapsLock が切り替

わります。

逆に、「Both Shifts together enable Caps Lock」の通り、左Shift + 右Shift で CapsLock を切り替える設定にしている点は気をつけ

てください。

## IME 有効化/無効化 ショートカットキー設定

「アプリを表示」などから、「Mozcの設定」を開いてください。

[https://zenn.dev/stellanomia/articles/2a113fba1be225](https://zenn.dev/stellanomia/articles/2a113fba1be225)

![画像006.png](./261226_ubuntu2604_fcitx5_mozc_img/画像006.png)

ページ情報: 6 / 9

---

2026/12/05 0:32

全角スペースアンチの方は、「スペースの入力」を「半角」にすることで、常に半角にできます。

同じウィンドウで、「キー設定の選択」の「編集」を開きます。

「コマンド」をクリックすることで、コマンドの種類でソートすることができ、一番上に「IMEを無効化/有効化」が出るので、す

べて選択します。

右クリックから、

で「IMEを有効化」「IMEを無効化」に対応するエントリーはすべて削除します。

これは、後で設定する IME 有効化/無効化 のショートカットと競合しないためです。

[https://zenn.dev/stellanomia/articles/2a113fba1be225](https://zenn.dev/stellanomia/articles/2a113fba1be225)

![画像007.png](./261226_ubuntu2604_fcitx5_mozc_img/画像007.png)

![画像008.png](./261226_ubuntu2604_fcitx5_mozc_img/画像008.png)

![画像009.png](./261226_ubuntu2604_fcitx5_mozc_img/画像009.png)

ページ情報: 7 / 9

---

2026/12/05 0:32

Ubuntu の設定を開き、「キーボード」から「ショートカットの表示とカスタマイズ」を開きます。

以下のように「次の/前の入力ソースに切り替える」を「無効」に設定してください。

Fcitx5設定 (fcitx5-configtool) から、グローバルオプションを開き、以下のように設定します。

[https://zenn.dev/stellanomia/articles/2a113fba1be225](https://zenn.dev/stellanomia/articles/2a113fba1be225)

![画像010.png](./261226_ubuntu2604_fcitx5_mozc_img/画像010.png)

ページ情報: 8 / 9

---

2026/12/05 0:32

これで以下のような挙動になりますが、お好みで変更してください。

| キー | 動作 |
|---|---|
| CapsLock / 半角・全角 | IME 有効/無効 切り替え |
| ひらがな・カタカナ | IME 有効 |
| 無変換 | IME 無効 |

以上で、Windows IME に近い操作感の日本語入力環境を構築できます。

細かなキー割り当ては好みに応じて調整してみてください。

良い Ubuntu ライフを〜

参考記事:

[https://zenn.dev/stellanomia/articles/2a113fba1be225](https://zenn.dev/stellanomia/articles/2a113fba1be225)

![画像011.png](./261226_ubuntu2604_fcitx5_mozc_img/画像011.png)

ページ情報: 9 / 9

---
