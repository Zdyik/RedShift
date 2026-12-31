"""Build the local B/C comparison page. Run again after a new capture batch."""

from collections import Counter
from html import escape
import json
import os
from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[2]
SWEEP = ROOT / "qa/evidence/sweep"
OUT = SWEEP.parent / "bc"
CHECKLIST = ROOT / "tools/sweep/complete.md"
MAPS = ("vesper", "jing", "brumere", "station", "ship")

# A change describes the implementation. Only the presence of a matching image
# is counted here. The images do not certify behaviour in motion.
CHANGES = {
    "Q01": "把窗后房间和街景反射分开处理，按视线区分天花板、窗帘与地面。横移时留意灯和帘脚的位置。",
    "Q09": "让木格、窗纸和后方陈设分层显示。近看格栅边缘，斜看窗框遮挡。",
    "Q13": "以窗洞为基准计算视线落点，后墙保留室内陈设图，侧墙、顶灯、窗帘与街景反光分别处理。",
    "Q28": "用视线的反射方向求行星轮廓，给夹层玻璃加一道偏弱的次反射。飞掠时留意密封条旁的云层，入坞后恢复机库环境。",
    "Q32": "把点状白斑换成顶灯和对面墙的柔和反光。加入深色柜背、层板压边与药瓶环标，侧移时能看到标签被玻璃遮挡。",
    "Q45": "调整雨滴扰动和湿路反光。用东岸连续帧核对波纹边缘、消退速度和积水范围。",
    "Q62": "给六类店铺分别布置两组商品，表盘、仪表和罐瓶分前后摆放，保留层板与橱窗深处的遮挡。",
    "Q64": "坡面玻璃按角度反光，屋脊和檩条有支撑与投影，烟囱根部补上泛水板。",
    "Q90": "冰层固定在河道上，浅裂隙、深裂隙与表面磨痕分层，岸边逐渐积霜。横移三个机位，观察裂纹和远处建筑反光的相对移动。",
    "Q05": "调整花槽附近的灯色衰减与地面反光，分别检查湿砖和积水中的绿色亮斑。",
    "Q11": "调整檐下暗部照明。切换同一机位的昼夜画面，比较红漆、木材和窗纸的明暗。",
    "Q20": "按灯槽的真实长度和顶檐遮挡估算侧墙受光。原基准里的黑斑已经较弱，这一轮主要减轻墙中段的暗带与顶檐的亮带。",
    "Q25": "让舱内照明随跃迁脉冲变化。按采样时刻切换画面，核对仪表台的亮起和回落。",
    "Q37": "按街区与楼栋组织商业灯色，区分亮窗、暗窗与室内遮挡。静帧只能检查当下的配色。",
    "Q38": "线路图与金属外壳分开着色，屏面改用柔和的防眩反射。横移核对线路和文字。",
    "Q51": "分开青灯光芯、灯罩和支座的明暗，切换日夜查看灯脚附近的受光。",
    "Q68": "两处背墙法线朝外，换灰材质后仍接近全黑。按顶灯位置、侧墙灯和地面反光补上受光，保留顶边和踢脚处的遮挡。",
    "Q77": "种荚分出叶脉、瓣片和种仁，晶体用错开的刻面露出暖芯，压低后排容器的光环。切到关辉光机位核对轮廓、底盘和标牌。",
}

# Dedicated B/C retakes include identical filenames on both sides.
PULSE_MS = (50, 360, 740, 1100, 1550, 1980, 2180, 2460)
RETAKES = {
    "Q20": ("station", ["sleep", "sleep_side", "room9"]),
    "Q25": ("flight", ["charge", "jump"] + [f"pulse_{ms:04d}" for ms in PULSE_MS] + ["approach"]),
    "Q28": ("flight", ["flyby", "parked", "wing"]),
    "Q32": ("ship", ["ship_med_cabinet", "ship_med_side-1", "ship_med_side1", "ship_medbay"]),
    "Q68": ("station", ["D0_stop_06_reverse", "D0_stop_07_reverse", "D0_stop_06_wide"]),
    "Q77": ("station", ["M2_stop_04_wide", "M2_stop_04_bare", "M2_stop_05_wide", "M2_stop_05_bare"]),
    "Q90": ("station", ["R6_garden393", "R6_stop_03_wide", "R6_garden464", "R6_ice0", "R6_ice1", "R6_ice2"]),
}

BEFORE = {
    "Q01": ["neon_after/jamb.png", "neon_after/glazing.png"],
    "Q05": ["vesper/gardens_rain_walk.jpg"],
    "Q09": ["jing/capital_gable.jpg", "jing/capital_house.jpg"],
    "Q11": ["jing/capital_house.jpg", "jing/capital_entry_night.jpg"],
    "Q13": ["../ad/brumere/brume_iron.png", "../ad/brumere/brume_return.png"],
}

# Extra views are after-only. Never present a shift or a time change as
# evidence of a before/after difference.
def shift(name, ext="jpg"):
    if ext == "png":
        return [f"{name}_shift{i}.png" for i in (-2, 0, 2)]
    return [f"{name}_shift-1.jpg", name + ".jpg", f"{name}_shift1.jpg"]


EXTRAS = {
    "Q01": [("窗边横移", shift("jamb", "png"))],
    "Q05": [("花槽横移", shift("gardens_rain_walk"))],
    "Q09": [("侧窗视角", ["capital_gable.jpg", "capital_gable_side.jpg"])],
    "Q11": [("民居昼夜", ["capital_house.jpg", "capital_house_alternate.jpg"]),
            ("入口昼夜", ["capital_entry_night_alternate.jpg", "capital_entry_night.jpg"])],
    "Q13": [("铁栏窗横移", shift("brume_iron", "png")), ("转角窗横移", shift("brume_return", "png"))],
    "Q25": [("星际航段退出跃迁", [f"arrival_{i:02d}.jpg" for i in range(8)])],
    "Q38": [("线路屏横移", shift("market_entrance"))],
    "Q45": [("东岸雨景", [f"rain_{i:02d}.jpg" for i in range(48)]), ("湿路横移", shift("shore_rail"))],
    "Q51": [("太虚宫昼夜", ["capital_isle.jpg", "capital_isle_alternate.jpg"])],
    "Q68": [(f"D0 出口 {n} 材质诊断", [f"D0_stop_0{n}_{mode}.jpg" for mode in ("normals", "grey", "reverse")]) for n in (6, 7)],
    "Q32": [("药品陈列", ["ship_med_labels.jpg"])],
}


def read_sweep():
    source = (SWEEP / "index.html").read_text(encoding="utf-8")
    data, _ = json.JSONDecoder().raw_decode(source.split("const data=", 1)[1].lstrip())
    css = source.split("<style>", 1)[1].split("</style>", 1)[0]
    entries = {row["id"]: row for row in data["rows"] if row["cat"] in ("B", "C")}
    # Preserve the checklist's category and priority order, even if checkboxes
    # are later ticked in the source Markdown.
    doc = CHECKLIST.read_text(encoding="utf-8")
    rows = []
    for cat, body in re.findall(r"^## ([BC])　(.*?)(?=^## |\Z)", doc, re.M | re.S):
        for key in re.findall(r'^<a id="(Q\d+)"></a>', body, re.M):
            row = entries[key]
            if row["cat"] != cat:
                raise ValueError(f"{key} category mismatch between checklist and sweep")
            rows.append(row)
    if Counter(r["id"] for r in rows) != Counter(entries.keys()) or set(entries) != set(CHANGES):
        raise ValueError("B/C entries in complete.md, sweep/index.html and CHANGES must match")
    return data, css, rows


def image_path(path):
    if path.is_file() and path.stat().st_size:
        return Path(os.path.relpath(path, OUT)).as_posix()
    return ""


def compare_frames(row, area):
    key = row["id"]
    if key in RETAKES:
        folder, names = RETAKES[key]
        for name in names:
            path = Path(folder) / f"{name}.jpg"
            yield name, image_path(OUT / "before" / path), image_path(OUT / path)
        return
    for url in BEFORE.get(key, row["urls"]):
        before = SWEEP / url
        # Original tour is the baseline except where a newer capture
        # explicitly superseded it (neon, or A/D brick and rail work).
        if key == "Q13" and not image_path(before):
            before = SWEEP.parent / "relief2/after" / before.name
        yield before.stem, image_path(before), image_path(OUT / area / before.name)


def supplemental(key, area):
    for i, (name, files) in enumerate(EXTRAS.get(key, [])):
        directory = RETAKES[key][0] if key in RETAKES else area
        sources = [image_path(OUT / directory / file) for file in files]
        if not all(sources):
            yield f'<p class="note">改后补拍 · {name} · 待补齐</p>'
            continue
        play = '<button type="button">播放</button>' if len(files) == 48 else ""
        captions = [f"第 {j+1} 帧" for j in range(len(files))]
        if len(files) == 1:
            yield f'<details><summary>改后补拍 · {name}</summary><div class="pair">{image(sources[0], "改后", name)}</div></details>'
            continue
        if "材质诊断" in name:
            captions = ["局部法线", "中灰材质", "补光后"]
        elif "退出跃迁" in name:
            captions = ["跃迁 1.83 秒", "跃迁 2.23 秒", "峰值 2.53 秒", "退出瞬间",
                        "退出后 0.13 秒", "退出后 0.30 秒", "退出后 0.47 秒", "退出后 0.77 秒"]
        elif "昼夜" in name:
            captions = ["日间", "夜间"]
        elif "横移" in name:
            captions = ["机位 1", "机位 2", "机位 3"]
        elif "视角" in name:
            captions = ["原机位", "侧移"]
        ident = f"{key}-extra-{i}"
        shots = escape(json.dumps(list(zip(sources, captions)), ensure_ascii=False))
        yield f"""<details class="sequence" data-shots="{shots}">
<summary>改后补拍 · {name} · {len(files)} 张</summary>
<div class="views">{play}<input id="{ident}" aria-label="{name}" type="range"
min="0" max="{len(files)-1}" value="0"><output for="{ident}">{captions[0]}</output></div>
<div class="pair">{image(sources[0], "改后", captions[0])}</div></details>"""


def caption_for(name):
    if name.startswith("pulse_"):
        return f"跃迁 {int(name[6:]) / 1000:.2f} 秒"
    if name.endswith("_bare"):
        return name + " · 关辉光"
    if name.startswith("R6_ice"):
        return name + " · 横移"
    return {"charge": "充能", "jump": "跃迁", "approach": "跃迁前 · 靠站进近"}.get(name, name)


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
    details = "".join(supplemental(key, area))
    selected = next((i for i, (_, old, new) in enumerate(frames) if old and new), 0)
    buttons, pairs = [], []
    for i, (name, old, new) in enumerate(frames):
        caption = caption_for(name)
        if not (old and new):
            caption += " · 待复核"
        pair_id = f"{key}-{i}"
        if len(frames) > 1:
            buttons.append(f'<button data-photo="{name}" title="{name}" aria-controls="{pair_id}" aria-pressed="{str(i == selected).lower()}">'
                           f'{escape(caption)}</button>')
        else:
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
.sequence input{min-width:110px;flex:1;accent-color:var(--ice);cursor:pointer}
.sequence output{font:13px Consolas,monospace;font-variant-numeric:tabular-nums}
.sequence .pair{grid-template-columns:1fr}.sequence summary{margin-bottom:8px}
article .sequence summary{color:var(--ice)}.sequence .views button{min-width:64px}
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
  stopActive();
  for (const tab of tabs) tab.setAttribute('aria-pressed', String(tab.dataset.group === group));
  const words = query.value.trim().toLowerCase().split(/\\s+/);
  let visible = 0;
  for (const card of items) {
    const body = (card.textContent + ' ' + [...card.querySelectorAll('[data-photo]')].map(b => b.dataset.photo).join(' ')).toLowerCase();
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
// Only the displayed frame is attached to the DOM, even for the rain sequence.
let stopActive = () => {};
for (const seq of document.querySelectorAll('.sequence')) {
  const shots = JSON.parse(seq.dataset.shots);
  const slide = seq.querySelector('input'), play = seq.querySelector('button');
  const photo = seq.querySelector('a'), img = photo.querySelector('img');
  let timer = null;
  function show() {
    const [src, title] = shots[slide.valueAsNumber];
    img.src = photo.href = src;
    img.alt = '改后 · ' + title;
    photo.setAttribute('aria-label', img.alt + '，打开原图');
    seq.querySelector('output').textContent = title + ' · ' + src.split('/').pop();
  }
  function stop() {
    clearInterval(timer);
    timer = null;
    if (play) play.textContent = '播放';
  }
  slide.oninput = () => { stop(); show(); };
  seq.ontoggle = () => seq.open ? show() : stop();
  if (play) play.onclick = () => {
    if (timer !== null) return stop();
    stopActive();
    stopActive = stop;
    play.textContent = '暂停';
    timer = setInterval(() => {
      slide.value = (slide.valueAsNumber + 1) % shots.length;
      show();
    }, 1000 / 12);
  };
}
document.addEventListener('visibilitychange', () => { if (document.hidden) stopActive(); });
for (const button of document.querySelectorAll('[data-photo]')) {
  button.onclick = () => {
    const card = button.closest('article');
    for (const pick of card.querySelectorAll('[data-photo]')) {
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
                   f'{counts[k]}</button>' for k in ("B", "C"))
    options = "".join(f'<option value="{k}">{escape(areas[k])} · {counts[k]}</option>' for k in MAPS)
    document = f"""<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>REDSHIFT · B / C · {title}</title>
<style>{base_style}{STYLE}</style></head>
<body>
<header id="start"><b>REDSHIFT</b><a href="../sweep/index.html">全部巡检 ↗</a>
<a href="../../../tools/bc/README.md">改动与资料 ↗</a><a href="../../../tools/sweep/complete.md">原清单 ↗</a></header>
<h1>{title} <small>　B / C</small></h1>
<p class="front">{summary}</p>
<p class="note">标题沿用改前问题。切换机位同步查看两侧，点图可打开原图。画面对照按文件对去重，每项至少一对才计入有对照。改后补拍单列，雨景以每秒 12 帧预览。</p>
<p class="note">部分基准沿用历次巡检，天气、行人与动画时刻可能不同。静帧和关键帧无法证明连续运动、曝光锁定或逐层开关的检查结果，复核要求见各项下方。</p>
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
    print(f"B={counts['B']} C={counts['C']} paired={len(matched)} pending={pending}")


if __name__ == "__main__":
    build()
