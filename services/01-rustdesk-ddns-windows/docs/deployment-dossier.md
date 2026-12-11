# RustDesk 自建中继 + ddns-go 部署档案

> **脱敏说明**：域名统一写作 `rustdesk.example.com`；公网 IP、内网 IP、AccessKey、Token、密码、Webhook 一律 `<REDACTED>`；本地部署根路径写作 `<DEPLOY_ROOT>`。
> **未读取**：`id_ed25519`、`id_ed25519.pub`、`db_v2.sqlite3*` 及任何日志正文。
> **事实边界**：本文所有参数取自服务定义、配置文件与运行时查询；不做无根据推测。

---

## 1. 基础环境

| 项 | 值 |
|---|---|
| 操作系统 | Windows 10 Pro 22H2 build 19045.6466 |
| 架构 | AMD64 |
| 容器化 | **无 Docker** |
| 进程托管 | **WinSW**（把原生 exe 包成 Windows 服务），非 systemd |
| RustDesk 服务端 | hbbs / hbbr **1.1.16** |
| ddns-go | **v6.16.2** |

### 资源占用快照

采集时间：2026-12-11 21:00（进程自上次启动起的累计值）

| 进程 | PID | 累计 CPU 时间 | 工作集 |
|---|---|---|---|
| hbbs | 24252 | 172.9 s | 17.6 MB |
| hbbr | 14228 | 341.1 s | 7.5 MB |
| ddns-go | 13900 | 33.5 s | 19.2 MB |

> `CPU` 是累计 CPU 时间（秒），不是当前占用率。三个服务常驻内存合计约 **44 MB**，属于极轻量级负载。

---

## 2. 部署配置

### 2.1 目录结构

```text
<DEPLOY_ROOT>\
├─ rd\
│  ├─ x86_64\            # 可执行文件所在目录（同时是 hbbs 的工作目录）
│  │  ├─ hbbs.exe
│  │  ├─ hbbr.exe
│  │  ├─ id_ed25519      # 私钥，不读取、不入库
│  │  └─ id_ed25519.pub  # 公钥，不读取、不入库
│  └─ data\
│     └─ db_v2.sqlite3*  # 状态库，不读取、不入库
├─ services\
│  ├─ hbbs\
│  │  ├─ hbbs-service.exe      # WinSW 宿主
│  │  ├─ hbbs-service.xml      # 服务定义
│  │  └─ id_ed25519            # 与 rd\x86_64 下同一份，供服务工作目录使用
│  └─ hbbr\
│     ├─ hbbr-service.exe
│     ├─ hbbr-service.xml
│     └─ id_ed25519            # 启用 -k _ 时与工作目录保持一致
└─ config\
   └─ RustDesk2.toml      # 客户端侧服务器配置模板
```

**为什么服务目录里要单独放一份 `id_ed25519`**：WinSW 的工作目录是 `services\hbbs`（及 `services\hbbr`），hbbs/hbbr 会在**当前工作目录**查找或生成密钥。不放过去，它会现生成一对新的，导致客户端里已有的 Key 校验失败。

### 2.2 hbbs 服务定义（WinSW）

```xml
<service>
  <id>hbbs</id>
  <name>RustDesk ID Server</name>
  <description>RustDesk rendezvous/ID server</description>
  <executable><DEPLOY_ROOT>\rd\x86_64\hbbs.exe</executable>
  <arguments>-r rustdesk.example.com:21117,<LAN_IP>:21117 -c <DEPLOY_ROOT>\rd\data -k _</arguments>
  <env name="DB_URL" value="<DEPLOY_ROOT>\rd\data\db_v2.sqlite3" />
  <logmode>none</logmode>
  <onfailure action="restart" delay="10 sec" />
</service>
```

### 2.3 hbbr 服务定义（WinSW）

```xml
<service>
  <id>hbbr</id>
  <name>RustDesk Relay Server</name>
  <description>RustDesk relay server</description>
  <executable><DEPLOY_ROOT>\rd\x86_64\hbbr.exe</executable>
  <arguments>-k _</arguments>
  <logmode>none</logmode>
  <onfailure action="restart" delay="10 sec" />
</service>
```

### 2.4 启动参数说明

| 参数 | 作用 | 注意 |
|---|---|---|
| `-r` | 告诉客户端「中继服务器在哪」 | 可传多个，逗号分隔。这里是「公网域名 + 局域网 IP」两条 |
| `-c` | 数据目录 | 与 `DB_URL` 指向同一目录，避免分散 |
| `DB_URL`（环境变量） | 显式指定 sqlite 路径 | **必填**。缺省时程序会落到一个不可写路径，启动即失败 |
| `-l` (ddns-go) | Web 管理界面监听地址 | `:9876` |
| `-f` (ddns-go) | 检查间隔（秒） | `300`，即 5 分钟 |
| `-c` (ddns-go) | 配置文件路径 | `.ddns_go_config.yaml` |
| `-k _` (hbbs/hbbr) | 强制密钥校验，密钥取自工作目录下的 `id_ed25519.pub` | **两个服务都必须加**，否则中继可被任何人白嫖 |

#### 关于 `-k _`：不加会怎样

不带 `-k` 时，hbbs/hbbr **不校验客户端身份**。任何扫到 21117 端口的人，都可以把它当作免费中继转发流量——带宽算你的，日志上也看不出异常。

加 `-k _` 后，客户端必须持有与服务端 `id_ed25519.pub` 匹配的 Key 才能建立连接。

**前提条件**：hbbs、hbbr 各自的工作目录，以及 `rd\x86_64` 下的三份 `id_ed25519*` 必须完全一致。本次部署已核对（公钥与私钥的 SHA256 前缀一致），可直接启用。

**当前状态**：已于 2026-12-11 加入 `-k _` 并重启验证——客户端（手机端）重新连接成功，说明密钥匹配正常、校验已生效。

### 2.5 客户端侧配置模板

```toml
[options]
custom-rendezvous-server = 'rustdesk.example.com'
relay-server = 'rustdesk.example.com'
key = '<REDACTED>'
```

---

## 3. 网络与防火墙

### 3.1 端口清单

| 端口 | 协议 | 用途 |
|---|---|---|
| 21115 | TCP | NAT 类型测试 |
| 21116 | TCP + UDP | ID 注册与心跳（UDP 用于打洞） |
| 21117 | TCP | 中继（hbbr） |
| 21118 | TCP | WebSocket 备用 |
| 21119 | TCP | WebSocket 备用 |
| 9876 | TCP | ddns-go 管理界面（仅内网） |

> 实际监听确认：21115/21116/21118 由 hbbs 进程持有，21117/21119 由 hbbr 持有，9876 由 ddns-go 持有，且均同时监听 IPv4 与 IPv6。

### 3.2 防火墙策略

放行方式为**按程序放行**（program-based），不是按端口放行。

原因：按端口放行时实测仍被拒；改为绑定 `hbbs.exe` / `hbbr.exe` 可执行文件路径后才通。这类场景下 Windows 防火墙拦的是进程，不是端口号。

实际生效的入站规则（全部 `Profile=Any`、`Action=Allow`）：

| 规则名 | 类型 | 说明 |
|---|---|---|
| `RustDesk-TCP` | 程序/端口 | RustDesk 客户端 TCP |
| `RustDesk-UDP` | 程序/端口 | RustDesk 客户端 UDP（打洞） |
| `hbbs` | 程序 | 绑定 `hbbs.exe` |
| `hbbr` | 程序 | 绑定 `hbbr.exe` |
| `RustDesk Service` | 程序 | RustDesk 服务本体 |

### 3.3 路由器端口映射

| 外部端口 | 内部目标 |
|---|---|
| 21115-21119（TCP/UDP） | `<LAN_IP>` 同端口 |

> **映射方式**：在路由器后台**手动添加**，未使用 UPnP / NAT-PMP 自动映射。这意味着公网 IP 变化时映射关系不受影响（映射绑定的是内网地址），但换路由器或恢复出厂后需要重新手工配置。
>
> **踩过的坑**：部分家用路由器存在**规则数量上限**，超出后新规则显示「已保存」但不生效。本次曾因已有 13 条规则导致新增不生效，删除 4 条废弃规则后才正常工作。

### 3.4 ddns-go 更新策略

| 项 | 配置 |
|---|---|
| DNS 服务商 | 阿里云 DNS（alidns） |
| 主域名 | `rustdesk.example.com` |
| IPv4 | 启用；获取方式 `url`；多源轮询（ipip / oray / 3322 / ipw.cn / yinghualuo） |
| IPv6 | 启用；获取方式 `netInterface`（读网卡）；当前未绑定域名（域名字段为空） |
| 检查间隔 | 300 秒（5 分钟） |
| TTL | 自动 |
| 外网访问管理界面 | 已禁止（`notallowwanaccess: true`） |
| Webhook | 未配置 |
| 凭据 | AccessKey / Secret 存于配置文件，`<REDACTED>` |

---

## 4. 运维与验证

### 4.1 状态与重启

```powershell
Get-Service hbbs, hbbr, ddns-go | Format-Table Name, Status, StartType

Restart-Service hbbs -Force
Restart-Service hbbr -Force
Restart-Service ddns-go -Force
```

### 4.2 查日志

WinSW 当前配置为 `logmode=none`，**不落盘**。要留日志，把服务定义改成：

```xml
<logmode>rotate</logmode>
```

改完重装服务后，日志出现在服务目录下的 `*.out.log` / `*.err.log`。

ddns-go 的日志在 Web 界面（`http://127.0.0.1:9876`）里看，或临时改 `-l` 参数把输出引到文件。

### 4.3 端口连通性验证

本机：

```powershell
netstat -ano | Select-String ':2111[5-9]|:9876'
```

外部（在另一台机器上）：

```powershell
Test-NetConnection rustdesk.example.com -Port 21117
Test-NetConnection rustdesk.example.com -Port 21116
```

### 4.4 需要管理员权限的采集命令

```powershell
# 进程资源占用
Get-Process hbbs, hbbr, ddns-go | Select-Object Name, Id, CPU,
  @{n='WS_MB';e={[math]::Round($_.WorkingSet64/1MB,1)}}

# 防火墙规则导出
Get-NetFirewallRule -Direction Inbound -Enabled True |
  Where-Object DisplayName -match 'RustDesk|hbbs|hbbr|ddns' |
  Select-Object DisplayName, Profile, Action
```

### 4.5 常见故障对照

详细排错与操作指引已收录至第三层避坑档案：[rustdesk-windows-winsw.md](../../../pitfalls/rustdesk-windows-winsw.md)（`PIT-001` ~ `PIT-009`）。

| 现象 | 原因 | 处理 |
|---|---|---|
| hbbs 起不来，日志 `unable to open database file` | 缺 `DB_URL` | 服务定义里补环境变量 |
| 客户端提示 Key 不匹配 | 服务工作目录下生成了新密钥 | 把 `id_ed25519` 复制到服务目录 |
| 本机连不上中继 | 回环访问公网 IP 被拒 | `-r` 里追加局域网地址 |
| 外部端口不通但本机在听 | 防火墙按进程拦截 / 路由器规则超限 | 改按程序放行；清理旧映射 |

---

## 5. 脱敏模板与跨平台参考

- 环境变量总模板：[../config/.env.example](../config/.env.example)
- 客户端配置模板：[../config/RustDesk2.toml.example](../config/RustDesk2.toml.example)
- ddns-go 配置说明：[../config/ddns-go.env.example](../config/ddns-go.env.example)
- WinSW 服务定义模板：[../services/hbbs-service.xml.example](../services/hbbs-service.xml.example) / [../services/hbbr-service.xml.example](../services/hbbr-service.xml.example) / [../services/ddns-go-service.xml.example](../services/ddns-go-service.xml.example)
- Linux Docker Compose 参考（非本环境实测）：[../config/docker-compose.example.yml](../config/docker-compose.example.yml)
