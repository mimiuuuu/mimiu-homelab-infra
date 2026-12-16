<div align="center">

# Cabin 02 · Caddy 统一反代入口（Windows）

**单高位端口 + DNS-01 通配符证书 + 子域路由，将内网多服务收拢为一个加密 HTTPS 入口**

<p align="center">
  <img src="https://img.shields.io/badge/Cabin-02_Active-orange?style=flat-square" alt="Cabin 02 Active" height="22" />
  <img src="https://img.shields.io/badge/Reverse_Proxy-Caddy_TLS-blue?style=flat-square" alt="Caddy TLS" height="22" />
  <img src="https://img.shields.io/badge/Cert-lego_%2B_AliDNS_(DNS--01)-brightgreen?style=flat-square" alt="lego AliDNS DNS-01" height="22" />
  <img src="https://img.shields.io/badge/Routing-Wildcard_%2B_CNAME-purple?style=flat-square" alt="Wildcard CNAME" height="22" />
</p>

[⬅️ 返回总仓首页](../../README.md) · [📦 服务舱目录](../README.md) · [Caddyfile 模板](caddy/Caddyfile.example) · [签发脚本](scripts/issue-cert.ps1) · [5 条排坑档案](../../pitfalls/caddy-and-vps-networking.md)

</div>

---

## ✨ 解决什么痛点

家宽环境下通常没有 `80`/`443` 入站权限，每个内网服务各映射一个端口不仅难记，还难以统一上 HTTPS：

- **无需 80/443 签通配符证书**：采用 `lego` + 阿里云 DNS-01 自动校验，直接签发 `*.example.com` 通配符证书；
- **单端口汇聚多服务**：路由器只放行 1 个高位端口（`<ENTRY_PORT>` → `:8443`），由 Caddy 根据请求 `Host` 分流到不同本地或内网服务；
- **零重复 DDNS 配置**：所有子域用 **CNAME** 指向 01 号服务舱由 `ddns-go` 维护的主 DDNS 域名，公网 IP 变动时全子域自动跟随；
- **凭据最小冗余**：`issue-cert.ps1` 直接从本机 `.ddns_go_config.yaml` 临时读取 AK/SK 并在执行完后立刻从环境变量抹除，不在磁盘另存明文密钥。

---

## 🏗️ 流量拓扑

```mermaid
flowchart LR
    Client["外网客户端<br/>https://media.example.com:<ENTRY_PORT>"]
    DNS["阿里云 DNS<br/>media / photo / api (CNAME) → www.example.com (DDNS)"]
    Router["家用路由器<br/>仅映射 <ENTRY_PORT>/TCP → <LAN_IP>:8443"]
    FW["Windows 防火墙<br/>入站放行 8443/TCP"]
    Caddy["Caddy 统一入口 (:8443)<br/>TLS 终止 (*.example.com 通配符证书)"]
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
├── README.md                  # 本门面文档（拓扑、签发、CNAME 与维护）
├── caddy/
│   └── Caddyfile.example      # Caddy TLS 终止 + 子域反向代理模板
└── scripts/
    └── issue-cert.ps1         # lego + 阿里云 DNS-01 通配符证书签发 / 续签脚本
```

---

## 🚀 五步落地指南

### 1. 签发通配符证书（DNS-01）

使用仓库封装脚本 [issue-cert.ps1](scripts/issue-cert.ps1)（支持直接复用 `ddns-go` 配置里的阿里云凭据，并在结束时自动清理会话环境变量）：

```powershell
.\scripts\issue-cert.ps1 `
  -LegoPath "<DEPLOY_ROOT>\_dl\lego\lego.exe" `
  -OutDir "<DEPLOY_ROOT>\_certs" `
  -Domain "example.com" `
  -Email "admin@example.com"
```

证书默认输出到 `<DEPLOY_ROOT>\_certs\.lego\certificates\_.example.com.crt` 与 `.key`（均为敏感产物，已被仓库 `.gitignore` 严格拦截）。

### 2. 配置 Caddyfile

复制 [caddy/Caddyfile.example](caddy/Caddyfile.example) 去掉 `.example`，按需替换 `{{DEPLOY_ROOT}}`、`example.com` 与 `{{LAN_IP}}` 及你的实际后端端口。

### 3. 本地验证启动

先在本地端口 `8443` 启动验证后端路由与证书匹配，确认无误后再放开外网映射：

```powershell
<DEPLOY_ROOT>\_dl\caddy\caddy.exe run --config <DEPLOY_ROOT>\_caddy\Caddyfile --adapter caddyfile
```

### 4. 配置子域名 CNAME（复用主 DDNS）

在阿里云 DNS 为所有反代子域添加 **CNAME** 记录指向主 DDNS 域名（例如 `www.example.com`），避免为每个子域单独跑 DDNS：

| 子域记录 | 类型 | 记录值 |
|---|---|---|
| `media.example.com` | `CNAME` | `www.example.com` |
| `photo.example.com` | `CNAME` | `www.example.com` |
| `api.example.com` | `CNAME` | `www.example.com` |

### 5. 路由器与 Windows 防火墙

- **路由器端口映射**：仅添加一条规则 `外部 <ENTRY_PORT> (高位端口) → <LAN_IP>:8443 (TCP)`，确认新入口畅通后再下线旧的分散端口映射；
- **Windows 防火墙**：入站放行 `8443/TCP`（如不生效见 [PIT-011](../../pitfalls/caddy-and-vps-networking.md#pit-011)）。

---

## 🔄 日常维护与待完善项

- **证书到期续签**（Let's Encrypt 证书有效期 90 天）：可直接复用同一脚本触发续签：
  ```powershell
  .\scripts\issue-cert.ps1 -LegoPath "<DEPLOY_ROOT>\_dl\lego\lego.exe" -OutDir "<DEPLOY_ROOT>\_certs" -Domain "example.com" -Action renew
  ```
- **常驻服务化待办**：当前 Caddy 为前台窗口运行，后续建议参照 01 号服务舱用 **WinSW** 托管为系统服务并接入定时续签任务。

---

## ⚠️ 关联避坑档案（PIT-010 ~ PIT-014）

- [PIT-010 · 家宽 443 端口不通，改高位端口 + DNS-01](../../pitfalls/caddy-and-vps-networking.md#pit-010)
- [PIT-011 · Windows 防火墙规则已启用却不生效（需开关刷新）](../../pitfalls/caddy-and-vps-networking.md#pit-011)
- [PIT-012 · 路由器虚拟服务器表缓存导致转发失效](../../pitfalls/caddy-and-vps-networking.md#pit-012)
- [PIT-013 · 后台脚本拉起的 Caddy 外网连不上](../../pitfalls/caddy-and-vps-networking.md#pit-013)
- [PIT-014 · 子域名解析拿到旧 IP（错配 A 记录而非 CNAME）](../../pitfalls/caddy-and-vps-networking.md#pit-014)
