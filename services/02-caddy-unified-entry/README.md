<div align="center">

# Cabin 02 · Caddy 统一反代入口（Windows + WinSW）

**单高位端口 + DNS-01 通配符证书 + WinSW 常驻服务 + 每周自动续签，收拢内网多服务统一 HTTPS 入口**

<p align="center">
  <img src="https://img.shields.io/badge/Cabin-02_Active-orange?style=flat-square" alt="Cabin 02 Active" height="22" />
  <img src="https://img.shields.io/badge/Reverse_Proxy-Caddy_%2B_WinSW-blue?style=flat-square" alt="Caddy + WinSW" height="22" />
  <img src="https://img.shields.io/badge/Cert-lego_v5_%2B_AliDNS_(DNS--01)-brightgreen?style=flat-square" alt="lego v5 AliDNS DNS-01" height="22" />
  <img src="https://img.shields.io/badge/Auto_Renew-schtasks_Weekly-purple?style=flat-square" alt="Auto Renew Weekly" height="22" />
</p>

[⬅️ 返回总仓首页](../../README.md) · [📦 服务舱目录](../README.md) · [Caddyfile 模板](caddy/Caddyfile.example) · [WinSW 服务模板](caddy/caddy-service.xml.example) · [10 条排坑档案](../../pitfalls/caddy-and-vps-networking.md)

</div>

---

## 🤖 Agent 执行速查卡（Agent Quick Card）

- **目标拓扑**：外部高位端口 `<ENTRY_PORT>/TCP` → 本机 Caddy `:8443/TCP`（DNS-01 通配符 TLS）→ 后端本地/局域网服务。
- **核心工具链**：`caddy.exe` + WinSW + `lego v5`（阿里云 DNS-01）+ 复用 `ddns-go` 主域名 CNAME。
- **核心模板**：[Caddyfile.example](caddy/Caddyfile.example) | [caddy-service.xml.example](caddy/caddy-service.xml.example) | [issue-cert.ps1](scripts/issue-cert.ps1) | [renew-cert.ps1.example](scripts/renew-cert.ps1.example)
- **前置 3 大致命禁忌**：
  1. 必须搬入独立非受限目录 `{{DEPLOY_ROOT}}\caddy` 并配 `<workingdirectory>`，否则 `SYSTEM` 服务读不到配置/证书（[PIT-017](../../pitfalls/caddy-and-vps-networking.md#pit-017)）；
  2. **`lego v5` 无 `renew` 子命令**，统一用 `lego run ... --renew-days 30` 且 flag 在 `run` 之后；`SYSTEM` 计划任务禁写 `$env:USERPROFILE`（[PIT-018](../../pitfalls/caddy-and-vps-networking.md#pit-018)）；
  3. 含中文路径脚本严禁 ASCII 写入（必用 UTF-8 BOM），子域必须配 CNAME 指向主 DDNS 域（[PIT-014](../../pitfalls/caddy-and-vps-networking.md#pit-014) / [PIT-019](../../pitfalls/caddy-and-vps-networking.md#pit-019)）。
- **必过验收命令**：`Get-Service caddy`（`Running`）+ `netstat -ano | Select-String ':8443'` + `schtasks /run /tn "caddy-cert-renew"` 返回 `LastTaskResult = 0`。

---

## ✨ 解决什么痛点

家宽环境下通常没有 `80`/`443` 入站权限，每个内网服务各映射一个端口不仅难记，还难以统一上 HTTPS：

- **无需 80/443 签通配符证书**：采用 `lego` + 阿里云 DNS-01 自动校验，直接签发 `*.example.com` 通配符证书；
- **单端口汇聚多服务**：路由器只放行 1 个高位端口（`<ENTRY_PORT>` → `:8443`），由 Caddy 根据请求 `Host` 分流到不同本地或内网服务；
- **零重复 DDNS 配置**：所有子域用 **CNAME** 指向 01 号服务舱由 `ddns-go` 维护的主 DDNS 域名，公网 IP 变动时全子域自动跟随；
- **生产级服务化 + 自动续签**：通过 WinSW 注册为独立目录 `{{DEPLOY_ROOT}}\caddy` 下的开机自启服务（避开 SYSTEM ACL 权限坑），并由每周定时任务自动续签、拷证并重启生效；
- **凭据最小冗余**：签发与续签脚本直接从本机 `.ddns_go_config.yaml` 临时读取 AK/SK 并在执行完后立刻从环境变量抹除，不在磁盘另存明文密钥。

---

## 🏗️ 流量拓扑

```mermaid
flowchart LR
    Client["外网客户端<br/>https://media.example.com:<ENTRY_PORT>"]
    DNS["阿里云 DNS<br/>media / photo / api (CNAME) → www.example.com (DDNS)"]
    Router["家用路由器<br/>仅映射 <ENTRY_PORT>/TCP → <LAN_IP>:8443"]
    FW["Windows 防火墙<br/>入站放行 8443/TCP"]
    Caddy["WinSW: Caddy 统一入口 (:8443)<br/>独立目录 {{DEPLOY_ROOT}}\caddy · 自动续签证书"]
    S1["127.0.0.1:8096<br/>(媒体服务示例)"]
    S2["https://127.0.0.1:9443<br/>(相册服务示例)"]
    S3["<LAN_IP>:8444<br/>(局域网 API 示例)"]

    Client -->|"1. CNAME 解析动态 IP"| DNS
    Client -->|"2. 单端口加密访问"| Router --> FW --> Caddy
    Caddy -->|"media.example.com"| S1
    Caddy -->|"photo.example.com"| S2
    Caddy -->|"api.example.com"| S3
```

---

## 📁 目录结构

```text
02-caddy-unified-entry/
├── README.md                          # 本门面文档（拓扑、服务化、签发续签与排坑）
├── caddy/
│   ├── Caddyfile.example              # Caddy TLS 终止 + 子域反向代理模板
│   └── caddy-service.xml.example      # WinSW 服务定义模板（开机自启 + 故障重启）
└── scripts/
    ├── issue-cert.ps1                 # lego + 阿里云 DNS-01 首次签发 / 手动续签脚本
    └── renew-cert.ps1.example         # 计划任务专用续签脚本（续证 → 拷给 Caddy → 重启服务）
```

---

## 🚀 六步生产落地指南

### 1. 准备独立无权限冲突的部署目录

> ⚠️ 不要将 Caddy 配置与证书放在个人桌面或带严格 ACL 的工作区目录下，否则注册为 `SYSTEM` 账户的 WinSW 服务会读不到文件（见 [PIT-017](../../pitfalls/caddy-and-vps-networking.md#pit-017)）。

建议整体放入独立目录 `<DEPLOY_ROOT>\caddy\`（包含 `caddy.exe`、`lego.exe`、`Caddyfile`、`certs\` 与 `.lego\`）。

### 2. 首次签发通配符证书（`lego v5` DNS-01）

使用仓库封装脚本 [issue-cert.ps1](scripts/issue-cert.ps1)（基于 `lego v5`，统一用 `lego run ... --renew-days` 管理首次签发与续签；自动从 `ddns-go` 读取凭据并在结束时清除会话环境变量）：

```powershell
.\scripts\issue-cert.ps1 `
  -LegoPath "<DEPLOY_ROOT>\caddy\lego.exe" `
  -OutDir "<DEPLOY_ROOT>\caddy" `
  -Domain "example.com" `
  -Email "admin@example.com"
```

签发后把 `.lego\certificates\_.example.com.{crt,key}` 复制一份为 `<DEPLOY_ROOT>\caddy\certs\cert.{crt,key}`。

### 3. 配置 Caddyfile 并本地验证

复制 [caddy/Caddyfile.example](caddy/Caddyfile.example) 去掉 `.example`，按需替换 `{{DEPLOY_ROOT}}`、`example.com` 与 `{{LAN_IP}}`，先前台跑一次验证路由和证书：

```powershell
<DEPLOY_ROOT>\caddy\caddy.exe run --config <DEPLOY_ROOT>\caddy\Caddyfile --adapter caddyfile
```

### 4. 用 WinSW 注册为常驻系统服务

复制 [caddy/caddy-service.xml.example](caddy/caddy-service.xml.example) 为 `caddy-service.xml` 并替换 `{{DEPLOY_ROOT}}`，使用 WinSW 注册并启动：

```powershell
caddy-service.exe install
Start-Service caddy
Get-Service caddy
```

### 5. 配置子域名 CNAME（复用主 DDNS）+ 路由映射

- **阿里云 DNS**：所有反代子域添加 **CNAME** 指向主 DDNS 域名（例如 `www.example.com`），避免 IP 变更后不同步：

| 子域记录 | 类型 | 记录值 |
|---|---|---|
| `media.example.com` | `CNAME` | `www.example.com` |
| `photo.example.com` | `CNAME` | `www.example.com` |
| `api.example.com` | `CNAME` | `www.example.com` |

- **路由器 & 防火墙**：路由器仅映射一条 `外部 <ENTRY_PORT> → <LAN_IP>:8443 (TCP)`，Windows 防火墙入站放行 `8443/TCP`；确认新入口畅通后再下线旧的分散端口映射。

### 6. 配置每周自动续签计划任务

证书有效期 **90 天**（建议到期前 **30 天** 内由 `lego run --renew-days 30` 自动续签；注意 **`lego v5` 已无独立 `renew` 子命令**，所有参数均写在 `run` 之后）。复制 [scripts/renew-cert.ps1.example](scripts/renew-cert.ps1.example) 去掉 `.example`，将 `{{DEPLOY_ROOT}}` 与 `{{DDNS_CONFIG}}` 替换为绝对路径（⚠️ 切勿在 `SYSTEM` 任务中依赖 `$env:USERPROFILE`，且脚本需以 UTF-8 带 BOM 保存以防中文路径乱码），用管理员 PowerShell 注册每周任务：

```powershell
schtasks /create /tn "caddy-cert-renew" `
  /tr "powershell -NoProfile -ExecutionPolicy Bypass -File <DEPLOY_ROOT>\caddy\renew-cert.ps1" `
  /sc weekly /d MON /st 03:00 /ru SYSTEM /rl HIGHEST /f
```

---

## ⚠️ 关联避坑档案（PIT-010 ~ PIT-014 & PIT-017 ~ PIT-019）

- [PIT-010 · 家宽 443 端口不通，改高位端口 + DNS-01](../../pitfalls/caddy-and-vps-networking.md#pit-010)
- [PIT-011 · Windows 防火墙规则已启用却不生效（需开关刷新）](../../pitfalls/caddy-and-vps-networking.md#pit-011)
- [PIT-012 · 路由器虚拟服务器表缓存导致转发失效](../../pitfalls/caddy-and-vps-networking.md#pit-012)
- [PIT-013 · 后台脚本拉起的 Caddy 外网连不上](../../pitfalls/caddy-and-vps-networking.md#pit-013)
- [PIT-014 · 子域名解析拿到旧 IP（错配 A 记录而非 CNAME）](../../pitfalls/caddy-and-vps-networking.md#pit-014)
- [PIT-017 · Caddy 以 WinSW SYSTEM 服务运行后读不到配置/证书（ACL 权限坑）](../../pitfalls/caddy-and-vps-networking.md#pit-017)
- [PIT-018 · `lego v5` 无 `renew` 子命令与 SYSTEM 计划任务路径陷阱](../../pitfalls/caddy-and-vps-networking.md#pit-018)
- [PIT-019 · 含中文用户名的 `.ps1` 路径被 ASCII 编码写坏成 `???`](../../pitfalls/caddy-and-vps-networking.md#pit-019)
