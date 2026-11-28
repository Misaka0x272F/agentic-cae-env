#!/usr/bin/env bash
# 环境自检：逐项打版本，任何一项 FAIL 则以非 0 退出
#
# 说明：每个检查项自己负责从输出里挑出版本行（grep），
# 因为不同工具的输出格式差异很大（ccx 首行是空行、prusa-slicer 不认 --version）。
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1

PASS=0; FAIL=0; SKIP=0
declare -a FAILED=()

if [ -x .venv/bin/python ]; then PY=.venv/bin/python; PYOK=1; else PY=python3; PYOK=0; fi

ok()   { printf '  \033[32m✓\033[0m %-30s %s\n' "$1" "$(printf '%s' "$2" | cut -c1-58)"; PASS=$((PASS+1)); }
bad()  { printf '  \033[31m✗\033[0m %-30s %s\n' "$1" "$2"; FAIL=$((FAIL+1)); FAILED+=("$1"); }
skip() { printf '  \033[33m·\033[0m %-30s %s\n' "$1" "$2"; SKIP=$((SKIP+1)); }

# check <标签> <取版本行的 shell 片段>
check() {
  local label="$1" out
  out=$(bash -c "$2" 2>/dev/null | head -5)
  if [ -n "$out" ]; then ok "$label" "$out"; else bad "$label" "未找到"; fi
}

# expect <标签> <期望子串> <取版本行的 shell 片段>
expect() {
  local label="$1" want="$2" out
  out=$(bash -c "$3" 2>/dev/null | head -5)
  if [ -z "$out" ]; then
    bad "$label" "未找到"
  elif printf '%s' "$out" | grep -q -- "$want"; then
    ok "$label" "$out"
  else
    bad "$label" "期望 $want，实际 $out"
  fi
}

section() { printf '\n\033[1m%s\033[0m\n' "$1"; }

section "L0 基础"
check  "git"            "git --version"
check  "git-lfs"        "git-lfs version"
expect "python3"  "3.1" "python3 --version"
check  "uv"             "uv --version | head -1"
expect "node"     "v2"  "node -v"
check  "docker"         "docker --version"
check  "cmake"          "cmake --version | head -1"
check  "ninja"          "ninja --version"
check  "jq"             "jq --version"
check  "ripgrep"        "rg --version | head -1"

section "L1 几何内核"
if [ "$PYOK" -eq 1 ]; then
  check "build123d"     "$PY -c 'import build123d;print(build123d.__version__)'"
  check "cadquery-ocp"  "$PY -c 'import importlib.metadata as m;print(m.version(\"cadquery-ocp\"))'"
  check "ezdxf"         "$PY -c 'import ezdxf;print(ezdxf.__version__)'"
  check "pint"          "$PY -c 'import pint;print(pint.__version__)'"
else
  bad "Python venv (.venv)" "不存在 → 先跑 scripts/01-geometry.sh"
fi
check "FreeCAD (flatpak)"  "flatpak list --app --columns=application,version | grep org.freecad.FreeCAD"
check "OpenSCAD (flatpak)" "flatpak list --app --columns=application,version | grep org.openscad.OpenSCAD"

section "L2 仿真 CAE"
expect "gmsh CLI"   "4.12"   "gmsh --version"
expect "ccx"        "Version" "ccx -v 2>&1 | grep -m1 Version"
check  "cgx"                 "command -v cgx >/dev/null && echo cgx 已安装"
if [ "$PYOK" -eq 1 ]; then
  expect "gmsh SDK" "4.15.2" "$PY -c 'import gmsh;print(gmsh.__version__)'"
  check  "pyvista"           "$PY -c 'import pyvista;print(pyvista.__version__)'"
  check  "meshio"            "$PY -c 'import meshio;print(meshio.__version__)'"
  check  "vtk"               "$PY -c 'import vtk;print(vtk.vtkVersion.GetVTKVersion())'"
else
  skip "gmsh SDK / pyvista / meshio" "需要 .venv"
fi
check  "paraview"            "paraview --version 2>&1 | grep -m1 version"

section "L3 制造电子"
check "PrusaSlicer"          "prusa-slicer --version 2>&1 | grep -m1 'PrusaSlicer-'"
check "Inkscape"             "inkscape --version 2>&1 | head -1"
check "KiCad (flatpak)"      "flatpak list --app --columns=application,version | grep org.kicad.KiCad"
check "ngspice"              "ngspice --version 2>&1 | grep -m1 -i ngspice"

section "L4 Agent 桌面"
check "opencode"             "opencode --version"
check "Xvfb"                 "Xvfb -help 2>&1 | head -1"
check "xdotool"              "xdotool --version 2>&1 | head -1"
check "tesseract"            "tesseract --version 2>&1 | head -1"
check "中文 OCR 包"           "tesseract --list-langs 2>&1 | grep -m1 chi_sim"

section "L5 文档"
check "pandoc"               "pandoc --version | head -1"
check "xelatex"              "xelatex --version | head -1"
check "latexmk"              "latexmk --version | head -1"
check "ctex"                 "kpsewhich ctexart.cls"
check "siunitx"              "kpsewhich siunitx.sty"
check "中文字体"              "fc-list :lang=zh | head -1"

section "L6 可选"
check "himalaya"             "himalaya --version | head -1"

# ---- 端到端 ----
section "端到端"
if [ "$PYOK" -eq 1 ]; then
  if out=$($PY scripts/selftest_cae.py --out /tmp/agentic-cae-selftest 2>&1); then
    ok "CAE 自检" "$(printf '%s' "$out" | grep -m1 'max|w|')"
  else
    bad "CAE 自检" "$(printf '%s' "$out" | tail -1)"
  fi
else
  skip "CAE 自检" "需要 .venv"
fi

printf '\n\033[1m结果：%d 通过，%d 失败，%d 跳过\033[0m\n' "$PASS" "$FAIL" "$SKIP"
if [ "$FAIL" -gt 0 ]; then
  printf '失败项：%s\n' "${FAILED[*]}"
  exit 1
fi
printf '\033[32m环境合格。\033[0m\n'
