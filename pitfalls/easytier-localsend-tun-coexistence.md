# EasyTier 中继组网 + 代理 TUN 共存 + LocalSend 排坑档案

> 本档案统合整理 Windows 10 跨网 / 热点共存环境下搭建 EasyTier 纯中继、配置代理 TUN 分流、部署最小权限 LocalSend 及安卓免 Root 接入过程中实际踩过的 **12 个坑**（`PIT-020` ~ `PIT-031`）。所有真实设备型号、用户名、域名、IP 与凭据均已脱敏。

---

<a id="pit-020"></a>
## PIT-020 · 改完 Clash Verge 配置却不生效，实际另有 Mihomo 客户端在托管 TUN

- **分类**：网络类 · 代理溯源
- **现象**：桌面或安装目录中存在 Clash Verge Rev（甚至后台服务仍在运行），修改其脚本与配置后，系统流量、规则数量与行为毫无变化。
- **根因**：本机同时安装了多个 Mihomo 生态客户端，实际拉起 `mihomo.exe` 并创建 `Meta` TUN 虚拟网卡的是另一个前端 GUI 包装客户端；未校验进程父子关系（`ParentProcessId`）与监听端口归属导致改错配置目录。
- **解决方案**：
  1. 用 `Get-CimInstance Win32_Process | Where-Object Name -match 'mihomo|clash|sing|v2ray'` 查清 `mihomo.exe` 的实际路径与 `ParentProcessId`；
  2. 通过对应客户端的数据目录读取 `controller.key` 与控制端口，确认实际生效的运行时配置文件（如 `runtime.yaml` / `settings.json`）；
  3. 对主用和备用两套代理客户端都备份并同步写入共存规则，避免切换客户端时失效。
- **验证方法**：查询实时 Mihomo Controller API `GET /configs` 与 `GET /rules`，确认返回的 `tun` 与规则列表与本次修改一致。

---

<a id="pit-021"></a>
## PIT-021 · 开启 TUN + `fake-ip` 后，中继域名被劫持为 `198.18.x.x` 或中继公网 IP 先入 TUN 再直连

- **分类**：网络类 · TUN 与 Fake-IP
- **现象**：
  - 仅添加 `DOMAIN,relay.example.com,DIRECT` 时，`Resolve-DnsName relay.example.com` 仍返回 `198.18.0.x`（Fake-IP），导致连接尝试走代理内核转发；
  - 即使域名放行，执行 `Find-NetRoute -RemoteIPAddress <RELAY_PUBLIC_IP>` 仍显示流量先落入 `Meta` TUN 网卡，再由 Mihomo 内部转交 `DIRECT`，在切网或重连时存在抖动隐患。
- **根因**：
  1. Mihomo 开启 `enhanced-mode: fake-ip` 时，未命中 `fake-ip-filter` 的域名会返回 `198.18.0.0/16`，且 `198.18.x.x` 强制进 `Meta` 网卡；
  2. 仅写 `DOMAIN` 分流规则无法把中继服务器真实公网 IP 从操作系统路由表中剔除，必须将其 CIDR 写入 `tun.route-exclude-address`。
- **解决方案**：
  1. 在 `dns.fake-ip-filter` 与 `dns.nameserver-policy` 中显式放行 `relay.example.com`；
  2. 在 `tun.route-exclude-address` 中同时加入 **`10.144.144.0/24`** 与 **`<RELAY_PUBLIC_IP>/32`**；
  3. 在 `rules` 最前端置顶 `IP-CIDR,10.144.144.0/24,DIRECT,no-resolve`、`DOMAIN,relay.example.com,DIRECT`、`IP-CIDR,<RELAY_PUBLIC_IP>/32,DIRECT,no-resolve`、`PROCESS-NAME,easytier-core.exe,DIRECT` 并设置 `find-process-mode: strict`。
- **验证方法**：`Clear-DnsClientCache; Resolve-DnsName relay.example.com` 返回真实公网 IP；`Find-NetRoute -RemoteIPAddress 10.144.144.20` 走 EasyTier 网卡；`Find-NetRoute -RemoteIPAddress <RELAY_PUBLIC_IP>` 走物理网卡且不经 `Meta`。

---

<a id="pit-022"></a>
## PIT-022 · PowerShell `ConvertFrom-Json` 解析 Mihomo 配置失败，且强杀代理进程会中断当前工作流

- **分类**：运维类 · 代理热重载
- **现象**：部分客户端生成的 `runtime.yaml` 实际为单行 JSON，其中 `fake-ip-filter` 或 `nameserver-policy` 存在重复键，导致 PowerShell `ConvertFrom-Json` 报错中断；直接强杀 `mihomo.exe` 则会立刻切断当前 TUN 会话。
- **根因**：PowerShell 5.1 的 `ConvertFrom-Json` 严格禁止 JSON 对象重复键名；暴力重启代理进程会导致所有长连接断流，且部分客户端热重载后会将策略组重置为默认节点。
- **解决方案**：
  1. 使用 Python `json.load` / `json.dump` 解析与重写配置并做好备份；
  2. 重载前先调用 `GET /proxies` 记录所有 `Selector` 策略组当前的 `now` 选中节点；
  3. 调用 `PUT /configs?force=true` 热重载，随后立刻遍历 `PUT /proxies/<GroupName>` 恢复所有策略组选择，并同步持久化至客户端 `settings.json`。
- **验证方法**：热重载返回 `HTTP 204`，`GET /rules` 立即生效，且 `curl.exe -sI https://cp.cloudflare.com/generate_204` 返回 `204`。

---

<a id="pit-023"></a>
## PIT-023 · 在受限子进程中执行 `Start-Process -Verb RunAs` 触发 `The request is not supported`

- **分类**：运维类 · Windows UAC 沙箱
- **现象**：非管理员进程内通过 `Start-Process -Verb RunAs` 尝试弹窗提权部署服务或配置防火墙时，直接抛出 `InvalidOperationException: The request is not supported`。
- **根因**：在受限作业对象（Job Object）或隔离运行上下文中，系统禁止子进程通过 `ShellExecute` 突破边界唤起 UAC 提权对话框。
- **解决方案**：将需要管理员权限的步骤整理为独立可审计脚本（如 [setup-easytier-localsend.ps1.example](../services/03-easytier-mesh-localsend/client-windows/setup-easytier-localsend.ps1.example)），由用户在交互式「管理员 PowerShell」中显式执行，并用 `.status` / `.log` 文件回传结果。
- **验证方法**：管理员脚本日志首行输出 `Elevated IsAdmin: True`，状态文件写入 `SUCCESS`。

---

<a id="pit-024"></a>
## PIT-024 · 管理员 PowerShell 误触快速编辑「选择暂停」，导致脚本假死且未执行尾部防火墙规则

- **分类**：运维类 · 终端交互
- **现象**：管理员脚本日志停在静默安装程序输出之后不再前进，没有生成 `.status` 状态文件，但软件已安装完毕，唯独紧随其后的防火墙规则缺失。
- **根因**：Windows 传统控制台默认启用「快速编辑模式」，鼠标误点进黑框后会进入文本选择暂停并挂起标准输出线程，使后续语句停滞等待按键。
- **解决方案**：切回该管理员终端窗口按一下 `Enter` 或 `Esc` 解除暂停；脚本尾部必须输出明确的状态标记，验收时必须同时核对 `.status` 与防火墙实际条目。
- **验证方法**：状态文件输出 `SUCCESS`，`netsh advfirewall firewall show rule name=all verbose` 查得目标入站规则已全部创建。

---

<a id="pit-025"></a>
## PIT-025 · 隔离桌面会话启动单实例 GUI 导致托盘不可见，且默认配置点 `×` 会退出服务

- **分类**：运维类 · 桌面会话与托盘
- **现象**：后台自动化会话启动 `localsend_app.exe` 后端口 `53317` 已监听，但主桌面看不到图标且无法再次拉起；主桌面点 `×` 关闭窗口后服务也随之退出。
- **根因**：自动化会话处于隔离的 WindowStation/Desktop，且 LocalSend 的单实例锁阻止主桌面再启；同时默认未开启「最小化到系统托盘」。
- **解决方案**：清理隔离桌面中的进程释放单实例锁后，由用户在主桌面开始菜单启动，并在 **LocalSend → 设置 → 常规**开启「**最小化到系统托盘**」与「**开机自启动：隐藏启动**」。
- **验证方法**：主桌面系统托盘出现图标；点 `×` 关闭主窗口后 `Get-NetTCPConnection -LocalPort 53317 -State Listen` 仍处于监听状态。

---

<a id="pit-026"></a>
## PIT-026 · 非管理员终端下 `Get-NetFirewallRule` 报拒绝访问且 `Get-ScheduledTask` 查不到 `SYSTEM` 任务

- **分类**：运维类 · 非提权审计
- **现象**：在普通权限 Shell 中巡检时，`Get-NetFirewallRule` 报错 `Access is denied`，`Get-ScheduledTask -TaskName "EasyTier"` 返回找不到对象。
- **根因**：Windows CIM 防火墙 Cmdlet 与高权限 `SYSTEM` 计划任务目录对非管理员会话限制读取；若加 `-ErrorAction SilentlyContinue` 会误输出空表造成假阴性。
- **解决方案**：非管理员审计防火墙改用 `netsh advfirewall firewall show rule name=all verbose`；验证计划任务时结合进程列表与 `Get-CimInstance Win32_Service -Filter "ProcessId=<ParentPid>"` 确认由 `Schedule` 服务托管。
- **验证方法**：`netsh advfirewall` 明确列出仅有的两条 `53317` 入站白名单规则（`RemoteIP: 10.144.144.20`）。

---

<a id="pit-027"></a>
## PIT-027 · PC 向手机发文件报 `server certificate fingerprint mismatch`（实测返回本机证书指纹）

- **分类**：网络类 · TLS 证书校验
- **现象**：手机向 PC 发文件正常，PC 向手机发文件报错 `server certificate fingerprint mismatch: expected <EXPECTED_FINGERPRINT>, got <LOCAL_FINGERPRINT>`。
- **根因**：直连探测比对 `53317` 端口指纹发现 `10.144.144.20` 返回正确指纹，而 PC 端在多网卡 + 热点环境下的自动发现缓存将目标打回了电脑自身 `10.144.144.10` / 热点接口，触发证书固定拦截。
- **解决方案**：删除电脑端 LocalSend「收藏」里的异常缓存条目，不要依赖多网卡自动广播发现；在发送页点击「地址（IP）」手动输入手机固定虚拟 IP **`10.144.144.20`**（端口 `53317`）并重新加入收藏。
- **验证方法**：通过 `10.144.144.20` 互发文件不再出现指纹不匹配报错。

---

<a id="pit-028"></a>
## PIT-028 · 手机后台冻结或切网导致 LocalSend「TCP 秒通但 TLS 握手超时」

- **分类**：移动端 · 后台冻结与状态
- **现象**：PC `ping 10.144.144.20` 仅 `4–9 ms`，TCP 建连 `0.02 s` 完成，但随后 TLS 握手（ClientHello）无响应并在 `3–4 s` 后超时，发送界面卡死。
- **根因**：手机切后台或息屏后被省电机制冻结应用进程，或切网后内嵌 HTTP/TLS 服务器仍绑定在旧网卡状态，内核替其完成了 TCP 握手但应用层无法响应 TLS。
- **解决方案**：
  1. 传文件前点亮手机并把 LocalSend 保持在前台「接收」页；
  2. 在手机 **LocalSend → 设置 → 服务器** 点击右侧 **重启服务器** 重新绑定当前虚拟网卡；
  3. 在系统电池设置中将 **EasyTier** 与 **LocalSend** 设为「允许后台高耗电 / 不限制」。
- **验证方法**：重启手机端服务器后，PC 直连 `https://10.144.144.20:53317` 秒通，双向互传恢复。

---

<a id="pit-029"></a>
## PIT-029 · 安卓单 VPN 槽位抢占，导致工作代理与组网客户端不能同时开启

- **分类**：移动端 · 安卓系统限制
- **现象**：在免 Root 安卓手机上开启工作代理 App 后连接 Astral，原代理立刻掉线；反之亦然。
- **根因**：Android 系统级 VPN API 同一时刻只允许一个应用占用唯一 VPN/TUN 槽位，不支持多 VPN 叠开。
- **解决方案**：
  - **最简稳态**：日常保持工作代理，传文件前切换连接 Astral（2–3 秒接入 `10.144.144.0/24`），传完断开切回；
  - **进阶演进**：若转为高频全天候需求，可在服务端或节点启用 EasyTier `--vpn-portal`（WireGuard 门户）并接入支持分流的手机代理客户端，或部署 HTTPS Web 传输方案（如 PairDrop）彻底绕开 VPN 槽位。
- **验证方法**：传文件前切换 Astral，房间内显示 PC `10.144.144.10` 在线且 `0.0%` 丢包。

---

<a id="pit-030"></a>
## PIT-030 · 移动端虚拟 IP 网段误填（非 `10.144.144.0/24`），导致被防火墙与 TUN 彻底拦截

- **分类**：移动端 · 配置排查
- **现象**：手机显示已经连上自建中继房间，但 `ping` 不通电脑，LocalSend 也完全连不上 `10.144.144.10:53317`。
- **根因**：手机手动固定虚拟 IP 时误填成其他网段（例如把 `10.144.144.20` 错填为 `192.0.2.20` 等异段地址），导致既不在 `10.144.144.0/24` 虚拟内网段与 TUN 排除路由内，也被电脑防火墙 `RemoteAddress = 10.144.144.20` 单 IP 白名单直接丢包。
- **解决方案**：严格核对手机端手动虚拟 IPv4 为 **`10.144.144.20`**（必须与 `PC-1` 防火墙白名单及 `10.144.144.0/24` 完全一致）。
- **验证方法**：手机重连后在 PC 运行 `easytier-cli peer` 确认对端虚拟 IP 显示为 `10.144.144.20/24` 且双向 `ping` 通。

---

<a id="pit-031"></a>
## PIT-031 · 安卓官方客户端叠字渲染异常，且 Astral 误开「加密/保护房间」导致无法互通

- **分类**：移动端 · 客户端兼容性
- **现象**：官方 `easytier-gui` 在部分安卓设备上出现 WebView 透明叠字无法点击；改用第三方客户端 Astral 并开启「加密/保护房间」后，填写了相同的网络名和密钥却死活找不到 PC 节点。
- **根因**：官方安卓客户端在部分系统 WebView 上存在兼容问题；而 Astral 的「加密/保护房间」走了额外的房间包装格式，与标准 EasyTier CLI / `config.toml` 不兼容。
- **解决方案**：安卓端改用 Flutter 客户端 **Astral** 或原生 Compose 客户端，且对接自建标准 EasyTier 节点时**必须新建「普通房间」**（绝对不要选「加密/保护房间」），并关闭公共节点与强制中转。
- **验证方法**：以「普通房间」加入后，房间状态立即显示自建中继在线且 `PC-1`（`10.144.144.10`）显示「直连」。
