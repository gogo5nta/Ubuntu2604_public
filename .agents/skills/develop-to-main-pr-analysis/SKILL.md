---
name: develop-to-main-pr-analysis
description: Read-only subtask for GitHub Copilot: analyze a confirmed repository's develop-to-main changes and return evidence plus a pull request title and description proposal.
---

# develop から main への差分分析（サブ担当）

このスキルは GitHub Copilot から依頼される読み取り専用の分析サブタスクです。リポジトリやブランチの情報を調べ、差分の要約と Pull Request のタイトル・説明案を Copilot に返します。Pull Request の作成やリポジトリへの書き込みはしません。

## 手順

1. Copilot がユーザーに確認した `owner/repository`、remote、`develop` → `main` の組み合わせを受け取ります。確認情報がない、またはローカルの Git root / remote と一致しない場合は分析を進めず、不一致を報告します。
2. Git root、remote URL、利用可能な `develop` / `main` および remote-tracking refs を読み取り専用で確認します。ネットワークからの fetch、checkout、ファイル変更、push は行いません。
3. 利用可能な場合は `origin/develop` と `origin/main` の差分を調べ、関連コミットと変更ファイルを確認します。参照情報が古い、またはブランチが見つからない場合は、その制約を明記して結論を保留します。差分がない場合も明記します。
4. 変更内容に基づいてタイトル案と説明案を作り、テスト状況や事実関係を推測で補いません。
5. 次の形式で Copilot に結果を返します。

```text
Repository: <owner/repository>
Git root / remote: <確認したパスとremote>
Branches: <確認したbase/headと参照元>
Commits and changes: <要約、または差分なし>
Limitations: <古い参照、未確認事項など。なければNone>
Title proposal: <タイトル案>
Description proposal: <説明案>
```

## 禁止事項

- Pull Request の作成、更新、merge、auto-merge の設定をしない。
- push、fetch、checkout、reset、rebase、ブランチ削除、作業ファイルの編集をしない。
- 対象リポジトリの確認を代行したことにせず、Copilot が確認済みの情報を前提として分析する。
- 確認できないコミット、変更、テスト結果を作り上げない。
