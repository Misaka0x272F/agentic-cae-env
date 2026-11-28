#!/usr/bin/env python3
"""端到端自检：几何 → gmsh 网格 → CalculiX 求解 → 结果图

验证整条 CAE 链路是否装好，并用解析解交叉检查数值结果。

用法：
    .venv/bin/python scripts/selftest_cae.py [--out DIR]

预期：误差 < 2%（Euler-Bernoulli 梁，网格足够密时）。
"""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
from pathlib import Path

L, B, H = 120.0, 20.0, 10.0     # mm
E = 210000.0                    # MPa
NU = 0.3
P = 100.0                       # N

GEO = f"""SetFactory('OpenCASCADE');
Box(1) = {{0,0,0, {L},{B},{H}}};
Mesh.CharacteristicLengthMax = 6;
Mesh.ElementOrder = 2;
Physical Volume(1) = {{1}};
"""


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="/tmp/agentic-cae-selftest")
    args = ap.parse_args()
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)

    # ---------- 1) 网格 ----------
    (out / "beam.geo").write_text(GEO)
    r = subprocess.run(
        ["gmsh", str(out / "beam.geo"), "-3", "-format", "inp",
         "-o", str(out / "beam_mesh.inp"), "-v", "2"],
        capture_output=True, text=True,
    )
    if r.returncode != 0:
        print("gmsh 失败：\n" + (r.stderr or r.stdout)[:800], file=sys.stderr)
        return 1

    mesh = (out / "beam_mesh.inp").read_text()
    node_part, elem_part = mesh.split("*ELEMENT", 1)
    elem_part = "*ELEMENT" + elem_part

    nodes = {
        int(m.group(1)): tuple(float(x) for x in m.groups()[1:4])
        for m in re.finditer(
            r"^\s*(\d+),\s*([-\d.E+]+),\s*([-\d.E+]+),\s*([-\d.E+]+)\s*$",
            node_part, re.M)
    }
    etype = re.search(r"\*ELEMENT,\s*type=(\w+)", elem_part, re.I).group(1)
    elset = re.search(r"\*ELEMENT,[^\n]*ELSET=(\w+)", elem_part, re.I).group(1)
    lines = elem_part.splitlines()
    hdr = next(i for i, ln in enumerate(lines) if ln.upper().startswith("*ELEMENT"))
    nelem = 0
    for ln in lines[hdr + 1:]:
        if ln.startswith("*"):
            break
        if ln.strip():
            nelem += 1

    fix = [n for n, c in nodes.items() if abs(c[0]) < 1e-6]
    load = [n for n, c in nodes.items() if abs(c[0] - L) < 1e-6]
    if not fix or not load:
        print(f"节点选择失败：fix={len(fix)} load={len(load)}", file=sys.stderr)
        return 1

    def nset(name: str, ids: list[int]) -> str:
        body, line = [], []
        for i in ids:
            line.append(str(i))
            if len(line) == 8:
                body.append(",".join(line))
                line = []
        if line:
            body.append(",".join(line))
        return f"*NSET, NSET={name}\n" + "\n".join(body)

    # ---------- 2) 求解卡 ----------
    deck = "\n".join([
        "*HEADING", "agentic-cae-env selftest",
        "*NODE", node_part.split("*NODE", 1)[1].strip(),
        "*NSET, NSET=NALL, GENERATE", f"1, {len(nodes)}, 1",
        nset("FIX", fix), nset("LOAD", load),
        elem_part.strip(),
        f"*SOLID SECTION, ELSET={elset}, MATERIAL=STEEL",
        "*MATERIAL, NAME=STEEL",
        "*ELASTIC", f"{E:.0f}., {NU}",
        "*BOUNDARY", "FIX, 1, 3, 0.0",
        "*STEP", "*STATIC",
        "*CLOAD", f"LOAD, 3, {-P / len(load):.6f}",
        "*NODE PRINT, NSET=NALL", "U",
        "*NODE FILE", "U",
        "*EL FILE", "S",
        "*END STEP",
    ])
    (out / "beam.inp").write_text(deck + "\n")

    r = subprocess.run(["ccx", "-i", "beam"], cwd=out, capture_output=True, text=True)
    if r.returncode != 0:
        print("ccx 失败：\n" + (r.stdout or r.stderr)[-800:], file=sys.stderr)
        return 1

    # ---------- 3) 结果 ----------
    dat = (out / "beam.dat").read_text(errors="ignore")
    disp = {}
    for m in re.finditer(r"^\s*(\d+)\s+([-\d.E+]+)\s+([-\d.E+]+)\s+([-\d.E+]+)\s*$", dat, re.M):
        disp[int(m.group(1))] = float(m.group(4))

    if not disp:
        print("未解析到位移，检查 beam.dat", file=sys.stderr)
        return 1

    w_fe = max(abs(disp[n]) for n in disp)
    I = B * H ** 3 / 12
    w_ex = P * L ** 3 / (3 * E * I)
    err = abs(w_fe - w_ex) / w_ex * 100

    try:
        import matplotlib
        matplotlib.use("Agg")
        import matplotlib.pyplot as plt

        xs = [nodes[n][0] for n in disp]
        ys = [abs(disp[n]) for n in disp]
        fig, ax = plt.subplots(figsize=(7, 4))
        ax.scatter(xs, ys, s=6, c="#2b6cb0", label="FE")
        ax.axhline(w_ex, ls="--", c="#c53030", lw=1, label="Euler-Bernoulli")
        ax.set_xlabel("x [mm]")
        ax.set_ylabel("|w| [mm]")
        ax.set_title(f"Cantilever {etype}, {nelem} elems, {P:.0f} N tip load")
        ax.grid(alpha=0.3)
        ax.legend()
        fig.tight_layout()
        fig.savefig(out / "displacement.png", dpi=140)
        png = out / "displacement.png"
    except Exception as exc:                      # 出图不是硬失败
        print(f"（跳过出图：{exc}）")
        png = None

    print(f"nodes={len(nodes)}  elements={nelem}  type={etype}")
    print(f"max|w|  FE={w_fe:.4f} mm  解析={w_ex:.4f} mm  误差={err:.2f}%")
    if png:
        print(f"saved: {png}")

    if err > 2.0:
        print(f"误差 {err:.2f}% 超过 2% 门限", file=sys.stderr)
        return 1
    print("PASS")
    return 0


if __name__ == "__main__":
    sys.exit(main())
