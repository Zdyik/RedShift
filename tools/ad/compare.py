"""Build the local A/D comparison page. Run again after a new capture batch."""

from collections import Counter
from html import escape
import json
import os
from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[2]
SWEEP = ROOT / "qa/evidence/sweep"
OUT = SWEEP.parent / "ad"
CHECKLIST = ROOT / "tools/sweep/complete.md"
MAPS = ("vesper", "jing", "brumere", "station", "ship")

# A change describes the implementation. Only the presence of a matching image
# is counted here. The images do not certify behaviour in motion.
CHANGES = {
    "Q07": "在舷顶增设木座、青铜桨环和挡圈。桨杆绕固定支点转动，水花跟随桨杆与平均水面的交点。",
    "Q19": "把任务牌和支撑框移到墙柱前，标题、四行任务、碰撞体和交互点跟随同一个面板定位。",
    "Q47": "把双塔连同碰撞体向后移了 7.5 米，给高层塔檐和金环上的亮球留出间隙，同时调整两侧挂旗。",
    "Q58": "按 Rook 高架桥的轨道方向修正行李车的出生位置，让车轮落在道砟和护栏之间的步道上。",
    "Q35": "重做弧形瓷盘的盘唇、凹面和足圈，加入两道釉线，按盘身厚度调整叠放间距。",
    "Q42": "把珊瑚重做成带矿物颗粒的干式标本。底座露出砂床和黄铜包边，环灯用三根吊索固定。维斯珀和空间站 R4 共用这套展陈。",
    "Q48": "剑身装上带铆钉和穿销的双耳锁座，按链条弧长排列链节。剑刃和中脊分别表现磨痕与淬火纹。",
    "Q49": "顺着桥面坡度逐块铺板，留出板缝，补上纵梁、横托、钉头和吊点绑扎，长索增加麻绳捻纹。",
    "Q60": "按枕木间距布置凸起碎石，让石砟压住枕木下缘，修正石粒侧面被拉长的纹理。",
    "Q80": "用横臂和斜撑把柱头接到屋顶环梁。悬灯增加吊挂接头，整片叶板拆成带间隙的弧形叶片。",
    "Q84": "给步道两侧加分段护板、压条和螺栓，保留登乘开口。扶手增加连接套与底座，沿水线区分湿痕和盐渍。",
    "Q87": "根据砂岩层理重塑岩塔，硬层向外突出，软层向内侵蚀。底层埋入地面，岩塔和种植石座都用扫描岩石纹理覆盖各朝向。",
    "Q12": "按主石和周围碎石的实际位置给草根留出空隙，近景草叶和远处简化植被共用石块占地数据。",
    "Q66": "让同一根绳沿螺旋连续盘绕，内圈抬起叠到第二层，绳尾从盘面弯落到地面，捻纹沿绳长延伸。",
    "Q02": "将退台划出通行、绿化和检修区域，按用途安排铺面、植栽和设备，给设备和行人留出空间。",
    "Q14": "让相邻窗间墙按实际尺寸连续铺砖，加入砖面法线和粗糙度，窗台下不再重复印出拱石阴影。",
    "Q15": "重做黄铜扶手的圆弧顶面和两端回弯，分别表现手握处的抛光、铜锈和深色铁环的反光。",
    "Q23": "店门前铺设金属刮泥格栅，表现防滑面的磨损。车道按车辆通行区域区分磨耗。",
    "Q30": "压低枕底贴住床垫，给枕头和被面加承压褶皱，床尾自然下垂，布面反光随褶皱变化。",
    "Q34": "把扳手、钳子和套筒挂上实体挂钩，维修台上方加灯架和两处局部照明。",
    "Q40": "停车位与相邻雨路共用湿路材质，让车下水膜和周围铺地的反光在边界处衔接。",
    "Q46": "把东岸沿街的连续挡墙改成分段基座和挡风玻璃，增加检修门外观，保留原有通行边界。",
    "Q50": "鼓腔改成弧形拼木，鼓皮边缘有两排绷钉，鼓心留击打痕。草靶增加编织纹、旧箭孔和磨损的靶环。",
    "Q59": "站台侧面改用沿墙方向和实际高度铺设石材纹理，让顶面的砖缝延续到立面。",
    "Q88": "把平顶篷改成起拱的铜板篷，分片立缝，边缘折出滴水沿，支撑肋落在柱头上。",
    "Q91": "用扫描雪面的法线和粗糙度区分松雪、压实的雪层和清扫后露出的湿路面。路缘另有断续的实体雪堆。",
    "Q33": "为冲压箱身重做铰链、翻扣、提手转轴和防滑握把，箱盖加凸起的压筋。",
    "Q44": "将直线纸片换成带英文印刷内容和卷曲纸边的票据，调整夹头和支杆。票面为静态示例。",
    "Q57": "四筐谷物分别塑出堆高和舀痕，筐口和桌面加散粒。两块砧板用不同的鱼数与姿态，移走鱼的位置留湿印。",
    "Q67": "在箅边散布弯折的实体落叶，部分湿叶跨过槽口，叶尖翘起或搭在金属边框上。",
    "Q75": "分开木壳与皮面。坐垫中间下陷，靠背向后倾，拉扣周围收紧出放射褶皱。",
    "Q79": "调整五只茶缸的注液高度，留出液面上方的空间，让茶液的透光随厚度变化。补齐外壁刻度、进料管、密封圈和压力表。",
}

# Compare the closest pre-change capture for each exception. Other entries
# reuse the original photo list in sweep/index.html, in review order.
BEFORE = {
    "Q02": ["neon_after/terraces.png"],
    "Q12": ["jing/capital_banks.jpg", "jing/capital_wild.jpg"],
    "Q19": ["station/D0_jobs.jpg"],
    "Q23": ["station/R3_street640.jpg", "station/M2_street711.jpg", "station/M2_stop_11_wide.jpg"],
    "Q42": ["vesper/market_suite_pelagic.jpg", "station/R4_suite_10.jpg", "station/R4_suite_10_b.jpg"],
    "Q91": ["station/R6_street711.jpg", "station/R6_street640.jpg", "station/R6_stop_04.jpg", "station/R6_stop_06.jpg"],
}


# These close-ups were added after the original tour. Keep them out of
# the matched counts and avoid a misleading comparison with a distant view.
CLOSEUPS = {
    "Q23": [("M2_sill", "商铺浅框"), ("R3_sill", "住宅集泥槽")],
    "Q84": [("R4_waterline", "贴水看护板与接头")],
    "Q91": [("R6_verge", "低视角看路缘积雪")],
}


def read_sweep():
    source = (SWEEP / "index.html").read_text(encoding="utf-8")
    data, _ = json.JSONDecoder().raw_decode(source.split("const data=", 1)[1].lstrip())
    css = source.split("<style>", 1)[1].split("</style>", 1)[0]
    entries = {row["id"]: row for row in data["rows"] if row["cat"] in ("A", "D")}
    # Preserve the checklist's category and priority order, even if checkboxes
    # are later ticked in the source Markdown.
    doc = CHECKLIST.read_text(encoding="utf-8")
    rows = []
    for cat, body in re.findall(r"^## ([AD])　(.*?)(?=^## |\Z)", doc, re.M | re.S):
        for key in re.findall(r'^<a id="(Q\d+)"></a>', body, re.M):
            row = entries[key]
            if row["cat"] != cat:
                raise ValueError(f"{key} category mismatch between checklist and sweep")
            rows.append(row)
    if Counter(r["id"] for r in rows) != Counter(entries.keys()) or set(entries) != set(CHANGES):
        raise ValueError("A/D entries in complete.md, sweep/index.html and CHANGES must match")
    return data, css, rows


def image_path(path):
    if path.is_file() and path.stat().st_size:
        return Path(os.path.relpath(path, OUT)).as_posix()
    return ""


def compare_frames(row, area):
    key = row["id"]
    folder = OUT / area
    if key == "Q07":
        folder /= "wake"
    for url in BEFORE.get(key, row["urls"]):
        before = SWEEP / url
        after = (OUT / "station" if url.startswith("station/") else folder) / before.name
        if key in ("Q14", "Q15") and not after.exists():
            # A regular tour can also produce these window views as JPEGs.
            after = folder / (before.stem.replace("brume_", "00_belford_window_") + ".jpg")
        yield before.stem, image_path(before), image_path(after)


def image(path, label, name):
    kind = "before" if label == "改前" else "after"
    if not path:
        return f'<div class="empty">{label} · 待复核<br>暂无对应截图</div>'
    caption = f"{label} · {name}"
    return (f'<a class="{kind}" href="{escape(path)}" target="_blank" rel="noopener" '
            f'aria-label="{escape(caption)}，打开原图"><span>{label} ↗</span>'
            f'<img loading="lazy" decoding="async" src="{escape(path)}" alt="{escape(caption)}"></a>')


def article(row, areas, area, frames):
    key, priority, cat = row["id"], row["p"], row["cat"]
    place = areas[row["area"]]
    if area != row["area"]:
        place = areas[area] + " " + place
    has_pair = any(old and new for _, old, new in frames)
    details = "".join(
        f'<a href="{escape(src)}" target="_blank" rel="noopener">{label} ↗</a>'
        for name, label in CLOSEUPS.get(key, [])
        if (src := image_path(OUT / "station" / f"{name}.jpg"))
    )
    if details:
        details = f'<div class="views"><small>改后补拍</small>{details}</div>'
    selected = next((i for i, (_, old, new) in enumerate(frames) if old and new), 0)
    buttons, pairs = [], []
    if key == "Q07" and has_pair:
        # Only decode the selected frame from disk. Even a short sequence
        # would take >800 MB if all 240 images were kept in the document.
        first, old, new = frames[selected]
        if all((OUT / src).with_name(f"{index}.jpg").is_file()
               for index in range(120) for src in (old, new)):
            buttons.append(f'<label for="stroke">划桨对照</label>'
                           f'<input type="range" min="0" max="119" value="{first}" id="stroke">'
                           f'<output for="stroke" id="counter">第 {first} 帧</output>')
            frames = [(first, old, new)]
            selected = 0
    for i, (name, old, new) in enumerate(frames):
        caption = f"第 {name} 帧" if key == "Q07" else name
        if not (old and new):
            caption += " · 待复核"
        pair_id = f"{key}-{i}"
        if len(frames) > 1:
            buttons.append(f'<button aria-controls="{pair_id}" aria-pressed="{str(i == selected).lower()}">'
                           f'{escape(caption)}</button>')
        elif not buttons:
            buttons.append(f'<small>{escape(caption)}</small>')
        hidden = "" if i == selected else " hidden"
        pairs.append(f'<div class="pair" id="{pair_id}"{hidden}>'
                     f'{image(old, "改前", caption)}{image(new, "改后", caption)}</div>')
    return f"""<article id="{key}" data-cat="{cat}" data-area="{area}" data-pending="{int(not has_pair)}">
<div class="meta"><mark class="{priority}">{priority}</mark><a href="#{key}">{key}</a>
<span>{cat}　{escape(place)}</span><a class="orig" href="../sweep/index.html#{key}">原记录 ↗</a></div>
<h3>{escape(row['title'])}</h3>
<p class="change"><strong>本轮调整</strong>{escape(CHANGES[key])}</p>
<div class="views" aria-label="{key} 机位">{''.join(buttons)}</div>
{''.join(pairs)}
{details}
<details><summary>原图观察与复核方法</summary>
<p>{escape(row['seen'])}</p><p><span class="label">复核</span>{escape(row['check'])}</p></details>
</article>"""


STYLE = """
[hidden]{display:none!important}
header{padding:18px 0}h1{margin:22px 0 10px;font-size:clamp(26px,3.5vw,39px)}
header a,.meta a{font-size:13px}.bar{z-index:2;padding:12px 0}.bar>*{line-height:1.4}
#result{font-size:14px;white-space:nowrap;margin-left:7px}
article{display:block;padding:22px 0 14px;scroll-margin-top:74px}
article details{border:0;padding:9px 0 0}article summary{color:var(--muted)}
.meta,.views{display:flex;flex-wrap:wrap;gap:6px 11px;align-items:center}
.meta{font-size:13px;color:var(--muted)}.meta a:first-of-type{font:600 15px Consolas,monospace}
.orig{margin-left:auto}.change{margin:5px 0 10px}.change strong{margin-right:12px;color:var(--ice)}
.views{margin:0 0 9px;gap:6px}.views button,.views small{font:13px/1.4 Consolas,"Microsoft YaHei UI",monospace}
.views button{padding:5px 9px;overflow-wrap:anywhere}
#stroke{min-width:110px;flex:1;accent-color:var(--ice);cursor:pointer}#counter{font-variant-numeric:tabular-nums;min-width:82px}
.pair{gap:10px;grid-template-columns:minmax(0,1fr) minmax(0,1fr)}
.pair a{display:block;position:relative;cursor:zoom-in}.pair span{position:absolute;top:10px;left:10px;
background:#0d1115e8;box-shadow:0 1px 5px #0004;padding:3px 10px;border-radius:4px;font-size:13px;font-weight:600}
.before span{color:var(--hot)}.after span{color:var(--ice)}
.empty{display:grid;place-content:center;aspect-ratio:16/9;background:#1a1f25;color:var(--muted);text-align:center}
.note{margin:0 0 6px;font-size:14px}#none{padding:50px 0;text-align:center}
@media(max-width:940px){.bar{position:static}article{scroll-margin-top:8px}.bar input,.bar select{width:auto}}
@media(max-width:680px){.pair{grid-template-columns:1fr}.bar>*{flex:auto}.bar button{padding:8px}
.meta{gap:5px 8px}.bar input{width:100%}.note{font-size:13px}h3{font-size:17px}article{padding:17px 0}}
"""

SCRIPT = """
const byId = id => document.getElementById(id);
const items = [...document.querySelectorAll('article')];
const tabs = [...document.querySelectorAll('[data-group]')];
const area = byId('area'), query = byId('query'), bar = byId('bar');
let group = '';
function applyFilters(scroll) {
  for (const tab of tabs) tab.setAttribute('aria-pressed', String(tab.dataset.group === group));
  const words = query.value.trim().toLowerCase().split(/\\s+/);
  let visible = 0;
  for (const card of items) {
    const body = card.textContent.toLowerCase();
    card.hidden = Boolean((group && card.dataset.cat !== group) ||
      (area.value && card.dataset.area !== area.value) || !words.every(word => body.includes(word)));
    if (!card.hidden) visible++;
  }
  byId('none').hidden = visible > 0;
  byId('result').textContent = visible + ' / ' + items.length + ' 项';
  if (scroll && bar.getBoundingClientRect().top <= 0) bar.scrollIntoView();
}
function clearFilters(scroll) {
  group = ''; area.value = ''; query.value = ''; applyFilters(scroll);
}
for (const tab of tabs) tab.onclick = () => {group = tab.dataset.group; applyFilters(true)};
area.onchange = query.oninput = () => applyFilters(true);
byId('clear').onclick = () => clearFilters(true);
const stroke = byId('stroke');
if (stroke) {
  const shots = [...byId('Q07').querySelectorAll('.pair a')];
  stroke.oninput = () => {
    const name = stroke.value;
    byId('counter').textContent = '第 ' + name + ' 帧';
    for (const shot of shots) {
      const src = shot.getAttribute('href').split('/').slice(0, -1).join('/') + '/' + name + '.jpg';
      const img = shot.querySelector('img');
      img.src = shot.href = src;
      img.alt = (shot.classList.contains('before') ? '改前' : '改后') + ' · 第 ' + name + ' 帧';
      shot.setAttribute('aria-label', img.alt + '，打开原图');
    }
  };
  stroke.oninput();
}
for (const button of document.querySelectorAll('.views button')) {
  button.onclick = () => {
    const card = button.closest('article');
    for (const pick of card.querySelectorAll('.views button')) {
      pick.setAttribute('aria-pressed', String(button === pick));
      byId(pick.getAttribute('aria-controls')).hidden = button !== pick;
    }
  };
}
function revealHash() {
  if (!/^#Q\\d+$/.test(location.hash)) return;
  const card = byId(location.hash.slice(1));
  if (!card) return;
  if (card.hidden) clearFilters(false);
  card.scrollIntoView();
}
window.addEventListener('hashchange', revealHash);
applyFilters(false); revealHash();
"""


def build():
    data, base_style, rows = read_sweep()
    areas = data["areas"]
    cards, pending = [], []
    counts = Counter()
    matched = set()
    for row in rows:
        area = row["area"] if row["area"] in MAPS else "station"
        counts[row["cat"]] += 1
        counts[area] += 1
        frames = list(compare_frames(row, area))
        complete = {(old, new) for _, old, new in frames if old and new}
        if not complete:
            pending.append(row["id"])
        matched.update(complete)
        cards.append(article(row, areas, area, frames))

    title = "实机画面对照"
    summary = f"{len(rows)} 项调整　·　{len(matched)} 组关键画面对照　·　{len(rows)-len(pending)} 项有对照"
    if pending:
        summary += f"　·　{len(pending)} 项待复核"
    tabs = "".join(f'<button data-group="{k}">{k} · {escape(data["groups"][k][0])} '
                   f'{counts[k]}</button>' for k in ("A", "D"))
    options = "".join(f'<option value="{k}">{escape(areas[k])} · {counts[k]}</option>' for k in MAPS)
    document = f"""<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>REDSHIFT · A / D · {title}</title>
<style>{base_style}{STYLE}</style></head>
<body>
<header id="start"><b>REDSHIFT</b><a href="../sweep/index.html">全部巡检 ↗</a>
<a href="../../../tools/ad/README.md">改动与资料 ↗</a><a href="../../../tools/sweep/complete.md">原清单 ↗</a></header>
<h1>{title} <small>　A / D</small></h1>
<p class="front">{summary}</p>
<p class="note">标题沿用改前问题。切换机位可同步查看两侧，点击图片打开原图。计数按原清单选取的前后图去重，新增近景和划桨滑块的额外帧另计。人车与水面会随拍摄时间变化。</p>
<div class="bar" id="bar"><button data-group="">全部</button>{tabs}
<select id="area" aria-label="地图"><option value="">全部地图</option>{options}</select>
<input type="search" id="query" aria-label="搜索" placeholder="搜索编号、地名或机位">
<button id="clear">重置</button><span id="result" role="status"></span></div>
<p id="none" hidden>没有符合条件的条目，试试重置筛选。</p>
<main>{''.join(cards)}</main><div class="top"><a href="#start">返回顶部 ↑</a></div>
<script>{SCRIPT}</script></body></html>
"""
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "index.html").write_text(document, encoding="utf-8")
    print(f"A={counts['A']} D={counts['D']} paired={len(matched)} pending={pending}")


if __name__ == "__main__":
    build()
