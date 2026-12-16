<div align="center">

# Services · 第一层：自建服务舱

**按数字编号独立封装每一套自建服务器、虚拟机与云服务基础设施**

<p align="center">
  <img src="https://img.shields.io/badge/Layer_1-Self--Hosted_Services-blue?style=flat-square" alt="Layer 1 Self-Hosted Services" height="22" />
  <img src="https://img.shields.io/badge/Active_Cabins-2-brightgreen?style=flat-square" alt="Active Cabins 2" height="22" />
  <img src="https://img.shields.io/badge/Planned_Cabins-2-lightgrey?style=flat-square" alt="Planned Cabins 2" height="22" />
  <img src="https://img.shields.io/badge/Templates-Sanitized-orange?style=flat-square" alt="Sanitized Templates" height="22" />
</p>

[⬅️ 返回总仓首页](../README.md) · [服务舱总表](#-服务舱编号总表) · [入舱目录规范](#-新舱入库目录规范) · [脱敏自检清单](#-入库前强制脱敏自检)

</div>

---

## 📦 服务舱编号总表

每个服务舱都像一个独立的小仓库：内含架构拓扑、资源快照、完整脱敏模板与关联运维指引。

| 编号 | 服务舱目录 | 状态 | 运行平台 / 技术栈 | 一句话说明 |
|---|---|---|---|---|
| **01** | [01-rustdesk-ddns-windows](01-rustdesk-ddns-windows/README.md) | ✅ **已服役** | Windows 10 Pro + WinSW + RustDesk `1.1.16` + `ddns-go v6.16.2` | 零 Docker 极轻量自建远程桌面中继，三服务常驻内存合计仅 **~44 MB**，已启用 `-k _` 鉴权 |
| **02** | [02-caddy-unified-entry](02-caddy-unified-entry/README.md) | ✅ **已服役** | Windows + Caddy + WinSW + `lego`（DNS-01） | 单高位端口 + 通配符 TLS 终止 + WinSW 服务化 + 每周自动续签，将内网多服务收拢为统一 HTTPS 入口 |
| **03** | `03-vps-foundation` | 🗓️ **规划中** | 公网 Linux VPS + OpenSSH + `ufw` | 公网 VPS 基础建站与安全硬化底座，为中继转发与跨网跳板提供稳定公网入口 |
| **04** | `04-campus-ssh-relay` | 🗓️ **规划中** | 公网 VPS `ProxyJump` + 校园网宿主机 + 虚拟机（VM） | 结合 [campus-vm-relay-plan.md](../agent-tools/networking/campus-vm-relay-plan.md)，让公网 Agent 稳定 SSH 进入校园网内虚拟机 |

---

## 🧱 新舱入库目录规范

每次搭建完成一套新环境、准备归档进 `services/` 时，按 `0X-<service-name>/` 统一建舱：

```text
0X-<service-name>/
├── README.md              # 必选：独立项目门面（定位、拓扑图、资源表、快速部署、坑点入口）
├── docs/                  # 推荐：完整参数档案、采集命令与迁移笔记
├── services/ / caddy/     # 服务托管或反代模板（*.xml.example / Caddyfile.example）
├── config/                # 配置文件模板（*.example / *.example.yml）
└── scripts/               # 仅属本服务的启停或证书签发脚本（跨项目通用脚本放进 ../agent-tools/）
```

---

## 🛡️ 入库前强制脱敏自检

- [ ] **域名脱敏**：真实域名已全部替换为 `example.com` / `*.example.com`（如 `rustdesk.example.com`、`media.example.com`）。
- [ ] **地址脱敏**：真实公网 IP 与局域网段已全部替换为 `192.0.2.x`、`{{LAN_IP}}` 或 `<LAN_IP>`。
- [ ] **凭据脱敏**：AccessKey、Secret、Token、密码、证书、私钥全部替换为 `<REDACTED>` 或放入 `.gitignore`，无真实密钥/数据库文件。
- [ ] **路径脱敏**：本机盘符目录统一写作 `<DEPLOY_ROOT>` 或 `{{DEPLOY_ROOT}}`。
- [ ] **后缀规范**：所有真实配置文件均带有 `.example` 后缀，确保不会覆盖用户本地真配置或触发隐私提交。
