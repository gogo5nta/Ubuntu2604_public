#!/usr/bin/env bash
# update 2026.12.28 15:05JST

set -Eeuo pipefail

# スクリプト実行に必要な管理者権限を確認する
if [[ "${EUID}" -eq 0 ]]; then
  SUDO=""
else
  command -v sudo >/dev/null 2>&1 || {
    echo "このスクリプトの実行にはsudoが必要です。" >&2
    exit 1
  }
  SUDO="sudo"
fi

# Ubuntu環境であることを確認する
if [[ ! -r /etc/os-release ]]; then
  echo "/etc/os-releaseを読み込めません。" >&2
  exit 1
fi

# OS情報を読み込む
. /etc/os-release
if [[ "${ID:-}" != "ubuntu" ]]; then
  echo "Ubuntu以外の環境では実行できません。" >&2
  exit 1
fi

# Ubuntu 26.04以降の環境を想定して実行情報を表示する
echo "DockerおよびNVIDIA Container Toolkitのセットアップを開始します"
echo "OS: ${PRETTY_NAME:-Ubuntu}"

# スクリプト処理に必要な基本パッケージを更新する
$SUDO apt-get update
$SUDO apt-get install -y ca-certificates curl gnupg

# Docker公式リポジトリの鍵と設定用ディレクトリを作成する
$SUDO install -m 0755 -d /etc/apt/keyrings
curl -fsSL https://download.docker.com/linux/ubuntu/gpg |
  $SUDO gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg
$SUDO chmod a+r /etc/apt/keyrings/docker.gpg

# 現在のCPUアーキテクチャをDockerリポジトリ形式に変換する
ARCH="$(dpkg --print-architecture)"

# 現在のUbuntuコードネームをDockerリポジトリに登録する
UBUNTU_CODENAME="${VERSION_CODENAME:-}"
if [[ -z "${UBUNTU_CODENAME}" ]]; then
  echo "Ubuntuのコードネームを取得できません。" >&2
  exit 1
fi

# Docker公式リポジトリをDeb822形式で登録する
$SUDO tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${UBUNTU_CODENAME}
Components: stable
Architectures: ${ARCH}
Signed-By: /etc/apt/keyrings/docker.gpg
EOF

# Ubuntu標準パッケージと競合する旧Dockerパッケージを削除する
$SUDO apt-get remove -y docker.io docker-doc docker-compose podman-docker containerd runc 2>/dev/null || true

# Docker EngineとDocker Composeプラグインをインストールする
$SUDO apt-get update
$SUDO apt-get install -y \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin

# Dockerサービスを有効化して起動する
$SUDO systemctl enable --now docker
$SUDO systemctl enable --now containerd

# Docker EngineのバージョンとComposeプラグインを確認する
docker --version
docker compose version

# Dockerグループが存在しない場合は作成する
if ! getent group docker >/dev/null; then
  $SUDO groupadd docker
fi

# 現在のユーザーをdockerグループへ追加する
$SUDO usermod -aG docker "${SUDO_USER:-${USER}}"

# .bashrcにDocker用エイリアスを追加する
TARGET_USER="${SUDO_USER:-${USER}}"
if [[ -n "${TARGET_USER}" ]]; then
  TARGET_HOME=$(getent passwd "${TARGET_USER}" | cut -d: -f6)
else
  TARGET_HOME="${HOME}"
fi

if [[ -f "${TARGET_HOME}/.bashrc" ]] && ! grep -q "alias dp='docker ps" "${TARGET_HOME}/.bashrc"; then
  cat << 'EOF' >> "${TARGET_HOME}/.bashrc"

# add alias
alias dp='docker ps --format "table {{.ID}}\t{{.Names}}\t{{.Image}}\t{{.Status}}\t{{.Ports}}"'
EOF
  echo "Added alias dp to ${TARGET_HOME}/.bashrc"
fi

# NVIDIA GPUが検出された場合だけNVIDIA Container Toolkitを設定する
if command -v nvidia-smi >/dev/null 2>&1; then
  echo "NVIDIA GPUを検出したためNVIDIA Container Toolkitをセットアップします"

  # NVIDIA公式リポジトリの鍵を登録する
  curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey |
    $SUDO gpg --dearmor --yes -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
  $SUDO chmod a+r /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg

  # NVIDIA公式リポジトリのAPT設定を登録する
  curl -fsSL https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list |
    sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' |
    $SUDO tee /etc/apt/sources.list.d/nvidia-container-toolkit.list >/dev/null

  # NVIDIA Container Toolkitをインストールする
  $SUDO apt-get update
  $SUDO apt-get install -y nvidia-container-toolkit

  # DockerランタイムへNVIDIA設定を反映する
  $SUDO nvidia-ctk runtime configure --runtime=docker
  $SUDO systemctl restart docker

  # NVIDIA GPUをDockerコンテナから利用できるか確認する
  if $SUDO docker info >/dev/null 2>&1; then
    $SUDO docker run --rm --gpus all nvidia/cuda:12.6.1-base-ubuntu24.04 nvidia-smi
  else
    echo "Dockerデーモンへの接続を確認できません。再ログイン後にGPUテストを実行してください。" >&2
  fi
else
  echo "NVIDIA GPUが検出されなかったため、NVIDIA Container Toolkitはスキップします"
fi

# 新しいグループ権限を反映するための案内を表示する
echo "セットアップが完了しました"
echo "sudoなしでDockerを使うには、一度ログアウトまたは再起動してください"
echo "確認コマンド: docker run --rm hello-world"
echo "NVIDIA GPU確認コマンド: docker run --rm --gpus all nvidia/cuda:12.6.1-base-ubuntu24.04 nvidia-smi"

# **********************
# --- 調査結果の詳細 ---
# **********************

# CUDA 12.6.x の対応 OS
# ---------------------
# Docker Hubの NVIDIA 公式 nvidia/cuda リポジトリを確認したところ、
# CUDA 12.6.x 系でサポートされている Ubuntu などのディストリビューションは 
# ubuntu24.04、ubuntu22.04、ubuntu20.04、ubi8/9、rockylinux8/9 などであり、
# ubuntu26.04 のタグは存在しません。

# Ubuntu 26.04 がサポートされている CUDA バージョン
# ---------------------
# ubuntu26.04 タグが提供されているのは、より新しい CUDA 13.x 系
#（例: 13.5.1-base-ubuntu26.04 など）以降になります。

# 今後の対応方針について
# ---------------------
# コンテナ内の OS バージョンについて:
#  NVIDIA Container Toolkit を使用する場合、コンテナ内のベースイメージのOSバージョン
#（例: ubuntu24.04）がホストOS（Ubuntu 26.04）と異なっていても、NVIDIAドライバが適切に
# 機能していればGPU（--gpus all）を問題なく利用可能です。
# そのため、動作確認用のイメージとして nvidia/cuda:12.6.1-base-ubuntu24.04 を
#そのまま利用することは技術的に問題ありません。

# どうしても Ubuntu 26.04 ベースの CUDA イメージを使いたい場合:
# CUDA 13.x系（例: nvidia/cuda:13.5.1-base-ubuntu26.04）にバージョンを上げる必要があります。