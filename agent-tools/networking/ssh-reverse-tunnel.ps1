# ssh-reverse-tunnel.ps1
# 由「内网被控端 / 校园网宿主机」主动外拨，把本地端口安全挂到公网中继机上。
# 适用于：目标位于校园网或多层 NAT 之后，没有公网 IP，无法配置路由器端口映射。
#
# 推荐用法（配合公网中继 ProxyJump，默认仅绑定中继机 127.0.0.1）：
#   .\ssh-reverse-tunnel.ps1 -RelayHost jump.example.com -RelayUser tunnel -RelayPort 2222
#
# 注意：仅当公网中继已启用严格防火墙白名单且确需直连映射端口时，才显式传入 -BindAddress '0.0.0.0'。
# 常驻建议：用 schtasks 注册成开机自启任务，依靠下方循环实现断线自动重连。

param(
    [Parameter(Mandatory = $true)][string]$RelayHost,      # 公网中继机域名或 IP
    [string]$RelayUser = 'tunnel',                          # 中继机上的低权限隧道专用账号
    [string]$BindAddress = '127.0.0.1',                     # 默认仅绑回环，配合 ProxyJump 更安全
    [int]$RelayPort = 2222,                                 # 在中继机上暴露的转发端口
    [string]$KeyPath = "$env:USERPROFILE\.ssh\id_ed25519",  # 免密登录用的 Ed25519 私钥
    [int]$SshPort = 22,                                     # 中继机 sshd 端口
    [string]$TargetHost = '127.0.0.1',                      # 内网目标地址（默认本机，也可填宿主机内 VM 局域网 IP）
    [int]$LocalPort = 22,                                   # 目标要被转发的端口
    [int]$RetrySeconds = 10
)

$ErrorActionPreference = 'Continue'
$ssh = 'C:\Windows\System32\OpenSSH\ssh.exe'

Write-Host "reverse tunnel: ${RelayHost} (${BindAddress}:${RelayPort}) -> ${TargetHost}:${LocalPort}"

while ($true) {
    # -N 不执行远端命令；ExitOnForwardFailure 保证端口被占或转发失败时立刻退出触发重试
    & $ssh -N `
        -R "${BindAddress}:${RelayPort}:${TargetHost}:${LocalPort}" `
        -i $KeyPath `
        -p $SshPort `
        -o StrictHostKeyChecking=accept-new `
        -o ExitOnForwardFailure=yes `
        -o ServerAliveInterval=30 `
        -o ServerAliveCountMax=3 `
        "${RelayUser}@${RelayHost}"

    Write-Host "$(Get-Date -Format 'HH:mm:ss') tunnel exited, retry in ${RetrySeconds}s"
    Start-Sleep -Seconds $RetrySeconds
}
