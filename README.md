<div align="center">

# Homelab Infra · 个人基础设施与 Agent 自主知识仓

**Agent-First 运维架构 · 编号自建服务舱 · 跨网穿透工具 · 省 Token 全局避坑索引**

<p align="center">
  <a href="AGENTS.md"><img src="https://img.shields.io/badge/Agent_First-AGENTS.md_%2B_llms.txt-blueviolet?style=flat-square" alt="Agent First AGENTS.md and llms.txt" height="22" /></a>
  <a href="services/README.md"><img src="https://img.shields.io/badge/Services-Cabins_01--03_Active-orange?style=flat-square" alt="Services Cabins 01-03 Active" height="22" /></a>
  <a href="agent-tools/README.md"><img src="https://img.shields.io/badge/Agent_Tools-Scripts_%26_VPS_Relay-blue?style=flat-square" alt="Agent Tools" height="22" /></a>
  <a href="pitfalls/INDEX.md"><img src="https://img.shields.io/badge/Pitfalls-31_Indexed-green?style=flat-square" alt="Pitfalls 31 Indexed" height="22" /></a>
  <a href="CONVENTIONS.md"><img src="https://img.shields.io/badge/Security-Sanitized_%26_Redacted-lightgrey?style=flat-square" alt="Sanitized and Redacted" height="22" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow?style=flat-square" alt="License MIT" height="22" /></a>
</p>

[🤖 AI Agent 快速入口](#-ai-agent-自主阅读入口推荐复制给你的-agent) · [三层架构](#-三层架构) · [项目索引目录](#-项目索引目录) · [总体演进路线](#-总体演进路线roadmap) · [安全规范](#-安全与协作规范)

</div>

---

## 🤖 AI Agent 自主阅读入口（推荐复制给你的 Agent）

本仓库专为 **AI Agent 自主检索、节省 Token、零猜错一键复刻** 设计。其他人或你自己的 Agent 接手时，无需全仓通读：

| 入口文件 | 作用 | Token 策略 |
|---|---|---|
| **[AGENTS.md](AGENTS.md)** | **Agent 执行总手册**：6 条硬红线 + 任务→最小阅读集路由表 + 端口/网段字典 + 四步 SOP | 必读首入口，直达唯一目标文件 |
| **[llms.txt](llms.txt)** | **全仓精简清单**：< 3 KB 一眼扫描所有服务舱、工具链与详档路径 | 适合远程拉取或快速上下文注入 |
| **[pitfalls/INDEX.md](pitfalls/INDEX.md)** | **1 行 1 坑速查表**：覆盖 `PIT-001` ~ `PIT-031` 报错症状与一句话解法 | ~1.5K Token 覆盖 90% 排障，命中后再按需读详文 |

> **直接复制给任何 Agent 的提示词**：
> `先读取本仓库的 AGENTS.md 与 pitfalls/INDEX.md，按「任务→最小阅读集路由表」定位我要部署的服务舱与速查卡，严格遵守 6 条硬红线（严禁回显明文密钥、不强行 RunAs、不强杀正在跑 TUN 的代理进程）帮我完成部署与验收。`

---

## 🏗️ 三层架构

```mermaid
flowchart TB
    Root["Homelab Infra (Agent-First 知识仓)<br/>AGENTS.md · llms.txt · CONVENTIONS.md"]
    L1["services/ · 第一层：自建服务舱<br/>含 Agent 速查卡、架构图与全脱敏配置模板"]
    L2["agent-tools/ · 第二层：Agent 工具与穿透方案<br/>巡检看门狗脚本、VPS 中转下载与跨网隧道"]
    L3["pitfalls/ · 第三层：避坑索引库<br/>INDEX.md 极速检索 + PIT-001~031 详文锚点"]

    Root --> L1
    Root --> L2
    Root --> L3

    S1["01-rustdesk-ddns-windows ✅ 已服役"] --> L1
    S2["02-caddy-unified-entry ✅ 已服役"] --> L1
    S3["03-easytier-mesh-localsend ✅ 已服役"] --> L1
    S4["04-vps-foundation 🗓️ 规划中"] --> L1
    S5["05-campus-ssh-relay 🗓️ 规划中"] --> L1
```

---

## 🗂️ 项目索引目录

### 第一层 · 自建服务舱（[`services/`](services/README.md)）

| 编号 | 服务舱 | 状态 | 一句话定位 | 门面入口 |
|---|---|---|---|---|
| **01** | `01-rustdesk-ddns-windows` | ✅ **已服役** | Windows 原生 WinSW 零 Docker 自建 RustDesk 中继 + `ddns-go` 动态域名服务 | [进入 01 号服务舱](services/01-rustdesk-ddns-windows/README.md) |
| **02** | `02-caddy-unified-entry` | ✅ **已服役** | 单高位端口 + `lego v5` DNS-01 通配符证书 + WinSW 服务化 + 每周自动续签统一入口 | [进入 02 号服务舱](services/02-caddy-unified-entry/README.md) |
| **03** | `03-easytier-mesh-localsend` | ✅ **已服役** | EasyTier `--no-tun` 纯中继 + Mihomo TUN 共存 + LocalSend（53317 单 IP 白名单）+ 手机 Astral | [进入 03 号服务舱](services/03-easytier-mesh-localsend/README.md) |
| **04** | `04-vps-foundation` | 🗓️ **规划中** | 公网 VPS 初始化、SSH 安全加固与防火墙基线底座 | [查看服务舱规划](services/README.md) |
| **05** | `05-campus-ssh-relay` | 🗓️ **规划中** | 公网中继跳板机配置 + 校园网宿主机内虚拟机持久化接入方案 | [查看服务舱规划](services/README.md) |

### 第二层 · Agent 工具与网络打通（[`agent-tools/`](agent-tools/README.md)）

| 模块 | 类别 | 状态 | 一句话定位 | 入口 |
|---|---|---|---|---|
| **运维脚本** | `scripts/` | ✅ **可用** | 服务与端口一键体检（`health-check.ps1`）、掉线自动拉起看门狗（`relay-watchdog.ps1`） | [进入工具与方案门面](agent-tools/README.md) |
| **VPS 中转拉取 GitHub** | `networking/` | ✅ **可用** | 借公网 VPS 经 SSH/SFTP 拉取 GitHub Release 资产与远程命令回显（`github-via-vps/`） | [进入中转工具说明](agent-tools/networking/github-via-vps/README.md) |
| **SSH 反向隧道** | `networking/` | ✅ **可用** | 内网/校园网主机主动外拨公网中继建立断线自愈 SSH 反向隧道（`ssh-reverse-tunnel.ps1`） | [查看穿透脚本说明](agent-tools/README.md) |
| **校园网 VM 穿透方案** | `networking/` | 🗓️ **草案** | 公网 Agent 经自建中继 `ProxyJump` / EasyTier 子网代理访问校园网宿主机内虚拟机 | [查看设计草案](agent-tools/networking/campus-vm-relay-plan.md) |

### 第三层 · 避坑档案与索引（[`pitfalls/`](pitfalls/README.md)）

| 专题档案 | 收录范围 | 条目数 | 一句话定位 | 入口 |
|---|---|---|---|---|
| **AI 极速检索表** | `PIT-001` ~ `PIT-031` | **31 条** | 1 行 1 坑紧凑索引表（报错关键词 + 一句话解法），供 Agent 极低 Token 查错 | [打开 INDEX.md](pitfalls/INDEX.md) |
| **Windows + RustDesk** | `PIT-001` ~ `PIT-009` | **9 条** | WinSW 密钥漂移、`DB_URL`、NAT 回环、防火墙按程序放行、路由器上限与 `ddns-go` | [查看专题详文](pitfalls/rustdesk-windows-winsw.md) |
| **Caddy 入口 & VPS 工具** | `PIT-010` ~ `PIT-019` | **10 条** | 家宽封 `443`、WinSW 服务化与 `lego v5` 续签、BOM 中文路径防呆及 VPS 拉取 GitHub | [查看专题详文](pitfalls/caddy-and-vps-networking.md) |
| **EasyTier + TUN + LocalSend** | `PIT-020` ~ `PIT-031` | **12 条** | Mihomo TUN/Fake-IP 冲突、热重载恢复策略组、LocalSend 指纹/冻结与安卓单 VPN 槽位 | [查看专题详文](pitfalls/easytier-localsend-tun-coexistence.md) |
| **校园网 & VM 穿透** | `PIT-032+` | 🗓️ **预留** | 后续记录公网 VPS `ProxyJump` 硬化、校园网多层 NAT 与虚拟机实验室排坑 | [查看登记规范](pitfalls/README.md) |

---

## 🗺️ 总体演进路线（Roadmap）

- [x] **阶段 1 · 三层结构建仓 & 01–03 号服务舱 + Agent-First 体系落地**：归档 `RustDesk`、`Caddy 统一入口`、`EasyTier + LocalSend + TUN 共存`，建立 `AGENTS.md` / `llms.txt` / `pitfalls/INDEX.md`（31 条避坑索引）。
- [ ] **阶段 2 · 公网 VPS 底座入舱（`04-vps-foundation`）**：沉淀公网 VPS 初始化脚本、仅公钥认证与防火墙基线，为后续中继穿透提供公网锚点。
- [ ] **阶段 3 · 公网中继打通校园网设备机内虚拟机（`05-campus-ssh-relay`）**：利用自建公网中继或子网代理，打通公网 Agent 到校园网宿主机内虚拟机的稳定低权 SSH 通道。
- [ ] **阶段 4 · 避坑索引体系持续扩充**：保持每次故障排查皆以 `PIT-XXX` 归档并同步 `INDEX.md`。

---

## 🔒 安全与协作规范

- **强制防误提交**：仓库受 [.gitignore](.gitignore) 保护，严禁入库任何真实私钥、证书、SQLite 状态库、真实配置文件（仅保留 `.example`）、`.env` / `.status` / 日志、真实域名/IP 及 AccessKey。
- **最高红线与统一标准**：严禁 Agent 明文输出密钥；全部占位符约定（`example.com` / `{{DEPLOY_ROOT}}` / `<REDACTED>`）与 PowerShell UTF-8 BOM 规范详见 [CONVENTIONS.md](CONVENTIONS.md)。

---

## 📄 License

本项目基于 [MIT License](LICENSE) 开源。
