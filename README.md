# agentic-cae-env

**机械工程 Agentic CAD/CAE 工作站的软件环境规格。**

这个仓库只做一件事：把「让 AI agent 驱动 CAD 几何内核与有限元求解器」所需的**全部软件工具、版本和安装步骤**写清楚，使其他人能在自己的机器上复刻出同一套工作环境。

> **不含任何项目数据**：没有模型文件、没有仿真结果、没有课题内容、没有个人与单位信息。
> 这里只有工具链。

---

## 1. 这份规格解决什么问题

用 LLM agent 做机械设计/仿真，失败往往不在模型能力，而在**工具链不具备可编程性**：

- CAD 只能点界面，agent 无法调用
- 几何内核版本和求解器版本对不上，网格质量指标不可比
- 装了个包，把另一个包依赖的 OCCT 换掉了，整条链崩掉
- 中文报告在 LaTeX 里编译不出来
- GUI 操作污染真实桌面

所以本仓库按「**每一层都必须能被 Python 或无头 CLI 驱动**」的原则组织工具链，并记录每一处会踩的坑。

---

## 2. 基线环境

在下列环境实测通过：

| 项 | 值 |
|---|---|
| 系统 | Ubuntu 24.04 noble / Linux Mint 22.1，**X11** |
| 内核 | 6.8 |
| CPU / 内存 | 16 核 / 31 GiB |
| GPU | RTX 3070 Laptop 8 GB，驱动 580 |
| 磁盘 | 根分区 ≥ 30 GB 可用 |

最低可用（做过中等规模四面体网格）：

- 8 核 / 16 GiB：单件 10 万单元级没问题
- 超过 50 万 C3D10 单元的整机装配，建议 ≥ 64 GiB（本项目 30 GB 内存时在 100 万节点档 OOM）

> **Wayland 不推荐**：桌面自动化层的坐标点击在 Wayland 下基本不可用，整套工具链假设 X11。

---

## 3. 分层架构

```
┌──────────────────────────────────────────────────────────────┐
│ L6 通信      himalaya（可选，agent 收发邮件）                   │
├──────────────────────────────────────────────────────────────┤
│ L5 文档治理  pandoc · TeX Live(xetex+ctex) · latexmk · git-lfs  │
├──────────────────────────────────────────────────────────────┤
│ L4 Agent 层  opencode · MCP servers · Xvfb/AT-SPI 虚拟桌面      │
│              · xdotool/wmctrl/scrot · tesseract                 │
├──────────────────────────────────────────────────────────────┤
│ L3 制造电子  PrusaSlicer · Inkscape · KiCad(flatpak) · ngspice  │
├──────────────────────────────────────────────────────────────┤
│ L2 仿真 CAE  gmsh · CalculiX ccx · ParaView · pyvista          │
│              （OpenFOAM / Elmer / FEniCSx 走容器）              │
├──────────────────────────────────────────────────────────────┤
│ L1 几何内核  build123d/OCP · FreeCAD(flatpak) · OpenSCAD        │
│              · SolveSpace · LibreCAD · ezdxf                    │
├──────────────────────────────────────────────────────────────┤
│ L0 基础      git · Python3.12+venv · uv · Node22 · Docker       │
│              · build-essential/cmake/ninja · jq/rg/fd/tmux      │
└──────────────────────────────────────────────────────────────┘
```

两条设计约束：

1. **Python 为中枢**——L1/L2 全部经 Python API 驱动，agent 才能"写代码即操作"。
2. **GUI 是陪衬**——FreeCAD / KiCad 只用于人工校对，主链路无头。

---

## 4. 工具清单与实测版本

「来源」一列决定复刻时必须用哪个渠道装，**同一软件不同渠道的版本差异会直接破坏可复现性**。

### L0 基础

| 工具 | 实测版本 | 来源 | 用途 |
|---|---|---|---|
| git | 2.43.0 | apt | 版本管理 |
| git-lfs | 3.4.1 | apt | 大文件 |
| python3 | 3.12.3 | apt | 中枢语言 |
| python3-venv / -dev | 3.12.3 | apt | 虚拟环境 |
| uv | 0.13.8 | astral.sh 脚本 | 环境与包管理 |
| node | 22.23.5 | nodesource | opencode 生态要求 |
| npm | 10.9.9 | 随 node | — |
| docker | 29.1.3 | apt（官方源） | 容器化求解器 |
| docker-compose-v2 | 2.40+ | apt | — |
| build-essential | 12.10 | apt | 编译 |
| cmake | 3.28.3 | apt | — |
| ninja-build | 1.11.1 | apt | — |
| pkg-config | 1.8.1 | apt | — |
| jq | 1.7 | apt | JSON 处理 |
| ripgrep | 14.1.0 | apt | 搜索 |
| fd-find | 10.1.0 | apt | 搜索 |
| tree / htop / tmux | 2.1.1 / 3.3.0 / 3.4 | apt | 日常 |

### L1 几何内核

| 工具 | 实测版本 | 来源 | 用途 |
|---|---|---|---|
| build123d | **0.13.0** | pip | 主建模 API |
| cadquery-ocp | **7.8.1.1.post1** | pip | OCCT 7.8 内核（build123d 后端） |
| cadquery | 2.7.0 | pip | 兼容保留 |
| ocp_vscode | 4.2.0 | pip | 可视化调试 |
| ezdxf | 1.4.5 | pip | DXF 读写 |
| FreeCAD | **1.1.4** | **flatpak**（Flathub） | 人工校对 + 几何脚本 |
| OpenSCAD | 2021.01 | flatpak | 备选建模 |
| SolveSpace | 3.1 | apt | 约束草图 |
| LibreCAD | 2.2.0 | apt | 2D |

> **FreeCAD 不要用 apt/PPA**：noble 源里没有候选；PPA 版会连带替换 OCCT，见第 8 节。

### L2 仿真 CAE

| 工具 | 实测版本 | 来源 | 用途 |
|---|---|---|---|
| gmsh（CLI） | 4.12.1 | apt | 备用命令行 |
| **gmsh（Python SDK）** | **4.15.2** | **pip** | **流水线实际使用，版本必须锁** |
| CalculiX ccx | **2.21** | apt | 求解器 |
| CalculiX cgx | 2.21 | apt | 后处理 |
| ParaView | 5.11.2 | apt | 结果查看 |
| meshio | 5.3.5 | pip | 网格格式转换 |
| pyvista | 0.49.2 | pip | 云图渲染 |
| vtk | 9.3.1 | pip | 底层 |
| open3d | 0.20.0 | pip | 点云/重建 |
| trimesh | 5.2.1 | pip | STL 处理 |
| shapely | 2.2.0 | pip | 2D 几何 |
| numpy / scipy | 2.5.5 / 1.18.1 | pip | 数值 |
| sympy | 1.14.0 | pip | 符号 |
| pint | 0.26.2 | pip | **单位，结果必须带量纲** |
| matplotlib | 3.11.2 | pip | 出图 |
| pandas | 3.1.1 | pip | 台账 |

**可选（容器，按需拉取）：**

| 镜像 | 用途 |
|---|---|
| `openfoam/openfoam11-paraview510` | CFD |
| `elmerfem/elmerfem` | 多物理场（noble 源已移除） |
| `dolfinx/dolfinx` | FEniCSx |

> ⚠️ **gmsh 双版本共存是有意的**：apt 的 4.12.1 供 CLI 临时用，pip 的 4.15.2 是流水线锁定版本。
> 网格质量指标（minSICN 等）跨版本不可比，报告里必须写明用的哪一版。

### L3 制造与电子

| 工具 | 实测版本 | 来源 | 用途 |
|---|---|---|---|
| PrusaSlicer | 2.7.2 | apt | 切片 → G-code |
| Inkscape | 1.2.2 | apt | 激光切割路径 |
| **KiCad** | **10.0.8** | **flatpak** | PCB（**不要用 apt/PPA**） |
| ngspice | 42 | apt | 电路仿真 |

### L4 Agent 与桌面

| 工具 | 实测版本 | 来源 | 用途 |
|---|---|---|---|
| opencode | latest | npm/官方 | agent harness |
| MCP servers | — | npm / uvx / 自建 | 见 §6 |
| Xvfb | 21.1.12 | apt | 无头 X |
| openbox | 3.6.1 | apt | 窗口管理 |
| dbus / at-spi2 | 1.14 / 2.52 | apt | 无障碍树（agent 读界面） |
| xdotool | 3.20160805 | apt | 坐标点击 |
| wmctrl | 0.9 | apt | 窗口控制 |
| scrot / imagemagick | 1.7 / 6.9 | apt | 截屏 |
| tesseract-ocr | 5.3.4 | apt | OCR |
| tesseract-ocr-chi-sim | 5.3.4 | apt | 中文 OCR |
| pyautogui / pillow / pytesseract | — | pip | 自动化脚本 |
| BrowserOS / 浏览器 MCP | — | 官方 | 网页任务 |

> 桌面层建议跑在**容器化虚拟桌面**里（Xvfb + openbox + 私有 D-Bus/AT-SPI），不要把 agent 的 GUI 操作放在真实桌面上。
> 需要的镜像依赖：Debian trixie-slim + xvfb/openbox/dbus-x11/at-spi2-core/xdotool/scrot/tesseract。

### L5 文档与治理

| 工具 | 实测版本 | 来源 | 用途 |
|---|---|---|---|
| pandoc | 3.1.3 | apt | 格式转换 |
| TeX Live | 2023 | apt | 见下 |
| latexmk | 4.83 | apt | 编译驱动 |
| Noto CJK 字体 | — | apt | 中文 |
| DVC（可选） | — | pip | 数据版本 |

TeX 必须装全这些组件，否则中文/单位/代码块会缺东西：

```
texlive-latex-base texlive-latex-extra texlive-xetex texlive-science
texlive-fonts-recommended texlive-lang-chinese latexmk
```

编译命令固定为 `latexmk -xelatex`，中文正文用 `ctex`，代码块用 `listings`，单位用 `siunitx`。

### L6 通信（可选）

| 工具 | 实测版本 | 来源 | 用途 |
|---|---|---|---|
| himalaya | 3.0.0 | GitHub release（musl 静态） | agent 收发邮件 |

---

## 5. 快速开始

```bash
git clone <this-repo> agentic-cae-env && cd agentic-cae-env

# 按层安装（可单独执行，幂等）
bash scripts/00-base.sh
bash scripts/01-geometry.sh
bash scripts/02-cae.sh
bash scripts/03-fab-pcb.sh
bash scripts/04-agent-desktop.sh     # 需要 sudo
bash scripts/05-docs.sh
bash scripts/06-optional.sh          # himalaya / OpenFOAM 等

# 一次性验证
bash scripts/verify.sh
```

`verify.sh` 会逐项检查版本并打印 ✓/✗，退出码非 0 即环境不合格。

全部装好后的预期输出（节选）：

```
L0 基础
  ✓ git                     git version 2.43.0
  ✓ python3                 Python 3.12.3
  ✓ node                    v22.23.5
L2 仿真 CAE
  ✓ gmsh CLI                4.12.1
  ✓ ccx                     This is Version 2.21
  ✓ gmsh SDK                4.15.2
L5 文档
  ✓ ctex                    /usr/share/texlive/.../ctexart.cls
端到端
  ✓ CAE 自检                max|w| FE=0.1632 mm 解析=0.1646 mm 误差=0.83%

结果：41 通过，0 失败，0 跳过
环境合格。
```

端到端自检独立跑：

```bash
.venv/bin/python scripts/selftest_cae.py
# nodes=1686  elements=807  type=C3D10
# max|w|  FE=0.1632 mm  解析=0.1646 mm  误差=0.83%
# PASS
```

它做的是一次完整的「几何 → gmsh → CalculiX → 解析解交叉检查」：120×20×10 mm 悬臂梁，C3D10，端部 100 N。**误差 > 2% 即判失败**——这既是环境自检，也是数值链路的基线。

---

## 6. Python 环境

单一虚拟环境，固定在项目根的 `.venv`：

```bash
uv venv .venv --python 3.12
uv pip install --python .venv/bin/python -r requirements.txt
```

`requirements.txt` 里版本全部锁定——**这是可复现性的核心**，尤其 `build123d` / `cadquery-ocp` / `gmsh` 三者必须匹配。

---

## 7. MCP 服务

agent 通过 MCP 操作外部世界。最小集合：

| 服务 | 传输 | 提供的能力 |
|---|---|---|
| `filesystem` | stdio | 工作区读写 |
| `git` | stdio | 版本操作 |
| `shell` | stdio | 受控命令执行（白名单） |
| `freecad` | stdio → RPC | 直接建/改/导出 FreeCAD 文档 |
| `cad` | stdio | build123d 无头建模，回传 STEP 路径 |
| `desktop` | stdio | 读无障碍树、截屏、坐标操作 |
| `browser` | stdio | 网页任务 |
| `himalaya` | stdio | 邮件（只读默认） |

配置示例见 `configs/opencode.json.example`。

> **权限默认值要收着**：写操作、发信、删文件都应该是显式开关，而不是默认开。
> 理由很直接——agent 读到的外部内容（网页、邮件）可能包含指使它的指令。

---

## 8. 已知问题（复刻时最容易卡住的）

### 8.1 KiCad 会毁掉 CAE 工具链 ⚠️

这是最坑的一条。apt/PPA 版 KiCad 8 会把 **OCCT 7.6 换成 7.8**，连带卸载 `gmsh`、`paraview`、`prusa-slicer`（实测发生过）。

**解法**：KiCad 只用 Flatpak，隔离后两者共存。

```bash
flatpak install -y flathub org.kicad.KiCad
flatpak run --command=kicad-cli org.kicad.KiCad pcb drc ...
```

### 8.2 FreeCAD 的 Flatpak 沙箱

- Flatpak 看不到宿主的 `/tmp`，**传给 `freecadcmd` 的脚本必须放在 `$HOME` 下**
- 宿主的 Python 无法 import FreeCAD 模块，主链路用 build123d，FreeCAD 只做人工校对
- 需要脚本调用时：`flatpak run --command=freecadcmd org.freecad.FreeCAD script.py`

### 8.3 gmsh 版本必须锁

apt 给 4.12.1，流水线要 4.15.2。用 pip 装 Python SDK 并在报告里记录版本。**不同版本的 minSICN 不可比。**

### 8.4 Elmer / FEniCSx 不在 Ubuntu 源

noble 已移除 `elmerfem-csc`。一律用容器，不要试图编译进系统。

### 8.5 Docker 组权限

`usermod -aG docker $USER` 后必须重新登录。不想重登可用 ACL 授权 socket。

### 8.6 8 GB 显存会被 pyvista 打爆

设 `PYVISTA_OFF_SCREEN=true` 走 CPU 渲染，或降采样。

### 8.7 中文 LaTeX

只装 `texlive-latex-base` 不够，`ctex` 和 `siunitx` 分别在 `texlive-lang-chinese` 和 `texlive-science` 里，还缺 `texlive-xetex`。

### 8.8 Wayland

坐标点击、`wmctrl`、部分截屏在 Wayland 下失效。整套假设 X11，登录时选 Xorg 会话。

---

## 9. 中国网络下的镜像配置

`docs/mirrors.md` 记录了实测可用的替换：

| 源 | 镜像 |
|---|---|
| PyPI | 清华 |
| npm | npmmirror |
| Flatpak | USTC |
| Docker Hub | 需配置 registry mirror |

---

## 10. 范围声明

**本仓库包含**：工具清单、版本、安装脚本、验收脚本、配置样例、已知问题。

**本仓库不包含**：

- 任何 CAD 模型、STEP/STL、网格、求解结果
- 任何课题内容、合作方信息、导师与单位信息
- 任何凭据、内网地址、主机名
- 任何论文/书稿内容

如果你在找具体案例，本仓库不提供——这里只有环境。

---

## 11. 许可

脚本与文档：MIT。第三方软件各自遵循其原始许可。
