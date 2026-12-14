# 热层封条（最小模板）
# 换屋前给「每轮必带的短规则」算一个 SHA-256 写进封条文件；
# 换屋后由 换屋自查.ps1 重算比对——改动会留痕。
#
# 用法：
#   powershell -ExecutionPolicy Bypass -File .\热层封条.ps1 -Root 'C:\my-fish'            # 落封条
#   powershell -ExecutionPolicy Bypass -File .\热层封条.ps1 -Root 'C:\my-fish' -Check     # 只比对

param(
    [string]$Root = '.',
    [string]$HotLayer = '记忆\热层.md',
    [string]$Seal = '归档\热层封条.sha256',
    [switch]$Check
)

$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path -LiteralPath $Root).Path
$hotPath = Join-Path $Root $HotLayer
$sealPath = Join-Path $Root $Seal
if (-not (Test-Path -LiteralPath $hotPath)) { throw "找不到 $hotPath" }

$now = (Get-FileHash -LiteralPath $hotPath -Algorithm SHA256).Hash

if ($Check) {
    if (-not (Test-Path -LiteralPath $sealPath)) {
        Write-Output '红: 没有封条'
        exit 1
    }
    $old = (Get-Content -LiteralPath $sealPath -Raw -Encoding UTF8).Trim().ToUpper()
    if ($now -eq $old) {
        Write-Output "绿: 热层跟封条一致（$($now.Substring(0,8))…）"
        exit 0
    } else {
        Write-Output "红: 热层被改过（封条 $($old.Substring(0, [Math]::Min(8, $old.Length)))… / 现在 $($now.Substring(0,8))…）"
        exit 1
    }
}

$dir = Split-Path -Parent $sealPath
if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
Set-Content -LiteralPath $sealPath -Value $now -NoNewline -Encoding ascii
Write-Output "封条落盘: $now"
