# Caddy 统一入口与 VPS 跨网工具踩坑档案

> 本档案收录在部署 **02 号服务舱（Caddy + WinSW + `lego v5` 通配符证书）** 与 **VPS 中转工具链（`github-via-vps`）** 时实际踩过的 **10 个硬坑**（`PIT-010` ~ `PIT-019`），每条均可从 [避坑总索引](README.md) 精确锚点直达。

---

<a id="pit-010"></a>
## PIT-010 · 家宽外网 `443` 端口不通（HTTPS 无法直接访问或 HTTP-01 签发失败）

- **分类**：网络类 · 运营商限制
- **现象**：路由器已做 `443` 端口映射、本地监听也正常，但外部网络访问 `https://domain:443` 或走 HTTP-01 申请证书全部超时。
- **根因**：绝大多数家庭宽带运营商默认封锁 `80` / `443` 入站端口。
- **解决方案**：
  1. 改用 **高位外网端口**（例如 `<ENTRY_PORT>` → 内网 `:8443`）接入统一反代入口；
  2. 改用 **DNS-01 验证**（`lego --dns alidns` + [issue-cert.ps1](../services/02-caddy-unified-entry/scripts/issue-cert.ps1)）申请通配符证书，完全绕开 `80`/`443` 入站要求。
- **验证方法**：从外网设备测试 `Test-NetConnection <DDNS_DOMAIN> -Port <ENTRY_PORT>` 返回连通，且本地生成 `.crt`/`.key` 证书文件。

---

<a id="pit-011"></a>
## PIT-011 · Windows 防火墙规则已创建且已启用，外部依然连不上

- **分类**：网络类 · Windows 防火墙
- **现象**：Windows Defender 防火墙入站列表里 `8443/TCP` 明确处于已启用、允许（Allow）状态，但外网连接仍被阻断。
- **根因**：Windows 防火墙在动态新增规则或网络配置文件切换后，偶尔出现状态缓存未刷新的问题。
- **解决方案**：将 Windows Defender 防火墙开关关闭一次再重新打开（或刷新防火墙服务规则），触发策略重载。
- **验证方法**：重启防火墙规则后，再次从外网测试 `<ENTRY_PORT>`，连接立即通过。

---

<a id="pit-012"></a>
## PIT-012 · 路由器虚拟服务器映射显示「已保存」，实际转发依然失效

- **分类**：网络类 · 路由器缓存
- **现象**：路由器后台没有报错且显示转发规则已生效，防火墙也放通了，但公网流量根本打不到 Caddy 所在主机。
- **根因**：部分家用路由器虚拟服务器表存在**底层映射表缓存失效**（与 [PIT-005](rustdesk-windows-winsw.md#pit-005) 的规则数上限类似，都是固件 NAT 表同步 Bug）。
- **解决方案**：删除该条旧映射规则并重新新建；如仍异常，换用一个新的未使用过的外部高位端口（`<ENTRY_PORT>`）。
- **验证方法**：更换端口重新保存后从手机流量访问 `https://media.example.com:<ENTRY_PORT>`，确认 Caddy 能收到请求。

---

<a id="pit-013"></a>
## PIT-013 · 通过后台脚本拉起的 Caddy，外部无法访问

- **分类**：运维类 · Windows 进程环境
- **现象**：用某些自动化/后台脚本临时启动 `caddy.exe` 后，本机或外网连不上端口，或网络权限受限。
- **根因**：部分非交互式/受限子进程会话下的进程环境变量或网络监听上下文异常。
- **解决方案**：在正常的**管理员终端窗口**中启动，或参照 01 号服务舱通过 **WinSW** 注册为 Windows 系统服务常驻运行。
- **验证方法**：在管理员会话下执行 `caddy.exe run --config ...` 后，外网访问恢复正常。

---

<a id="pit-014"></a>
## PIT-014 · 子域名解析拿到的是旧 IP，导致反代入口失联

- **分类**：DDNS 类 · DNS 记录类型
- **现象**：主域名明明已经在 `ddns-go` 中更新到了新公网 IP，但某个反代子域（如 `media.example.com`）解析出来的仍然是过期 IP。
- **根因**：子域使用了单独的 `A` 记录，或者未联动主 DDNS 域名，导致公网 IP 变动后出现更新滞后。
- **解决方案**：所有反代子域名一律配置为 **CNAME 记录**，统一指向由 `ddns-go` 维护的主 DDNS 域名（如 `www.example.com`），只维护一处动态 IP 即可。
- **验证方法**：运行 `Resolve-DnsName media.example.com`，确认解析结果自动跟随 `www.example.com` 返回最新公网 IP。

---

<a id="pit-015"></a>
## PIT-015 · `gh-fetch.cjs` 按关键词拉取 Release 时误下载 `.pem` / `.sig` 签名文件

- **分类**：工具类 · Release 匹配
- **现象**：调用 `node gh-fetch.cjs owner/repo windows_amd64 out.zip` 时，下载回来的文件大小只有几百字节，解压报错，实际是 `.pem` 或 `.sha256` 文件。
- **根因**：GitHub Release 资产列表按顺序排列，宽泛关键词往往会先命中在前的签名/校验文件；且未固定字面匹配时 `.` 等字符会被正则当通配符。
- **解决方案**：传入带完整后缀的精确关键词（如 `windows_amd64.zip`、`win-x64.zip`）；同时新版 [gh-fetch.cjs](../agent-tools/networking/github-via-vps/gh-fetch.cjs) 已升级为 `grep -Fi` 字面忽略大小写匹配。
- **验证方法**：查看脚本控制台打印的 `asset: https://...` 完整下载链接，确认以目标归档后缀（`.zip` / `.tar.gz`）结尾。

---

<a id="pit-016"></a>
## PIT-016 · VPS 上 `api.github.com` 通畅，但下载 Release 资产卡死超时

- **分类**：网络类 · GitHub CDN 连通性
- **现象**：[gh-fetch.cjs](../agent-tools/networking/github-via-vps/gh-fetch.cjs) 能成功查询到 Release 下载 URL，但随后 `curl -L` 拉取实体文件时一直超时退出。
- **根因**：GitHub API（`api.github.com`）与实际 Release 资产 CDN 跳转域名（`objects.githubusercontent.com`）走不同链路，部分 VPS 线路仅前者通畅、后者被阻断或路由异常。
- **解决方案**：用 [vps-exec.cjs](../agent-tools/networking/github-via-vps/vps-exec.cjs) 先在 VPS 上用 `curl -I` 探测 `objects.githubusercontent.com` 连通性，确认双域名均可达后再批量拉取资产。
- **验证方法**：执行 `node vps-exec.cjs "curl -sI https://objects.githubusercontent.com"` 返回 HTTP 响应头且无超时。

---

<a id="pit-017"></a>
## PIT-017 · Caddy 注册为 WinSW `SYSTEM` 服务后启动失败或读不到配置/证书

- **分类**：服务化类 · Windows ACL 权限
- **现象**：在管理员窗口手动运行 `caddy.exe run` 完全正常，但用 WinSW 安装成系统服务后无法启动或 `8443` 端口无响应；日志提示找不到 `Caddyfile` 或证书文件。
- **根因**：`Caddyfile`、证书或 `.lego/` 放在带有严格用户 ACL 限制的个人/工作区目录中，以 `NT AUTHORITY\SYSTEM` 身份运行的服务无权读取。
- **解决方案**：将 `caddy.exe`、`lego.exe`、`Caddyfile`、`certs\` 与 `.lego\` 整体迁入独立无用户隔离限制的目录（如 `{{DEPLOY_ROOT}}\caddy`），在 [Caddyfile.example](../services/02-caddy-unified-entry/caddy/Caddyfile.example) 与 [caddy-service.xml.example](../services/02-caddy-unified-entry/caddy/caddy-service.xml.example) 中全部使用基于 `{{DEPLOY_ROOT}}\caddy` 的绝对路径并指定 `<workingdirectory>`。
- **验证方法**：`Get-Service caddy` 状态为 `Running`，`netstat -ano | Select-String ':8443'` 处于 `LISTENING`，外网访问反代子域正常响应。

---

<a id="pit-018"></a>
## PIT-018 · `lego v5` 取消 `renew` 子命令 & `SYSTEM` 计划任务找不到 `$env:USERPROFILE`

- **分类**：运维类 · 证书自动续期
- **现象**：首次签发证书后，定时续签调用 `lego renew --days 30` 直接报错 `No help topic for 'renew'`；或以 `schtasks /ru SYSTEM` 运行自动续签脚本时找不到 `$env:USERPROFILE\.ddns_go_config.yaml`。
- **根因**：
  1. `go-acme/lego v5` 重构了 CLI：取消了独立 `renew` 子命令，将初次签发与到期续签全部统一为 `lego run ... --renew-days <N>`（且与 v4 相反，所有参数均紧跟在 `run` 子命令之后）；
  2. 以 `SYSTEM` 账户运行 `schtasks` 时，`$env:USERPROFILE` 解析为 `C:\Windows\System32\config\systemprofile` 而非登录用户目录。
- **解决方案**：使用 [renew-cert.ps1.example](../services/02-caddy-unified-entry/scripts/renew-cert.ps1.example)（显式配置 `{{DDNS_CONFIG}}` 绝对路径、调用 `lego run ... --renew-days 30`、`finally` 清除 `ALICLOUD_*` 环境变量、续签后拷到 `certs\` 并 `Restart-Service caddy -Force`），配合 `schtasks` 每周一 03:00 以 `SYSTEM` 自动运行。
- **验证方法**：`schtasks /query /tn "caddy-cert-renew"` 状态就绪；手工触发一次确认退出码 `0`、`Restart-Service caddy` 正常完成。

---

<a id="pit-019"></a>
## PIT-019 · 含中文用户名的 `.ps1` 路径被 ASCII 编码写坏成 `???`，导致脚本找不到配置文件

- **分类**：运维类 · 文件编码与路径
- **现象**：在带中文 Windows 用户名的机器上生成或修改 `.ps1` 自动化脚本后，运行直接报找不到配置文件，打开脚本一看路径变成了 `C:\Users\???...\...`。
- **根因**：脚本文件被以 **ASCII** 编码写入，非 ASCII 中文字符全部被不可逆地替换为 `?`；同时 Windows PowerShell 5.1 若读取无 BOM 的 UTF-8 文件也会出现中文解析错乱。
- **解决方案**：
  1. 共享配置文件（如 `.ddns_go_config.yaml`）尽量放到无中文路径的独立目录（如 `{{DEPLOY_ROOT}}\ddns-go\`），或通过已安装的服务参数动态定位配置路径；
  2. 所有包含中文字符或中文路径的 `.ps1` / `.ps1.example` 脚本**必须保存为 UTF-8 带 BOM（`utf-8-sig`）**，严禁使用 ASCII 编码写入。
- **验证方法**：确认 `.ps1` 文件前 3 字节为 `EF BB BF`，且手动运行与 `schtasks /run /tn "caddy-cert-renew"` 后 `LastTaskResult` 均为 `0`。
