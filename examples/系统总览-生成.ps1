# 系统总览-生成.ps1（最小模板）
# 把一份 JSON 数据套进「系统总览」这一页的固定版式，输出单文件 HTML。
# 仓库里那页 系统总览示例.html 就是拿这个脚本 + 系统总览-示例数据.json 生的，
# 数据全是假的。想用的话，照示例数据.json 的格式填自己家的数据。
#
# 用法：
#   powershell -ExecutionPolicy Bypass -File .\系统总览-生成.ps1
#   powershell -ExecutionPolicy Bypass -File .\系统总览-生成.ps1 -Data .\我的数据.json -Out .\我的总览.html
#
# 字段（都可留空/多给）：
#   title / badge / subtitle / summary[] / tree[] / schedules[] / now{time,items[]} / lights[] / footer
#   tree 里一项 {group} 是分组标题，否则 {name, meta, status, statusText}；status 取 use / arc / off
#   lights 里 status 取 ok / warn / bad

param(
    [string]$Data = (Join-Path $PSScriptRoot '系统总览-示例数据.json'),
    [string]$Out = (Join-Path $PSScriptRoot '系统总览示例.html')
)

$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Data)) { throw "找不到数据文件：$Data" }
$d = Get-Content -LiteralPath $Data -Raw -Encoding UTF8 | ConvertFrom-Json

function Enc([object]$s) { return [System.Net.WebUtility]::HtmlEncode([string]$s) }

$summary = ''
foreach ($x in @($d.summary)) {
    $summary += '<b class="bg ' + (Enc $x.kind) + '">' + (Enc $x.text) + '</b>'
}

$tree = ''
foreach ($x in @($d.tree)) {
    if ($x.group) {
        $tree += '<div class="grp">' + (Enc $x.group) + '</div>' + "`n"
    } else {
        $tree += '<div class="row"><span class="nm">' + (Enc $x.name) + '</span><span class="meta">' + (Enc $x.meta) + '</span><b class="bg ' + (Enc $x.status) + '">' + (Enc $x.statusText) + '</b></div>' + "`n"
    }
}

$schedules = ''
foreach ($x in @($d.schedules)) {
    $schedules += '<div class="row"><span class="nm">' + (Enc $x.name) + '</span><span class="meta">' + (Enc $x.meta) + '</span><b class="bg ' + (Enc $x.status) + '">' + (Enc $x.statusText) + '</b></div>' + "`n"
}

$nowItems = ''
foreach ($x in @($d.now.items)) {
    $nowItems += '<li>' + (Enc $x) + '</li>'
}

$lights = ''
foreach ($x in @($d.lights)) {
    $lights += '<div class="light"><i class="dot ' + (Enc $x.status) + '"></i><span class="k">' + (Enc $x.name) + '</span><span class="v">' + (Enc $x.value) + '</span></div>'
}

$badge = if ($d.badge) { '<span class="demo">' + (Enc $d.badge) + '</span>' } else { '' }

$tpl = @'
<!DOCTYPE html>
<html lang="zh-CN"><head><meta charset="utf-8"><title>{{TITLE}}</title>
<style>
:root{--bg:#f4f6f8;--card:#fff;--ink:#1f2937;--mute:#6b7280;--line:#e5e7eb;--ok:#16a34a;--warn:#d97706;--bad:#dc2626}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--ink);font:14px/1.55 "Microsoft YaHei","PingFang SC",system-ui,sans-serif}
.wrap{max-width:1180px;margin:0 auto;padding:16px 22px}
header h1{margin:0;font-size:20px;letter-spacing:.5px}
.sub{color:var(--mute);font-size:12px;margin-top:4px}
.demo{display:inline-block;font-size:11px;font-weight:700;color:#92400e;background:#fef3c7;border:1px solid #fde68a;border-radius:999px;padding:1px 8px;margin-left:8px;vertical-align:2px}
.sum{margin-top:10px;display:flex;gap:8px}
.layout{display:grid;grid-template-columns:1.15fr 1fr;gap:14px;margin-top:14px}
.card{background:var(--card);border:1px solid var(--line);border-radius:10px;padding:10px 14px;box-shadow:0 1px 2px rgba(0,0,0,.03)}
.card h2{margin:0 0 8px;font-size:14px}
.card h2 small{color:var(--mute);font-weight:400;margin-left:6px}
.row{display:flex;align-items:center;gap:8px;padding:3px 0;border-bottom:1px dashed #f0f1f3}
.row .nm{flex:1;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.row .meta{color:var(--mute);font-size:12px;white-space:nowrap}
.bg{font-size:11px;padding:1px 6px;border-radius:999px;font-weight:600;white-space:nowrap}
.bg.use{background:#dcfce7;color:#166534}.bg.off{background:#f1f2f4;color:#6b7280}.bg.arc{background:#dbeafe;color:#1e40af}
.grp{margin:8px 0 2px;font-size:12px;color:var(--mute)}
.treewrap{max-height:none;overflow:visible;padding-right:4px}
.col{display:flex;flex-direction:column;gap:14px}
.bottom{grid-column:1/-1}
.lights{display:grid;grid-template-columns:repeat(auto-fit,minmax(250px,1fr));gap:8px}
.light{display:flex;align-items:center;gap:8px;padding:6px 8px;border:1px solid var(--line);border-radius:8px}
.dot{width:9px;height:9px;border-radius:50%;flex:0 0 auto}
.dot.ok{background:var(--ok)}.dot.warn{background:var(--warn)}.dot.bad{background:var(--bad)}
.light .k{font-weight:600;min-width:64px}
.light .v{color:var(--mute);font-size:12px}
ul.now{margin:2px 0 0;padding-left:16px}ul.now li{margin:2px 0}
footer{color:var(--mute);font-size:12px;margin-top:14px}
</style></head><body><div class="wrap">
<header>
  <h1>{{TITLE}}{{BADGE}}</h1>
  <div class="sub">{{SUBTITLE}}</div>
  <div class="sum">{{SUMMARY}}</div>
</header>
<main class="layout">
  <section class="card"><h2>盘子<small>根目录 + 记忆</small></h2>
  <div class="treewrap">
{{TREE}}
  </div>
  </section>
  <div class="col">
    <section class="card"><h2>排期<small>本会话</small></h2>
{{SCHEDULES}}
    </section>
    <section class="card"><h2>此刻<small>状态卡手写段</small></h2>
<div class="grp">（手写 {{NOWTIME}}）</div><ul class="now">{{NOW}}</ul>
    </section>
  </div>
  <section class="card bottom"><h2>记忆健康</h2>
<div class="lights">{{LIGHTS}}</div>
  </section>
</main>
<footer>{{FOOTER}}</footer>
</div></body></html>
'@

$html = $tpl.Replace('{{TITLE}}', (Enc $d.title)).Replace('{{BADGE}}', $badge).Replace('{{SUBTITLE}}', (Enc $d.subtitle)).Replace('{{SUMMARY}}', $summary).Replace('{{TREE}}', $tree).Replace('{{SCHEDULES}}', $schedules).Replace('{{NOWTIME}}', (Enc $d.now.time)).Replace('{{NOW}}', $nowItems).Replace('{{LIGHTS}}', $lights).Replace('{{FOOTER}}', (Enc $d.footer))

$outPath = [System.IO.Path]::GetFullPath($Out)
[IO.File]::WriteAllText($outPath, $html, (New-Object System.Text.UTF8Encoding($false)))
Write-Output "已生成 $outPath（$($html.Length) 字符）"
