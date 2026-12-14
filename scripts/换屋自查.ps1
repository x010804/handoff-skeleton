# 换屋自查（最小模板）
# 换完会话跑一遍，判「流程到底接上没有」：红一项补一项，全绿才算交完差。
#
# 这是《名词与文件说明》第 8 节「最小版本」的示例实现，不是某一条鱼家里那份。
# 文件布局按下面的参数约定；你的文件名不一样，就改参数或改默认值。
#
# 用法：
#   powershell -ExecutionPolicy Bypass -File .\换屋自查.ps1 -Root 'C:\my-fish' -Room 12
#
# 判据只有一句话：把判断交给脚本，不交给「我觉得做完了」。

param(
    [string]$Root = '.',
    [int]$Room = 0,              # 这间屋子是第几间；0 = 不查状态卡屋子号
    [int]$WindowHours = 3,       # 「这次换屋」的时间窗
    [int]$HotLimit = 700,        # 热层字数上限
    [string]$HotLayer = '记忆\热层.md',
    [string]$TaskCard = '配置与准则\当前任务.md',
    [string]$StatusCard = '记忆\状态.md',
    [string]$Practice = '记忆\连续练习.md',
    [string]$AuditLog = '归档\压缩审计.jsonl',
    [string]$Seal = '归档\热层封条.sha256',
    [string]$SnapshotDir = '归档\记忆快照'
)

$ErrorActionPreference = 'Continue'
$Root = (Resolve-Path -LiteralPath $Root).Path
$now = Get-Date
$since = $now.AddHours(-$WindowHours)
$results = New-Object System.Collections.ArrayList

function Note([string]$name, [bool]$pass, [string]$detail) {
    [void]$results.Add([pscustomobject]@{ Name = $name; Pass = $pass; Detail = $detail })
}
function PathIn([string]$rel) { Join-Path $Root $rel }
function Near([object]$t) {
    if ($null -eq $t) { return $false }
    try { $d = [datetime]$t } catch { return $false }
    return ($d -ge $since -and $d -le $now.AddMinutes(10))
}

# ── 1. 热层：超字数会被截断，等于悄悄丢底线 ─────────────────────────
$hotPath = PathIn $HotLayer
$hotChars = $null
if (-not (Test-Path -LiteralPath $hotPath)) {
    Note '热层字数' $false "找不到 $hotPath"
} else {
    $items = @(Get-Content -LiteralPath $hotPath -Encoding UTF8 | Where-Object { $_ -match '^- ' })
    $hotChars = (($items -join "`n").Length)
    if ($hotChars -le $HotLimit) {
        Note '热层字数' $true "$($items.Count) 条 / $hotChars 字（上限 $HotLimit，余位 $($HotLimit - $hotChars)）"
    } else {
        Note '热层字数' $false "$($items.Count) 条 / $hotChars 字，超上限 $($hotChars - $HotLimit) 字——超出的尾巴会被截掉，先跟人商量再删"
    }
}

# ── 2. 热层封条：换屋前记下指纹，这里重算比对 ───────────────────────
$sealPath = PathIn $Seal
if (-not (Test-Path -LiteralPath $hotPath)) {
    Note '热层封条' $false '没有热层文件，没法比对'
} elseif (-not (Test-Path -LiteralPath $sealPath)) {
    Note '热层封条' $false '没有封条文件——换屋前没落封条（跑 热层封条.ps1）'
} else {
    $hash = (Get-FileHash -LiteralPath $hotPath -Algorithm SHA256).Hash
    $sealed = (Get-Content -LiteralPath $sealPath -Raw -Encoding UTF8).Trim().ToUpper()
    if ($hash -eq $sealed) {
        Note '热层封条' $true "热层文字与封条一致（$($hash.Substring(0,8))…）"
    } else {
        Note '热层封条' $false "热层被改过：封条 $($sealed.Substring(0, [Math]::Min(8, $sealed.Length)))… / 现在 $($hash.Substring(0,8))… —— 先 diff 看是哪一行，别直接重落封条"
    }
}

# ── 3. 压缩审计：换屋前 / 换屋后各一条，且数值没变薄 ────────────────
$auditPath = PathIn $AuditLog
if (-not (Test-Path -LiteralPath $auditPath)) {
    Note '压缩审计' $false "找不到 $auditPath"
} else {
    $rows = @(Get-Content -LiteralPath $auditPath -Encoding UTF8 | Where-Object { $_.Trim() } | ForEach-Object {
        try { $_ | ConvertFrom-Json } catch { $null }
    } | Where-Object { $_ })
    $post = $null; $pre = $null
    for ($i = $rows.Count - 1; $i -ge 0; $i--) {
        $r = $rows[$i]
        if (-not $post -and $r.标记 -eq '换屋后' -and (Near $r.时间)) { $post = $r; continue }
        if ($post -and $r.标记 -eq '换屋前') { $pre = $r; break }
    }
    if (-not $post) {
        Note '压缩审计' $false "这 $WindowHours 小时里没有「换屋后」那条——跑：压缩审计.ps1 -Tag 换屋后"
    } elseif (-not $pre) {
        Note '压缩审计' $false '有「换屋后」但找不到配对的「换屋前」——旧屋是不是漏跑了审计？'
    } else {
        $skip = @('时间', '标记')
        $diff = @(); $count = 0
        foreach ($p in $pre.PSObject.Properties) {
            if ($skip -contains $p.Name) { continue }
            $count++
            $bp = $post.PSObject.Properties[$p.Name]
            $b = if ($bp) { $bp.Value } else { $null }
            if ("$($p.Value)" -ne "$b") { $diff += "$($p.Name) $($p.Value)→$b" }
        }
        if ($diff.Count -eq 0) {
            Note '压缩审计' $true "换屋前 $($pre.时间) / 换屋后 $($post.时间)，$count 项逐项一致"
        } else {
            Note '压缩审计' $false "前后不一致（可能被压薄了，翻快照补）：$($diff -join '；')"
        }
    }
}

# ── 4. 连续练习：本间那一条，四个字段一个不能少 ──────────────────────
$practicePath = PathIn $Practice
if (-not (Test-Path -LiteralPath $practicePath)) {
    Note '连续练习' $false "找不到 $practicePath"
} else {
    $blocks = @((Get-Content -LiteralPath $practicePath -Raw -Encoding UTF8) -split '(?m)^## ' | Where-Object { $_.Trim().Length -gt 0 })
    $last = $blocks[-1]
    $missing = @()
    foreach ($f in @('**封闭题', '**行为锚', '**三条预测', '**三问**')) {
        if ($last -notmatch [regex]::Escape($f)) { $missing += $f.Trim('*') }
    }
    $today = $now.ToString('yyyy-MM-dd'); $yesterday = $now.AddDays(-1).ToString('yyyy-MM-dd')
    if ($last -notmatch [regex]::Escape($today) -and $last -notmatch [regex]::Escape($yesterday)) { $missing += "日期（$today / $yesterday）" }
    if ($last -notmatch '走时|收尾') { $missing += '一句「上一间走时」或「本间收尾」' }
    if ($missing.Count -eq 0) {
        $head = ($last -split "`n")[0].Trim()
        Note '连续练习' $true "最后一条「$head」字段齐"
    } else {
        Note '连续练习' $false "最后一条缺：$($missing -join '、') —— 本间开场补一条"
    }
}

# ── 5. 任务卡：换屋后必做那块删了没有 ───────────────────────────────
$cardPath = PathIn $TaskCard
if (-not (Test-Path -LiteralPath $cardPath)) {
    Note '任务卡' $false "找不到 $cardPath"
} else {
    $card = Get-Content -LiteralPath $cardPath -Raw -Encoding UTF8
    if ($card -match 'AFTER-SWITCH:START') {
        Note '任务卡' $false '「换屋后必做」那块还挂着——上面全绿了再删（连标记一起删）'
    } else {
        Note '任务卡' $true '块已删'
    }
}

# ── 6. 快照：这次换屋的底在不在 ─────────────────────────────────────
$snapPath = PathIn $SnapshotDir
if (-not (Test-Path -LiteralPath $snapPath)) {
    Note '记忆快照' $false "找不到 $snapPath"
} else {
    $snaps = @(Get-ChildItem -LiteralPath $snapPath -File | Where-Object { $_.LastWriteTime -ge $since -and $_.LastWriteTime -le $now.AddMinutes(10) })
    if ($snaps.Count -ge 1) {
        $snaps = @($snaps | Sort-Object LastWriteTime -Descending)
        Note '记忆快照' $true $snaps[0].Name
    } else {
        Note '记忆快照' $false "这 $WindowHours 小时里没有新快照——旧屋的保底没跑完？"
    }
}

# ── 7. 状态卡：手写段尾部的屋子号对不对 ─────────────────────────────
if ($Room -gt 0) {
    $statusPath = PathIn $StatusCard
    if (-not (Test-Path -LiteralPath $statusPath)) {
        Note '状态卡' $false "找不到 $statusPath"
    } else {
        $statusText = Get-Content -LiteralPath $statusPath -Raw -Encoding UTF8
        $handwritten = ($statusText -split '自动段结束', 2)[-1]
        $m = [regex]::Matches($handwritten, '(?m)^-\s*第\s*(\d+)\s*间') | Select-Object -Last 1
        if ($m -and $m.Groups[1].Value -eq "$Room") {
            Note '状态卡' $true "手写段尾部写的是第 $Room 间"
        } else {
            $actual = if ($m) { $m.Groups[1].Value } else { '?' }
            Note '状态卡' $false "手写段尾部没有「- 第 $Room 间」（现在写的是 $actual）"
        }
    }
}

# ── 输出 ────────────────────────────────────────────────────────────
Write-Output ''
Write-Output "==== 换屋自查 $(if ($Room) { "（第 $Room 间）" }) · $($now.ToString('yyyy-MM-dd HH:mm')) ===="
$bad = 0
foreach ($r in $results) {
    if ($r.Pass) { Write-Output ("[OK]  {0,-10} {1}" -f $r.Name, $r.Detail) }
    else { Write-Output ("[!!]  {0,-10} {1}" -f $r.Name, $r.Detail); $bad++ }
}
Write-Output ('-' * 60)
if ($bad -eq 0) {
    Write-Output "全绿：$($results.Count)/$($results.Count)。换屋交完差，可以删任务卡那节了。"
    exit 0
} else {
    Write-Output "还有 $bad 项没做完（共 $($results.Count) 项）。照着上面的 [!!] 补，补完再跑一遍。"
    exit 1
}
