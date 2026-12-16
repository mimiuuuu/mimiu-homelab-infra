<div align="center">

# GitHub via VPS · 公网中转拉取工具链

**直连 GitHub 较慢或受限时，借助自有公网 VPS 经 SSH/SFTP 安全中转下载 Release 与执行命令**

<p align="center">
  <img src="https://img.shields.io/badge/Layer_2-Agent_Tools-blueviolet?style=flat-square" alt="Layer 2 Agent Tools" height="22" />
  <img src="https://img.shields.io/badge/Runtime-Node.js_%2B_ssh2-brightgreen?style=flat-square" alt="Node.js ssh2" height="22" />
  <img src="https://img.shields.io/badge/Auth-Ed25519_Key_Only-blue?style=flat-square" alt="Ed25519 Key Only" height="22" />
  <img src="https://img.shields.io/badge/Transport-SSH_%2B_SFTP-orange?style=flat-square" alt="SSH + SFTP" height="22" />
</p>

[⬅️ 返回总仓首页](../../../README.md) · [🛠️ 返回 Agent 工具库](../../README.md) · [常见排坑 PIT-015 / 016](../../../pitfalls/caddy-and-vps-networking.md)

</div>

---

## 🏗️ 链路拓扑

不落地明文密码，全部认证走 Ed25519 私钥，远端临时文件拉取完自动清理：

```mermaid
flowchart LR
    Local["本机客户端<br/>(gh-fetch.cjs / vps-exec.cjs)"]
    VPS["自有公网 VPS<br/>(jump.example.com)"]
    GH["GitHub API &amp; Release CDN<br/>(api.github.com / objects.githubusercontent.com)"]

    Local -->|"1. SSH 免密触发下载"| VPS -->|"2. HTTPS 拉取至 /tmp 唯一临时文件"| GH
    GH -->|"3. 下载完成"| VPS -->|"4. SFTP 回传并清理远端临时文件"| Local
```

---

## 🚀 一、一次性环境准备

### 1. 安装 Node.js 依赖

```powershell
cd agent-tools\networking\github-via-vps
npm install
```

### 2. 生成并部署 Ed25519 公私钥

```powershell
# PowerShell 下生成无密码 Ed25519 密钥（替换 <KEY_PATH> 为本机路径）
ssh-keygen -t ed25519 -f <KEY_PATH> -N "" -C agent-home

# 若生成时未自动写入 .pub，可直接从私钥导出公钥：
ssh-keygen -y -f <KEY_PATH>
```

将导出的公钥追加到 VPS 目标用户（建议普通 sudo 用户，而非直接使用 `root`）的 `~/.ssh/authorized_keys`：

```bash
mkdir -p ~/.ssh && chmod 700 ~/.ssh
echo 'ssh-ed25519 AAAA... agent-home' >> ~/.ssh/authorized_keys
chmod 600 ~/.ssh/authorized_keys
```

---

## ⚙️ 二、环境变量说明

脚本运行前通过环境变量注入配置（严禁硬编码写死进脚本）：

| 变量名 | 必填 | 默认值 | 说明 |
|---|---|---|---|
| `VPS_HOST` | ✅ 是 | — | VPS 域名或公网 IP（如 `jump.example.com`） |
| `VPS_KEY` | ✅ 是 | — | 本机 SSH Ed25519 私钥路径 |
| `VPS_USER` | ❌ 否 | `ubuntu` | VPS 登录用户名（建议普通账号，不硬编码 `root`） |
| `VPS_PORT` | ❌ 否 | `22` | VPS SSH 端口 |

---

## 💡 三、使用示例

```powershell
# 配置当前会话环境变量
$env:VPS_HOST = "jump.example.com"
$env:VPS_KEY  = "$env:USERPROFILE\.ssh\id_ed25519_vps"
$env:VPS_USER = "ubuntu"

# 1. 拉取最新版 GitHub Release 资产（使用精确后缀避免误命中签名文件）
node .\gh-fetch.cjs nilaoda/BBDown win-x64.zip bbdown.zip

# 2. 在 VPS 上执行只读/诊断命令并回显标准输出与退出码
node .\vps-exec.cjs "curl -s https://api.github.com/users/<user>/repos"
```

---

## ⚠️ 常见踩坑

- **关键词匹配过于宽泛误下载 `.pem` / `.sig`**：详见 [PIT-015](../../../pitfalls/caddy-and-vps-networking.md#pit-015)（现已改为 `grep -Fi` 字面匹配，请传全后缀如 `windows_amd64.zip`）。
- **`api.github.com` 可通但下载超时**：详见 [PIT-016](../../../pitfalls/caddy-and-vps-networking.md#pit-016)（需同时确保 VPS 能直连 `objects.githubusercontent.com`）。
