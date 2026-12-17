<div align="center">

# Cabin 01 · Windows 原生 RustDesk 中继 + ddns-go

**零 Docker · WinSW 原生服务化 · 三服务常驻仅 ~44 MB 的私有远程桌面中继**

<p align="center">
  <img src="https://img.shields.io/badge/Cabin-01_Active-orange?style=flat-square" alt="Cabin 01 Active" height="22" />
  <img src="https://img.shields.io/badge/OS-Windows_10_Pro_%2B_WinSW-blue?style=flat-square" alt="Windows 10 Pro + WinSW" height="22" />
  <img src="https://img.shields.io/badge/Memory-~44_MB_Total-brightgreen?style=flat-square" alt="Memory 44MB Total" height="22" />
  <img src="https://img.shields.io/badge/RustDesk-1.1.16_(-k___Enabled)-purple?style=flat-square" alt="RustDesk 1.1.16" height="22" />
  <img src="https://img.shields.io/badge/DDNS-ddns--go_v6.16.2-teal?style=flat-square" alt="ddns-go v6.16.2" height="22" />
</p>

[⬅️ 返回总仓首页](../../README.md) · [📦 服务舱目录](../README.md) · [完整部署档案](docs/deployment-dossier.md) · [9 条排坑档案](../../pitfalls/rustdesk-windows-winsw.md)

</div>

---

## 🤖 Agent 执行速查卡（Agent Quick Card）

- **目标拓扑**：Windows 10 Pro + WinSW 原生服务（零 Docker，三服务总内存 **~44 MB**）。
- **关键端口**：`21115/TCP`、`21116/TCP+UDP`、`21117–21119/TCP`（对外映射）；`9876/TCP`（`ddns-go` 仅本机/内网）。
- **核心模板**：[hbbs-service.xml.example](services/hbbs-service.xml.example) | [hbbr-service.xml.example](services/hbbr-service.xml.example) | [ddns-go-service.xml.example](services/ddns-go-service.xml.example) | [RustDesk2.toml.example](config/RustDesk2.toml.example)
- **前置 3 大致命禁忌**：
  1. `hbbs` 与 `hbbr` **必须双加 `-k _`**，且 `rd\x86_64`、`services\hbbs`、`services\hbbr` 三处 `id_ed25519*` 必须完全一致（[PIT-002](../../pitfalls/rustdesk-windows-winsw.md#pit-002) / [PIT-006](../../pitfalls/rustdesk-windows-winsw.md#pit-006)）；
  2. `hbbs` 必须显式设 `DB_URL` 环境变量并传 `-r 公网域名:21117,<LAN_IP>:21117` 防 NAT 回环（[PIT-001](../../pitfalls/rustdesk-windows-winsw.md#pit-001) / [PIT-003](../../pitfalls/rustdesk-windows-winsw.md#pit-003)）；
  3. Windows 防火墙必须按 **`.exe` 程序路径**放行，并排查路由器规则条数上限（[PIT-004](../../pitfalls/rustdesk-windows-winsw.md#pit-004) / [PIT-005](../../pitfalls/rustdesk-windows-winsw.md#pit-005)）。
- **必过验收命令**：运行 [health-check.ps1](../../agent-tools/scripts/health-check.ps1) 确保服务 `Running`、三处公钥 SHA256 一致、公网 `21116/21117` 可达。

---

## ✨ 为什么选择这套方案？

在**无固定公网 IP 的动态家庭宽带**与**严格 NAT 的校园网/外网设备**之间，搭建私有中继不需要硬上沉重的 Linux 虚拟机或 Docker Desktop：

- **极致轻量（~44 MB 内存）**：直接用 **WinSW** 把原生 `hbbs.exe`、`hbbr.exe`、`ddns-go.exe` 包成标准 Windows 系统服务，开机自启、崩溃 10 秒自动拉起，常驻资源占用几乎可以忽略。
- **不依赖第三方中继**：端到端跑在自己的机器与宽带上，延迟可控、不被公共节点拥堵卡死。
- **已启用强制防白嫖鉴权（`-k _`）**：双服务均已开启密钥校验并经手机端实测复连，扫到 `21117` 端口的外人无法白嫖带宽。
- **彻底解决动态 IP + 内网回环**：`ddns-go` 每 5 分钟自动更新阿里云 DNS（禁止公网进管理后台），配合 `-r` 双地址参数同时兼顾外网直连与局域网本机访问。

---

## 🏗️ 网络与流量拓扑

```mermaid
flowchart LR
    Client["外网 / 手机 / 校园网 RustDesk 客户端<br/>(custom-rendezvous-server + 公钥 key)"]
    DNS["阿里云 DNS (alidns)<br/>rustdesk.example.com"]
    DDNS["ddns-go v6.16.2<br/>(每 300s 轮询更新 IPv4 · :9876 仅内网)"]
    Router["家用路由器<br/>手动映射 21115–21119 TCP/UDP → <LAN_IP><br/>(⚠️ 注意家用路由规则条数上限)"]
    FW["Windows 防火墙 (Profile=Any)<br/>⚠️ 必须按 .exe 程序路径放行"]
    HBBS["WinSW: hbbs.exe (ID/注册)<br/>21115/21116/21118 · -k _ · DB_URL"]
    HBBR["WinSW: hbbr.exe (中继转发)<br/>21117/21119 · -k _"]
    LocalClient["同局域网本机 / 内网客户端<br/>(-r 返回第二地址 <LAN_IP>:21117 规避 NAT 回环)"]

    DDNS -.->|"动态更新 A 记录"| DNS
    Client -->|"1. 解析域名"| DNS
    Client -->|"2. 注册与打洞 / 中继流量"| Router
    Router --> FW --> HBBS
    FW --> HBBR
    LocalClient -->|"局域网直连防回环"| HBBR
```

---

## 📊 运行环境与实测资源快照

采集环境：**Windows 10 Pro 22H2 (build 19045.6466 / AMD64)**，无 Docker（采集快照：`2026-12-11 21:00`）：

| 服务 / 进程 | 版本 | 托管方式 | 内存工作集（Working Set） | 关键监听端口（IPv4 + IPv6） |
|---|---|---|---|---|
| **hbbs**（ID / 注册） | RustDesk Server `1.1.16` | WinSW Windows 服务 | **17.6 MB** | `21115/TCP`, `21116/TCP+UDP`, `21118/TCP` |
| **hbbr**（中继转发） | RustDesk Server `1.1.16` | WinSW Windows 服务 | **7.5 MB** | `21117/TCP`, `21119/TCP` |
| **ddns-go**（动态域名） | `v6.16.2` | WinSW Windows 服务 | **19.2 MB** | `9876/TCP`（仅本机/内网 Web 管理） |
| **合计** | — | — | **~44.3 MB** | — |

---

## 📁 目录与脱敏模板清单

```text
01-rustdesk-ddns-windows/
├── README.md                          # 本项目门面（架构、资源指标、部署与运维）
├── docs/
│   └── deployment-dossier.md          # 完整部署档案（目录树、全部启动参数、采集命令）
├── services/
│   ├── hbbs-service.xml.example       # WinSW: hbbs 服务定义模板（含 DB_URL 与 -k _）
│   ├── hbbr-service.xml.example       # WinSW: hbbr 服务定义模板（含 -k _）
│   └── ddns-go-service.xml.example    # WinSW: ddns-go 服务定义模板
├── config/
│   ├── RustDesk2.toml.example         # 客户端配置模板
│   ├── ddns-go.env.example            # ddns-go 环境变量与字段结构参考
│   ├── .env.example                   # 总环境变量占位模板
│   └── docker-compose.example.yml     # Linux 跨平台迁移参考（非本机实测，仅作对照）
└── scripts/
    └── run-hbbs.bat.example           # 前台调试批处理模板
```

---

## 🚀 五步快速部署

1. **准备目录与二进制文件**：在目标路径 `<DEPLOY_ROOT>` 准备好 `rd\x86_64\{hbbs.exe, hbbr.exe}`、`rd\data\`、`ddns-go\ddns-go.exe` 与 WinSW 宿主 exe。
2. **对齐三处密钥文件**：首次运行生成 `id_ed25519` / `id_ed25519.pub` 后，务必将同一份密钥复制到 `services\hbbs\` 与 `services\hbbr\`，确保三处公钥 SHA256 完全一致。
3. **修改并安装 WinSW 服务**：复制 [services/](services/hbbs-service.xml.example) 下三份 `.xml.example` 去掉 `.example`，替换 `{{DEPLOY_ROOT}}`、`{{LAN_IP}}`、`{{CONFIG_PATH}}` 后用 `*-service.exe install` 安装并启动。
4. **放行防火墙与路由器映射**：
   - **Windows 防火墙**：按**程序路径**放行 `hbbs.exe` 与 `hbbr.exe`（`Profile=Any, Action=Allow`），不要仅按端口号放行；
   - **家用路由器**：手动映射 `21115–21119`（TCP/UDP）到内网服务器 IP（如遇规则不生效，先清理废弃规则以避开路由器规则上限）。
5. **配置客户端并一键体检**：参照 [RustDesk2.toml.example](config/RustDesk2.toml.example) 填入中继域名与公钥，然后执行 [health-check.ps1](../../agent-tools/scripts/health-check.ps1) 完成全链路体检。

---

## ⚠️ 三个必须记住的硬前置

1. **`-k _` 必须双端都加**（`hbbs` 与 `hbbr`）：不加时 `21117` 就是开放中继，任何扫到端口的人都能白嫖带宽（加前确认所有客户端均已配置对应 `key`）。
2. **`DB_URL` 环境变量必须显式注入**：缺省时 `hbbs` 在 Windows 下极易指向不可写路径，直接报 `unable to open database file` 闪退。
3. **WinSW 服务目录必须存在同一份 `id_ed25519`**：WinSW 默认工作目录在服务文件目录而不是 `exe` 目录，缺了会现生成新密钥导致全部客户端校验失败。

---

## 🛠️ 常用运维命令速查

```powershell
# 查看服务与端口监听
Get-Service hbbs, hbbr, ddns-go | Format-Table Name, Status, StartType
netstat -ano | Select-String ':2111[5-9]|:9876'

# 核对三处公钥 SHA256 是否完全一致
@(
  '<DEPLOY_ROOT>\rd\x86_64\id_ed25519.pub',
  '<DEPLOY_ROOT>\services\hbbs\id_ed25519.pub',
  '<DEPLOY_ROOT>\services\hbbr\id_ed25519.pub'
) | ForEach-Object { (Get-FileHash $_ -Algorithm SHA256).Hash }
```

---

## 🔗 关联工具与排坑指南

- **一键体检脚本**：[health-check.ps1](../../agent-tools/scripts/health-check.ps1)
- **端口探活看门狗**：[relay-watchdog.ps1](../../agent-tools/scripts/relay-watchdog.ps1)
- **完整技术参数档案**：[docs/deployment-dossier.md](docs/deployment-dossier.md)
- **专属 9 条避坑全录**：[pitfalls/rustdesk-windows-winsw.md](../../pitfalls/rustdesk-windows-winsw.md)（包含 [PIT-001 DB_URL 闪退](../../pitfalls/rustdesk-windows-winsw.md#pit-001) · [PIT-002 密钥漂移](../../pitfalls/rustdesk-windows-winsw.md#pit-002) · [PIT-003 NAT 回环](../../pitfalls/rustdesk-windows-winsw.md#pit-003) · [PIT-004 防火墙按程序放行](../../pitfalls/rustdesk-windows-winsw.md#pit-004) · [PIT-005 路由器规则上限](../../pitfalls/rustdesk-windows-winsw.md#pit-005)）
