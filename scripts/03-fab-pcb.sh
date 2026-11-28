#!/usr/bin/env bash
# L3 · 制造与电子
# 目标：切片 / 激光路径 / PCB / 电路仿真
set -euo pipefail

SUDO=""
[ "$(id -u)" -ne 0 ] && SUDO="sudo"

echo "==> 切片与 2D 路径（apt）"
$SUDO apt install -y prusa-slicer inkscape ngspice

echo "==> KiCad —— 必须 Flatpak，不能 apt/PPA"
# apt/PPA 版 KiCad 8 会把 OCCT 7.6 换成 7.8，连带卸掉
# gmsh / paraview / prusa-slicer（实测发生过）。见 README §8.1
flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
flatpak install -y flathub org.kicad.KiCad

echo
echo "验证："
echo '  prusa-slicer --version'
echo '  inkscape --version'
echo '  flatpak run --command=kicad-cli org.kicad.KiCad --version'
echo
echo "确认 CAE 没被连带破坏："
echo '  dpkg -l gmsh paraview prusa-slicer | grep ^ii'
