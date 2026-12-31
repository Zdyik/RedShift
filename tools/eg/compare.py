"""Build a local E/G review, pairing only matching captures under eg/before/ and eg/."""
from collections import Counter
from html import escape
import json
from pathlib import Path
import re


ROOT = Path(__file__).resolve().parents[2]
SWEEP = ROOT / "qa/evidence/sweep"
OUT = SWEEP.parent / "eg"
CHECKLIST = ROOT / "tools/sweep/complete.md"
MAPS = ("vesper", "jing", "brumere", "station", "ship")
ZONES = dict(market="Glass Market", kiln="Kiln Harbour", zenith="Zenith",
             afterglow="Afterglow", gardens="Rain Gardens", brass="Old Brass")
ANGLES = dict(vista="俯瞰", rise="楼群", walk="街口", shop="店面")
LOBBY = dict(penthouse="顶层", lobby="门厅", lift="电梯", entrance="入口")
STOPS = ["00_belford", "01_cinderwick", "02_verdant", "03_starminster", "04_capehaven"]
ENGINES = dict(cruise="巡航", bare="巡航 · 关辉光", cold="冷机", start="点火",
               idle="怠速", full="全推力", coast="滑行", stop="关机")

CHANGES = {
    "Q10": "沿路分出茶摊、布行、香座和货栈，重排树池与过街花砖。看门前的车辙、茶水与踩踏是否对应活动区。",
    "Q21": "四桌分设阅读、回收、摆台和甜点服务。对比托盘、餐具、水痕和双层点心架。工作台补了摊开的样册和观测器材。",
    "Q22": "主立面区分设备、转换、住宅、种植与顶层。热交换器对齐设备层，侧翼和远景按同一地址安排灯路和百叶。",
    "Q27": "按舷侧给 28 块检修板编号。检查 5 块替换件和 7 块高频使用区上的磨损、包胶扶手和回执灯。",
    "Q29": "驾驶席补上固定座、供电检修槽和沿舷布置的斜面仪表。用反向机位检查座椅后方的连接。",
    "Q31": "船长室放航图、皮面卷册和档案盒，餐厅留散放的薄册和书挡。",
    "Q43": "六区各有一套吊灯和接待布置，调整休息区朝向和展台。顶层按街区用途分别布置咖啡吧、货件架、望远镜、打碟台、育苗架和修钟台。",
    "Q63": "五站分别按邮运、管件吊装、苗圃、天文仪器与码头绞盘布置候车区、进站货台和雨棚。",
    "Q74": "八块屏幕按需更新。将六类工位的读数分别关联到灌溉、涂装、鱼群、扫描、电网与转速、星图投影，另拍运行状态。",
    "Q76": "按朝向、楼层和房号分配双屏校色、左屏选片与右屏校样。比较三层的纸稿、器材、座位角度与书架。",
    "Q85": "正向看桥面，反向看门厅。Pearl Locks 设候船廊和钟表，Coral Pier 有双筒镜和扇形珊瑚支架，Kelp Gardens 布置育苗槽、灌溉管线与灯架。",
    "Q36": "货架按重量和取用顺序重排，增加绑带、卡扣、油壶接液盘和空托位。",
    "Q04": "旧清单中的飞车已由道路车辆取代。这次给七种车身分别补护板、悬挂或扩散器。用同一辆 KARST 对照三档距离，跟车看制动灯反光。",
    "Q26": "主喷口分出中空齿圈、内衬和喉口。按推力调节喷焰、粒子和熄火余热。巡航机位可切换辉光。",
    "Q39": "按车厢区分照明与乘客分布。根据视角分开车窗、座椅、顶灯与对面窗口，校准近远两套车身的高度、分窗与车门。",
    "Q70": "展机与机坪共用扭转叶片、分层轮毂、空腔导流罩、支索和铆接件。补拍两处风扇近景。",
    "Q73": "前级 19 片转子、后级 27 片导叶与检修环分层。压低灯光亮度，用轮毂标记观察加速。连续帧直接将原场景切到联机状态，未走解谜流程。",
}

# Preserve the camera order within each issue. A comparison and a temporal
# sequence are different evidence: never pair frame n with frame n+1.
VIEWS = {
    "Q10": ("jing", [f"street_{i}" for i in range(1, 5)] + ["capital_gallery", "capital_market"]),
    "Q21": ("station", ["D0_supper", "D0_reset", "D0_booth", "D0_pub", "R3_drawing"]),
    "Q22": ("station", ["R3_blocks", "R3_levels", "R3_avenue"]),
    "Q27": ("ship", ["ship_corridor", "ship_hatch", "ship_release", "ship_upper_return"]),
    "Q29": ("ship", ["ship_bridge_entry", "ship_bridge", "ship_bridge_reverse"]),
    "Q31": ("ship", ["ship_captain_books", "ship_mess_shelf"]),
    "Q43": ("vesper", [f"{zone}_{view}" for view in LOBBY for zone in ZONES]),
    "Q63": ("brumere", [f"{city}_{view}" for view in ("platform", "dispatch", "canopy") for city in STOPS]),
    "Q74": ("station", ["D1_vitals_control", "D1_dynamo_control", "D0_canopy_control",
                        "D1_aqua_control", "D1_parallax_control", "D0_dry_dock_control"]),
    "Q76": ("station", ["M2_tower_01", "M2_tower_08", "M2_tower_15", "R3_tower_04"]),
    "Q85": ("station", [f"R4_stop_0{i}{suffix}" for suffix in ("", "_reverse")
                        for i in (2, 3, 4)] + ["R4_landmark"]),
    "Q36": ("ship", ["ship_hold_supplies", "ship_hold_crates"]),
    "Q04": ("vesper", ["chassis_near", "chassis_mid", "chassis_far"]),
    "Q26": ("flight", [f"thrust_{key}" for key in ENGINES]),
    "Q39": ("vesper", ["train_near", "train_mid", "train_far", "market_train", "market_rail"]),
    "Q70": ("station", ["D0_dry_dock_pipit", "D0_stop_08_wide", "D0_dry_dock_control"]),
    "Q73": ("station", ["D1_dynamo_turbine", "D1_dynamo_side", "D1_dynamo_interior"]),
}
MOTION = {
    "Q04": ("制动跟车", 30, [f"vesper/chassis_motion_{i:02}.jpg" for i in range(30)]),
    "Q39": ("列车通过", 30, [f"vesper/train_motion_{i:02}.jpg" for i in range(30)]),
    "Q73": ("涡轮运转", 20, [f"station/D1_spin_{i:02}.jpg" for i in range(120)]),
}
EXTRA = {"Q21": ["D0_clear"],
         "Q26": ["ignition", "depart", "escape", "chase", "rings"],
         "Q74": [name.replace("_control", "_active") for name in VIEWS["Q74"][1]],
         "Q70": ["D0_fan", "D0_pad_fan"]}
for name in ("vista3", "shop0", "rise4"):
    MOTION[name] = (f"{list(ZONES.values())[int(name[-1])]} · {ANGLES[name[:-1]]}", 12,
                    [f"neon/{name}.jpg"] + [f"neon/{name}_{i:03}.jpg" for i in range(1, 144)])


def read_sweep():
    html = (SWEEP / "index.html").read_text(encoding="utf-8")
    data, _ = json.JSONDecoder().raw_decode(html.split("const data=", 1)[1].lstrip())
    css = html.split("<style>", 1)[1].split("</style>", 1)[0]
    entries = {r["id"]: r for r in data["rows"] if r["cat"] in ("E", "G")}
    doc = CHECKLIST.read_text(encoding="utf-8")
    rows = []
    for cat, body in re.findall(r"^## ([EG])　(.*?)(?=^## |\Z)", doc, re.M | re.S):
        for key in re.findall(r'^<a id="(Q\d+)"></a>', body, re.M):
            if entries[key]["cat"] != cat:
                raise ValueError(f"Category mismatch for {key}")
            rows.append(entries[key])
    if Counter(r["id"] for r in rows) != Counter(entries.keys()) or not entries.keys() == VIEWS.keys() == CHANGES.keys():
        raise ValueError("E/G entries must match in complete.md, sweep/index.html, VIEWS and CHANGES")
    return data, css, rows


def present(name):
    path = OUT / name
    return name if path.is_file() and path.stat().st_size else ""


def capture(folder, name):
    path = f"{folder}/{name}.jpg"
    return dict(name=name, before=present("before/" + path), after=present(path))


def caption(name):
    head, _, tail = name.partition("_")
    if name == "D0_clear":
        return "改后补拍 · 餐后回收"
    if name in EXTRA["Q26"]:
        return "改后补拍 · " + dict(ignition="机库点火", depart="离台", escape="出舱",
                                   chase="追飞", rings="入环")[name]
    if name.endswith("_active") or name.endswith("_fan"):
        return "改后补拍 · " + name
    if tail in LOBBY:
        return f'{ZONES[head]} · {LOBBY[tail]}'
    if head == "thrust":
        return ENGINES[tail]
    if tail in {"near", "mid", "far"}:
        return {"near": "近景", "mid": "中景", "far": "远景"}[tail]
    if head == "street":
        return f"街段 {tail}"
    if head.isdecimal():
        city, _, view = tail.partition("_")
        return city.capitalize() + " · " + dict(platform="站台", dispatch="货台", canopy="雨棚")[view]
    return {"market_train": "街口", "market_rail": "桥下"}.get(name, name)


def card(row, areas, group, views):
    key, cat, priority = row["id"], row["cat"], row["p"]
    source = areas[row["area"]]
    if row["area"] != group:
        source = areas[group] + " " + source
    buttons = []
    for index, shot in enumerate(views):
        name = shot["name"]
        pending = "" if shot.get("extra") or shot["before"] and shot["after"] else " · 待补"
        buttons.append(f'<button data-index="{index}" title="{name}">{escape(caption(name))}{pending}</button>')
    return f"""<article id="{key}" data-cat="{cat}" data-area="{group}">
<div class="meta"><mark class="{priority}">{priority}</mark><a href="#{key}">{key}</a>
<span>{cat}　{escape(source)}</span><a class="orig" href="../sweep/index.html#{key}">原记录 ↗</a></div>
<h3>{escape(row["title"])}</h3><p>{escape(CHANGES[key])}</p>
<div class="choices" aria-label="{key} 机位">{''.join(buttons)}</div>
<div class="pair"><figure></figure><figure></figure></div>
<div class="motion"></div>
<details><summary>原图观察与复核方法</summary>
<p>{escape(row["seen"])}</p><p><span class="label">复核</span>{escape(row["check"])}</p></details>
</article>"""


def build():
    data, base_style, rows = read_sweep()
    counts, cards, shots, clips = Counter(), [], {}, {}
    pairs = set()
    missing = []
    for row in rows:
        key = row["id"]
        group = row["area"] if row["area"] in MAPS else "station"
        counts[group] += 1
        counts[row["cat"]] += 1
        folder, names = VIEWS[key]
        shots[key] = [capture(folder, name) for name in names]
        for view in shots[key]:
            if view["before"] and view["after"]:
                pairs.add(view["after"])
            else:
                missing.append(view["name"])
        for name in EXTRA.get(key, []):
            if present(f"{folder}/{name}.jpg"):
                shots[key].append(dict(name=name, after=present(f"{folder}/{name}.jpg"), extra=True, before=""))
        cards.append(card(row, data["areas"], group, shots[key]))
    neon = {f"{angle}{i}": capture("neon", f"{angle}{i}") for i in range(len(ZONES)) for angle in ANGLES}
    n_neon = sum(bool(v["before"] and v["after"]) for v in neon.values())
    for key, (title, fps, paths) in MOTION.items():
        if all(present(p) for p in paths):
            clips[key] = dict(title=title, fps=fps, paths=paths)
    summary = f"{len(rows)} 项　·　{len(pairs)} 组画面对照　·　另有 {n_neon} 组夜景　·　{len(clips)} 段实机连续帧"
    if missing:
        summary += f"　·　{len(missing)} 组待补"
    tabs = "".join(f'<button data-group="{k}">{k} · {escape(data["groups"][k][0])} {counts[k]}</button>'
                   for k in ("E", "G"))
    options = "".join(f'<option value="{k}">{escape(data["areas"][k])} · {counts[k]}</option>' for k in MAPS)
    zones = "".join(f'<button data-zone="{i}">{zone}</button>' for i, zone in enumerate(ZONES.values()))
    angles = "".join(f'<button data-angle="{k}">{v}</button>' for k, v in ANGLES.items())
    players = "".join(f'<button data-clip="{key}">{escape(clip["title"])}</button>'
                      for key, clip in clips.items() if key in neon)
    video = ('<a href="vesper.mp4" target="_blank" rel="noopener">旧版 36 秒灯带录像 ↗</a>'
             if present("vesper.mp4") else "")
    glass_links = " · ".join(f'<a href="{path}" target="_blank" rel="noopener">{label} ↗</a>'
                             for path, label in (("windows.jpg", "彩窗初稿与灯带版"), ("led.jpg", "灯带版相隔 5.4 秒"))
                             if present(path))
    payload = json.dumps(dict(neon=neon, views=shots, clips=clips), ensure_ascii=False, separators=(",", ":"))
    style = Path(__file__).with_name("compare.css").read_text(encoding="utf-8")
    script = Path(__file__).with_name("compare.js").read_text(encoding="utf-8")
    html = f"""<!doctype html>
<html lang="zh-CN"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>REDSHIFT · E / G · 实机画面对照</title>
<style>{base_style}{style}</style></head><body>
<header id="start"><b>REDSHIFT</b><a href="../sweep/index.html">全部巡检 ↗</a>
<a href="../../../tools/eg/README.md">改动与资料 ↗</a><a href="../../../tools/sweep/complete.md">原清单 ↗</a></header>
<nav class="latest" aria-label="维斯珀新版本"><b>维斯珀 · 霓虹街景与落地窗</b><a href="../lighting/vesper.html">六区街景 ↗</a><a href="../lighting/vesper.html#glass">落地窗对照 ↗</a><a href="../lighting/crossing.mp4" target="_blank" rel="noopener">新版 24 秒实录 ↗</a></nav>
<h1>实机画面对照 <small>　E / G</small></h1>
<p class="front">{summary}</p>
<div class="bar" id="bar"><button data-group="">全部</button><button data-group="neon">旧版霓虹</button>{tabs}
<select id="area" aria-label="地图"><option value="">全部地图</option>{options}</select>
<input type="search" id="query" aria-label="搜索" placeholder="搜索编号、地名或机位">
<button id="clear">重置</button><span id="result" role="status"></span></div>
<main>
<section id="neon" data-cat="neon" data-area="vesper">
<div class="meta"><a href="#neon">维斯珀</a>　灯带旧版存档　<a href="../lighting/vesper.html">前往新版霓虹街景 ↗</a></div>
<div class="showcase">
<div><div id="night" class="pair"><figure></figure><figure></figure></div><div id="controls"></div></div>
<aside><h2 id="scene"></h2>
<div class="choices" aria-label="街区">{zones}</div>
<h4>机位</h4><div class="choices" aria-label="机位">{angles}</div>
<h4>同机位对照</h4><div class="choices" aria-label="同机位对照">
<button data-mode="before">改前</button><button data-mode="after">改后</button><button data-mode="both">并排</button></div>
<div {'hidden' if not players else ''}><h4>连续实录 · 每秒 12 帧</h4>
<div class="choices" aria-label="夜景实录">{players}</div></div>
{video}
<p>{glass_links}</p>
<p class="note">这组存档记录了早期灯带方案。切换街区保留当前机位，点图打开原图。</p>
<a href="../lighting/vesper.mp4" target="_blank" rel="noopener">上轮强内透录像 ↗</a>
</aside></div></section>
<p id="guide" class="note">标题沿用改前问题。点选机位可同步切换两侧，点图打开原图。对照按同名机位去重。固定时间步采集的连续帧用于检查动作，无法衡量运行帧率。</p>
{''.join(cards)}
<p id="none" hidden>没有符合条件的条目，试试重置筛选。</p>
</main><div class="top"><a href="#start">返回顶部 ↑</a></div>
<template id="photo"><a target="_blank" rel="noopener"><img loading="lazy" decoding="async"><span></span></a></template>
<template id="player"><div class="controls"><button type="button">播放</button><input type="range" min="0" value="0"><output></output></div></template>
<script>const media={payload};\n{script}</script></body></html>"""
    OUT.mkdir(parents=True, exist_ok=True)
    (OUT / "index.html").write_text(html, encoding="utf-8")
    print(f"E={counts['E']} G={counts['G']} paired={len(pairs)} neon={n_neon} clips={list(clips)} missing={missing}")


if __name__ == "__main__":
    build()
