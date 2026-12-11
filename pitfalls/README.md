<div align="center">

# Pitfalls · 第三层：实战避坑档案与索引中心

**每一次折腾排障都不白费 — 现象 · 根因 · 方案 · 验证，全局 `PIT-XXX` 编号秒查**

<p align="center">
  <img src="https://img.shields.io/badge/Layer_3-Pitfalls_Archive-green?style=flat-square" alt="Layer 3 Pitfalls Archive" height="22" />
  <img src="https://img.shields.io/badge/Indexed-9_Pitfalls-brightgreen?style=flat-square" alt="Indexed 9 Pitfalls" height="22" />
  <img src="https://img.shields.io/badge/Format-PIT--XXX_%2B_Anchors-blue?style=flat-square" alt="Format PIT-XXX" height="22" />
</p>

[⬅️ 返回总仓首页](../README.md) · [🔍 全量避坑索引表](#-一全量避坑索引表) · [📚 按专题浏览](#-二专题档案书架) · [📝 新坑登记模板](#-三新坑登记模板)

</div>

---

## 🔍 一、全量避坑索引表

> 💡 点击右侧「直达详情」可直接跳转到具体排坑段落的精确锚点（`#pit-00x`）。

| 编号 | 分类标签 | 现象 / 报错关键词 | 关联服务舱 | 直达详情 |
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

---

## 📚 二、专题档案书架

| 专题文件 | 状态 | 编号范围 | 覆盖主题 |
|---|---|---|---|
| **[rustdesk-windows-winsw.md](rustdesk-windows-winsw.md)** | ✅ **已归档** | `PIT-001` ~ `PIT-009` | Windows 原生 WinSW、`hbbs`/`hbbr`、防火墙、家用路由器与 `ddns-go` |
| `vps-and-ssh.md` | 🗓️ **规划中** | `PIT-010+` | 公网 VPS 系统硬化、OpenSSH `ProxyJump`、防火墙与隧道保活 |
| `campus-nat-and-vm.md` | 🗓️ **规划中** | `PIT-020+` | 校园网多层 NAT 断连、宿主机虚拟网卡模式（NAT/桥接）与虚拟机访问排坑 |

---

## 📝 三、新坑登记模板

每解决一个值得记录的问题，在对应专题文件中按以下模板追加条目（务必带 `<a id="pit-0xx"></a>` 锚点），并同步更新上方总索引表：

```markdown
<a id="pit-0xx"></a>
## PIT-0XX · 一句话描述报错或异常现象

- **分类**：网络类 / 启动类 / 安全类 / 虚拟化
- **现象**：实际看到了什么报错、日志或行为异常。
- **根因**：底层到底是什么机制导致了这个问题。
- **解决方案**：直接贴脱敏后的配置片段、命令或参数调整。
- **验证方法**：改完之后用哪条命令或现象确认彻底修复。
```
