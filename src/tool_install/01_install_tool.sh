#!/bin/bash
# update 2026.12.29 23:00JST

# ----------------------------------
# Check OS ver and Kernel ver
# ----------------------------------
echo "# Check OS ver and Kernel ver"
mkdir -p ../../cache/info
cat /etc/os-release > ../../cache/info/os-release.txt
uname -r > ../../cache/info/kernel-version.txt

# ----------------------------------
# for Japanese user, the folder name is in Japanese, so rename it to English
# ----------------------------------
echo "# rename English holder"
LANG=C xdg-user-dirs-gtk-update

# ----------------------------------
# for Japanese Input setting
# https://zenn.dev/stellanomia/articles/2a113fba1be225
# ----------------------------------
echo "# for Japanese Input setting"
sudo apt update
sudo apt install fcitx5 fcitx5-mozc fcitx5-configtool
im-config -n fcitx5

# -------------------
# for gedit
# ---------------
echo "install gedit"

sudo apt install -y gedit

# -------------------
# for git
# ---------------
echo "install git"

sudo apt install -y git

# -------------------
# for uv
# ---------------
echo "install uv"

# macOS/Linux
curl -LsSf https://astral.sh/uv/install.sh | sh

# -------------------
# for remote connection
# ---------------
echo "install openssh-server"

sudo apt install -y openssh-server

# -------------------
# for GPU monitoring bash (nvidia-smiと似たコマンド)
# ------------------
echo "install gpustat"

sudo apt install -y gpustat

# -------------------
# for JSON processing in bash
# ------------------
echo "install jq"

sudo apt install -y jq


# -------------------
# for terminal emulator
# -------------------
echo "install terminator"

sudo apt install -y terminator

# -------------------
# for Chrome browser
# -------------------
echo "install Chrome"

# Install tools
sudo apt install -y wget

wget https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb

# Install Google Chrome
sudo apt install ./google-chrome-stable_current_amd64.deb

# -------------------
# echo "install vscpde"
# ---------------
echo "install vscode"

# Install tools
sudo apt install -y software-properties-common apt-transport-https wget curl -y

# Import the Microsoft GPG key
sudo install -d -m 0755 /etc/apt/keyrings
wget -qO- https://packages.microsoft.com/keys/microsoft.asc |
  sudo gpg --dearmor --yes -o /etc/apt/keyrings/microsoft.gpg
sudo chmod a+r /etc/apt/keyrings/microsoft.gpg

# Enable the Visual Studio Code repository
legacy_vscode_url="https://packages.microsoft.com/repos/vscode"
for source in /etc/apt/sources.list /etc/apt/sources.list.d/*.list; do
  if [[ -f "${source}" ]] && sudo grep -qF "${legacy_vscode_url}" "${source}"; then
    sudo sed -i "\|${legacy_vscode_url}|d" "${source}"
  fi
done
sudo tee /etc/apt/sources.list.d/vscode.sources >/dev/null <<EOF
Types: deb
URIs: https://packages.microsoft.com/repos/code
Suites: stable
Components: main
Architectures: amd64
Signed-By: /etc/apt/keyrings/microsoft.gpg
EOF

# Update package lists and install Visual Studio Code
sudo apt -y update
sudo apt -y install code

# -------------------
# for gnome-tweaks
# -------------------
echo "install gnome-tweaks"
sudo apt install -y gnome-tweaks

# -------------------
# for md-viewer
# -------------------
echo "(snap) install md-viewer"
sudo snap install md-viewer

# -------------------
# for nautilus-adimin
# -------------------
echo "install nautilus-admin"
sudo apt install -y nautilus-admin

echo "add nautilus-admin to context menu"
nautilus -q

# -------------------
# for make and build-essential
# -------------------
echo "install make only"
sudo apt update && sudo apt install -y make

echo "install build-essential （gcc, make, etc.）"
sudo apt update && sudo apt install -y build-essential