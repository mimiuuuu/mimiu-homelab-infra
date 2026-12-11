# Windows + WinSW 部署 RustDesk 与 ddns-go 踩坑档案

> 本档案收录在 Windows 10 Pro + WinSW 环境下部署 `hbbs` / `hbbr` / `ddns-go` 时实际踩过的 **9 个真实深坑**（编号 `PIT-001` ~ `PIT-009`），每条均可从 [避坑总索引](README.md) 锚点直达。

---

<a id="pit-001"></a>
## PIT-001 · `hbbs` 启动即退出，日志报 `unable to open database file`

- **分类**：启动类 · Windows 服务
- **现象**：WinSW 启动 `hbbs` 服务瞬间退出，或手动拉起时直接报错 `unable to open database file`。
- **根因**：没有显式设置 `DB_URL` 环境变量。`hbbs` 缺省时会尝试把 sqlite 状态库写到一个不可写路径（尤其是中文用户名或受限服务账户环境下会落到乱码/无权限目录）。
- **解决方案**：在 WinSW 服务定义 XML（[hbbs-service.xml.example](../services/01-rustdesk-ddns-windows/services/hbbs-service.xml.example)）中显式注入 `DB_URL` 与 `-c` 参数，并确保两者指向同一可写目录：
  ```xml
  <arguments>-r rustdesk.example.com:21117,{{LAN_IP}}:21117 -c {{DEPLOY_ROOT}}\rd\data -k _</arguments>
  <env name="DB_URL" value="{{DEPLOY_ROOT}}\rd\data\db_v2.sqlite3" />
  ```
- **验证方法**：重启 `hbbs` 服务后确认 `<DEPLOY_ROOT>\rd\data\db_v2.sqlite3` 生成且 `Get-Service hbbs` 持续保持 `Running`。

---

<a id="pit-002"></a>
## PIT-002 · 服务正常在线，但客户端全部提示 Key 不匹配

- **分类**：启动类 · 密钥漂移
- **现象**：服务端进程明明在运行、端口也在监听，但客户端输入公钥后连接失败并提示密钥不匹配。
- **根因**：WinSW 启动时默认的工作目录是**服务定义文件所在目录**（如 `services\hbbs`、`services\hbbr`），而不是 `hbbs.exe` 所在目录（`rd\x86_64`）。`hbbs` / `hbbr` 会在当前工作目录寻找 `id_ed25519`，找不到就现生成一对新密钥，于是与你分发的公钥彻底对不上。
- **解决方案**：
  1. 把同一份 `id_ed25519` 与 `id_ed25519.pub` 复制到 `rd\x86_64\`、`services\hbbs\`、`services\hbbr\` 三个目录；
  2. 在 WinSW XML 中显式配置 `<workingdirectory>`。
- **验证方法**：运行以下命令（或直接使用 [health-check.ps1](../agent-tools/scripts/health-check.ps1)），必须保证三行 SHA256 哈希完全一致：
  ```powershell
  @(
    '<DEPLOY_ROOT>\rd\x86_64\id_ed25519.pub',
    '<DEPLOY_ROOT>\services\hbbs\id_ed25519.pub',
    '<DEPLOY_ROOT>\services\hbbr\id_ed25519.pub'
  ) | ForEach-Object { (Get-FileHash $_ -Algorithm SHA256).Hash }
  ```

---

<a id="pit-003"></a>
## PIT-003 · 外部能连，但同局域网本机连不上自己的中继

- **分类**：网络类 · NAT 回环
- **现象**：手机流量或外部网络一切正常，但在同一路由器下的本机/内网机器去连自己的公网域名时频繁超时或被拒。
- **根因**：家用路由器常见的 **NAT 回环（Hairpin NAT）限制**——`hbbs` 下发公网域名给所有客户端，内网设备访问自己的公网出口 IP 时被路由器拦截。
- **解决方案**：给 `hbbs` 的 `-r` 参数同时传入**公网域名 + 局域网 IP**（逗号分隔），让外网与内网各自走对通道：
  ```text
  -r rustdesk.example.com:21117,<LAN_IP>:21117
  ```
- **补充说明**：公网 IP 变动后**不需要重启 `hbbs`**：`-r` 存的是域名字符串而非 IP，只要 `ddns-go` 更新完 DNS，客户端下次连接重新解析即可。

---

<a id="pit-004"></a>
## PIT-004 · 本机端口在监听，Windows 防火墙按端口放行后外部依然连不上

- **分类**：网络类 · Windows 防火墙
- **现象**：`netstat -ano` 能看到 `21115–21119` 均处于 `LISTENING`，且已经在防火墙里放行了端口号，外网实测端口仍不通。
- **根因**：在此类服务进程场景下，Windows Defender 防火墙拦截的是可执行进程本身，**纯按端口号建的入站规则实测会被忽略/拒绝**。
- **解决方案**：改为**按程序路径放行（program-based）**，在防火墙入站规则中直接绑定 `hbbs.exe`、`hbbr.exe` 及 RustDesk 客户端本体路径（`Profile=Any`、`Action=Allow`）。
- **验证方法**：使用带外部网络的另一台机器运行 `Test-NetConnection rustdesk.example.com -Port 21117`。

---

<a id="pit-005"></a>
## PIT-005 · 家用路由器端口映射显示「已保存」，但实际压根不生效

- **分类**：网络类 · 路由器硬件暗坑
- **现象**：管理后台新加的 `21115–21119` 端口映射列表里明明白白写着「已保存 / 已启用」，Windows 防火墙也已按程序放行，但外网包根本进不来。
- **根因**：部分家用路由器固件对**端口转发规则数量有隐形上限**（本次实测上限前已有 13 条规则），超出上限后界面照样提示保存成功，底层 NAT 规则却不会真正写入生效。
- **解决方案**：盘点并清理不再使用的历史端口转发规则（本次清理 4 条废弃规则后立即通畅），腾出规则配额后重新保存并验证。
- **延伸提示**：坚持手动映射而非依赖 UPnP/NAT-PMP，这样公网 IP 变化时映射绑定在内网地址上不会失效；但更换路由器或重置出厂后需重新录入。

---

<a id="pit-006"></a>
## PIT-006 · `21117` 中继端口存在被全网扫描白嫖流量的风险

- **分类**：安全类 · 权限校验
- **现象**：如果启动参数没加 `-k _`，即使你没有对外公开域名，任何公网扫描器扫到 `21117` 端口都可以无条件把你的服务器当免费流量中继，日志里还看不出异常。
- **根因**：`hbbs` 与 `hbbr` 默认不强制校验客户端 Key。
- **解决方案**：在 **`hbbs` 与 `hbbr` 两边的启动参数中都加上 `-k _`**，强制校验工作目录下的 `id_ed25519.pub`。
- **操作提醒**：加上 `-k _` 前务必先确保所有正在使用的电脑/手机客户端都已经填好了正确的公钥（`key`），否则重启服务后旧客户端会立刻连不上。（本次已于 `2026-12-11` 加上并经手机端实测重连成功。）

---

<a id="pit-007"></a>
## PIT-007 · 服务正常运行，但磁盘上找不到任何连接或报错日志

- **分类**：运维类 · WinSW 日志
- **现象**：排查问题时服务目录空空如也，没有任何 `*.out.log` / `*.err.log`。
- **根因**：WinSW 模板里配置为 `<logmode>none</logmode>` 时，标准输出与错误输出会被直接丢弃。
- **解决方案**：排障期或需要审计时，将服务 XML 中的 `<logmode>` 改为 `<logmode>rotate</logmode>` 并重新安装/重启服务，日志即会落盘到对应服务目录。
- **权衡提示**：开启后会占用一定磁盘空间且可能记录客户端 ID 等运维信息，请注意定期清理且**严禁将 `*.log` 提交进 Git**。

---

<a id="pit-008"></a>
## PIT-008 · `ddns-go` 服务正常在线，但域名解析一直不更新

- **分类**：DDNS 类 · 解析同步
- **现象**：`Get-Service ddns-go` 显示 `Running`，公网 IP 已经变动，阿里云 DNS 上的 A 记录却纹丝不动。
- **排查顺序**：
  1. 打开本机 Web 管理面板 `http://127.0.0.1:9876`（公网已禁止访问），直接看右侧日志面板是否有 AccessKey 鉴权报错；
  2. 检查 `domains` 列表是否误留空（最常见的「保存成功却什么都不更新」原因）；
  3. 无公网 IPv6 时确认关闭 IPv6 更新开关，避免无意义探测干扰；
  4. 核对当前 `gettype = url` 轮询获取到的公网 IPv4 是否与运营商实际分配一致。

---

<a id="pit-009"></a>
## PIT-009 · 手工修改 `ddns-go` 配置文件后整份配置变成空壳 `dnsconf: []`

- **分类**：DDNS 类 · 配置防呆
- **现象**：用记事本/编辑器手动改完 `.ddns_go_config.yaml` 重启服务后，原几 KB 的配置文件突然缩水成只有几百字节，里面变成 `dnsconf: []`，AccessKey 和域名全丢。
- **根因**：手工编辑 YAML 时缩进或字段格式只要有轻微差错，`ddns-go` 启动反序列化失败后就会用空默认配置直接覆盖回写磁盘。
- **解决方案**：**永远不要手工编辑 `.ddns_go_config.yaml`**。所有变更统一通过 `http://127.0.0.1:9876` Web UI 完成保存，让程序自己安全回写。
