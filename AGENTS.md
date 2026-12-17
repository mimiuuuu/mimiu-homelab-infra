# AGENTS.md · AI Agent 自主阅读与部署总手册

> **给任何接手本仓库的 AI Agent**：你不需要全仓通读。先看第 0 节红线，按第 1 节路由表精准读取目标服务舱与速查卡，再扫一遍 [pitfalls/INDEX.md](pitfalls/INDEX.md) 避雷，严格按第 3 节四步 SOP 执行，能用最低 Token 一次部署到位。

---

## 0. 不可违背的 6 条硬红线

1. **绝不回显明文凭据**：严禁在对话回复、终端日志、`.log` 或任何提交文件里打印真实 `NETWORK_SECRET`、AK/SK、Token、密码或私钥内容；汇报核验结果一律只写 `<REDACTED>` 或最多 `sha256[:8]` 前缀（来源：[CONVENTIONS.md](CONVENTIONS.md)）。
2. **禁止受限环境下盲目 `RunAs`**：当运行环境处于非提权沙箱并拦截 UAC 弹窗时，不要反复试 `Start-Process -Verb RunAs`（必报 `The request is not supported`）；改输出独立可审计 `.ps1` 让用户在交互式管理员终端跑，并校验 `.status` 回执（见 [PIT-023](pitfalls/easytier-localsend-tun-coexistence.md#pit-023) / [PIT-024](pitfalls/easytier-localsend-tun-coexistence.md#pit-024)）。
3. **改代理 TUN 先备份、禁强杀**：修改 Mihomo/Clash 前必须先核实 `mihomo.exe` 的 `ParentProcessId`（防改错备用客户端）并备份原配置；改用 Controller API 热重载并立刻 `PUT /proxies/<Group>` 恢复选中节点，严禁 `Stop-Process` 切断当前网络流（见 [PIT-020](pitfalls/easytier-localsend-tun-coexistence.md#pit-020) / [PIT-022](pitfalls/easytier-localsend-tun-coexistence.md#pit-022)）。
4. **绝不提交真实配置/私钥/日志**：仓库内仅修改 `.example` 模板或文档；任何真配置必须在本地实例化（受 [.gitignore](.gitignore) 拦截）。
5. **Windows PowerShell 脚本编码红线**：凡含中文字符或中文路径的 `.ps1` / `.ps1.example`，**严禁以 ASCII 写入**，必须存为 **UTF-8 带 BOM**（`utf-8-sig`）（见 [PIT-019](pitfalls/caddy-and-vps-networking.md#pit-019)）。
6. **`SYSTEM` 计划任务禁依赖 `$env:USERPROFILE`**：`SYSTEM` 账户下它指向 `systemprofile`，必须配无中文独立绝对路径（见 [PIT-017](pitfalls/caddy-and-vps-networking.md#pit-017) / [PIT-018](pitfalls/caddy-and-vps-networking.md#pit-018)）。

---

## 1. 任务 → 最小阅读集路由表（Save Tokens）

根据用户当前需求，**仅读取下表对应行指向的文件**即可开工：

| 用户需求 / 任务场景 | 只读这几个入口文件 | 复用脚本 / 模板 | 必防前置 PIT |
|---|---|---|---|
| **搭建 Windows RustDesk 自建中继 + DDNS** | [services/01-rustdesk-ddns-windows/README.md](services/01-rustdesk-ddns-windows/README.md) | `services/01-rustdesk-ddns-windows/services/*.xml.example`<br/>[agent-tools/scripts/health-check.ps1](agent-tools/scripts/health-check.ps1) | `PIT-001` ~ `PIT-009` |
| **搭建 Caddy 单高位端口 + 通配符 HTTPS 反代** | [services/02-caddy-unified-entry/README.md](services/02-caddy-unified-entry/README.md) | [Caddyfile.example](services/02-caddy-unified-entry/caddy/Caddyfile.example)<br/>[issue-cert.ps1](services/02-caddy-unified-entry/scripts/issue-cert.ps1)<br/>[renew-cert.ps1.example](services/02-caddy-unified-entry/scripts/renew-cert.ps1.example) | `PIT-010` ~ `PIT-014`<br/>`PIT-017` ~ `PIT-019` |
| **搭建 EasyTier 纯中继 + TUN 共存 + LocalSend** | [services/03-easytier-mesh-localsend/README.md](services/03-easytier-mesh-localsend/README.md)<br/>(移动端/扩展加读 [docs/mobile-and-extensions.md](services/03-easytier-mesh-localsend/docs/mobile-and-extensions.md)) | [easytier-service.xml.example](services/03-easytier-mesh-localsend/relay/easytier-service.xml.example)<br/>[mihomo-tun-coexistence.yaml.example](services/03-easytier-mesh-localsend/client-windows/mihomo-tun-coexistence.yaml.example)<br/>[setup-easytier-localsend.ps1.example](services/03-easytier-mesh-localsend/client-windows/setup-easytier-localsend.ps1.example) | `PIT-020` ~ `PIT-031` |
| **通过公网 VPS 中转拉取 GitHub 资产** | [agent-tools/networking/github-via-vps/README.md](agent-tools/networking/github-via-vps/README.md) | [gh-fetch.cjs](agent-tools/networking/github-via-vps/gh-fetch.cjs)<br/>[vps-exec.cjs](agent-tools/networking/github-via-vps/vps-exec.cjs) | `PIT-015`, `PIT-016` |
| **校园网内主机反向 SSH 隧道外拨** | [agent-tools/networking/campus-vm-relay-plan.md](agent-tools/networking/campus-vm-relay-plan.md) | [ssh-reverse-tunnel.ps1](agent-tools/networking/ssh-reverse-tunnel.ps1) | — |
| **任何报错 / 排障定位** | 先读 1 行 1 坑索引表：[pitfalls/INDEX.md](pitfalls/INDEX.md) | — | 命中对应 `#pit-xxx` 再按需读详文 |
| **向本仓库提交新增服务舱或避坑文档** | [CONVENTIONS.md](CONVENTIONS.md) | [.gitignore](.gitignore) | 按第 5 节同步更新 3 处索引 |

---

## 2. 全局网络、端口与占位符字典

| 所属模块 | 协议 / 端口或网段 | 用途与安全备注 |
|---|---|---|
| `01-rustdesk-ddns-windows` | `21115/TCP`, `21116/TCP+UDP`, `21117–21119/TCP` | `hbbs`/`hbbr` 中继与打洞（双服务强制 `-k _`；防火墙按 `.exe` 放行） |
| `01-rustdesk-ddns-windows` | `9876/TCP`（仅本机/内网） | `ddns-go` Web 管理后台（`notallowwanaccess: true`） |
| `02-caddy-unified-entry` | 外部 `<ENTRY_PORT>/TCP` → 内网 `:8443/TCP` | Caddy 统一 TLS 入口（家宽避开被封 `80`/`443`，证书走 `lego v5` DNS-01） |
| `03-easytier-mesh-localsend` | 服务端 `<RELAY_PORT>/TCP+UDP`（`--no-tun`） | EasyTier 纯中继监听（无虚拟 IP，配 `--relay-network-whitelist`） |
| `03-easytier-mesh-localsend` | 虚拟内网 **`10.144.144.0/24`** | `PC-1: .10`、`PC-2: .11`、`Android-Phone: .20`（关 DHCP 手动固定） |
| `03-easytier-mesh-localsend` | LocalSend `53317/TCP+UDP` | 防火墙仅放行 `RemoteAddress = 10.144.144.20` |
| 反向 SSH 隧道 | VPS 回环 `127.0.0.1:2222` → 内网 `:22` | 默认不暴露 `0.0.0.0`，通过 `ProxyJump` 跳转 |

---

## 3. Agent 四步标准执行 SOP

无论接到哪类搭建或排障任务，一律遵循以下四步闭环：

1. **Step 1 · Pre-flight（只读侦察）**：
   - 检查当前权限（是否为管理员）、实际生效的代理内核进程树（`mihomo.exe` 父进程与监听端口）、磁盘现有目录布局（尽量避开中文用户目录，选择无 ACL 冲突独立路径）。
2. **Step 2 · Backup & Pitfall Check（备份与避雷）**：
   - 修改代理/系统服务前先备份原配置文件；对照路由表中的前置 `PIT-XXX` 检查是否有同类陷阱（如 `fake-ip-filter`、`route-exclude-address`、`DB_URL`、`-k _`、`lego v5` 参数、`QuickEdit` 等）。
3. **Step 3 · Sanitized Apply & Syntax Verify（脱敏实例化与校验）**：
   - 复制 `.example` 模板到本机运行目录后替换为真实参数，凭据只从受保护本地文件读取；写完脚本优先跑配置校验（如 `easytier-core --check-config`、PowerShell AST、UTF-8 BOM）。
4. **Step 4 · End-to-End Verify & Redacted Report（实测验收与脱敏汇报）**：
   - 用目标舱的「必过验收命令」验证服务运行状态、端口监听、真实路由路径（`Find-NetRoute` / `Resolve-DnsName`）与防火墙规则（非提权下用 `netsh advfirewall`）；
   - 向用户汇报结果时**严禁回显任何密钥原文**，仅报告状态、`sha256[:8]` 与验收输出。
