#!/usr/bin/env bash
# L6 · 可选组件
set -euo pipefail

echo "==> himalaya（agent 收发邮件，CLI）"
# 官方预编译 musl 静态包，不需要 rust 工具链
VER="${HIMALAYA_VER:-3.0.0}"
if ! command -v himalaya >/dev/null || [ "$(himalaya --version | head -1 | awk '{print $2}' | tr -d v)" != "$VER" ]; then
  TMP=$(mktemp -d)
  curl -sL -o "$TMP/h.tgz" \
    "https://github.com/pimalaya/himalaya/releases/download/v${VER}/himalaya.x86_64-linux.tgz"
  tar xzf "$TMP/h.tgz" -C "$TMP"
  mkdir -p ~/.local/bin ~/.local/share
  install -m 0755 "$TMP/himalaya" ~/.local/bin/himalaya
  cp -r "$TMP/share/doc/himalaya" ~/.local/share/doc/ 2>/dev/null || true
  cp -r "$TMP/share/schemas" ~/.local/share/himalaya/ 2>/dev/null || true
  rm -rf "$TMP"
fi

cat <<'EOF'

himalaya 配置要点（Coremail 系邮箱，如 163 / QQ / 多数高校企业邮）：

  imap.server = "imap.example.edu.cn"    # 裸主机名 = 隐式 TLS :993
  imap.id.auto = true                    # 登录后先发 ID，否则卡住
  imap.sasl-ir = false                   # Coremail 不支持 SASL-IR

  网易企业邮的 SMTP over SSL 端口是 994，不是常见的 465：
  smtp.server = "smtps://smtp.example.edu.cn:994"

密码不要写进配置文件，用 password.command 引一个 600 权限的文件：
  imap.sasl.plain.password.command = "cat /path/to/secret"

自查：
  himalaya account check     # 应输出 imap: OK / smtp: OK

EOF

echo "==> OpenFOAM（容器）"
docker pull openfoam/openfoam11-paraview510 || true
