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
:root{--bg:#060a11;--card:rgba(13,24,38,.88);--ink:#eaf1f8;--mute:#7b95ad;--line:rgba(125,175,225,.16);--ok:#4ade80;--warn:#ffd166;--bad:#ff6b81;--cyan:#38bdf8;--blue:#7fb8ff;--gold:#ffd166;--violet:#c4b5fd}
*{box-sizing:border-box}
body{margin:0;color:var(--ink);font:14px/1.55 "Microsoft YaHei","Noto Sans SC","PingFang SC",system-ui,sans-serif;background-color:var(--bg);background-image:radial-gradient(900px 620px at 84% -6%,rgba(44,125,180,.22),transparent 62%),radial-gradient(760px 560px at 4% 104%,rgba(255,200,90,.07),transparent 62%),linear-gradient(rgba(255,255,255,.02) 1px,transparent 1px),linear-gradient(90deg,rgba(255,255,255,.02) 1px,transparent 1px);background-size:auto,auto,64px 64px,64px 64px;background-attachment:fixed}
.wrap{max-width:1180px;margin:0 auto;padding:16px 22px}
header{border-left:4px solid var(--cyan);padding-left:14px;box-shadow:-4px 0 20px rgba(56,189,248,.28)}
header h1{margin:0;font-size:20px;letter-spacing:1px;color:#f5f9ff;text-shadow:0 0 26px rgba(100,190,255,.18)}
.sub{color:var(--mute);font-size:12px;margin-top:4px}
.demo{display:inline-block;font-size:11px;font-weight:700;color:var(--gold);background:rgba(255,209,102,.1);border:1px solid rgba(255,209,102,.35);border-radius:999px;padding:1px 8px;margin-left:8px;vertical-align:2px;letter-spacing:.5px}
.sum{margin-top:10px;display:flex;gap:8px}
.layout{display:grid;grid-template-columns:1.15fr 1fr;gap:14px;margin-top:14px}
.card{background:linear-gradient(180deg,rgba(16,28,44,.92),rgba(10,18,30,.94));border:1px solid var(--line);border-radius:12px;padding:10px 14px;box-shadow:0 12px 32px rgba(0,0,0,.36),inset 0 1px 0 rgba(255,255,255,.03)}
.card h2{margin:0 0 8px;font-size:14px;color:#f5f9ff;letter-spacing:.5px}
.card h2::before{content:"";display:inline-block;width:4px;height:12px;background:var(--cyan);border-radius:2px;margin-right:8px;vertical-align:-1px;box-shadow:0 0 10px rgba(56,189,248,.5)}
.card h2 small{color:var(--mute);font-weight:400;margin-left:6px;letter-spacing:0}
.row{display:flex;align-items:center;gap:8px;padding:3px 0;border-bottom:1px dashed rgba(125,175,225,.13)}
.row:last-child{border-bottom:none}
.row .nm{flex:1;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.row .meta{color:var(--mute);font-size:12px;white-space:nowrap}
.bg{font-size:11px;padding:1px 7px;border-radius:999px;font-weight:600;white-space:nowrap;border:1px solid transparent}
.bg.use{background:rgba(56,189,248,.12);color:#9edcff;border-color:rgba(56,189,248,.32)}
.bg.off{background:rgba(155,170,190,.08);color:#8fa3b8;border-color:rgba(155,170,190,.18)}
.bg.arc{background:rgba(196,181,253,.1);color:var(--violet);border-color:rgba(196,181,253,.28)}
.grp{margin:9px 0 2px;font-size:12px;color:#8aa6c0}
.treewrap{max-height:none;overflow:visible;padding-right:4px}
.col{display:flex;flex-direction:column;gap:14px}
.bottom{grid-column:1/-1}
.lights{display:grid;grid-template-columns:repeat(auto-fit,minmax(250px,1fr));gap:8px}
.light{display:flex;align-items:center;gap:8px;padding:6px 10px;border:1px solid var(--line);border-radius:9px;background:rgba(255,255,255,.025)}
.dot{width:8px;height:8px;border-radius:50%;flex:0 0 auto;box-shadow:0 0 10px currentColor}
.dot.ok{background:var(--ok);color:var(--ok)}.dot.warn{background:var(--warn);color:var(--warn)}.dot.bad{background:var(--bad);color:var(--bad)}
.light .k{font-weight:600;min-width:64px;color:#f5f9ff}
.light .v{color:var(--mute);font-size:12px}
ul.now{margin:2px 0 0;padding-left:16px}ul.now li{margin:2px 0}ul.now li::marker{color:var(--cyan)}
footer{color:#6f8599;font-size:12px;margin-top:14px;border-top:1px solid rgba(125,175,225,.1);padding-top:9px}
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
