# 压缩审计（最小模板）
# 数几个关键数字，压缩/换屋前后各跑一次；两次一样，才说明没被压薄。
#
# 用法：
#   powershell -ExecutionPolicy Bypass -File .\压缩审计.ps1 -Root 'C:\my-fish' -Tag 换屋前
#   （换完再跑一次 -Tag 换屋后）
#
# 输出一行 JSON，同时追加到 归档\压缩审计.jsonl。

param(
    [string]$Root = '.',
    [string]$Tag = '',
    [string]$HotLayer = '记忆\热层.md',
    [string]$Agents = 'AGENTS.md',
    [string]$List = '记忆\记忆清单.md',
    [string]$Out = '归档\压缩审计.jsonl'
)

$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path -LiteralPath $Root).Path

function Read-Utf8([string]$rel) {
    $p = Join-Path $Root $rel
    if (-not (Test-Path -LiteralPath $p)) {
        throw "找不到 $p —— 文件名不一样就改参数（-HotLayer / -Agents / -List）"
    }
    return @(Get-Content -LiteralPath $p -Encoding UTF8)
}

$hotLines  = Read-Utf8 $HotLayer
$agentLines = Read-Utf8 $Agents
$listLines = Read-Utf8 $List

$hotItems = @($hotLines | Where-Object { $_ -match '^- ' })
$obj = [ordered]@{
    '时间'         = Get-Date -Format 'yyyy-MM-dd HH:mm'
    '标记'         = $Tag
    '热层条数'     = $hotItems.Count
    '热层字数'     = (($hotItems -join "`n").Length)
    'AGENTS行数'   = $agentLines.Count
    'AGENTS字数'   = (($agentLines -join "`n").Length)
    '清单条目'     = @($listLines | Where-Object { $_ -match '^- ' }).Count
    '清单星标'     = @($listLines | Where-Object { $_ -match '★' }).Count
    '已被取代'     = @($listLines | Where-Object { $_ -match '已被.*取代|已被.*改过' }).Count
}

$line = ($obj | ConvertTo-Json -Compress)
$outPath = Join-Path $Root $Out
$outDir = Split-Path -Parent $outPath
if (-not (Test-Path -LiteralPath $outDir)) { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
[IO.File]::AppendAllText($outPath, $line + "`r`n", (New-Object System.Text.UTF8Encoding($false)))
Write-Output $line
