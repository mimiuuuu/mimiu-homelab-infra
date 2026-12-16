# 脱敏与导出规范（写入 `mimiu-homelab-infra` 前必读）

> 本规范面向所有维护者与协作 AI Agent：任何待合入或导出的文档、模板与脚本，均需符合以下安全与结构约定。

---

## 1. 脱敏占位符统一

| 类型 | 统一写法 |
|---|---|
| 域名 | `example.com` / `*.example.com`（如 `rustdesk.example.com`、`media.example.com`） |
| 示例 IP | `192.0.2.x`（文档拓扑示例）；`<LAN_IP>` / `{{LAN_IP}}`（需按实网替换） |
| 本地目录（文档 / 脚本） | `<DEPLOY_ROOT>` |
| 本地目录（XML / Caddyfile 等结构化模板） | `{{DEPLOY_ROOT}}` |
| 外部端口示例 / 配置文件路径占位 | `<ENTRY_PORT>`、`{{DDNS_CONFIG}}` |
| 凭据 / 密钥 / Token | `<REDACTED>` |

- **不写私人生命周期时间节点**：例如真实证书的具体到期日，统一改写为通用周期（如「90 天有效，到期前 30 天内续签」）。
- **不暴露本机环境特征**：严禁出现真实盘符路径、真实用户名、真实机器名或真实内/公网 IP。

---

## 2. 文件命名与 `.gitignore` 防误提交

- 真实配置文件必须带 `.example` 后缀：`Caddyfile.example`、`*.xml.example`、`*.ps1.example`、`*.toml.example`、`*.bat.example`。
- 根 `.gitignore` 已拦截常见运行产物与密钥：`id_ed25519*`、`*.key`、`*.crt`、`*.pem`、`*.pfx`、`.lego/`、`_certs/`、`*.sqlite3*`、`node_modules/`、`*.log`、`.env`、真实 `Caddyfile`。
- 凭据一律在运行时从环境变量或本地配置文件读取，不写入模板或脚本正文。

---

## 3. 三层仓库结构

| 目录 | 用途与命名规范 |
|---|---|
| `services/0X-<name>/` | 自建服务舱，按编号递增（`01` RustDesk + ddns-go、`02` Caddy 统一入口，后续 `03` 起排） |
| `agent-tools/` | 跨项目通用的巡检脚本、守护看门狗、VPS 中转下载与跨网穿透方案 |
| `pitfalls/` | 实战排障档案，按「现象 → 根因 → 解决方案 → 验证方法」四段式编写，统一编入 `PIT-XXX` 总索引并配 `<a id="pit-xxx"></a>` 锚点 |

---

## 4. 脚本安全与健壮性基线

- **严禁将外部输入直接拼进远端 Shell**：`owner/repo` 等参数必须先做严格白名单正则校验，关键词参数必须做单引号转义并加 `--` 与固定字符串匹配（如 `grep -Fi --`）。
- **远端临时文件防踩踏与清理**：使用时间戳 + PID 命名临时文件，下载成功、失败或中途退出时均清理临时文件。
- **严格检查与透传退出码**：每个外部命令（`curl`、`lego`、远端 `exec`）都要检查退出码；非 `0` 必须报错退出，绝不静默吞掉输出并继续走下一步。
- **拒绝默认 `root`**：SSH 登录用户、端口等全部通过环境变量注入（如 `VPS_USER` 默认 `ubuntu`、`VPS_PORT` 默认 `22`）。
- **运行时环境校验**：执行前先验证私钥文件、可执行文件与依赖是否存在（缺失 `ssh2` 时明确提示执行 `npm install`）。
- **会话环境变量即时清理**：PowerShell 脚本注入 `ALICLOUD_ACCESS_KEY` 等临时凭据后，必须在 `finally` 块中 `Remove-Item Env:\...` 清除。
- **YAML 读取防呆**：从 `.ddns_go_config.yaml` 等文件抽取字段时，需同时剥离行尾注释与首尾单双引号。
- **CLI 子命令参数位置与计划任务路径**：
  - **`lego v5` CLI 规范**：`lego v5` 已取消独立 `renew` 子命令，签发与续签统一使用 `lego run ... --renew-days 30`，且**所有参数均写在 `run` 子命令之后**；
  - 以 `SYSTEM` 账户运行的 `schtasks` 定时任务脚本**不可依赖 `$env:USERPROFILE`**（会解析到 `System32\config\systemprofile`），必须显式配置绝对路径或模板占位符。
- **Shell 与编码细节**：
  - PowerShell 下无密码生成密钥应写 `ssh-keygen ... -N ""`（`-N '""'` 会把两个双引号当真实密码）；
  - 含中文路径或中文提示的 `.ps1` / `.ps1.example` 脚本**严禁以 ASCII 编码写入**，必须保存为 **UTF-8 带 BOM**，防止中文用户名路径被破坏为 `???` 及 Windows PowerShell 5.1 乱码。
