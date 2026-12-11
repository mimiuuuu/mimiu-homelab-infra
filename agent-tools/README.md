<div align="center">

# Agent Tools · 第二层：Agent 工具链与网络打通方案

**借助 AI Agent 协同开发的自动化巡检、进程守护与跨网 SSH 隧道工具库**

<p align="center">
  <img src="https://img.shields.io/badge/Layer_2-Agent_Tools-blueviolet?style=flat-square" alt="Layer 2 Agent Tools" height="22" />
  <img src="https://img.shields.io/badge/Scripts-PowerShell-blue?style=flat-square" alt="PowerShell" height="22" />
  <img src="https://img.shields.io/badge/Networking-Reverse_SSH_%2B_ProxyJump-orange?style=flat-square" alt="Reverse SSH + ProxyJump" height="22" />
  <img src="https://img.shields.io/badge/Hardening-Loopback_Default-brightgreen?style=flat-square" alt="Hardening Loopback Default" height="22" />
</p>

[⬅️ 返回总仓首页](../README.md) · [🛠️ 运维脚本](#-一运维巡检与守护脚本scripts) · [🌐 跨网穿透方案](#-二跨网穿透与网络打通方案networking) · [🔒 安全约定](#-三安全红线与参数化约定)

</div>

---

## 🏗️ 能力全景

```mermaid
flowchart LR
    Agent["AI Agent / 运维终端"]
    HC["health-check.ps1<br/>服务 · 端口 · 公钥SHA256 · DNS · 外网连通"]
    WD["relay-watchdog.ps1<br/>端口探活掉线拉起 (DB_URL + -k _)"]
    TUN["ssh-reverse-tunnel.ps1<br/>校园网/NAT 后主动外拨保活隧道"]
    PLAN["campus-vm-relay-plan.md<br/>公网中继 ProxyJump → 校园网宿主机 VM"]

    Agent --> HC
    Agent --> WD
    Agent --> PLAN --> TUN
```

---

## 🛠️ 一、运维巡检与守护脚本（`scripts/`）

| 脚本 | 适用场景 | 核心能力与安全加固 |
|---|---|---|
| **[health-check.ps1](scripts/health-check.ps1)** | RustDesk + ddns-go 一键体检 | 一次性检查 `hbbs`/`hbbr`/`ddns-go` 服务状态、`21115–21117` & `9876` 监听、三处 `id_ed25519.pub` SHA256 一致性（已修复全缺失时虚报 OK 与越界崩溃 Bug）、DNS 解析与外网端口可达性 |
| **[relay-watchdog.ps1](scripts/relay-watchdog.ps1)** | 计划任务兜底探活 | 每 10 分钟探测 `21116` / `21117` 监听状态，挂掉时自动注入 `DB_URL` 与 `-k _` 后台静默重启服务，支持参数化传入域名与局域网 IP |

### 快速调用示例

```powershell
# 运行一键体检（传入部署根目录与域名）
powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\health-check.ps1 `
  -Root "D:\homelab\rustdesk" `
  -Domain "rustdesk.example.com"
```

---

## 🌐 二、跨网穿透与网络打通方案（`networking/`）

| 文件 | 状态 | 说明 |
|---|---|---|
| **[ssh-reverse-tunnel.ps1](networking/ssh-reverse-tunnel.ps1)** | ✅ **可用脚本** | 运行于校园网/多层 NAT 后的 Windows 主机，主动外拨公网中继维持反向 SSH 隧道；**默认绑定中继机 `127.0.0.1`** 配合 `ProxyJump`，支持指定 `-TargetHost` 转发内网虚拟机与 10 秒断线自动重连 |
| **[campus-vm-relay-plan.md](networking/campus-vm-relay-plan.md)** | 🗓️ **架构草案** | 下一阶段核心演进设计：通过公网自建中继服务器（VPS），实现公网 Agent 通过 SSH 安全、稳定接入校园网设备机内的虚拟机 |

### 反向隧道安全用法示例

```powershell
# 推荐：仅绑定中继机 127.0.0.1，由公网 Agent 通过 ssh -J 跳板接入宿主机或虚拟机
.\networking\ssh-reverse-tunnel.ps1 `
  -RelayHost "jump.example.com" `
  -RelayUser "tunnel" `
  -RelayPort 2222 `
  -TargetHost "192.0.2.101" `
  -LocalPort 22
```

---

## 🔒 三、安全红线与参数化约定

1. **所有敏感输入必须参数化**：仓库内严禁硬编码真实域名、公网/内网 IP、本机路径或私钥路径；所有脚本均通过 `param(...)` 在运行时注入。
2. **默认最小暴露原则**：反向 SSH 隧道默认绑定 `127.0.0.1`，除非公网中继机配有严格源 IP 白名单并显式传入 `-BindAddress '0.0.0.0'`，否则绝不把内网端口裸露到公网。
3. **与服务舱解耦**：跨服务通用的脚本与网络设计统一沉淀在此层，供 `services/` 中任意编号服务舱复用。
