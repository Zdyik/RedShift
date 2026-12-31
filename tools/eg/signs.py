"""Build an offline, camera-matched review of physical lettering."""
import json
from html import escape
from pathlib import Path


EVIDENCE = Path(__file__).resolve().parents[2] / "qa/evidence"
OUT = EVIDENCE / "lettering"
GROUPS = {
    "vesper": ("维斯珀", "从街面看门楣字的侧边、承重支架与附近的反光。"),
    "station": ("空间站", "近看店名字面和金属包边，再检查暗处导视的可读性。"),
    "brumere": ("布吕梅尔", "对照铸字、吊牌与店招，观察背板接缝和字脚阴影。"),
    "jing": ("镜岚", "比较木匾、石碑与手书笔画在正面、侧光和暮色下的表现。"),
}
# Keep hero views at the front of each list. Poster art and UI screens
# belong to the separate print and navigation surveys.
VIEWS = {
    "vesper": {
        "entry": "街边入口 · 门楣", "gate": "玻璃市场 · 架空招牌", "number": "门牌特写",
        "door": "街边入口 · 滑动门", "desk_address": "前台地址 · 正面", "brass_edge": "前台地址 · 侧面",
        "glass_open_frontage": "Ion Exchange", "dot_matrix_frontage": "Kiln Works",
        "projector_frontage": "Northstar", "lucid_frontage": "Lucid House",
        "iris_frontage": "Iris Court", "brass_frontage": "Brass Arcade",
        "glass_open": "OPEN · 玻璃灯管", "dot_matrix": "24–7 · 点阵灯牌", "projector": "OPEN · 旧板投影",
        "fascia": "沿街店招", "plaza": "广场金属字", "lobby": "大厅吊牌", "lift": "升降梯导视",
        "lift_front": "升降梯正面", "level": "楼层显示", "gallery": "展厅导视",
        "desk": "接待处", "directory": "前台目录", "suite": "房间门牌", "index": "展品铭牌",
        "taxi": "出租车灯箱", "ret": "回程街景", "traffic": "沿街远景",
    },
    "station": {
        "curios": "Gido’s Curios · 古董店", "noodles": "Noodles · 24H 面馆", "spares": "Parts & Spares · 零件铺",
        "charts": "Star Charts · 星图店", "cantina": "Last Light · 外墙霓虹", "pub": "Last Light · 吧台金字",
        "customs": "海关入口", "address": "Radio Workshop · 门牌", "arrivals": "抵达航班", "wing": "温室翼区 · 入口",
        "depart": "出发航班", "countdown": "站台时钟", "plaque": "甲板编号",
        "transfer": "出租艇入口", "platform": "循环水系统", "hall": "气闸门楣",
        "atrium": "跨层走廊", "stair": "楼梯指示", "lift": "电梯导视", "storeys": "楼层灯牌",
        "exit": "货舱出口", "caution": "释放手柄", "desk0": "D0 · Photon Lab 柜台", "desk3": "R3 · Reef Room 柜台",
        "deck0": "D0 · Photon Lab 门牌", "deck1": "D1 · Drone Depot 门牌", "deck2": "M2 · Coral Nursery 门牌",
        "deck3": "R3 · Reef Room 门牌", "deck4": "R4 · Pottery Loft 门牌", "deck5": "R5 · Light Atelier 门牌",
        "deck6": "R6 · Drone Garage 门牌",
    },
    "brumere": {
        "portal": "Belford · 总站铸字", "platform": "雨棚站台牌", "signal": "北岔信号站",
        "destination": "目的地牌", "trade": "药铺招牌", "fascia": "茶铺木招", "kiosk": "售票亭外檐",
        "clock": "钟楼刻度", "coast": "灯塔铭牌", "booking": "售票柜台", "brass": "柜台小铭牌",
        "timetable": "列车时刻表", "pharmacy": "药柜分区", "tea": "茶铺陈列签", "baggage": "行李吊签",
    },
    "jing": {
        "courier": "云舟驿 · 正面铜字", "courier_back": "云舟驿 · 背面铜字",
        "shop": "书铺 · 木匾", "shop_dusk": "书铺 · 暮色", "tea": "茶舍外匾", "tea_in": "茶舍内匾",
        "stall": "街市茶牌", "pier": "河埠头 · 正面", "edge": "河埠头 · 侧面", "reverse": "河埠头 · 背面",
        "gate": "城门大匾", "tablet": "澄江府碑刻", "tablet_side": "碑面斜视", "temple": "太虚宫石碑",
        "mountain": "雁回关 · 黄昏", "village": "村落石碑", "slips": "茶罐纸签",
    },
}

# Hand-bent tubes and painted boards carry no typeset font. Identify their
# construction instead of attributing a font to the original artwork.
SAMPLES = {
    "vesper": {
        "glass_open_frontage": "Audiowide", "dot_matrix_frontage": "Black Ops One",
        "projector_frontage": "Chakra Petch Bold Italic", "lucid_frontage": "Lobster",
        "iris_frontage": "DM Serif Display Italic", "brass_frontage": "Rye",
        "glass_open": "弯管与绝缘套", "dot_matrix": "琥珀色灯珠", "projector": "扫描线与旧漆字",
        "desk_address": "Marcellus SC · 黄铜", "number": "Barlow Medium · 拉丝镍", "level": "独立楼层号牌",
    },
    "station": {
        "curios": "Rye", "noodles": "Bungee", "spares": "Black Ops One",
        "charts": "Audiowide", "pub": "Kaushan Script", "cantina": "手工弯管",
        "address": "Chakra Petch Bold Italic", "deck0": "Audiowide", "desk0": "Audiowide",
        "deck2": "Kaushan Script", "deck3": "DM Serif Display Italic", "desk3": "DM Serif Display Italic",
        "deck4": "IM Fell English SC", "deck5": "Lobster", "deck6": "Black Ops One",
    },
    "brumere": {
        "tea": "DM Serif Display Italic", "portal": "Rye", "kiosk": "Marcellus SC",
        "pharmacy": "DM Serif Display Italic", "signal": "Rye", "coast": "Marcellus SC",
        "timetable": "Barlow Condensed SemiBold · 时刻表数字",
    },
    "jing": {
        "courier": "楷体 · 铜字覆金", "courier_back": "楷体 · 反面独立铸字",
        "tablet": "马善政毛笔楷书", "shop": "翰墨居 · 木匾原画", "tea": "松风茶舍 · 木匾原画",
    },
}


# The door review compares against the previous brand lettering, rather
# than the original artwork survey used for the longer-term comparison.
PLATES = {
    "vesper": ("desk_address", "brass_edge", "desk", "entry", "door", "glass_open_frontage",
               "number", "level", "gallery", "lift_front", "directory", "gate", "dot_matrix", "projector"),
    "station": ("lift", "wing", "address", "storeys", "stair", "plaque", "arrivals", "depart",
                "countdown", "deck0", "deck1", "deck2", "deck3", "deck4", "deck5", "deck6", "exit"),
    "brumere": ("timetable", "baggage", "booking"),
}


def catalog(views=VIEWS, baseline=EVIDENCE / "type"):
    groups = {}
    for group, keys in views.items():
        name, note = GROUPS[group]
        shots = []
        for key in keys:
            title = VIEWS[group][key]
            for folder in ("after", "extra"):
                path = Path(group, folder, key + ".png")
                current = OUT / "final" / path
                if not current.is_file() or not current.stat().st_size:
                    continue
                prior = baseline / path
                shots.append({
                    "key": key, "title": title, "new": current.relative_to(OUT).as_posix(),
                    "old": "../" + prior.relative_to(EVIDENCE).as_posix() if prior.is_file() and prior.stat().st_size else None,
                })
                break
        if shots:
            groups[group] = {"name": name, "note": note, "shots": shots}
    return groups


HEAD = """<!doctype html>
<html lang="zh-CN"><head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>__TITLE__ · REDSHIFT</title>
<style>
:root{color-scheme:dark;--ink:#eef1ed;--muted:#abb6be;--line:#303b44;--warm:#f1c28d;--lit:#9ce0d1}
*{box-sizing:border-box}[hidden]{display:none!important}
body{width:min(94%,1760px);margin:0 auto;background:#0d1115;color:var(--ink);font:15px/1.5 "Microsoft YaHei UI",system-ui,sans-serif}
header,nav,.line,.cluster,footer{display:flex;align-items:center;flex-wrap:wrap;gap:10px}
header,.line,footer{justify-content:space-between}
header{border-bottom:1px solid var(--line);padding:14px 0}
header strong{font:700 16px Consolas,monospace;letter-spacing:.17em}
header span,p,footer{font-size:14px;color:var(--muted)}
h1,p,figure{margin:0}
h1{font-size:clamp(23px,2.1vw,35px);font-weight:550;letter-spacing:.06em}
.intro{padding:20px 0 14px}
a{text-decoration:none;color:var(--lit);font-size:14px}
a:hover{text-decoration:underline}
button,select{border:1px solid transparent;padding:8px 12px;font:inherit;font-size:14px;
    border-radius:4px;background:#1b232b;color:#d9e0e5;cursor:pointer}
button[aria-pressed=true]{background:#1f3937;border-color:#538b84;color:#b8f2e6}
button:not(:disabled):hover,select:hover{border-color:var(--lit)}
button:disabled{opacity:.4;cursor:default}
:focus-visible{outline:2px solid var(--warm);outline-offset:3px}
footer{padding:14px 0 22px;border-top:1px solid var(--line)}
"""

PAGE = HEAD + """
nav{gap:22px}nav button{background:none;border:none;border-bottom:2px solid transparent;
    border-radius:0;padding:8px 0;color:var(--muted);font-size:16px}
nav button[aria-pressed=true]{background:none;color:var(--warm);border-color:var(--warm)}
.toolbar{padding:14px 0;border-top:1px solid var(--line)}
select{width:min(320px,40vw);border-color:var(--line)}
.cluster{gap:5px}
output{font:14px Consolas,monospace;color:var(--muted);margin:0 8px}
#stage{--cut:50%;display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:14px}
figure{position:relative;overflow:hidden;aspect-ratio:16/9;background:#07090c;user-select:none}
figcaption{position:absolute;top:10px;left:10px;padding:4px 10px;border-radius:4px;
    background:#0d141dec;font-size:13px;pointer-events:none}
#current figcaption{left:auto;right:10px;color:var(--lit)}
img{display:block;width:100%;height:100%;object-fit:contain;pointer-events:none}
#stage.split,#stage.single{position:relative;display:block;width:min(100%,125vh);aspect-ratio:16/9;margin:auto}
.split figure{position:absolute;inset:0}
.split #previous{z-index:1;clip-path:inset(0 calc(100% - var(--cut)) 0 0)}
#slider{display:none}
.split #slider{display:block;position:absolute;inset:0;z-index:2;overflow:hidden}
#slider::before,#slider::after{content:"";position:absolute;left:var(--cut);width:2px;height:100%;
    transform:translateX(-50%);background:#f6efdf;box-shadow:0 0 6px #07131f;pointer-events:none}
#slider::after{content:"↔";top:50%;width:36px;height:36px;line-height:36px;border-radius:50%;text-align:center;
    font-size:21px;color:#182126;transform:translate(-50%,-50%)}
#cut{position:absolute;inset:0;width:100%;height:100%;margin:0;opacity:0;cursor:ew-resize;touch-action:pan-y}
#slider:focus-within{outline:2px solid var(--warm);outline-offset:-2px}
.readout{padding:13px 0 18px;gap:12px}
.readout .cluster{gap:18px}
@media(max-width:790px){
    body{width:93%}.intro{padding:12px 0}.intro,nav,.choices{width:100%}
    nav{justify-content:space-between;gap:6px}nav button{font-size:14px}
    #stage.pair{grid-template-columns:1fr}button,select{font-size:13px;padding:7px 9px}
    select{flex:1;min-width:0}output{margin:0 3px}.readout,footer{gap:7px}
    p,header span,footer{font-size:13px}header strong{font-size:14px}
}
</style></head><body>
<header><strong>REDSHIFT</strong><span id="totals"></span><a href="__LINK__">__LINK_TITLE__ →</a><a href="fonts.html">字体实拍一览 →</a></header>
<main>
<div class="line intro"><h1>__TITLE__</h1><nav id="groups" aria-label="地图"></nav></div>
<p id="empty" hidden>当前还没有可用的实拍画面。</p>
<section id="review" aria-label="机位对照">
<div class="line toolbar">
<div class="cluster choices">
<button id="prev" aria-label="上一机位">←</button><select id="shot" aria-label="选择机位"></select>
<button id="next" aria-label="下一机位">→</button><output id="count"></output></div>
<div class="cluster" id="modes" role="group" aria-label="查看方式">
<button data-id="split">滑动对比</button><button data-id="pair">并排</button><button data-id="single">只看新版</button>
</div></div>
<div id="stage">
<figure id="previous"><img id="old" alt=""><figcaption>上版</figcaption></figure>
<figure id="current"><img id="new" alt=""><figcaption>新版</figcaption></figure>
<div id="slider"><input id="cut" type="range" value="50" min="0" max="100" aria-label="上版画面占比"></div>
</div>
<div class="line readout"><p id="hint" aria-live="polite"></p><div class="cluster">
<a id="oldLink" target="_blank" rel="noopener">上版原图 ↗</a>
<a id="newLink" target="_blank" rel="noopener">新版原图 ↗</a></div></div>
</section></main>
<footer><span id="note"></span><span>两次采集的天气、行人和动态光源可能不同。</span></footer>
<script>
const data=__DATA__, keys=Object.keys(data);
const el=id=>document.getElementById(id);
let active='', index=0, mode='__MODE__';
function setActive(id,key){
  for(const b of el(id).querySelectorAll('button'))b.setAttribute('aria-pressed',String(b.dataset.id===key));
}
function cut(){el('stage').style.setProperty('--cut',el('cut').value+'%')}
function display(){
  const group=data[active], item=group.shots[index], single=!item.old;
  const show=single?'single':mode;
  el('shot').selectedIndex=index;
  el('count').textContent=(index+1)+' / '+group.shots.length;
  el('prev').disabled=el('next').disabled=group.shots.length===1;
  for(const b of el('modes').querySelectorAll('button'))b.disabled=single&&b.dataset.id!=='single';
  setActive('modes',show);
  el('previous').hidden=show==='single';
  el('oldLink').hidden=single;
  el('stage').className=show;
  for(const version of ['old','new']){
    const img=el(version), link=el(version+'Link');
    if(!item[version]){img.removeAttribute('src');link.removeAttribute('href');continue}
    img.alt=group.name+' · '+item.title+' · '+(version==='old'?'上版':'新版');
    if(img.getAttribute('src')!==item[version])img.src=item[version];
    link.href=item[version];
  }
  el('hint').textContent=single?'新增机位，仅有新版实拍。':show==='split'?'左右拖动分界线，或选中滑块后按方向键微调。':'打开原图可细看字面、包边和受光。';
  el('note').textContent=group.note;
}
function openShot(group,id){
  if(!keys.includes(group))group=keys[0];
  const shots=data[group].shots;
  if(group!==active){
    active=group;setActive('groups',active);
    el('shot').replaceChildren(...shots.map(s=>new Option(s.title+(s.old?'':'　· 新增'),s.key)));
  }
  index=Math.max(0,shots.findIndex(s=>s.key===id));
  el('cut').value='50';cut();display();
}
function follow(){openShot(...location.hash.slice(1).split('/'))}
function move(n){
  const shots=data[active].shots;
  location.hash=active+'/'+shots[(index+n+shots.length)%shots.length].key;
}
function init(){
  if(!keys.length){el('review').hidden=true;el('empty').hidden=false;return}
  const all=keys.flatMap(key=>data[key].shots), paired=all.filter(s=>s.old).length;
  el('totals').textContent=paired+' 组同机位实拍　·　'+(all.length-paired)+' 张新增机位';
  for(const key of keys){
    const b=document.createElement('button');
    b.dataset.id=key;b.textContent=data[key].name;
    b.onclick=()=>{location.hash=key+'/'+data[key].shots[0].key};
    el('groups').append(b);
  }
  for(const b of el('modes').querySelectorAll('button')){
    b.onclick=()=>{if(data[active].shots[index].old)mode=b.dataset.id;display()};
  }
  el('shot').onchange=()=>{location.hash=active+'/'+el('shot').value};
  el('cut').oninput=cut;
  el('prev').onclick=()=>move(-1);
  el('next').onclick=()=>move(1);
  window.addEventListener('hashchange',follow);
  window.addEventListener('keydown',e=>{
    if(e.altKey||e.metaKey||e.ctrlKey||['SELECT','INPUT'].includes(e.target.tagName))return;
    if(e.key==='ArrowLeft'||e.key==='ArrowRight'){e.preventDefault();move(e.key==='ArrowLeft'?-1:1)}
  });
  follow();
}
init();
</script>
</body></html>"""


GALLERY = HEAD.replace("__TITLE__", "字体与招牌实拍") + """
h2{font-size:20px;font-weight:500;margin:0;color:var(--warm)}
nav{gap:20px}
section{padding:22px 0;border-top:1px solid var(--line);scroll-margin-top:8px}
.grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:20px 16px;margin-top:12px}
img{width:100%;aspect-ratio:16/9;display:block;object-fit:contain;background:#07090c}
figure>a{display:block}
figure>a:hover{outline:1px solid var(--lit)}
figcaption{padding:7px 0 0}
figcaption .line{gap:4px}
figcaption p{font-family:Consolas,"Microsoft YaHei UI",sans-serif}
figcaption a{font-size:13px}
@media(max-width:1050px){.grid{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:665px){.grid{grid-template-columns:1fr}nav{gap:12px}}
</style></head><body>
<header id="top"><strong>REDSHIFT</strong><a href="plates.html">门牌与编号对照 →</a><a href="signs.html">全部机位 →</a></header>
<main>
<div class="line intro"><h1>字体与招牌实拍</h1><nav aria-label="跳至地图">__NAV__</nav></div>
__SECTIONS__
</main>
<footer><span>点击画面查看原图。手工弯管与原画标注制作方式。</span><a href="#top">回到顶部 ↑</a></footer>
</body></html>"""


def gallery(groups):
    nav, sections = [], []
    for key, group in groups.items():
        shots = {s["key"]: s for s in group["shots"]}
        cards = []
        for view, style in SAMPLES[key].items():
            if view not in shots:
                continue
            shot = shots[view]
            title, path = escape(shot["title"]), escape(shot["new"])
            label = "上版对照" if shot["old"] else "查看机位"
            cards.append(f"""<figure>
<a href="{path}" target="_blank" rel="noopener">
<img loading="lazy" decoding="async" src="{path}" alt="{title} · {escape(style)}"></a>
<figcaption><div class="line"><span>{title}</span><a href="signs.html#{key}/{view}">{label} →</a></div>
<p>{escape(style)}</p></figcaption></figure>""")
        if cards:
            name = escape(group["name"])
            nav.append(f'<a href="#{key}">{name}</a>')
            sections.append(f'<section id="{key}"><h2>{name}</h2><div class="grid">{"".join(cards)}</div></section>')
    return GALLERY.replace("__NAV__", "".join(nav)).replace(
        "__SECTIONS__", "\n".join(sections) or "<p>当前还没有可用的实拍画面。</p>"
    )


def comparison(groups, title, link, link_title, mode):
    payload = json.dumps(groups, ensure_ascii=False).replace("</", "<\\/")
    return (PAGE.replace("__TITLE__", title).replace("__LINK__", link)
            .replace("__LINK_TITLE__", link_title).replace("__MODE__", mode).replace("__DATA__", payload))


def build():
    groups = catalog()
    OUT.mkdir(parents=True, exist_ok=True)
    signs = comparison(groups, "实体店招与铭牌", "plates.html", "门牌与编号对照", "split")
    plates = comparison(catalog(PLATES, OUT / "previous"), "门牌与编号", "signs.html", "全部机位", "pair")
    (OUT / "signs.html").write_text(signs, encoding="utf-8")
    (OUT / "plates.html").write_text(plates, encoding="utf-8")
    (OUT / "fonts.html").write_text(gallery(groups), encoding="utf-8")
    for key, group in groups.items():
        pairs = sum(bool(s["old"]) for s in group["shots"])
        print(f"{key}  {pairs} paired, {len(group['shots']) - pairs} new")


if __name__ == "__main__":
    build()
