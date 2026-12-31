"""Build the offline Vesper lighting comparison. Images stay in their capture folders."""
from pathlib import Path


OUT = Path(__file__).resolve().parents[2] / "qa/evidence/lighting"
ZONES = ("Glass Market", "Kiln Harbour", "Zenith", "Afterglow", "Rain Gardens", "Old Brass")
ANGLES = {"shop": "店面", "walk": "街口", "rise": "仰视", "vista": "俯瞰", "detail": "近窗"}
WINDOWS = {"glass": "斜视", "frontal": "正视", "grazing": "掠角", "polar": "办公层"}


def buttons(items):
    return "".join(f'<button data-key="{k}">{name}</button>' for k, name in items)


PAGE = """<!doctype html>
<html lang="zh-CN"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>维斯珀 · 霓虹街景与落地窗 | REDSHIFT</title>
<style>
:root{color-scheme:dark;--paper:#edece6;--muted:#a6b0ba;--line:#313b44;--gold:#e7bd82;--sea:#9bdacf}
*{box-sizing:border-box}
[hidden]{display:none!important}
body{margin:0 auto;background:#0d1115;color:var(--paper);font:15px/1.55 "Microsoft YaHei UI",system-ui,sans-serif;
     width:min(94%,1760px);padding-bottom:40px}
header,nav,.row,.switches,.caption,.head,footer{display:flex;align-items:center;gap:12px;flex-wrap:wrap}
header,.head,.caption,footer{justify-content:space-between}
header{padding:17px 0;border-bottom:1px solid var(--line);color:var(--muted);font-size:13px}
header strong{font:700 16px Consolas,monospace;letter-spacing:.16em;color:var(--paper)}
a{color:var(--sea);text-decoration:none}a:hover{text-decoration:underline}
header nav{gap:24px}header a{color:var(--muted)}
.head{padding:22px 0 18px}h1,h2,p{margin:0}h1{font-size:clamp(24px,2.4vw,38px);font-weight:600;letter-spacing:.04em}
h2{font-size:clamp(18px,1.6vw,26px);font-weight:500}
p{color:var(--muted);font-size:14px}
.video{display:inline-block;color:#151a1e;background:var(--gold);font-weight:600;padding:10px 16px;border-radius:5px}
.video:hover{background:#ffdcaa;text-decoration:none}
.row{gap:10px 24px;border-block:1px solid var(--line);padding:13px 0;justify-content:space-between}
#sections{gap:16px;flex-wrap:nowrap;margin-bottom:-1px}
#sections button{background:transparent;border:0;border-bottom:2px solid transparent;border-radius:0;padding:9px 3px}
#sections button[aria-pressed=true]{border-color:var(--gold);color:var(--gold)}
#sections button:hover{border-color:var(--sea)}
.switches{gap:5px}
button{font:inherit;font-size:14px;padding:7px 11px;border:1px solid transparent;border-radius:4px;
       background:#1b2229;color:#c8d1d7;cursor:pointer}
button[aria-pressed=true]{background:#213937;border-color:#548e84;color:#c0f3e9}
button:not(:disabled):hover{border-color:var(--sea)}
button:disabled{opacity:.42;cursor:default}
:focus-visible{outline:2px solid var(--gold);outline-offset:3px}
.caption{margin:20px 0 13px}.caption h2 span{color:var(--muted);padding-left:10px;font-size:15px}
#controls{gap:15px}
#stage{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}
figure{margin:0;min-width:0}
figcaption{display:flex;align-items:center;gap:10px;font-size:14px;margin-bottom:7px}
figcaption span{color:var(--muted);font:13px Consolas,monospace}figcaption a{margin-left:auto;font-size:13px}
#rightLabel{color:var(--sea)}
img,video{display:block;width:100%;height:auto;aspect-ratio:16/9;background:#080b0d;object-fit:contain}
#stage:not(.over) img{border:1px solid #2c363e}
#handle{display:none}
#stage.over{--cut:50%;display:block;max-width:1280px;position:relative;margin:auto;aspect-ratio:16/9;overflow:hidden}
.over figure{position:absolute;inset:0}.over figure:first-child{z-index:1;clip-path:inset(0 calc(100% - var(--cut)) 0 0)}
.over figcaption{position:absolute;z-index:2;left:9px;top:9px;background:#0c1219db;padding:6px 10px;border-radius:3px}
.over figure+figure figcaption{left:auto;right:9px}.over figcaption a,.over figcaption span{display:none}
.over #handle{display:block;position:absolute;inset:0;z-index:3}
#handle input{position:absolute;inset:0;margin:0;width:100%;height:100%;opacity:0;cursor:ew-resize}
#handle::before,#handle::after{position:absolute;content:"";height:100%;width:2px;left:var(--cut);
    transform:translateX(-50%);background:#efebe2;box-shadow:0 0 6px #0009}
#handle::after{content:"↔";text-align:center;line-height:36px;width:36px;height:36px;top:50%;border-radius:50%;
    color:#141a20;font-size:22px;transform:translate(-50%,-50%);pointer-events:none}
#handle:focus-within{outline:3px solid var(--gold);outline-offset:-3px}
.status{margin:13px 0 24px}
#archive{color:var(--muted);font-size:14px}
#film{border-top:1px solid var(--line);padding-top:23px;display:grid;grid-template-columns:minmax(0,5fr) 2fr;gap:5vw}
#film p{margin:10px 0 18px;line-height:1.8}footer{margin-top:26px;padding-top:20px;border-top:1px solid var(--line);font-size:14px}
@media(max-width:850px){
body{width:92%}header nav{gap:10px}.head{padding:18px 0}#film,#stage{grid-template-columns:minmax(0,1fr);gap:16px}
#zones{display:grid;width:100%;grid-template-columns:repeat(3,minmax(0,1fr))}
#sections{gap:10px}#sections button{padding:9px 0}
button{padding:8px;font-size:13px}#zones button{padding:9px 0;font-size:12px}.caption{margin-top:14px}
.caption h2{width:100%}#controls{gap:7px 15px}.status{font-size:13px}
}
</style></head><body>
<header id="top"><strong>REDSHIFT</strong><nav><a href="air.html" style="color:var(--sea)">高空幕墙与全息投影 ↗</a>
<a href="../sweep/index.html">全地图巡检 ↗</a>
<a href="../eg/index.html">E、G 实机记录 ↗</a></nav></header>
<main>
<div class="head"><div><h1>维斯珀 · 霓虹街景与落地窗</h1><p>六个街区，34 组同机位对照，另有 12 张路口与沿街新景</p></div>
<a class="video" href="#film">▶　观看 24 秒实录</a></div>
<nav id="sections" aria-label="实机内容">
<button data-key="street">六区街景</button><button data-key="glass">落地窗</button><button data-key="extra">新版路口与沿街</button></nav>
<div class="row">
<nav id="zones" class="switches" aria-label="街区">__ZONES__</nav>
<nav id="angles" class="switches" aria-label="街景机位">__ANGLES__</nav>
<nav id="windows" class="switches" aria-label="落地窗机位" hidden>__WINDOWS__</nav></div>
<section aria-label="实机画面对比">
<div class="caption">
<h2 aria-live="polite"><b id="place"></b><span id="angle"></span></h2>
<div class="switches" id="controls">
<div class="switches" id="refs" role="group" aria-label="参考版本">
<button data-key="after">上轮强内透</button><button data-key="plain">去灯带初版</button><button data-key="before">灯带旧版</button></div>
<div class="switches" id="modes" role="group" aria-label="对比方式">
<button data-key="pair">并排</button><button data-key="over">滑动对比</button></div></div></div>
<div id="stage">
<figure><figcaption><span>01</span><b id="leftLabel"></b><a id="leftLink" target="_blank" rel="noopener">查看原图 ↗</a></figcaption>
<img id="left" alt=""></figure>
<figure><figcaption><span>02</span><b id="rightLabel"></b><a id="rightLink" target="_blank" rel="noopener">查看原图 ↗</a></figcaption>
<img id="right" alt=""></figure>
<div id="handle"><input id="cut" type="range" aria-label="参考图占比" value="50" min="0" max="100"></div></div>
<p class="status" id="status" aria-live="polite"></p>
</section>
<section id="film">
<video id="playback" controls muted playsinline preload="none" poster="crossing/cross3.jpg" src="crossing.mp4"></video>
<div><h2>新版实录 · 静止与横移</h2><p>依次为 Afterglow 路口、Glass Market 街面和 Rain Gardens 仰视。每个镜头先停留 3 秒，再横移 5 秒，观察窗框遮挡、室内纵深和街面反光。</p>
<a href="crossing.mp4" target="_blank" rel="noopener">单独打开新版视频 ↗</a>
<p><a href="glass.mp4" target="_blank" rel="noopener">查看落地窗横移特写 · 8 秒 ↗</a></p>
<p>24 帧／秒 · 固定时间步采集<br>录像帧率仅用于回放。</p>
<a id="archive" href="vesper.mp4" target="_blank" rel="noopener">上轮强内透录像 ↗</a></div></section>
</main><footer><a href="../sweep/index.html">返回画面巡检</a><a href="#top">回到顶部 ↑</a></footer>
<script>
const byId=id=>document.getElementById(id);
const buttons=id=>Array.from(byId(id).querySelectorAll('button'));
const available=new Set(['0','3','4']);
let zone='0', angle='shop', choice='after', mode='pair', pane='glass', section='street';
function select(id,key){
  let label='';
  for(const btn of buttons(id)){
    const picked=btn.dataset.key===key;
    btn.setAttribute('aria-pressed',String(picked));
    if(picked)label=btn.textContent;
  }
  return label;
}
function show(id,path,label){
  const image=byId(id), url=path+'.jpg';
  byId(id+'Label').textContent=label;
  byId(id+'Link').href=url;
  image.alt=[byId('place').textContent,byId('angle').textContent,label].join(' · ');
  if(image.getAttribute('src')!==url)image.src=url;
}
function draw(){
  const street=section==='street', extra=section==='extra', glass=section==='glass';
  const near=angle==='detail';
  const canUsePlain=!near && available.has(zone);
  const ref=near || (choice==='plain' && !canUsePlain) ? 'after' : choice;
  const activeMode=extra?'pair':mode;
  select('sections',section);
  const city=select('zones',zone), view=select('angles',angle), face=select('windows',pane);
  const reference=select('refs',ref);
  select('modes',activeMode);
  byId('zones').hidden=glass;
  byId('angles').hidden=!street;
  byId('windows').hidden=!glass;
  byId('controls').hidden=extra;
  byId('refs').hidden=!street || near;
  buttons('refs').find(b=>b.dataset.key==='plain').disabled=!canUsePlain;
  byId('place').textContent=glass?'落地窗':city;
  byId('angle').textContent=glass?face:extra?'新增机位':view;
  byId('stage').classList.toggle('over',activeMode==='over');
  const hint=activeMode==='over'?'拖动分界线，或用键盘方向键调整。':'点击「查看原图」检查局部细节。';
  let note='';
  if(extra){
    show('left','crossing/cross'+zone,'新版 · 路口');
    show('right','crossing/lane'+zone,'新版 · 沿街');
    note='两张图均为新版，切换街区可查看其他路口。';
  }else if(glass){
    show('left','firstlook/'+pane,'早期试拍 · 原窗');
    show('right','crossing/'+pane,'新版 · 落地窗');
    note='试拍时已更新天空和部分街景，玻璃窗仍为原版。';
  }else{
    const key=angle+zone;
    show('left',ref+'/'+key,reference);
    show('right','crossing/'+key,near?'新版 · 近窗':'新版 · 霓虹街景');
    if(near)note='近窗仅有上轮和本轮的同机位记录。';
    else if(!canUsePlain)note='此街区没有去灯带初版记录。';
  }
  byId('status').textContent=note+hint;
}
for(const [id,fn] of [['zones',v=>zone=v],['angles',v=>angle=v],['windows',v=>pane=v],
                       ['refs',v=>choice=v],['modes',v=>mode=v]]){
  for(const b of buttons(id))b.onclick=()=>{fn(b.dataset.key);draw();};
}
function openSection(){
  const name=location.hash.slice(1);
  if(buttons('sections').some(b=>b.dataset.key===name))section=name;
  else if(!name)section='street';
  draw();
}
for(const b of buttons('sections'))b.onclick=()=>{location.hash=b.dataset.key;};
window.addEventListener('hashchange',openSection);
byId('cut').oninput=e=>byId('stage').style.setProperty('--cut',e.target.value+'%');
document.querySelector('.video').onclick=()=>{byId('playback').play().catch(()=>{});};
openSection();
</script></body></html>
"""


def build():
    html = (PAGE.replace("__ZONES__", buttons(enumerate(ZONES)))
            .replace("__ANGLES__", buttons(ANGLES.items()))
            .replace("__WINDOWS__", buttons(WINDOWS.items())))
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "vesper.html").write_text(html, encoding="utf-8")


if __name__ == "__main__":
    build()
