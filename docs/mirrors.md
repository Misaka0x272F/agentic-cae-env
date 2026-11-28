# 中国网络下的镜像配置

全部为实测可用。若更换地区或镜像失效，按同样的方式替换。

## PyPI / uv

```bash
export UV_INDEX_URL=https://pypi.tuna.tsinghua.edu.cn/simple
# 或写进 ~/.config/uv/uv.toml
```

## npm

```bash
npm config set registry https://registry.npmmirror.com
```

## Flatpak

```bash
sudo flatpak remote-modify flathub --url=https://mirrors.ustc.edu.cn/flathub
```

## Docker Hub

```bash
# /etc/docker/daemon.json
{
  "registry-mirrors": ["https://<your-mirror>"]
}
sudo systemctl restart docker
```

## Node（nodesource）

```bash
# 若官方源慢，可改用 https://mirrors.tuna.tsinghua.edu.cn/nodesource/
```

## TeX / apt

```bash
sudo sed -i 's|http://archive.ubuntu.com|https://mirrors.tuna.tsinghua.edu.cn|g' /etc/apt/sources.list
```

## 注意

- 镜像只解决"下载慢"，不解决"版本不一致"。**锁版本仍然靠 `requirements.txt` 和 apt 精确版本号。**
- 部分镜像对新包有同步延迟；遇到 `No matching distribution` 先切回官方源确认是不是镜像滞后。
