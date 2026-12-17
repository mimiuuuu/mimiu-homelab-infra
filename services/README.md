<div align="center">

# Services · 第一层：自建服务舱

**按数字编号独立封装每一套自建服务器、虚拟机与云服务基础设施**

<p align="center">
  <img src="https://img.shields.io/badge/Layer_1-Self--Hosted_Services-blue?style=flat-square" alt="Layer 1 Self-Hosted Services" height="22" />
  <img src="https://img.shields.io/badge/Active_Cabins-3-brightgreen?style=flat-square" alt="Active Cabins 3" height="22" />
  <img src="https://img.shields.io/badge/Planned_Cabins-2-lightgrey?style=flat-square" alt="Planned Cabins 2" height="22" />
  <img src="https://img.shields.io/badge/Agent_Ready-Quick_Cards-orange?style=flat-square" alt="Agent Ready Quick Cards" height="22" />
</p>

[⬅️ 返回总仓首页](../README.md) · [🤖 Agent 总手册](../AGENTS.md) · [服务舱总表](#-服务舱编号总表) · [入舱目录规范](#-新舱入库目录规范)

</div>

---

## 📦 服务舱编号总表

每个服务舱都配备顶部 **🤖 Agent 执行速查卡** 与独立全套脱敏模板：

| 编号 | 服务舱目录 | 状态 | 运行平台 / 技术栈 | 一句话说明 |
|---|---|---|---|---|
| **01** | [01-rustdesk-ddns-windows](01-rustdesk-ddns-windows/README.md) | ✅ **已服役** | Windows 10 Pro + WinSW + RustDesk `1.1.16` + `ddns-go v6.16.2` | 零 Docker 极轻量自建远程桌面中继，三服务常驻内存仅 **~44 MB**，已启用 `-k _` 鉴权 |
| **02** | [02-caddy-unified-entry](02-caddy-unified-entry/README.md) | ✅ **已服役** | Windows + Caddy + WinSW + `lego v5`（DNS-01） | 单高位端口 + 通配符 TLS 终止 + WinSW 服务化 + 每周自动续签的统一 HTTPS 入口 |
| **03** | [03-easytier-mesh-localsend](03-easytier-mesh-localsend/README.md) | ✅ **已服役** | Windows `--no-tun` 中继 + Mihomo TUN 共存 + EasyTier `v2.6.4` + LocalSend `v1.19.1` | `10.144.144.0/24` 跨网虚拟内网、代理 TUN 无冲突共存、手机免 Root 系统分享传文件与 53317 单 IP 防火墙 |
| **04** | `04-vps-foundation` | 🗓️ **规划中** | 公网 Linux VPS + OpenSSH + `ufw` | 公网 VPS 基础建站与安全硬化底座，为中继转发与跨网跳板提供稳定公网入口 |
| **05** | `05-campus-ssh-relay` | 🗓️ **规划中** | 公网 VPS `ProxyJump` / EasyTier 子网代理 + 校园网宿主机 + 虚拟机 | 结合 [campus-vm-relay-plan.md](../agent-tools/networking/campus-vm-relay-plan.md)，让公网 Agent 稳定 SSH 进入校园网内虚拟机 |

---

## 🧱 新舱入库目录规范

每次搭建完成一套新环境、准备归档进 `services/` 时，按 `0X-<service-name>/` 统一建舱：

```text
0X-<service-name>/
├── README.md              # 必选：顶部附 Agent 执行速查卡 + 拓扑图 + 部署流程 + 验收命令 + 排坑直达
├── docs/                  # 推荐：完整参数档案、移动端接入或扩展联动指南
├── relay/ / caddy/ / ...  # 服务端或组件定义模板（*.xml.example / Caddyfile.example）
├── client-windows/ / config/ # 客户端配置与分流脚本模板（*.example）
└── scripts/               # 仅属本服务的部署、证书签发或密钥轮换脚本模板
```

---

## 🛡️ 入库前强制脱敏自检

- [ ] **域名脱敏**：真实域名已全部替换为 `example.com` / `*.example.com` / `relay.example.com`。
- [ ] **地址与身份脱敏**：真实公网 IP、真实局域网段、设备型号与个人用户名已替换为 `192.0.2.x`、`{{LAN_IP}}`、`<RELAY_PUBLIC_IP>`、`PC-1` / `Android-Phone`。
- [ ] **凭据脱敏**：密钥、AK/SK、Token、密码、证书、私钥全部替换为 `<REDACTED>` 或放入 `.gitignore`。
- [ ] **Agent 索引同步**：已同步更新 [AGENTS.md](../AGENTS.md)、[llms.txt](../llms.txt) 与 [pitfalls/INDEX.md](../pitfalls/INDEX.md)。
