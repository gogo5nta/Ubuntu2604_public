---
name: develop-to-main-pr
description: As the GitHub Copilot coordinator, create an open pull request from develop to main after repository confirmation and read-only diff analysis. Never merge it.
---

# develop から main への Pull Request 作成

GitHub Copilot が主担当として、対象リポジトリの確認、読み取り専用の差分分析、Pull Request の作成を進行します。Codex CLI または Codex 連携が利用可能な場合は分析を委任できますが、Codex は必須ではありません。利用できない場合は Copilot が同じ差分とコミット情報を直接確認し、PR 作成まで続行します。マージや自動マージの設定は絶対に行いません。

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

3. **差分分析を実行する**
   - ブランチ情報を更新した後、まず Codex CLI または利用可能な Codex 連携を確認します。
   - Codex を利用できる場合は、対象リポジトリのローカル Git root を作業ディレクトリに指定し、`.agents/skills/develop-to-main-pr-analysis/SKILL.md` に従って読み取り専用の差分分析を依頼します。標準的な Codex CLI は `codex exec --sandbox read-only --cd <git-root> "<analysis prompt>"` を使用します。
   - Codex CLI がない、または連携の起動に失敗した場合は、その分析を Copilot が直接実行します。`git log`、`git diff --stat`、`git diff --name-status`、必要なコミット内容などを読み取り専用で確認し、事実に基づくタイトル案と説明案を作ります。
   - Codex を利用した場合は出力と Copilot が確認したリポジトリ・ブランチ・差分が一致することを検証します。Codex を利用しない場合も、同じ形式の分析結果を内部で作成し、差分に基づいて確認します。
   - 未確認事項や参照が古い可能性を推測で埋めず、制限事項として明記します。テスト結果も確認できなければ記載しません。

4. **Pull Request を作成する**
   - 差分分析の提案を参考に、実際のコミット・差分に合ったタイトルと説明を決めます。テスト結果や変更内容について、確認できていないことを事実のように書きません。
   - base を `main`、head を同じリポジトリの `develop` に指定して Pull Request を作成します。作成に `gh pr create` を使用する場合、本文の指定にはセッションキャッシュフォルダ（例: `.cache/` またはセッションの `files/`）内に `pr_body.txt` を一時格納して `--body-file` で指定し、PR作成完了後は速やかにそのファイルを自動削除します。
   - 作成後、Pull Request が open で、base/head が指定どおりであることを確認し、URL をユーザーに伝えます。

## 禁止事項

- Pull Request の merge、squash、rebase、auto-merge の有効化をしない。
- ブランチの削除、強制 push、履歴の書き換え、作業ツリーの変更をしない。
- 対象リポジトリを確認する前に GitHub 上の Pull Request 作成操作をしない。
- 必要なブランチや権限がない場合に、別のリポジトリやブランチへ黙って切り替えない。
