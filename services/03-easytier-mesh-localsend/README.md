<div align="center">

# Cabin 03 · EasyTier 纯中继 + 代理 TUN 共存 + LocalSend 跨网互传

**Windows `--no-tun` 纯中继 · `10.144.144.0/24` 虚拟内网 · Mihomo TUN 无冲突共存 · `53317` 单 IP 防火墙**

<p align="center">
  <img src="https://img.shields.io/badge/Cabin-03_Active-orange?style=flat-square" alt="Cabin 03 Active" height="22" />
  <img src="https://img.shields.io/badge/Mesh_VPN-EasyTier_v2.6.4-blue?style=flat-square" alt="EasyTier v2.6.4" height="22" />
  <img src="https://img.shields.io/badge/File_Transfer-LocalSend_v1.19.1-brightgreen?style=flat-square" alt="LocalSend v1.19.1" height="22" />
  <img src="https://img.shields.io/badge/Coexistence-Mihomo_TUN-purple?style=flat-square" alt="Mihomo TUN Coexistence" height="22" />
</p>

[⬅️ 返回总仓首页](../../README.md) · [📦 服务舱目录](../README.md) · [手机端与进阶扩展](docs/mobile-and-extensions.md) · [12 条排坑档案](../../pitfalls/easytier-localsend-tun-coexistence.md)

</div>

---

## 🤖 Agent 执行速查卡（Agent Quick Card）

- **目标拓扑**：公网 Windows 中继（`--no-tun`，无虚拟 IP）↔ `PC-1`（`10.144.144.10/24`） / `PC-2`（`10.144.144.11/24`） / `Android-Phone`（`10.144.144.20/24`）。
- **关键端口**：服务端 `<RELAY_PORT>`（TCP + UDP）；PC LocalSend `53317`（TCP + UDP，仅放行 `10.144.144.20`）。
- **核心模板**：[easytier-service.xml.example](relay/easytier-service.xml.example) | [config.toml.example](client-windows/config.toml.example) | [mihomo-tun-coexistence.yaml.example](client-windows/mihomo-tun-coexistence.yaml.example) | [setup-easytier-localsend.ps1.example](client-windows/setup-easytier-localsend.ps1.example)
- **前置 3 大致命禁忌**：
  1. 绝不直接强杀正在跑 TUN 的 `mihomo.exe`，修改前必备份两套客户端配置并使用 Controller API 热重载 + 恢复策略组（[PIT-020](../../pitfalls/easytier-localsend-tun-coexistence.md#pit-020) / [PIT-022](../../pitfalls/easytier-localsend-tun-coexistence.md#pit-022)）；
  2. 必须同时向 `tun.route-exclude-address` 写入 `10.144.144.0/24` **与 `<RELAY_PUBLIC_IP>/32`**，并加 `fake-ip-filter`（[PIT-021](../../pitfalls/easytier-localsend-tun-coexistence.md#pit-021)）；
  3. 严禁在回复/日志中明文回显 `NETWORK_SECRET`，非提权 Shell 禁止强调 `RunAs`（[PIT-023](../../pitfalls/easytier-localsend-tun-coexistence.md#pit-023)）。
- **必过验收命令**：`easytier-cli node` / `peer` + `Find-NetRoute -RemoteIPAddress <RELAY_PUBLIC_IP>`（不走 `Meta`）+ `netsh advfirewall` 仅见两条 `10.144.144.20 -> 53317` 规则。

---

## 🗺️ 全链路三端协同拓扑

```mermaid
flowchart LR
    Phone["Android-Phone（Astral + LocalSend）<br/>固定虚拟 IP: 10.144.144.20/24"]
    Relay["公网 Windows 中继节点（--no-tun）<br/>relay.example.com:&lt;RELAY_PORT&gt; (&lt;RELAY_PUBLIC_IP&gt;)<br/>--relay-network-whitelist &lt;NETWORK_NAME&gt;"]
    PCNIC["PC-1 物理网卡 / 手机热点共享网卡"]
    ET["PC-1 EasyTier 虚拟网卡<br/>10.144.144.10/24<br/>(SYSTEM 计划任务开机常驻)"]
    LS["PC-1 LocalSend v1.19.1<br/>TCP/UDP 53317<br/>防火墙仅放行 10.144.144.20"]
    PC2["PC-2（预留扩展）<br/>10.144.144.11/24"]
    TUN["代理软件 TUN 网卡 (Meta)<br/>route-exclude: 10.144.144.0/24 &amp; &lt;RELAY_PUBLIC_IP&gt;/32"]
    Internet["外网代理流量"]

    Phone <-->|"优先 P2P 直连 · 失败走中继"| Relay
    Relay <-->|"绕过 TUN 物理直连"| PCNIC
    PCNIC <--> ET
    ET <-->|"仅 10.144.144.20 入站放行"| LS
    PC2 <-->|"同网互通"| Relay
    PCNIC -.->|"常规外网流量"| TUN -.-> Internet
```

---

## 📁 目录结构（已统合服务端 + PC 端 + 移动端）

```text
03-easytier-mesh-localsend/
├── README.md                                          # 本服务舱总门面与端到端部署指引
├── relay/
│   └── easytier-service.xml.example                   # 公网服务端 WinSW 纯中继模板（--no-tun）
├── client-windows/
│   ├── config.toml.example                            # PC EasyTier 固定 IP 客户端 TOML 模板
│   ├── mihomo-tun-coexistence.yaml.example            # Mihomo TUN 排除路由 / Fake-IP 过滤 / 置顶直连模板
│   ├── clash-verge-script.js.example                  # Clash Verge 全局增强 Script.js 模板
│   ├── setup-easytier-localsend.ps1.example           # 管理员一键部署 EasyTier + LocalSend + 单 IP 白名单脚本
│   └── update-easytier-secret.ps1.example             # 脱敏密钥轮换与服务重启脚本
└── docs/
    └── mobile-and-extensions.md                       # 手机端 Astral+LocalSend、PC-2 扩展与 VMware/RDP 联动指南
```

---

## 🚀 四步端到端部署流程

### 第 1 步：部署公网 Windows 纯中继服务端（`relay/`）

1. 从 `EasyTier/EasyTier` Releases 下载 `easytier-windows-x86_64`（直连慢可借 [github-via-vps](../../agent-tools/networking/github-via-vps/README.md) 拉取），解压至独立无严格 ACL 的目录 `<DEPLOY_ROOT>\easytier\`。
2. 复制 [easytier-service.xml.example](relay/easytier-service.xml.example) 去掉 `.example`，填入 `{{DEPLOY_ROOT}}`、`{{NETWORK_NAME}}`、`{{NETWORK_SECRET}}`（>=32 位随机）与冷门高位端口 `{{RELAY_PORT}}`。
   - **`--no-tun` 关键隔离**：服务端不创建虚拟网卡、不改本机路由、没有虚拟 IP，同网节点看不到中继机本机服务；
   - **`--relay-network-whitelist`**：仅转发指定私有网络，防止开放中继被他人白嫖。
3. 安装 WinSW 服务、放行本机防火墙 `<RELAY_PORT>`（TCP + UDP）并在路由器/云安全组完成双协议映射：
   ```powershell
   & "<DEPLOY_ROOT>\easytier\easytier-service.exe" install
   Start-Service easytier
   New-NetFirewallRule -Name 'easytier-tcp' -DisplayName 'EasyTier TCP <RELAY_PORT>' -Direction Inbound -Protocol TCP -LocalPort <RELAY_PORT> -Action Allow -Profile Any
   New-NetFirewallRule -Name 'easytier-udp' -DisplayName 'EasyTier UDP <RELAY_PORT>' -Direction Inbound -Protocol UDP -LocalPort <RELAY_PORT> -Action Allow -Profile Any
   ```

### 第 2 步：配置 PC 代理软件 TUN 共存分流（强烈建议先于开启虚拟网卡）

1. 先核查实际托管 `mihomo.exe` 的客户端路径与 `ParentProcessId`（避免改错备用客户端目录，见 [PIT-020](../../pitfalls/easytier-localsend-tun-coexistence.md#pit-020)）并备份原配置。
2. 按 [mihomo-tun-coexistence.yaml.example](client-windows/mihomo-tun-coexistence.yaml.example) 与 [clash-verge-script.js.example](client-windows/clash-verge-script.js.example) 注入三处配置：
   - **`tun.route-exclude-address`**：加入 `10.144.144.0/24` 与 `<RELAY_PUBLIC_IP>/32`；
   - **`dns.fake-ip-filter` & `nameserver-policy`**：加入 `relay.example.com`；
   - **置顶 `DIRECT` 规则**：`IP-CIDR,10.144.144.0/24`、`DOMAIN,relay.example.com`、`IP-CIDR,<RELAY_PUBLIC_IP>/32`、`PROCESS-NAME,easytier-core.exe`（配 `find-process-mode: strict`）。
3. 通过 Controller API（`PUT /configs?force=true`）热重载并立刻通过 `PUT /proxies/<GroupName>` 恢复策略组原选中节点，同时同步写入客户端持久化绕过配置。

### 第 3 步：PC 端部署 EasyTier + LocalSend + 最小权限防火墙

1. 在本地准备受 `.gitignore` 保护的 `secret.env`（严禁入库）：
   ```ini
   NETWORK_NAME=<NETWORK_NAME>
   NETWORK_SECRET=<REDACTED>
   PEERS=tcp://relay.example.com:<RELAY_PORT>,udp://relay.example.com:<RELAY_PORT>
   ```
2. 在**正常交互式管理员 PowerShell**中执行基于 [setup-easytier-localsend.ps1.example](client-windows/setup-easytier-localsend.ps1.example) 的部署脚本（完成写入 [config.toml.example](client-windows/config.toml.example)、`--check-config`、注册 `SYSTEM` 计划任务、静默安装 LocalSend，以及仅向 `10.144.144.20` 放行 `53317` TCP/UDP）。
3. 从开始菜单在**主桌面**启动 LocalSend，开启「最小化到系统托盘」「开机自启动：隐藏启动」与「需要 PIN 码 / 仅收藏设备自动接收」。
4. 后续轮换密钥可使用 [update-easytier-secret.ps1.example](client-windows/update-easytier-secret.ps1.example)（脱敏仅打印 `sha256[:8]` 前缀）。

### 第 4 步：手机端接入 & 多机/虚拟机扩展

详见专题手册：[docs/mobile-and-extensions.md](docs/mobile-and-extensions.md)（含 Astral 普通房间 + `10.144.144.20` 手动设定、系统分享菜单置顶、`PC-2` 扩展、RustDesk 直连与 VMware `-n` 子网代理）。

---

## ✅ 端到端验收命令

```powershell
# 1. 服务端确认：Running + 无新增虚拟网卡
Get-Service easytier
netstat -ano | Select-String ':<RELAY_PORT>'
Get-NetAdapter | Select-Object Name, InterfaceDescription   # 不应出现 EasyTier 网卡

# 2. PC 端虚拟组网 & TUN 绕过路由验收
& "<DEPLOY_ROOT>\EasyTier\easytier-cli.exe" node
& "<DEPLOY_ROOT>\EasyTier\easytier-cli.exe" peer
Find-NetRoute -RemoteIPAddress 10.144.144.20               # 应走 EasyTier 虚拟网卡
Find-NetRoute -RemoteIPAddress <RELAY_PUBLIC_IP>           # 应走物理网卡，不可落入 Meta
Resolve-DnsName relay.example.com                          # 应返回真实 IP，不可为 198.18.x.x

# 3. 最小权限防火墙审计（非管理员可用 netsh）
netsh advfirewall firewall show rule name=all verbose | Select-String -Pattern 'localsend|53317' -Context 2,12
```

---

## 🛟 关联排坑档案（PIT-020 ~ PIT-031）

本服务舱已沉淀全部 **12 条实操排坑**，按专题归档于：[easytier-localsend-tun-coexistence.md](../../pitfalls/easytier-localsend-tun-coexistence.md)（极速检索见 [pitfalls/INDEX.md](../../pitfalls/INDEX.md)）。
