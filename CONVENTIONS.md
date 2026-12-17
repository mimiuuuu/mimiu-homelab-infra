# 脱敏、安全与 Agent 协作规范（写入 `mimiu-homelab-infra` 前必读）

> 本规范面向所有维护者与协作 AI Agent：任何待合入或导出的文档、模板与脚本，以及 Agent 在真实机器执行部署时，均需严格遵守以下规则。

---

## 0. 最高安全红线（不可违背）

1. **严禁在对话回复、终端日志或文档中明文输出任何真实凭据**：
   - 包括网络密钥（`NETWORK_SECRET`）、AccessKey/Secret、API Token、密码、私钥、证书指纹或真实机器指纹；
   - 凭据只能从受保护的本地文件/环境变量读取并写入受 `.gitignore` 保护的配置文件；
   - 汇报检验结果时一律使用 `<REDACTED>` 或最多 `sha256[:8]` 校验前缀。若发现已在非受控环境泄露，必须立即轮换密钥。
2. **严禁写入个人设备/身份指纹**：文档与模板中不得出现真实设备型号、个人用户名、主机名、真实房间名或真实公网/内网 IP。

---

## 1. 脱敏占位符统一

| 类型 | 统一写法 |
|---|---|
| 域名 | `example.com` / `*.example.com` / `relay.example.com`（不用 `<YOUR_DOMAIN>`） |
| 虚拟内网示例网段 | `10.144.144.0/24`（仅内部私有地址分配示例） |
| 公网示例 IP / 内网 IP | `192.0.2.x` / `<RELAY_PUBLIC_IP>` / `<LAN_IP>` / `{{LAN_IP}}` |
| 本地目录（文档 / 脚本） | `<DEPLOY_ROOT>` |
| 本地目录（XML / Caddyfile 等结构化模板） | `{{DEPLOY_ROOT}}` |
| 端口 / 网络名 / 凭据占位 | `<ENTRY_PORT>`、`<RELAY_PORT>`、`<NETWORK_NAME>`、`{{NETWORK_SECRET}}`、`<REDACTED>` |
| 节点角色代称 | `<RELAY_HOST>`、`PC-1`、`PC-2`、`Android-Phone` |

- **不写私人生命周期时间节点**：例如真实证书的具体到期日，统一改写为通用周期（如「90 天有效，到期前 30 天内续签」）。

---

## 2. 文件命名与 `.gitignore` 防误提交

- 真实配置文件必须带 `.example` 后缀：`config.toml.example`、`Caddyfile.example`、`Script.js` → `clash-verge-script.js.example`、`*.xml.example`、`*.ps1.example`。
- 根 `.gitignore` 已拦截常见运行产物与密钥：`id_ed25519*`、`*.key`、`*.crt`、`*.pem`、`*.pfx`、`.lego/`、`_certs/`、`*.sqlite3*`、`*.env`（放行 `.example`）、`Script.js`、`*.status`、`node_modules/`、`*.log`。

---

## 3. 三层仓库结构 + Agent 优先导航

| 目录 / 文件 | 用途与命名规范 |
|---|---|
| `AGENTS.md` / `llms.txt` | **Agent 优先入口**：最短阅读路由、红线与四步 SOP（节省 Token） |
| `services/0X-<name>/` | 自建服务舱，按编号递增（`01` RustDesk、`02` Caddy、`03` EasyTier+LocalSend，后续 `04` 起） |
| `agent-tools/` | 跨项目通用的巡检脚本、守护看门狗、VPS 中转下载与跨网穿透方案 |
| `pitfalls/` | 排障档案 + 极致压缩的 `INDEX.md`（1 行 1 坑）+ `README.md` 锚点索引 |

---

## 4. 脚本安全与健壮性基线

- **严禁将外部输入直接拼进远端 Shell**：先白名单正则校验，再单引号转义并加 `--` 与固定字符串匹配（`grep -Fi --`）。
- **远端临时文件防踩踏与清理**：时间戳 + PID 命名，成功或失败后均 `rm -f --` 清理。
- **严格检查与透传退出码**：外部命令非 `0` 必须报错并透传退出码，严禁静默吞错。
- **拒绝默认 `root`**：SSH 用户、端口全部走环境变量（`VPS_USER` 默认 `ubuntu`、`VPS_PORT` 默认 `22`）。
- **会话环境变量即时清理**：PowerShell 脚本在 `finally` 块中 `Remove-Item Env:\...` 清除临时凭据；解析 `.env` / YAML 时需 `.Trim().Trim('"', "'")` 剥离引号。
- **`lego v5` CLI 规范**：已取消独立 `renew` 子命令，统一用 `lego run ... --renew-days 30`，且所有 flag 在 `run` 之后。
- **计划任务与编码细节**：
  - `SYSTEM` 计划任务不可依赖 `$env:USERPROFILE`（会解析到 `systemprofile`）；
  - 含中文路径或中文提示的 `.ps1` / `.ps1.example` **严禁以 ASCII 写入**，必须保存为 **UTF-8 带 BOM**，兼容 Windows PowerShell 5.1 并防止路径变成 `???`。

---

## 5. Agent-First 同步维护规范

每次往仓库新增任何服务舱、跨网工具或避坑条目，**必须同步更新以下 3 处导航**，防止索引漂移：

1. [AGENTS.md](AGENTS.md) 的「任务 → 最小阅读集路由表」；
2. [llms.txt](llms.txt) 的全仓精简文件清单；
3. [pitfalls/INDEX.md](pitfalls/INDEX.md)（1 行 1 坑速查表）与 [pitfalls/README.md](pitfalls/README.md)（顺延真实 `PIT-XXX` 编号，绝不留 `PIT-0XX` 占位）。
