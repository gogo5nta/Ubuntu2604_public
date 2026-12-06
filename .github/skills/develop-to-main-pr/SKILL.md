---
name: develop-to-main-pr
description: As the GitHub Copilot coordinator, create an open pull request from develop to main after repository confirmation and Codex analysis. Never merge it.
---

# develop から main への Pull Request 作成

GitHub Copilot が主担当として、対象リポジトリの確認、Codex の分析結果の確認、Pull Request の作成を進行します。Codex は読み取り専用のサブ担当として差分を分析し、タイトルと説明の案を返します。Pull Request の作成までを行い、マージや自動マージの設定は絶対に行いません。

## 手順

1. **対象リポジトリを特定して確認する**
   - 作業ディレクトリの Git root、GitHub の `owner/repository`、使用する remote 名と URL を確認します。GitHub URL は HTTPS と SSH の両形式を扱います。
   - GitHub 上のリポジトリと作業ディレクトリの remote が一致することを確かめます。remote が複数ある、GitHub リポジトリを一意に特定できない、または情報が食い違う場合は処理を止め、ユーザーに確認します。
   - `owner/repository`、`develop` → `main`、使用する remote をユーザーに提示し、対象リポジトリの確認を得てから先へ進みます。確認が得られなければ Pull Request を作成しません。

2. **ブランチと差分を確認する**
   - 選択した remote に `develop` と `main` が存在することを確認し、最新のブランチ情報を取得します。作業ブランチの checkout、reset、rebase、変更の破棄はしません。
   - `develop` に `main` 向けのコミットまたは差分があることを確認します。差分がない場合は何も作成せず、その旨を伝えます。
   - `develop` の未 push コミットなど、GitHub 上の `develop` に含まれていない変更が必要な場合は処理を止めます。ユーザーの明示的な依頼なしに push しません。
   - 同じリポジトリの `develop` → `main` の open Pull Request が既にあれば、新規作成せず既存の Pull Request を案内します。

3. **Codex に差分分析を依頼する**
   - ブランチ情報を更新した後、Codex 側で `.agents/skills/develop-to-main-pr-analysis/SKILL.md` を使い、読み取り専用の差分分析を行うよう依頼します。
   - Codex CLI の自動起動は行いません。Codex を起動する連携がない場合は、ユーザーに Codex でこの分析スキルを実行して結果を返すよう依頼し、結果が届くまで PR を作成せずに待ちます。Codex による分析を実施したかのように装ったり、結果なしで Copilot 単独の分析に切り替えたりしません。
   - Codex の分析結果と Copilot が確認したリポジトリ・ブランチ情報が一致することを確かめます。一致しない、または結果が不完全な場合は処理を止めて確認します。

4. **Pull Request を作成する**
   - Codex の提案を参考に、実際のコミット・差分に合ったタイトルと説明を決めます。テスト結果や変更内容について、確認できていないことを事実のように書きません。
   - base を `main`、head を同じリポジトリの `develop` に指定して Pull Request を作成します。作成に `gh pr create` を使用する場合、本文の指定にはセッションキャッシュフォルダ（例: `.cache/` またはセッションの `files/`）内に `pr_body.txt` を一時格納して `--body-file` で指定し、PR作成完了後は速やかにそのファイルを自動削除します。
   - 作成後、Pull Request が open で、base/head が指定どおりであることを確認し、URL をユーザーに伝えます。

## 禁止事項

- Pull Request の merge、squash、rebase、auto-merge の有効化をしない。
- ブランチの削除、強制 push、履歴の書き換え、作業ツリーの変更をしない。
- 対象リポジトリを確認する前に GitHub 上の Pull Request 作成操作をしない。
- 必要なブランチや権限がない場合に、別のリポジトリやブランチへ黙って切り替えない。
