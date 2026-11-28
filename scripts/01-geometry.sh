#!/usr/bin/env bash
# L1 · 几何内核
# 目标：build123d（OCP/OCCT 7.8）+ FreeCAD + OpenSCAD + 2D
set -euo pipefail

SUDO=""
[ "$(id -u)" -ne 0 ] && SUDO="sudo"

echo "==> Python 虚拟环境"
[ -d .venv ] || uv venv .venv --python 3.12
uv pip install --python .venv/bin/python \
  build123d cadquery ocp_vscode ezdxf pint numpy scipy sympy

echo "==> FreeCAD / OpenSCAD（Flatpak）"
# noble 源里没有 freecad 候选；PPA 版会替换 OCCT，见 README §8.1
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak install -y flathub org.freecad.FreeCAD org.openscad.OpenSCAD

echo "==> 约束草图与 2D"
$SUDO apt install -y solvespace librecad

echo
echo "验证："
echo '  .venv/bin/python -c "import build123d as b; print(b.__version__)"'
echo '  .venv/bin/python -c "from build123d import *; export_step(Box(10,10,10), \"/tmp/t.step\")"'
echo '  flatpak run --command=freecadcmd org.freecad.FreeCAD --version'
