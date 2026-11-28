#!/usr/bin/env bash
# L2 · 仿真 CAE
# 目标：gmsh（双版本）+ CalculiX 2.21 + ParaView + 可视化栈
set -euo pipefail

SUDO=""
[ "$(id -u)" -ne 0 ] && SUDO="sudo"

echo "==> 求解器与后处理（apt）"
$SUDO apt install -y gmsh calculix-ccx calculix-cgx paraview

echo "==> gmsh Python SDK（锁定 4.15.2，与 apt 的 4.12.1 并存）"
# 网格质量指标跨版本不可比，流水线必须锁死这一版
uv pip install --python .venv/bin/python "gmsh==4.15.2"

echo "==> 网格与可视化栈"
uv pip install --python .venv/bin/python \
  meshio pyvista vtk open3d trimesh shapely matplotlib pandas

echo "==> 容器化求解器（可选，按需拉取）"
cat <<'EOF'
  docker pull openfoam/openfoam11-paraview510
  docker pull elmerfem/elmerfem
  docker pull dolfinx/dolfinx
EOF

echo
echo "验证："
echo '  gmsh --version            # 应 4.12.1'
echo '  .venv/bin/python -c "import gmsh; print(gmsh.__version__)"   # 应 4.15.2'
echo '  ccx -v                    # 应 2.21'
echo
echo "端到端自检（几何 → INP → 求解 → PNG，含解析解交叉检查）："
echo '  .venv/bin/python scripts/selftest_cae.py'
