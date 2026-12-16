<div align="center">

# Homelab Infra · 个人基础设施数据仓库

**自建服务部署档案 · Agent 运维与跨网穿透工具 · 全局可检索避坑库**

<p align="center">
  <img src="https://img.shields.io/badge/Architecture-3--Layer_Infra_Vault-blue?style=flat-square" alt="3-Layer Infra Vault" height="22" />
  <a href="services/README.md"><img src="https://img.shields.io/badge/Services-Cabins_01--02_Active-orange?style=flat-square" alt="Services Cabins 01-02 Active" height="22" /></a>
  <a href="agent-tools/README.md"><img src="https://img.shields.io/badge/Agent_Tools-Scripts_%26_VPS_Relay-blueviolet?style=flat-square" alt="Agent Tools" height="22" /></a>
  <a href="pitfalls/README.md"><img src="https://img.shields.io/badge/Pitfalls-19_Indexed-green?style=flat-square" alt="Pitfalls 19 Indexed" height="22" /></a>
  <a href="CONVENTIONS.md"><img src="https://img.shields.io/badge/Conventions-Sanitized_%26_BOM-lightgrey?style=flat-square" alt="Conventions Sanitized and BOM" height="22" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-yellow?style=flat-square" alt="License MIT" height="22" /></a>
</p>

[仓库作用与规划](#-仓库作用与总体规划) · [三层架构](#-三层架构) · [项目索引目录](#-项目索引目录) · [未来规划](#-总体演进路线roadmap) · [规范与红线](#-安全与协作规范)

</div>

---

## 🎯 仓库作用与总体规划

本仓库是我个人的**基础设施与网络工程总档案库（Homelab Vault）**，用于统一沉淀所有自建服务、云主机与跨网访问方案，解决日常运维中「配完就忘、换机难复现、踩过的坑重复踩」三个核心痛点：

- **可复现的服务舱（`services/`）**：每一套独立搭建的服务、虚拟机或公网 VPS 都作为一个编号服务舱入库，留存架构拓扑、关键参数与全量脱敏配置模板。
- **Agent 协同工程工具（`agent-tools/`）**：存放借助 AI Agent 开发打磨的一键巡检脚本、守护看门狗、VPS 中转工具及跨内网穿透方案。
- **可检索的避坑档案（`pitfalls/`）**：将每一次排障经历按 `PIT-XXX` 全局编号整理成「现象 → 根因 → 方案 → 验证」，通过多维索引表秒查复用。

---

## 🏗️ 三层架构

```mermaid
flowchart TB
    Root["Homelab Infra 个人数据仓库"]
    L1["services/ · 第一层：自建服务舱<br/>按 01, 02, 03... 编号沉淀部署档案与脱敏模板"]
    L2["agent-tools/ · 第二层：Agent 工具与穿透方案<br/>存放巡检脚本、VPS 中转拉取与跨网隧道打通设计"]
    L3["pitfalls/ · 第三层：避坑档案与索引<br/>全局 PIT-XXX 编号，支持按现象/标签/服务舱直达"]

    Root --> L1
    Root --> L2
    Root --> L3

    S1["01-rustdesk-ddns-windows ✅ 已服役"] --> L1
    S2["02-caddy-unified-entry ✅ 已服役"] --> L1
    S3["03-vps-foundation 🗓️ 规划中"] --> L1
    S4["04-campus-ssh-relay 🗓️ 规划中"] --> L1
```

---

## 🗂️ 项目索引目录

> 💡 点击任意条目即可进入对应子仓的独立门面 `README.md` 查看完整架构、参数与实操文档。

### 第一层 · 自建服务舱（[`services/`](services/README.md)）

| 编号 | 服务舱 | 状态 | 一句话定位 | 门面入口 |
|---|---|---|---|---|
| **01** | `01-rustdesk-ddns-windows` | ✅ **已服役** | Windows 原生 WinSW 零 Docker 自建 RustDesk 中继 + `ddns-go` 动态域名服务 | [进入 01 号服务舱](services/01-rustdesk-ddns-windows/README.md) |
| **02** | `02-caddy-unified-entry` | ✅ **已服役** | 单高位端口 + `lego` DNS-01 通配符证书 + WinSW 服务化 + 每周自动续签的统一 HTTPS 反代入口 | [进入 02 号服务舱](services/02-caddy-unified-entry/README.md) |
| **03** | `03-vps-foundation` | 🗓️ **规划中** | 公网 VPS 初始化、SSH 安全加固与防火墙基线底座 | [查看服务舱规划](services/README.md) |
| **04** | `04-campus-ssh-relay` | 🗓️ **规划中** | 公网中继跳板机配置 + 校园网宿主机内虚拟机持久化接入方案 | [查看服务舱规划](services/README.md) |

### 第二层 · Agent 工具与网络打通（[`agent-tools/`](agent-tools/README.md)）

| 模块 | 类别 | 状态 | 一句话定位 | 入口 |
|---|---|---|---|---|
| **运维脚本** | `scripts/` | ✅ **可用** | 服务与端口一键体检（`health-check.ps1`）、掉线自动拉起看门狗（`relay-watchdog.ps1`） | [进入工具与方案门面](agent-tools/README.md) |
| **VPS 中转拉取 GitHub** | `networking/` | ✅ **可用** | 借公网 VPS 经 SSH/SFTP 拉取 GitHub Release 资产与远程命令回显（`github-via-vps/`） | [进入中转工具说明](agent-tools/networking/github-via-vps/README.md) |
| **SSH 反向隧道** | `networking/` | ✅ **可用** | 内网/校园网主机主动外拨公网中继建立断线自愈 SSH 反向隧道（`ssh-reverse-tunnel.ps1`） | [查看穿透脚本说明](agent-tools/README.md) |
| **校园网 VM 穿透方案** | `networking/` | 🗓️ **草案** | 公网 Agent 经自建中继 `ProxyJump` 访问校园网宿主机虚拟机的完整拓扑与安全基线 | [查看设计草案](agent-tools/networking/campus-vm-relay-plan.md) |

### 第三层 · 避坑档案与索引（[`pitfalls/`](pitfalls/README.md)）

| 专题档案 | 收录范围 | 条目数 | 一句话定位 | 入口 |
|---|---|---|---|---|
| **Windows + RustDesk** | `PIT-001` ~ `PIT-009` | **9 条** | WinSW 密钥漂移、`DB_URL`、NAT 回环、防火墙按程序放行、路由器上限与 `ddns-go` 排坑 | [打开避坑总索引](pitfalls/README.md) |
| **Caddy 入口 & VPS 工具** | `PIT-010` ~ `PIT-019` | **10 条** | 家宽封 `443`、WinSW 服务化与 `lego v5` 续签、BOM 中文路径防呆及 VPS 拉取 GitHub 排坑 | [查看专题档案](pitfalls/caddy-and-vps-networking.md) |
| **校园网 & VM 穿透** | `PIT-020+` | 🗓️ **预留** | 后续记录校园网多层 NAT、SSH 隧道断网重连及虚拟机网络模式踩坑 | [查看登记规范](pitfalls/README.md) |

---

## 🗺️ 总体演进路线（Roadmap）

- [x] **阶段 1 · 基础设施总仓骨架成型 & 01/02 号服务舱落地**：完成三层结构建仓，归档 `RustDesk + ddns-go`、`Caddy 统一入口（WinSW 服务化 + 自动续签）`、VPS 拉取工具链与 19 条避坑索引。
- [ ] **阶段 2 · 公网 VPS 底座入舱（`03-vps-foundation`）**：沉淀公网 VPS 初始化脚本、仅公钥认证与防火墙基线，为后续中继穿透提供公网锚点。
- [ ] **阶段 3 · 公网中继打通校园网设备机内虚拟机（`04-campus-ssh-relay`）**：利用自建公网中继服务器，打通公网 Agent 到校园网宿主机内虚拟机的稳定低权 SSH 通道。
- [ ] **阶段 4 · 避坑索引体系持续扩充**：保持每次故障排查皆以 `PIT-XXX` 归档，形成覆盖 Windows 服务、Linux VPS 与校园网 NAT 的长期知识库。

---

## 🔒 安全与协作规范

- **强制防误提交**：仓库受 [.gitignore](.gitignore) 保护，严禁入库任何真实私钥、证书、SQLite 状态库、真实配置文件（仅保留 `.example`）、日志、真实域名/IP 及 AccessKey。
- **统一导出标准**：所有后续合入本仓库的脚本安全基线、占位符规则（`example.com` / `{{DEPLOY_ROOT}}` / `<REDACTED>`）与 PowerShell UTF-8 BOM 规范详见 [CONVENTIONS.md](CONVENTIONS.md)。

---

## 📄 License

本项目基于 [MIT License](LICENSE) 开源。
