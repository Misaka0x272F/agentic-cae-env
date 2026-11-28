#!/usr/bin/env bash
# L0 · 基础工具链
# 目标：git / Python 3.12 / uv / Node 22 / Docker / 编译工具
set -euo pipefail

SUDO=""
[ "$(id -u)" -ne 0 ] && SUDO="sudo"

echo "==> apt 基础包"
$SUDO apt update
$SUDO apt install -y \
  git git-lfs build-essential cmake ninja-build pkg-config \
  python3-pip python3-venv python3-dev \
  jq ripgrep fd-find tree htop tmux curl ca-certificates gnupg \
  libgl1-mesa-dri libglu1-mesa freeglut3-dev \
  libx11-dev libxft-dev libxerces-c-dev

echo "==> uv"
if ! command -v uv >/dev/null; then
  curl -LsSf https://astral.sh/uv/install.sh | sh
fi

echo "==> Node 22（opencode 生态要求）"
if ! command -v node >/dev/null || [ "$(node -v | tr -d v | cut -d. -f1)" -lt 22 ]; then
  curl -fsSL https://deb.nodesource.com/setup_22.x | $SUDO -E bash -
  $SUDO apt install -y nodejs
fi

echo "==> Docker"
$SUDO apt install -y docker.io docker-compose-v2
$SUDO usermod -aG docker "$USER" || true

cat <<'EOF'

注意：docker 组权限需要重新登录才生效。
不想重登的话，可以给 socket 加 ACL：
  sudo setfacl -m "u:$USER:rw" /var/run/docker.sock

下一步：source ~/.bashrc && bash scripts/01-geometry.sh
EOF
