"""Build the offline Vesper skyline reel and six-district comparison."""
from base64 import b64encode
from pathlib import Path

if __package__:
    from .steady import OUT, ZONES, buttons
else:
    from steady import OUT, ZONES, buttons


VIEWS = {"rise": "仰视", "vista": "俯瞰", "walk": "街口", "hero": "新增机位"}

PAGE = """<!doctype html>
<html lang="zh-CN">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>维斯珀 · 高空幕墙与全息投影 | REDSHIFT</title>
<style>
:root{color-scheme:dark;--muted:#acb8c3;--line:#303b45;--mint:#98e4d1;--gold:#edc391}
*{box-sizing:border-box}
[hidden]{display:none!important}
body{width:min(94%,1760px);margin:auto;background:#0d1115;color:#f1f0ea;
     font:15px/1.6 "Microsoft YaHei UI",system-ui,sans-serif}
:focus-visible{outline:2px solid var(--gold);outline-offset:4px}
header,nav,footer,.bar,.row,.links{display:flex;gap:12px;align-items:center;flex-wrap:wrap}
header,footer,.bar,.row{justify-content:space-between}
header,footer{padding:17px 0;border-bottom:1px solid var(--line);font-size:14px}
header strong{font:700 16px Consolas,monospace;letter-spacing:.16em}
header a,footer a{color:var(--muted)}
a{color:var(--mint);text-decoration:none}
a:hover{text-decoration:underline}
h1,h2,p,figure{margin:0}
h1{font-size:clamp(25px,2.7vw,43px);line-height:1.35;letter-spacing:.04em;font-weight:550}
h2{font-size:clamp(20px,2vw,29px);font-weight:550}
p{color:var(--muted);font-size:14px}
.reel{display:grid;grid-template-columns:minmax(0,1fr) minmax(0,2.15fr);gap:4vw;
      align-items:center;padding:28px 0;border-bottom:1px solid var(--line)}
.reel p{max-width:30em;line-height:1.9;margin:14px 0 22px}
.reel small{display:block;font:14px Consolas,monospace;color:var(--gold);margin-bottom:14px;letter-spacing:.13em}
.links{font-size:14px;gap:16px}
.primary{background:var(--mint);border-radius:4px;color:#12241f;font-weight:600;padding:10px 17px}
.primary:hover{background:#bdf9eb;text-decoration:none}
video,img{display:block;width:100%;aspect-ratio:16/9;object-fit:contain;background:#080b0d}
.bar{padding:14px 0;border-bottom:1px solid var(--line)}
.row{padding:18px 0 12px}
.row small{color:var(--muted);font-size:15px;margin-left:12px}
.bar nav,.row nav{gap:5px}
button{font:inherit;font-size:14px;padding:7px 12px;border:1px solid transparent;border-radius:4px;
       background:#1b2229;color:#ccd3db;cursor:pointer}
button:hover{border-color:var(--mint)}
button[aria-pressed=true]{color:#c0f3e9;border-color:#548e84;background:#213937}
#angles button{border-radius:0;background:none;border:0;border-bottom:2px solid transparent}
#angles button:hover{border-color:var(--mint)}
#angles button[aria-pressed=true]{color:var(--gold);border-color:var(--gold)}
#stage{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px}
figure{position:relative}
figcaption{position:absolute;left:12px;top:12px;background:#0a121aec;padding:4px 10px;
           border-radius:3px;font-size:13px;font-weight:600}
#after figcaption{left:auto;right:12px;color:var(--mint)}
#stage.single,#stage.split{display:block;position:relative;max-width:1280px;margin:auto;aspect-ratio:16/9}
.split figure,.split label{position:absolute;inset:0}
.split #before{z-index:1;clip-path:inset(0 calc(100% - var(--cut)) 0 0)}
.split label{z-index:2;overflow:hidden}
label:focus-within{outline:3px solid var(--gold);outline-offset:-3px}
label::before,label::after{content:"";position:absolute;left:var(--cut);top:50%;transform:translate(-50%,-50%);
    height:100%;width:2px;background:#f1f0ea;box-shadow:0 0 5px #0008;pointer-events:none}
label::after{content:"↔";border-radius:50%;height:36px;width:36px;text-align:center;
    color:#141a20;font-size:22px;line-height:36px}
input{opacity:0;cursor:ew-resize;display:block;width:100%;height:100%;margin:0}
footer{margin-top:20px;border-top:1px solid var(--line);border-bottom:0}
@media(max-width:900px){
  .reel{grid-template-columns:minmax(0,1fr);gap:18px;padding:20px 0}
  .reel h1 br{display:none}.reel p{max-width:none;margin:10px 0 14px}.reel small{margin-bottom:8px}
  .bar nav{display:grid;width:100%;grid-template-columns:repeat(4,minmax(0,1fr))}
  .bar #zones{grid-template-columns:repeat(3,minmax(0,1fr))}
  button{padding:8px 4px;font-size:13px}
  #zones button{font-size:12px}
  #stage{grid-template-columns:minmax(0,1fr)}
  figcaption{top:6px;left:6px;font-size:12px}#after figcaption{right:6px}
  .row{gap:8px;padding:12px 0}
}
</style>
</head>
<body>
<header id="top"><strong>REDSHIFT</strong><a href="vesper.html">街景与落地窗 ↗</a></header>
<main>
<section class="reel">
<div>
<small>VESPER　/　维斯珀</small>
<h1>高空幕墙<br>与全息投影</h1>
<p>在实录里看机械锦鲤游过楼群，再从街口仰望幕墙。切换六个街区，查看 18 组同机位对照和 6 张新增机位实拍。</p>
<div class="links"><a class="primary" href="#compare">查看六区对照 ↓</a>
<a href="air.mp4" target="_blank" rel="noopener">单独打开视频 ↗</a></div>
</div>
<video controls muted playsinline preload="metadata" poster="air/hero0.jpg" src="air.mp4" aria-label="维斯珀高空实机录像"></video>
</section>
<section id="compare" aria-label="六区实机对照">
<div class="bar">
<nav id="zones" aria-label="街区">__ZONES__</nav>
<nav id="angles" aria-label="机位">__VIEWS__</nav>
</div>
<div class="row">
<h2 aria-live="polite"><span id="place"></span><small id="view"></small></h2>
<nav id="modes" aria-label="对照方式">
<button data-key="split">滑动对比</button><button data-key="pair">并排</button><button data-key="single">只看新版</button>
</nav>
</div>
<div id="stage" style="--cut:50%">
<figure id="before"><img id="old" alt=""><figcaption>上一版</figcaption></figure>
<figure id="after"><img id="current" alt=""><figcaption>新版</figcaption></figure>
<label id="handle"><input id="cut" type="range" min="0" max="100" value="50" aria-label="上一版画面占比"></label>
</div>
<div class="row">
<p id="note"></p>
<div class="links"><a id="oldLink" target="_blank" rel="noopener">上一版原图 ↗</a>
<a id="currentLink" target="_blank" rel="noopener">新版原图 ↗</a></div>
</div>
</section>
</main>
<footer><a href="vesper.html">街景与落地窗</a><a href="#top">回到实录 ↑</a></footer>
<script>
const get = id => document.getElementById(id);
const items = id => get(id).querySelectorAll('button');
const selected = {zones:'0', angles:'rise', modes:'split'};
function select(id){
  let name = '';
  for(const button of items(id)){
    const active = button.dataset.key === selected[id];
    button.setAttribute('aria-pressed', String(active));
    if(active) name = button.textContent;
  }
  return name;
}
function show(id, folder, label){
  const path = folder + '/' + selected.angles + selected.zones + '.jpg';
  if(get(id).getAttribute('src') !== path) get(id).src = path;
  get(id).alt = [get('place').textContent, get('view').textContent, label].join(' · ');
  get(id+'Link').href = path;
}
function draw(){
  const hero = selected.angles === 'hero';
  const mode = hero ? 'single' : selected.modes;
  get('place').textContent = select('zones');
  get('view').textContent = select('angles');
  select('modes');
  get('modes').hidden = get('oldLink').hidden = hero;
  get('before').hidden = mode === 'single';
  get('stage').className = mode;
  get('handle').hidden = mode !== 'split';
  if(!hero) show('old', 'crossing', '上一版');
  show('current', 'air', '新版');
  const hint = mode === 'split' ? '拖动分界线，或用方向键微调。' : '';
  get('note').textContent = hero ? '新增机位仅有新版画面。' : hint + '两版机位相同，拍摄时间不同，动态物体的位置会有差异。';
}
for(const id in selected){
  for(const button of items(id)) button.onclick = () => {
    selected[id] = button.dataset.key;
    draw();
  };
}
get('cut').oninput = e => get('stage').style.setProperty('--cut', e.target.value+'%');
draw();
</script>
</body></html>
"""


def programs():
    game = Path(__file__).resolve().parents[2] / "game"
    def texture(name):
        data = (game / "assets/vesper/adverts" / name).read_bytes()
        return "data:image/png;base64," + b64encode(data).decode("ascii")
    shaders = game / "shaders"
    glsl = (shaders / "vesper/sky_media.gdshaderinc").read_text(encoding="utf-8")
    common = (shaders / "common.gdshaderinc").read_text(encoding="utf-8")
    hashes = "\n".join(s for s in common.splitlines() if s.startswith(("float hash11(", "float hash12(")))
    # Supply sampler state through WebGL, keeping the Godot math unchanged.
    body = "\n".join(s for s in glsl.splitlines() if not s.startswith("uniform "))
    return (Path(__file__).with_name("led_preview.html").read_text(encoding="utf-8")
            .replace("__HASH__", hashes).replace("__LED__", body)
            .replace("__PORTRAIT__", texture("mira.png")).replace("__TYPE__", texture("skytype.png")))


def build():
    page = (PAGE.replace("__ZONES__", buttons(enumerate(ZONES)))
            .replace("__VIEWS__", buttons(VIEWS.items())))
    OUT.mkdir(parents=True, exist_ok=True)
    ready = (OUT / "air.mp4").is_file() and all(
        (OUT / "air" / f"{angle}{zone}.jpg").is_file() for angle in VIEWS for zone in range(6))
    tests = PAGE.split('<section class="reel">')[0] + programs()
    (OUT / "programs.html").write_text(tests, encoding="utf-8")
    if not ready:
        page = tests
    else:
        page = page.replace('href="vesper.html">街景与落地窗 ↗', 'href="programs.html">幕墙节目 ↗')
    (OUT / "air.html").write_text(page, encoding="utf-8")


if __name__ == "__main__":
    build()
