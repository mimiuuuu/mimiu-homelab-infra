<div align="center">

# Pitfalls · 第三层：实战避坑档案与索引中心

**每一次折腾排障都不白费 — 现象 · 根因 · 方案 · 验证，全局 `PIT-XXX` 编号秒查**

<p align="center">
  <img src="https://img.shields.io/badge/Layer_3-Pitfalls_Archive-green?style=flat-square" alt="Layer 3 Pitfalls Archive" height="22" />
  <img src="https://img.shields.io/badge/Indexed-31_Pitfalls-brightgreen?style=flat-square" alt="Indexed 31 Pitfalls" height="22" />
  <img src="https://img.shields.io/badge/Format-PIT--XXX_%2B_Anchors-blue?style=flat-square" alt="Format PIT-XXX" height="22" />
</p>

[⬅️ 返回总仓首页](../README.md) · [🤖 Agent 极速检索表 (INDEX.md)](INDEX.md) · [📚 按专题浏览](#-二专题档案书架) · [📝 新坑登记模板](#-三新坑登记模板)

</div>

> [!TIP]
> **给 AI Agent（省 Token 推荐）**：如需一次性扫描全部 **31 条** 踩坑症状与一句话解法，请直接读取紧凑版 **[INDEX.md](INDEX.md)**（1 行 1 坑），定位编号后再按需读取对应详文锚点，无需加载长篇详文。

---

## 🔍 一、全量避坑索引表

> 💡 点击右侧「直达详情」可直接跳转到具体排坑段落的精确锚点（`#pit-0xx`）。

| 编号 | 分类标签 | 现象 / 报错关键词 | 关联服务舱 / 模块 | 直达详情 |
|---|---|---|---|---|
| **PIT-001** | 启动类 · 服务 | `hbbs` 启动即退出、`unable to open database file`、缺 `DB_URL` / 中文路径乱码 | `01-rustdesk-ddns-windows` | [PIT-001 详情](rustdesk-windows-winsw.md#pit-001) |
| **PIT-002** | 启动类 · 密钥 | 服务在线但客户端提示 Key 不匹配、WinSW 工作目录密钥漂移 | `01-rustdesk-ddns-windows` | [PIT-002 详情](rustdesk-windows-winsw.md#pit-002) |
| **PIT-003** | 网络类 · NAT | 外网手机能连，同局域网本机连不上自家中继（NAT 回环、`-r` 双地址） | `01-rustdesk-ddns-windows` | [PIT-003 详情](rustdesk-windows-winsw.md#pit-003) |
| **PIT-004** | 网络类 · 防火墙 | 本机端口正常监听但外网不通、Windows 防火墙必须按 `.exe` 程序放行 | `01-rustdesk-ddns-windows` | [PIT-004 详情](rustdesk-windows-winsw.md#pit-004) |
| **PIT-005** | 网络类 · 路由器 | 路由器映射显示「已保存」实则不生效（13 条映射上限暗坑） | `01-rustdesk-ddns-windows` | [PIT-005 详情](rustdesk-windows-winsw.md#pit-005) |
| **PIT-006** | 安全类 · 鉴权 | `21117` 未加 `-k _` 导致开放中继可被全网扫端口白嫖带宽 | `01-rustdesk-ddns-windows` | [PIT-006 详情](rustdesk-windows-winsw.md#pit-006) |
| **PIT-007** | 运维类 · 日志 | 排查不到运行日志、WinSW `<logmode>none</logmode>` 切 `rotate` | `01-rustdesk-ddns-windows` | [PIT-007 详情](rustdesk-windows-winsw.md#pit-007) |
| **PIT-008** | DDNS 类 · 解析 | `ddns-go` 在线但域名解析长期不更新（`domains` 留空 / 鉴权 / 日志排查） | `01-rustdesk-ddns-windows` | [PIT-008 详情](rustdesk-windows-winsw.md#pit-008) |
| **PIT-009** | DDNS 类 · 配置 | 手工改 YAML 后配置变成空壳 `dnsconf: []`（格式错误触发覆写） | `01-rustdesk-ddns-windows` | [PIT-009 详情](rustdesk-windows-winsw.md#pit-009) |
| **PIT-010** | 网络类 · 运营商 | 家宽外网 `443` 端口不通（封 80/443 入站 → 高位端口 + DNS-01 通配符） | `02-caddy-unified-entry` | [PIT-010 详情](caddy-and-vps-networking.md#pit-010) |
| **PIT-011** | 网络类 · 防火墙 | Windows 防火墙规则已建已启用外网仍不通（开关防火墙刷新策略） | `02-caddy-unified-entry` | [PIT-011 详情](caddy-and-vps-networking.md#pit-011) |
| **PIT-012** | 网络类 · 路由器 | 路由器虚拟服务器表缓存导致转发失效（删旧重建或换高位端口） | `02-caddy-unified-entry` | [PIT-012 详情](caddy-and-vps-networking.md#pit-012) |
| **PIT-013** | 运维类 · 进程环境 | 后台脚本拉起 Caddy 外网连不上（改管理员终端或 WinSW 服务化） | `02-caddy-unified-entry` | [PIT-013 详情](caddy-and-vps-networking.md#pit-013) |
| **PIT-014** | DDNS 类 · DNS | 子域名解析拿到旧 IP（错用 A 记录 → 统一改 CNAME 指向主 DDNS 域） | `02-caddy-unified-entry` | [PIT-014 详情](caddy-and-vps-networking.md#pit-014) |
| **PIT-015** | 工具类 · Release | `gh-fetch.cjs` 模糊关键词误下载 `.pem` 签名文件（写全归档后缀） | `github-via-vps` | [PIT-015 详情](caddy-and-vps-networking.md#pit-015) |
| **PIT-016** | 网络类 · GitHub CDN | `api.github.com` 通但下载资产超时（排查 `objects.githubusercontent.com`） | `github-via-vps` | [PIT-016 详情](caddy-and-vps-networking.md#pit-016) |
| **PIT-017** | 服务化类 · ACL 权限 | Caddy 注册 WinSW `SYSTEM` 服务后读不到配置/证书（迁至独立目录 `{{DEPLOY_ROOT}}\caddy`） | `02-caddy-unified-entry` | [PIT-017 详情](caddy-and-vps-networking.md#pit-017) |
| **PIT-018** | 运维类 · 自动续期 | `lego v5` 无 `renew` 子命令（改 `run --renew-days`）与 `SYSTEM` 下忌用 `$env:USERPROFILE` | `02-caddy-unified-entry` | [PIT-018 详情](caddy-and-vps-networking.md#pit-018) |
| **PIT-019** | 运维类 · 编码路径 | 含中文用户名的 `.ps1` 路径被 ASCII 写坏成 `???`（统一 UTF-8 BOM + 独立配置路径） | `02-caddy-unified-entry` | [PIT-019 详情](caddy-and-vps-networking.md#pit-019) |
| **PIT-020** | 网络类 · 代理溯源 | 改 Clash Verge 配置不生效，另有客户端在托管 `mihomo.exe` | `03-easytier-mesh-localsend` | [PIT-020 详情](easytier-localsend-tun-coexistence.md#pit-020) |
| **PIT-021** | 网络类 · TUN/Fake-IP | 中继域名被劫持为 `198.18.x.x` 或中继 IP 先入 `Meta` TUN 再直连 | `03-easytier-mesh-localsend` | [PIT-021 详情](easytier-localsend-tun-coexistence.md#pit-021) |
| **PIT-022** | 运维类 · 热重载 | `ConvertFrom-Json` 重复键报错，强杀代理断网（Python 解析 + API 恢复策略组） | `03-easytier-mesh-localsend` | [PIT-022 详情](easytier-localsend-tun-coexistence.md#pit-022) |
| **PIT-023** | 运维类 · UAC 沙箱 | 受限子进程调用 `-Verb RunAs` 报 `The request is not supported` | `03-easytier-mesh-localsend` | [PIT-023 详情](easytier-localsend-tun-coexistence.md#pit-023) |
| **PIT-024** | 运维类 · 终端交互 | 管理员 PowerShell 误触 QuickEdit 选择暂停假死，漏掉尾部防火墙规则 | `03-easytier-mesh-localsend` | [PIT-024 详情](easytier-localsend-tun-coexistence.md#pit-024) |
| **PIT-025** | 运维类 · 会话托盘 | 隔离桌面启动 LocalSend 托盘不可见，且默认点 `×` 会直接退出 | `03-easytier-mesh-localsend` | [PIT-025 详情](easytier-localsend-tun-coexistence.md#pit-025) |
| **PIT-026** | 运维类 · 非提权审计 | 非管理员下 `Get-NetFirewallRule` / `Get-ScheduledTask` 拒访，忌误判空结果 | `03-easytier-mesh-localsend` | [PIT-026 详情](easytier-localsend-tun-coexistence.md#pit-026) |
| **PIT-027** | 网络类 · TLS 指纹 | PC 向手机传文件报证书指纹不匹配（多网卡广播误打回本机 `53317`） | `03-easytier-mesh-localsend` | [PIT-027 详情](easytier-localsend-tun-coexistence.md#pit-027) |
| **PIT-028** | 移动端 · 后台冻结 | `ping` 通且 TCP 秒连但 TLS 握手超时（手机切后台冻结或需重启接收端） | `03-easytier-mesh-localsend` | [PIT-028 详情](easytier-localsend-tun-coexistence.md#pit-028) |
| **PIT-029** | 移动端 · VPN 槽位 | 安卓单 VPN 槽位抢占（工作代理与 Astral 互斥切换 / WireGuard Portal 思路） | `03-easytier-mesh-localsend` | [PIT-029 详情](easytier-localsend-tun-coexistence.md#pit-029) |
| **PIT-030** | 移动端 · 网段配置 | 手机虚拟 IP 误填非 `10.144.144.0/24` 导致被防火墙白名单与 TUN 拦截 | `03-easytier-mesh-localsend` | [PIT-030 详情](easytier-localsend-tun-coexistence.md#pit-030) |
| **PIT-031** | 移动端 · 兼容与房间 | 安卓官方端 WebView 叠字，Astral 误选「加密/保护房间」无法互通 | `03-easytier-mesh-localsend` | [PIT-031 详情](easytier-localsend-tun-coexistence.md#pit-031) |

---

## 📚 二、专题档案书架

| 专题文件 | 状态 | 编号范围 | 覆盖主题 |
|---|---|---|---|
| **[rustdesk-windows-winsw.md](rustdesk-windows-winsw.md)** | ✅ **已归档** | `PIT-001` ~ `PIT-009` | Windows 原生 WinSW、`hbbs`/`hbbr`、防火墙、家用路由器与 `ddns-go` |
| **[caddy-and-vps-networking.md](caddy-and-vps-networking.md)** | ✅ **已归档** | `PIT-010` ~ `PIT-019` | 家宽 Caddy 反代、WinSW 服务化与 `lego v5` 续签、BOM 编码及 VPS 工具 |
| **[easytier-localsend-tun-coexistence.md](easytier-localsend-tun-coexistence.md)** | ✅ **已归档** | `PIT-020` ~ `PIT-031` | EasyTier 纯中继、Mihomo TUN / Fake-IP 共存、LocalSend 与安卓免 Root |
| `campus-nat-and-vm.md` | 🗓️ **规划中** | `PIT-032+` | 公网 VPS `ProxyJump` 硬化、校园网多层 NAT 穿透与虚拟机实验室排坑 |

---

## 📝 三、新坑登记模板

每解决一个值得记录的问题，在对应专题文件中按以下模板追加条目（务必带 `<a id="pit-0xx"></a>` 锚点），并同步更新上方总索引表与 [INDEX.md](INDEX.md)：

```markdown
<a id="pit-0xx"></a>
## PIT-0XX · 一句话描述报错或异常现象

- **分类**：网络类 / 启动类 / 安全类 / 虚拟化
- **现象**：实际看到了什么报错、日志或行为异常。
- **根因**：底层到底是什么机制导致了这个问题。
- **解决方案**：直接贴脱敏后的配置片段、命令或参数调整。
- **验证方法**：改完之后用哪条命令或现象确认彻底修复。
```
