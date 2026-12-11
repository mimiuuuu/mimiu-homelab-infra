# relay-watchdog.ps1
# 端口探活 → 挂了就拉起来。适合用计划任务每 10 分钟跑一次（作为 WinSW 之外的兜底守护）。
#
# 注册示例（管理员 PowerShell）：
#   schtasks /create /tn rustdesk-watchdog /sc minute /mo 10 ^
#     /tr "powershell -NoProfile -ExecutionPolicy Bypass -File <DEPLOY_ROOT>\scripts\relay-watchdog.ps1 -Root <DEPLOY_ROOT> -Domain rustdesk.example.com -LanIp 192.0.2.10" ^
#     /ru SYSTEM /rl HIGHEST /f

param(
    [string]$Root = '<DEPLOY_ROOT>',
    [string]$Domain = 'rustdesk.example.com',
    [string]$LanIp = '<LAN_IP>'
)

$ErrorActionPreference = 'SilentlyContinue'

$Bin  = Join-Path $Root 'rd\x86_64'
$Data = Join-Path $Root 'rd\data'
$Log  = Join-Path $Root 'logs\watchdog.log'

# 中继地址：公网域名给外部设备，局域网地址给本机（规避 NAT 回环）
$RelayList = "${Domain}:21117,${LanIp}:21117"

function Write-Log($msg) {
    $ts = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    if (-not (Test-Path (Split-Path $Log))) {
        New-Item -ItemType Directory -Path (Split-Path $Log) -Force | Out-Null
    }
    Add-Content -Path $Log -Value "$ts $msg" -Encoding utf8
}

function Test-Port([int]$Port) {
    $hit = netstat -ano | Select-String ":$Port\s+.*LISTENING"
    return [bool]$hit
}

# hbbs：ID 服务，监听 21116
if (-not (Test-Port 21116)) {
    $env:DB_URL = Join-Path $Data 'db_v2.sqlite3'
    Start-Process -FilePath (Join-Path $Bin 'hbbs.exe') `
        -ArgumentList '-r', $RelayList, '-c', $Data, '-k', '_' `
        -WorkingDirectory $Bin -WindowStyle Hidden
    Write-Log 'hbbs restarted'
}

# hbbr：中继服务，监听 21117
if (-not (Test-Port 21117)) {
    Start-Process -FilePath (Join-Path $Bin 'hbbr.exe') `
        -ArgumentList '-k', '_' `
        -WorkingDirectory $Bin -WindowStyle Hidden
    Write-Log 'hbbr restarted'
}
