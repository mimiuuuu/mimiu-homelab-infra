# 手机端接入、多机扩展与虚拟内网联动指南

> 本文整合安卓免 Root 接入、第 2 台电脑（`PC-2`）快速扩展及组网打通后的 4 大进阶联动能力（均已全脱敏）。

---

## 一、安卓手机端配置与日常互传流（`Android-Phone` · 免 Root）

### 1. Astral 客户端配置（`v2.9.60` / EasyTier 内核 `v2.6.4`）

> ⚠️ 部分国产安卓系统运行官方 `easytier-gui` 会出现 WebView 透明叠字，推荐改用 Flutter 客户端 **Astral** 或原生 Compose 客户端（见 [PIT-031](../../../pitfalls/easytier-localsend-tun-coexistence.md#pit-031)）。

1. **服务器页**：添加自建节点 `tcp://relay.example.com:<RELAY_PORT>` 与 `udp://relay.example.com:<RELAY_PORT>`，**关闭列表内所有自带公共服务器**，仅启用自建中继节点。
2. **房间页**：点击 `+` 新建 **「普通房间」**（⚠️ 切勿误开启「加密/保护房间」，否则无法与标准 EasyTier TOML/CLI 互通），填写 `<NETWORK_NAME>` 与 >=32 位随机密钥 `<REDACTED>`。
3. **主页与网络设置**：
   - 将「虚拟 IPv4 地址」切为手动，严格填入 **`10.144.144.20`**（必须与 PC 防火墙白名单及 `10.144.144.0/24` 一致，见 [PIT-030](../../../pitfalls/easytier-localsend-tun-coexistence.md#pit-030)）；
   - 「强制中转」保持关闭（优先走 P2P 直连），其余开关保持默认。
4. **连通校验**：点击「连接」并允许 VPN 授权后，房间列表应显示自建节点在线，且 `PC-1`（`10.144.144.10`）状态为「直连」与 `0.0%` 丢包。

### 2. LocalSend 系统分享直传流（绕开 `Android/data` 限制）

1. 安装 Google Play 版 **LocalSend**，在「发送」页点击右上角收藏（心形图标），手动添加 `PC-1` 的固定虚拟地址 `10.144.144.10:53317`（扩展 `PC-2` 后同理添加 `10.144.144.11:53317`）。
2. 在安卓系统分享菜单的「排序」页面把 LocalSend 置顶。
3. **日常开关切换流**（规避安卓单 VPN 槽位互斥，见 [PIT-029](../../../pitfalls/easytier-localsend-tun-coexistence.md#pit-029)）：
   - 传文件前切入 Astral 点击连接（2–3 秒接入 `10.144.144.0/24`）；
   - 在聊天软件/相册/文件管理选中文件 → 系统「分享」→ LocalSend → 点击收藏的目标电脑（建议 PC 端开启「仅收藏设备自动接收」或「需要 PIN 码」）；
   - 传完关闭 Astral 即可切回手机日常工作代理。

---

## 二、第二台电脑快速扩展清单（`PC-2` → `10.144.144.11`）

只需 3 步即可将新电脑纳入现有虚拟内网：

1. 完全复用 `PC-1` 的代理 TUN 共存配置（`route-exclude-address` 排除 `10.144.144.0/24` 与 `<RELAY_PUBLIC_IP>/32`，放行 `relay.example.com` 与 `easytier-core.exe`）。
2. 使用 [setup-easytier-localsend.ps1.example](../client-windows/setup-easytier-localsend.ps1.example) 部署 `PC-2`，仅需把参数 `-PcVpnCidr` 修改为 **`10.144.144.11/24`**（确保 `PhoneVpnIp` 仍为 `10.144.144.20`）。
3. 在手机 LocalSend 收藏中手动新增 `10.144.144.11:53317` 即可完成多机互传。

---

## 三、虚拟内网打通后的 4 大进阶联动扩展

组网一旦打通，家庭路由器无需再额外暴露业务端口，即可打包直连以下内网能力：

1. **RustDesk P2P 直连加速（联动 01 号服务舱）**
   - 在 PC 代理规则中置顶 `PROCESS-NAME,rustdesk.exe,DIRECT` 防止误走海外节点；
   - 或在 RustDesk 开启「允许直接 IP 访问」（端口 `21118`），手机接入 Astral 后直接连接 `10.144.144.10`，不走中继享受本地 P2P 画质。
2. **Windows 原生 RDP 与高帧率串流**
   - Windows Pro/Enterprise 可开启原生远程桌面（端口 `3389`），防火墙仅向 `10.144.144.0/24` 放行；
   - 注意：RDP 认证默认验证 **Windows 账户密码**，而非锁屏使用的 Windows Hello PIN；游戏/视频低延迟串流可叠加 Sunshine/Apollo + Moonlight 直连 `10.144.144.10`。
3. **VMware 虚拟机实验室一键子网代理（零 VM 客户端）**
   - 在宿主机 `PC-1` 的 EasyTier 启动参数中加入 `-n <VMware_NAT_CIDR>/24`（或 TOML 中配置 `[[proxy_network]]`），**无需在每台虚拟机里装 EasyTier 或配置宿主机端口转发**，网内任何节点或 Agent 即可直接通过 VMware NAT 网段 IP 对实验虚拟机发起 SSH。
4. **公私分离与内网 SSH / 管理后台加固**
   - 后续如需对公网服务器管理后台或 SSH（22 端口）收口，可将服务端从 `--no-tun` 切换为接入内网模式（例如固定 `10.144.144.1/24`），配合 02 号 Caddy 舱仅对 `10.144.144.0/24` 放行管理路径并关闭公网 22；
   - ⚠️ **保命前提**：关闭公网 22 端口前，必须先实测内网 SSH 连通且保留云厂商网页 VNC 救援入口。
