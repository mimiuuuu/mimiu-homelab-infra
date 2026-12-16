# issue-cert.ps1
# 使用 lego v5 + 阿里云 DNS-01 签发或续签通配符证书（无需开放 80/443 入站端口）
# 说明：lego v5 已取消独立 renew 子命令，统一使用 `lego run ... --renew-days <N>` 管理签发与续签，且 flag 均放在 run 之后
# 前置：复用 ddns-go 配置中的阿里云 AccessKey，避免在磁盘另存一份明文 AK/SK
#
# 首次签发 / 自动检查续签：
#   .\issue-cert.ps1 -LegoPath <DEPLOY_ROOT>\caddy\lego.exe -OutDir <DEPLOY_ROOT>\caddy -Domain example.com -Email admin@example.com
# 自定义提前续签窗口（默认 30 天）：
#   .\issue-cert.ps1 -LegoPath <DEPLOY_ROOT>\caddy\lego.exe -OutDir <DEPLOY_ROOT>\caddy -Domain example.com -RenewDays 30

param(
    [Parameter(Mandatory = $true)][string]$LegoPath,
    [Parameter(Mandatory = $true)][string]$OutDir,
    [Parameter(Mandatory = $true)][string]$Domain,
    [int]$RenewDays = 30,
    [string]$Email = "admin@$Domain",
    [string]$DdnsConfig = "$env:USERPROFILE\.ddns_go_config.yaml"
)

$ErrorActionPreference = 'Stop'

if (-not (Test-Path -LiteralPath $LegoPath -PathType Leaf)) {
    throw "未找到 lego 可执行文件：$LegoPath"
}
if (-not (Test-Path -LiteralPath $DdnsConfig -PathType Leaf)) {
    throw "未找到 ddns-go 配置文件：$DdnsConfig"
}

$txt = [IO.File]::ReadAllText($DdnsConfig, [Text.Encoding]::UTF8)
# 剥离 YAML 值可能带有的单双引号，避免带引号凭据触发鉴权失败
$ak = ([regex]::Match($txt, '(?m)^\s+id:\s*([^\r\n#]+)')).Groups[1].Value.Trim().Trim('"', "'")
$sk = ([regex]::Match($txt, '(?m)^\s+secret:\s*([^\r\n#]+)')).Groups[1].Value.Trim().Trim('"', "'")
if (-not $ak -or -not $sk) {
    throw "未能从 $DdnsConfig 提取阿里云 AccessKey（id / secret）"
}

$env:ALICLOUD_ACCESS_KEY = $ak
$env:ALICLOUD_SECRET_KEY = $sk
$env:ALICLOUD_REGION_ID = 'cn-hangzhou'

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
Push-Location $OutDir
try {
    # lego v5 规范：所有参数放在 `run` 子命令之后，--renew-days 同时覆盖首次签发与到期前续签
    $legoOutput = & $LegoPath run `
        --accept-tos `
        --email $Email `
        --dns alidns `
        --pem `
        --domains "*.$Domain" `
        --domains $Domain `
        --renew-days $RenewDays 2>&1

    $legoOutput | Select-Object -Last 25
    if ($LASTEXITCODE -ne 0) {
        throw "lego run 执行失败（退出码：$LASTEXITCODE）"
    }
} finally {
    Pop-Location
    # 立即清理当前会话里的明文临时凭据
    Remove-Item Env:\ALICLOUD_ACCESS_KEY -ErrorAction SilentlyContinue
    Remove-Item Env:\ALICLOUD_SECRET_KEY -ErrorAction SilentlyContinue
    Remove-Item Env:\ALICLOUD_REGION_ID -ErrorAction SilentlyContinue
}

Write-Host "certificates:"
Get-ChildItem "$OutDir\.lego\certificates" -File -ErrorAction SilentlyContinue |
    Select-Object Name, Length
