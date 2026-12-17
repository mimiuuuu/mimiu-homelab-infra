# 避坑极速索引表（AI Agent 优先 · 节省 Token 专用）

> **给 AI Agent**：排查或部署前先扫描本表命中 `PIT-XXX`（1 行 1 坑），仅在需要具体命令或完整排查步骤时再按需读取对应详文文件锚点；不要全量通读所有详文。

| ID | 报错 / 症状关键词 | 涉及组件 | 一句话根因与核心解法 | 详文 |
|---|---|---|---|---|
| `PIT-001` | `unable to open database file` / `hbbs` 闪退 | RustDesk WinSW | 缺 `DB_URL` 环境变量导致落入不可写路径；XML 显式注入 `DB_URL` 与 `-c` | [详情](rustdesk-windows-winsw.md#pit-001) |
| `PIT-002` | Key 不匹配 / 服务在线连不上 | RustDesk WinSW | WinSW 工作目录不是 `exe` 目录；把同一份 `id_ed25519*` 复制到服务目录并校验 SHA256 | [详情](rustdesk-windows-winsw.md#pit-002) |
| `PIT-003` | 外网通、同局域网本机连不上自家中继 | RustDesk NAT | NAT 回环限制；`hbbs -r` 传双地址 `公网域名:21117,<LAN_IP>:21117` | [详情](rustdesk-windows-winsw.md#pit-003) |
| `PIT-004` | 端口在听、按端口放行后外网仍不通 | Windows 防火墙 | 拦截的是 `.exe` 进程；防火墙入站规则改按程序路径放行 `hbbs.exe`/`hbbr.exe` | [详情](rustdesk-windows-winsw.md#pit-004) |
| `PIT-005` | 路由器映射显示「已保存」实际无效 | 家用路由器 | 固件隐形规则数上限（13 条）；清理废弃端口转发规则后重新保存 | [详情](rustdesk-windows-winsw.md#pit-005) |
| `PIT-006` | `21117` 开放中继可被扫端口白嫖 | RustDesk 安全 | 未加 `-k _` 不校验客户端；先配好客户端公钥再双端强制加 `-k _` | [详情](rustdesk-windows-winsw.md#pit-006) |
| `PIT-007` | 运行中服务目录查不到任何日志 | WinSW 日志 | `<logmode>` 默认 `none` 丢弃输出；改 `rotate` 重装服务（禁提交日志） | [详情](rustdesk-windows-winsw.md#pit-007) |
| `PIT-008` | `ddns-go` 在线但域名长期不更新 | ddns-go | 查 `:9876` 日志、`domains` 是否误留空、关无用 IPv6 及核对 `gettype=url` | [详情](rustdesk-windows-winsw.md#pit-008) |
| `PIT-009` | `.ddns_go_config.yaml` 缩水变成 `dnsconf: []` | ddns-go | 手改 YAML 格式错误触发默认覆写；严禁手改 YAML，只从 `:9876` Web UI 保存 | [详情](rustdesk-windows-winsw.md#pit-009) |
| `PIT-010` | 外网 `443` 不通或 HTTP-01 签证超时 | 家宽 / Caddy | 运营商封 `80`/`443` 入站；改高位端口映射 + `lego` 阿里云 DNS-01 通配符 | [详情](caddy-and-vps-networking.md#pit-010) |
| `PIT-011` | 防火墙规则已启用但入站仍被阻断 | Windows 防火墙 | 新增或切换网络后策略未刷新；开关一次 Defender 防火墙刷新重载 | [详情](caddy-and-vps-networking.md#pit-011) |
| `PIT-012` | 路由器虚拟服务器表配置好却不转发 | 家用路由器 | 虚拟服务器表缓存失效；删除旧条重建并换用未用过的外部高位端口 | [详情](caddy-and-vps-networking.md#pit-012) |
| `PIT-013` | 后台自动化脚本拉起 Caddy 后外部连不上 | Windows 进程 | 受限子进程网络环境异常；改管理员窗口或 WinSW 服务化运行 | [详情](caddy-and-vps-networking.md#pit-013) |
| `PIT-014` | 子域名解析拿到旧 IP | DNS / DDNS | 错配独立 A 记录滞后；反代子域一律改 CNAME 指向 `ddns-go` 主域名 | [详情](caddy-and-vps-networking.md#pit-014) |
| `PIT-015` | `gh-fetch.cjs` 误下载几百字节 `.pem` 签名 | GitHub 下载 | 关键词过宽命中签名文件；传全归档后缀（`windows_amd64.zip`）+ `grep -Fi --` | [详情](caddy-and-vps-networking.md#pit-015) |
| `PIT-016` | `api.github.com` 通但下载资产卡死超时 | GitHub CDN | CDN 域 `objects.githubusercontent.com` 不通；先用 `vps-exec.cjs` 探通 | [详情](caddy-and-vps-networking.md#pit-016) |
| `PIT-017` | Caddy 装成 WinSW `SYSTEM` 服务读不到配置/证书 | Caddy WinSW | 放进了受限 ACL 用户/工作区目录；整体迁至 `{{DEPLOY_ROOT}}\caddy` 并配 `<workingdirectory>` | [详情](caddy-and-vps-networking.md#pit-017) |
| `PIT-018` | `No help topic for 'renew'` / `SYSTEM` 找不到配置 | `lego v5` / 计划任务 | `lego v5` 取消 `renew` 统一用 `run --renew-days 30`；`SYSTEM` 禁用 `$env:USERPROFILE` | [详情](caddy-and-vps-networking.md#pit-018) |
| `PIT-019` | `.ps1` 中文路径变成 `???` 报错找不到文件 | PowerShell 编码 | 以 ASCII 写入破坏非 ASCII 字符；全 `.ps1` 必存 UTF-8 BOM 并搬出中文用户目录 | [详情](caddy-and-vps-networking.md#pit-019) |
| `PIT-020` | 改了 Clash Verge 配置与脚本却毫无变化 | Mihomo TUN | 另有前端客户端在拉起 `mihomo.exe`；查 `ParentProcessId` 与监听端口溯源并双端同步 | [详情](easytier-localsend-tun-coexistence.md#pit-020) |
| `PIT-021` | 中继域名解析成 `198.18.x.x` 或公网 IP 先入 TUN | Mihomo TUN | 缺 `route-exclude-address` 与 `fake-ip-filter`；同时排除 `10.144.144.0/24` 与 `<RELAY_PUBLIC_IP>/32` | [详情](easytier-localsend-tun-coexistence.md#pit-021) |
| `PIT-022` | `ConvertFrom-Json` 报重复键错，强杀代理会断网 | Mihomo 热重载 | 用 Python `json` 改配置并备份；先查 `GET /proxies`，`PUT /configs?force=true` 后立即恢复节点 | [详情](easytier-localsend-tun-coexistence.md#pit-022) |
| `PIT-023` | `Start-Process -Verb RunAs` 报 `The request is not supported` | UAC 沙箱 | 受限作业对象禁弹窗提权；输出独立可审计脚本交由用户交互式管理员窗口运行 | [详情](easytier-localsend-tun-coexistence.md#pit-023) |
| `PIT-024` | 管理员脚本日志停住假死、尾部防火墙规则缺失 | Windows 控制台 | 误触 QuickEdit 快速编辑暂停标准输出；切回按 `Enter` 并校验尾部 `.status` 文件 | [详情](easytier-localsend-tun-coexistence.md#pit-024) |
| `PIT-025` | 后台启动 LocalSend 看不到托盘，点 `×` 直接退出 | Windows 会话 | 自动化会话处于隔离桌面；在主桌面启动，开启「最小化到系统托盘」与隐藏自启 | [详情](easytier-localsend-tun-coexistence.md#pit-025) |
| `PIT-026` | 普通 Shell 下 `Get-NetFirewallRule` / `Get-ScheduledTask` 拒访 | 非提权审计 | 权限受限勿用 `SilentlyContinue` 误判；改用 `netsh advfirewall` 与 `Win32_Service` 验证 | [详情](easytier-localsend-tun-coexistence.md#pit-026) |
| `PIT-027` | PC 向手机传文件报 `server certificate fingerprint mismatch` | LocalSend TLS | 多网卡自动发现缓存误打回本机 `53317`；删异常收藏缓存，手动填固定 IP `10.144.144.20` | [详情](easytier-localsend-tun-coexistence.md#pit-027) |
| `PIT-028` | `ping` 通且 TCP 秒连但 TLS 握手 `3–4s` 超时卡死 | 移动端省电 | 手机切后台冻结应用或切网未重绑网卡；保持手机在前台点「重启服务器」+ 关省电限制 | [详情](easytier-localsend-tun-coexistence.md#pit-028) |
| `PIT-029` | 安卓开工作代理时一连 Astral 就掉线互斥 | Android VPN | 单系统 VPN 槽位限制；传文件时短切 Astral（高频演进 `--vpn-portal` 或 PairDrop） | [详情](easytier-localsend-tun-coexistence.md#pit-029) |
| `PIT-030` | 手机显示已连中继房间却 `ping` 不通电脑 / 53317 | EasyTier IP | 虚拟 IP 误填非 `10.144.144.0/24`（如 `.20` 错填其他段）；核对精确匹配 `10.144.144.20` | [详情](easytier-localsend-tun-coexistence.md#pit-030) |
| `PIT-031` | 安卓官方客户端叠字异常或 Astral 连不上标准服务端 | EasyTier 安卓 | 改用 Flutter 版 Astral 或原生 Compose 客户端，且必须建「普通房间」勿开加密房间 | [详情](easytier-localsend-tun-coexistence.md#pit-031) |
