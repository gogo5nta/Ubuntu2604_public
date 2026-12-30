# README.md for Ubuntu2604_public
<!-- encoding: utf-8 -->

***概要**: Ubuntu26.04の公開用リポジトリ  
**更新日:** 2026/12/30 18:00JST  
**version**: v0.1.6  

---

# 1. 環境構築

> Ubuntu環境構築  src/tool_installに格納

| 種類 | 説明 | 備考 |
| --- | --- | --- |
| [01_install_tool.sh](./src/tool_install/01_install_tool.sh) | Ubuntu基本ツールのインストール | 初期セットアップ時に実行 |
| [02_install_docker.sh](./src/tool_install/02_install_docker.sh) | NVIDIAコンテナツールキットのインストール | GPU環境構築用 |

<BR>

> uv環境構築

| 種類 | 説明 | 備考 |
| --- | --- | --- |
|_[uv.md](./docs/uv/uv.md) | uv環境構築メモ |

```bash
# macOS/Linux
curl -LsSf https://astral.sh/uv/install.sh | sh
```

# 2. docs関係

> docsフォルダ内の説明

# 3. 全体

> repository全体の説明(表)

| 種類 | 説明 | 備考 |
| --- | --- | --- |
| [README.md](./README.md) | Githubリポジトリ全体の説明 | |
| [pyproject.toml](pyproject.toml) | UV環境の管理ファイル | |

> repository全体の説明 (フォルダ階層)

```text
Ubuntu2604_public/ ( https://github.com/gogo5nta/Ubuntu2604_public )
│
├── .agents/                      # エージェント・スキル定義
│   └── skills/
│       └── develop-to-main-pr-analysis/
│           └── SKILL.md
│
├── .github/                      # GitHub設定・ワークフロー
│   ├── skills/
│   │   └── develop-to-main-pr/
│   │       └── SKILL.md
│   └── workflows/                # CI/CDワークフロー（自動タグ付け等）
│       └── tag-on-merge.yml
│
├── .vscode/                      # VS Code設定
│   └── settings.json
│
├── docs/                         # 各種調査ドキュメント・メモ
│   ├── 調査/                     # 技術調査・検証レポート
│   │   ├── 261122_opencode_ollama-20261206/
│   │   │   ├── Report.md
│   │   │   ├── Report_PROXY.md
│   │   │   └── WebResearchReport-opencode_ollama_open-webui_langfuse-docker.md
│   │   ├── 261206/
│   │   │   ├── 261206_gemini_agent_pricing_comparison.md
│   │   │   ├── 261206_gemini_api_vscode_copilot_setup.md
│   │   │   └── 261206_vscode_copilot_gemini_speed_optimization.md
│   │   ├── 261228/
│   │   │   ├── 261226_ubuntu2604_nautilus_gedit.md
│   │   │   ├── 261228_docker_compose_basic_guide.md
│   │   │   ├── 261228_gemini_3_5_flash_lite_vs_gemini_4_comparison.md
│   │   │   ├── 261229_ollama_rtx3060x2_models_and_config.md
│   │   │   ├── 261229_ubuntu2604_nautilus_admin_ollama_dir.md
│   │   │   ├── 261230_openwebui_langfuse_docker_setup_and_tracing.md
│   │   │   └── 261230_ubuntu_folder_compress_extract_commands.md
│   │   └── Ubuntu2604/
│   │       ├── 261226_ubuntu2604_fcitx5_mozc.md
│   │       ├── 261226_ubuntu2604_fcitx5_mozc_img/  # 画像ファイル格納用
│   │       └── 261226_ubuntu2604_nautilus_gedit.md
│   │
│   └── uv/                       # パッケージマネージャー(uv)関連
│       └── uv.md
│
├── src/                          # ソースコード・各種スクリプト
│   └── tool_install/             # インストール自動化スクリプト群
│       ├── 01_install_tool.sh
│       └── 02_install_docker.sh
│
├── .gitignore
├── README.md
├── pyproject.toml
└── uv.lock
```
