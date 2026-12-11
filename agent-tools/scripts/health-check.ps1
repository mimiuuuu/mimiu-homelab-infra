# health-check.ps1
# 一次性体检：服务状态 / 端口监听 / 中继 key 一致性 / DNS 解析 / 公网可达性
# 用法：powershell -File health-check.ps1 -Root "D:\homelab\rustdesk" -Domain "rustdesk.example.com"

param(
    [string]$Root = '<DEPLOY_ROOT>',
    [string]$Domain = 'rustdesk.example.com'
)

$results = @()
function Add-Check($name, $ok, $detail) {
    $script:results += [pscustomobject]@{
        检查项 = $name
        结果   = $(if ($ok) { 'OK' } else { 'FAIL' })
        详情   = $detail
    }
}

# 1. 服务状态
foreach ($svc in 'hbbs', 'hbbr', 'ddns-go') {
    $s = Get-Service $svc -ErrorAction SilentlyContinue
    if ($s) {
        Add-Check "服务 $svc" ($s.Status -eq 'Running') $s.Status
    } else {
        Add-Check "服务 $svc" $false '未安装'
    }
}

# 2. 端口监听（包含 ddns-go 本地 Web 管理口 9876）
foreach ($p in 21115, 21116, 21117, 9876) {
    $hit = netstat -ano | Select-String ":$p\s+.*LISTENING"
    Add-Check "端口 $p" ([bool]$hit) $(if ($hit) { 'LISTENING' } else { '未监听' })
}

# 3. 中继密钥一致性（三个位置必须全部存在且 SHA256 字节一致）
$keys = @(
    (Join-Path $Root 'rd\x86_64\id_ed25519.pub'),
    (Join-Path $Root 'services\hbbs\id_ed25519.pub'),
    (Join-Path $Root 'services\hbbr\id_ed25519.pub')
)
$hashes = $keys | ForEach-Object {
    if (Test-Path $_) { (Get-FileHash $_ -Algorithm SHA256).Hash } else { 'MISSING' }
}
$allPresent = -not ($hashes -contains 'MISSING')
$allEqual = $allPresent -and ((($hashes | Select-Object -Unique).Count) -eq 1)
$shortHashes = ($hashes | ForEach-Object {
    if ($_.Length -gt 12) { $_.Substring(0, 12) } else { $_ }
}) -join ' / '
Add-Check '中继密钥一致' $allEqual $shortHashes

# 4. DNS 解析
try {
    $ip = [System.Net.Dns]::GetHostAddresses($Domain) |
          Where-Object { $_.AddressFamily -eq 'InterNetwork' } |
          Select-Object -First 1 -ExpandProperty IPAddressToString
    Add-Check 'DNS 解析' ([bool]$ip) $(if ($ip) { $ip } else { '未解析到 IPv4' })
} catch {
    Add-Check 'DNS 解析' $false $_.Exception.Message
}

# 5. 公网端口可达性（从外部视角，需要能访问外网）
foreach ($p in 21116, 21117) {
    $t = Test-NetConnection -ComputerName $Domain -Port $p -InformationLevel Quiet -WarningAction SilentlyContinue
    Add-Check "外网可达 $p" $t $(if ($t) { 'OPEN' } else { 'BLOCKED/未映射' })
}

$results | Format-Table -AutoSize
