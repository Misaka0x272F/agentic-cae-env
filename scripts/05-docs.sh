#!/usr/bin/env bash
# L5 · 文档与治理
# 目标：Markdown/LaTeX → PDF，含中文、单位、代码块
set -euo pipefail

SUDO=""
[ "$(id -u)" -ne 0 ] && SUDO="sudo"

echo "==> pandoc 与 TeX Live"
$SUDO apt install -y \
  pandoc \
  texlive-latex-base texlive-latex-extra texlive-xetex texlive-science \
  texlive-fonts-recommended texlive-lang-chinese \
  latexmk

echo "==> 中文字体"
$SUDO apt install -y fonts-noto-cjk fonts-wqy-zenhei

cat <<'EOF'

编译方式固定为：

  latexmk -xelatex report.tex

文档约定：
  - 中文正文   ctex
  - 代码块     listings
  - 单位       siunitx（texlive-science）
  - 编译器     XeLaTeX（texlive-xetex，pdflatex 编译不了 ctex）

最小自检：

  cat > /tmp/t.tex <<'TEX'
  \documentclass{ctexart}
  \usepackage{siunitx}
  \begin{document}
  中文测试，应力 \SI{123}{\mega\pascal}。
  \end{document}
  TEX
  latexmk -xelatex -outdir=/tmp /tmp/t.tex
  # 应生成 /tmp/t.pdf
EOF
