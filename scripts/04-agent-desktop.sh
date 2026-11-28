#!/usr/bin/env bash
# L4 · Agent 与桌面层
# 目标：opencode + 虚拟桌面 + 无障碍树 + 截屏/OCR
set -euo pipefail

SUDO=""
[ "$(id -u)" -ne 0 ] && SUDO="sudo"

echo "==> 无头 X 与无障碍"
$SUDO apt install -y \
  xvfb openbox dbus-x11 at-spi2-core \
  xdotool wmctrl scrot imagemagick \
  tesseract-ocr tesseract-ocr-chi-sim \
  libnotify-bin wl-clipboard

echo "==> Python 自动化依赖"
uv pip install --python .venv/bin/python \
  pyautogui pillow pytesseract mcp fastmcp

echo "==> opencode"
if ! command -v opencode >/dev/null; then
  curl -fsSL https://opencode.ai/install | bash
fi

echo "==> 中文字体（截图与 OCR 需要）"
$SUDO apt install -y fonts-noto-cjk fonts-noto-color-emoji

cat <<'EOF'

桌面层的建议做法：不要直接在真实桌面 :0 上操作，而是起一个容器化的
虚拟桌面（Xvfb + openbox + 私有 D-Bus/AT-SPI），agent 在里面跑。

最小 compose 骨架：

  services:
    desktop:
      image: debian:trixie-slim
      command: ["bash","-c","Xvfb :1 -screen 0 1920x1080x24 & openbox & sleep infinity"]
      environment:
        DISPLAY: ":1"
        DBUS_SESSION_BUS_ADDRESS: "unix:path=/run/user/1000/bus"
      volumes:
        - ./work:/work
      ports: ["127.0.0.1:6080:6080"]
      shm_size: "512m"

MCP 配置样例见 configs/opencode.json.example
EOF
