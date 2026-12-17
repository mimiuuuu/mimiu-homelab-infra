# 架构草案：公网自建中继 SSH 打通校园网设备机内的虚拟机

> **状态**：🗓️ **架构设计草案（下一阶段主力方向）**，后续落地验证后将拆出 `05-campus-ssh-relay` 服务舱入库第一层（也可与 `03-easytier-mesh-localsend` 中的宿主机 `-n` 子网代理能力互补）。

---

## 1. 背景与目标

- **场景痛点**：校园网里的设备机（宿主机）处于多层 NAT 之后，没有独立公网 IP、也无法控制学校网关做端口映射；而内部又跑着多台用于测试或跑 Agent 任务的虚拟机（VM）。
- **核心目标**：通过一台**公网自建中继服务器（VPS）**作为稳定汇合点，让位于公网任意位置的 **Agent / 开发机** 能够直接、低成本、高可靠地通过 SSH 连进校园网宿主机内部的虚拟机执行命令与调试。

---

## 2. 推荐网络拓扑（反向 SSH 隧道 + `ProxyJump`）

```mermaid
flowchart LR
    Agent["公网 Agent / 本地开发终端<br/>(使用 ssh -J jump.example.com)"]
    Relay["公网自建中继 VPS (jump.example.com)<br/>仅开放 :22 (或自定义 SSH 端口)<br/>回环监听 127.0.0.1:2222 / :2223"]
    Host["校园网设备机 (宿主机)<br/>运行 ssh-reverse-tunnel.ps1<br/>主动外拨保活至 VPS"]
    VM1["虚拟机 #1 (Linux / Ubuntu)<br/>192.0.2.101:22"]
    VM2["虚拟机 #2 (实验环境)<br/>192.0.2.102:22"]

    Host -->|"1. 主动出站建立反向隧道 (-R 127.0.0.1:2222->VM)"| Relay
    Agent -->|"2. 仅连 VPS 跳板 (不直连公网高位端口)"| Relay
    Relay -.->|"3. 经反向隧道安全透传"| Host
    Host -->|"NAT / 桥接内网转发"| VM1
    Host -->|"NAT / 桥接内网转发"| VM2
```

### 为什么不直接把中继端口绑在 `0.0.0.0`？

- 如果反向隧道把 `2222` 绑在 `0.0.0.0`，全网任何扫描器都能直接撞你的校园网虚拟机 SSH；
- **更稳妥的默认做法**（已在 [ssh-reverse-tunnel.ps1](ssh-reverse-tunnel.ps1) 中设为默认）：中继端只监听 `127.0.0.1:2222`，公网 Agent 必须先通过受密钥保护的公网中继认证（`ProxyJump`），再跳进隧道端口。

---

## 3. 两种接入模式对比

| 模式 | 反向隧道映射目标 | Agent 侧 `~/.ssh/config` 写法 | 优缺点 |
|---|---|---|---|
| **模式 A：单隧道透传到宿主机，再由宿主机二跳进 VM** | `127.0.0.1:2222 -> 宿主机:22` | 经中继跳到宿主机，再跳到任意 VM | 只需维护 1 条隧道即可管全部 VM；需要宿主机自身开启可控的 `sshd` |
| **模式 B：宿主机代理直连特定 VM（推荐给 Agent 专用）** | `127.0.0.1:2223 -> VM_IP:22` | 两段 `ProxyJump`，直达目标 VM 的低权限 `agent` 账号 | **隔离度最高**：Agent 只能碰到指定 VM，摸不到校园网宿主机本体 |

---

## 4. 最小权限安全基线（落地时必须满足）

1. **全链路禁用密码登录**：公网中继与目标 VM 的 `sshd_config` 统一设置 `PasswordAuthentication no`，仅允许 `Ed25519` 公钥认证。
2. **中继隧道专用账号最小权限**：
   - 在 VPS 上专门创建无登录 Shell 的隧道用户（如 `/usr/sbin/nologin` 或仅限制端口转发权限 `restrict,port-forwarding,command="/bin/false"`），只允许它建立反向端口监听，不能在 VPS 上执行 Shell 命令。
3. **严格隔离 Agent 权限**：
   - 目标虚拟机内为 Agent 单独建立隔离账号与工作目录；避免给 Agent 直接访问校园网宿主机管理员账户。
4. **链路断线自愈**：
   - 校园网偶发断网/深夜重播时，依靠 `ServerAliveInterval 30`、`ServerAliveCountMax 3` 与 `ExitOnForwardFailure yes` 在 10 秒内快速识别死链并重连（已内置于 [ssh-reverse-tunnel.ps1](ssh-reverse-tunnel.ps1)）。
5. **备选与互补对比路线（后续 05 号服务舱一并评估）**：
   - 除了反向 SSH 隧道外，若宿主机已运行 [03 号 EasyTier 服务舱](../../services/03-easytier-mesh-localsend/README.md)，也可直接在宿主机开启 `-n <VMware_NAT_CIDR>/24`（`proxy_networks`）子网代理免安装穿透内部 VM；也可横向对比 **FRP（TLS 双向认证）** 或 **Tailscale / Headscale 自建 DERP**。

---

## 5. 实施阶段计划

- [ ] **Phase 1：公网 VPS 底座硬化**（对应 `04-vps-foundation`）：关闭密码登录、配置 `ufw` 防火墙、建好无 Shell 的 `tunnel` 专用账号。
- [ ] **Phase 2：校园网宿主机自启动外拨**：通过 `schtasks` 注册开机/每分钟探测自启的反向隧道任务，验证断网拔线重连时间。
- [ ] **Phase 3：Agent 自动化对接**：配置标准的 `~/.ssh/config` `ProxyJump` 模板与只读/受限执行环境，使 Agent 可一键通过 SSH 检视日志、运行部署任务。
- [ ] **Phase 4：实战沉淀入舱**：将完整脱敏模板、验证脚本与踩坑档案沉淀为 `services/05-campus-ssh-relay/`。
