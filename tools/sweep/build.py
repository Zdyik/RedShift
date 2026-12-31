"""Build the offline REDSHIFT audit. No external packages, network or game launch."""
from collections import Counter
from pathlib import Path
import csv
import json
import re
import sys

here = Path(__file__).resolve().parent
out = here.parents[1] / "qa/evidence/sweep"
old = here.parent / "relief2"
groups = {
    "A": ("结构、厚度与接触", "先查穿插和悬空，再看物体靠什么连接、在哪里承重。用正侧面和贴地镜头验证。"),
    "B": ("玻璃、反射与透视", "横移镜头，分开观察反射、透过玻璃的空间和表面痕迹。重点排查一张图同时承担三种深度。"),
    "C": ("光源、受光与曝光", "锁定曝光，分别检查自发光、直接光、反弹光与辉光。黑墙先查法线和遮挡。"),
    "D": ("材质、工艺与使用痕迹", "看受力面、经常抓握处和雨水路径。先确认材料和制造工艺，再决定划痕与沉积的位置。"),
    "E": ("模块重复与空间用途", "沿同一条路线并排比较不同楼层、房间和城市，保留制式部件，改变使用状态。"),
    "F": ("植被、地貌与水岸", "对照生长、冲刷、风积和踩踏方向，优先检查树根入土、岸边和沙雪过渡。"),
    "G": ("载具、机械与动态反馈", "用停机、启动、运行的同机位序列验证运动、发光和周围表面的反馈。"),
    "H": ("远景、细节切换与边界", "在固定视角下由近及远再返回，检查中尺度结构、雾和远景替代模型的交接。"),
}
decks = dict(D0="Concourse", D1="Dock Control", M2="Trade Canyon", R3="Cedar Rise",
             R4="Tideglass", R5="Ember Mesa", R6="Aurora Vale")
maps = dict(vesper="维斯珀", jing="镜岚", brumere="布吕梅尔", station="空间站", ship="飞船与轨道")
areas = {**maps, **{k:k+" · "+v for k,v in decks.items()}}
landmarks = dict(M2=("Meridian Exchange",34), R3=("Sakura Hall",25), R4=("Pelagic Institute",32),
                 R5=("Solstice Foundry",29), R6=("Polar Observatory",35))
def read(path):
    return path.read_text(encoding="utf-8-sig").strip()
def map_key(area):
    return "station" if area in decks else area
def frame(area, name):
    return map_key(area)+"/"+name+".jpg"
def validate(paths):
    for url in paths:
        path = out / url
        assert path.is_file() and path.stat().st_size > 128, url

# Retain the 28 previous items and all their original references.
rows = []
def add(area, priority, cat, title, seen, check, urls, status="本轮新增"):
    validate(urls)
    idx = len(rows)+1
    assert priority in ["P0","P1","P2"] and cat in groups and area in areas
    rows.append(dict(id=f"Q{idx:02}", area=area, p=priority, cat=cat, title=title,
                     seen=seen, check=check, urls=urls, status=status))

sections = read(old/"audit.md").split("\n## ")[2:]
assert len(sections) == len(maps)
for name, cats, section in zip(maps, ("BDHGCF","AHBECA","BDDHFF","ACEEDF","CGEB"), sections):
    header, *items = section.split("\n- [ ] ")
    assert header.startswith(maps[name]) and len(items)==len(cats)
    for i, (cat, item) in enumerate(zip(cats,items)):
        headline, seen, check, test, proof = item.strip().split("\n  - ")
        p, title = headline.strip("*").split("　")
        urls = ["../relief2/"+u for u in re.findall(r"\]\(\.\./\.\./qa/evidence/relief2/([^)]+)\)",proof)]
        assert urls
        check = check.split("　",1)[1]+" "+test.split("　",1)[1]
        area, status = name, "上轮待复核"
        if name=="station" and i==0:
            area, status = "D0", "本轮复现"
            urls.insert(0,"station/D0_jobs.jpg")
        if name=="vesper":
            status = "改后对照"
            urls[:0] = [["neon_after/jamb.png","neon_after/glazing.png"],["neon_after/terraces.png"],
                        ["neon_after/ledge.png"],["neon_after/vesper_base.png"],
                        ["vesper/gardens_rain_walk.jpg"],["vesper/close_ledge.jpg"]][i]
            seen = "上轮记录 · "+seen
        add(area,p,cat,title,seen,check,urls,status)
assert len(rows)==28
for row in csv.DictReader(read(here/"findings.tsv").splitlines(),delimiter="\t"):
    a = row["area"]
    add(a,row["priority"],row["category"],row["title"],row["observation"],row["check"],
        [frame(a,k) for k in row["frames"].split()])
assert len({r["title"] for r in rows})==len(rows)

# Directory coverage must include both views and the whole landmark stack.
stops = {}
for line in read(out/"stops.tsv").splitlines():
    key, title, desc, pos = line.split("\t")
    assert key not in stops
    stops[key] = (title,desc,pos)
    validate([frame("station",key+s) for s in ("","_reverse")])
frames = []
for k in maps:
    for path in sorted((out/k).glob("*.jpg")):
        key = path.stem
        area = key.split("_")[0] if k=="station" else k
        assert area in areas
        stop = re.match(r"^(\w\d_stop_\d+)",key)
        caption = ""
        if stop:
            label, desc, pos = stops[stop[1]]
            caption = label+" · "+desc+" "+pos
        if "_tower_" in key and area in landmarks:
            caption = landmarks[area][0]+" · "+str(int(key[-2:]))+" 层"
        frames.append([area,frame(area,key),caption])
validate([f[1] for f in frames])
counts = Counter(f[0] for f in frames)
places = Counter(k[:2] for k in stops)
log = read(out/"station.log")
assert "DISTRICTS OK" in log and "SURVEY DONE" in log
coverage = []
for k, label in decks.items():
    ar, floors, n = map(int,re.search(r"TOTAL "+k+r" (\d+) addresses (\d+) storeys (\d+) stops",log).groups())
    assert n==places[k]
    building, total = landmarks.get(k,("—",0))
    validate([frame(k,f"{k}_tower_{i:02}") for i in range(1,total+1)])
    if total: validate([frame(k,k+"_skywalk")])
    coverage.append([k+" "+label,n,counts[k],ar,floors,building+(" · "+str(total)+" 层" if total else "")])
assert len(stops)==83
assert {int(m[1]) for _,url,_ in frames if (m:=re.search(r"_suite_(\d+)\.jpg",url))} >= set(range(13))
sites = [line.split("\t") for line in read(out/"jing_sites.tsv").splitlines()]
assert len({(x,y) for x,y,*_ in sites})==len(sites)==961
kinds = {s[-1] for s in sites if "_city_" not in s[-1]}
validate([frame("jing",key) for key in kinds])
assert len(kinds)==26
assert {name[:2] for name in [Path(f[1]).stem for f in frames if f[0]=="brumere"]} == {f"{i:02}" for i in range(9)}
checks = ["afterglow.mp4","vesper_compare.jpg","neon_shift.jpg","neon_after/later.png","neon_after/vista3.png"]
validate(checks)
stats = Counter(r["p"] for r in rows)
matrix = [[key,title,sum(r["cat"]==key for r in rows),
           *[sum(r["cat"]==key and map_key(r["area"])==k for r in rows) for k in maps]]
          for key,(title,_) in groups.items()]
scope = [
    f"维斯珀 {counts['vesper']} 张。六区街面、广场、公共塔楼、私楼窗型、高空和东岸。另有 30 张外观专项图和 18 秒固定时间步录像。558,828 个非广场地块做的是生成规则检查，未逐栋渲染。堤外与海床为巡检镜头。",
    f"镜岚 {counts['jing']} 张。绛京、澄江府、雁回关、霜山、梯田、古树和六类村落。核过 961 个聚落目录，958 个非主城地点按地域、村型和景观组合抽查了全部 26 种。",
    f"布吕梅尔 {counts['brumere']} 张。五城及 Rook Viaduct、North Junction、Copper Pines、Saltwater Bay。指定站点出生的结果不能直接外推至连续旅行。",
    f"空间站 {sum(counts[d] for d in decks)} 张。七层 83 处目录地点正反向，六个附属舱、五条高架连廊、13 类房间和五座地标逐层各一室，共 155 层。全站 {sum(c[3] for c in coverage):,} 个地址、{sum(c[4] for c in coverage):,} 层为生成统计。其余建筑按路段和类型抽样。",
    f"飞船与轨道 {counts['ship']} 张。停泊状态下的 44 个舱内机位、8 个外壳机位与 8 个轨道机位。启动与跃迁沿用旧专项图，未在本轮重跑。",
]

summary = f"{len(frames):,} 张巡检图 · {len(rows)-28} 项新增 · 28 项上轮记录 · {len(rows)} 项待复核与优化"
limits = ("当前巡检在维斯珀改完后进行。使用 Godot 4.8 Forward+ 固定机位，无角色美术评价。"
          "按独立文件计数，补拍替换旧机位不重复计数。张数不等于缺陷频率。"
          "近墙、前景遮挡与模板复用要与游戏错误分开，单帧无法确认闪烁、帧率和动态光照。")
legend = ("P0 先复现空间冲突或严重黑面。P1 影响主视线、整片材质或重复出现。P2 近距离精修。"
          "改后对照保留了维斯珀旧描述和原图，先看本轮新图再判断是否还需改。")
neon = ("新版维斯珀在六区各拍了店面、街口、仰视、俯瞰和近窗。"
        "30 组同机位可对照上轮强内透，另有 4 组落地窗试拍与新版对照、12 张新版路口和沿街实景。")
def md_table(header, body):
    def line(row):
        return "| "+" | ".join(str(v) for v in row)+" |"
    return [line(header),line(["---"]*len(header)),*(line(row) for row in body),""]

doc = ["# REDSHIFT 画面巡检与分类清单","",summary,"",
       "[维斯珀霓虹街景与落地窗](../../qa/evidence/lighting/vesper.html) · [E、G 优化前后](../../qa/evidence/eg/index.html) · [E、G 改动与参考资料](../eg/README.md) · "
       "[B、C 两类优化前后](../../qa/evidence/bc/index.html) · [B、C 改动与参考资料](../bc/README.md) · "
       "[A、D 两类优化前后](../../qa/evidence/ad/index.html) · [A、D 改动与参考资料](../ad/README.md) · "
       "[图文筛选与全部机位](../../qa/evidence/sweep/index.html) · [原清单](../relief2/audit.md) · "
       "[空间站坐标](../../qa/evidence/sweep/stops.tsv) · [镜岚聚落目录](../../qa/evidence/sweep/jing_sites.tsv)","",
       "## 维斯珀改动与复核","",neon,"",
       "[新版 24 秒实录](../../qa/evidence/lighting/crossing.mp4) · [六区 30 组对比](../../qa/evidence/lighting/vesper.html) · "
       "[落地窗 4 组对照](../../qa/evidence/lighting/vesper.html#glass) · [新增机位](../../qa/evidence/lighting/vesper.html#extra) · "
       "[上轮强内透录像](../../qa/evidence/lighting/vesper.mp4) · "
       "[旧版 36 秒灯带录像](../../qa/evidence/eg/vesper.mp4) · [旧版六区夜景](../../qa/evidence/eg/index.html#neon) · "
       "[早期 18 秒固定镜头](../../qa/evidence/sweep/afterglow.mp4) · [早期外观](../../qa/evidence/sweep/vesper_compare.jpg) · [早期换色](../../qa/evidence/sweep/neon_shift.jpg)","",
       "## 先核对哪些位置","",legend,"",
       *[f"- {r['id']}　{areas[r['area']]}　[{r['title']}](#{r['id']}) · {r['status']}" for r in rows if r["p"]=="P0"],"",
       "## 分类分布","",*md_table(["类","方向","合计",*maps.values()],matrix),
       "## 覆盖范围","",limits,"",*["- "+x for x in scope],"",
       *md_table(["层","导航点","截图","生成地址","生成楼层","逐层地标"],coverage),
       "## 按地点查找",""]
for area,label in areas.items():
    links = [f"[{r['id']}](#{r['id']})" for r in rows if r["area"]==area]
    doc.append(f"- {label}{'通用' if area=='station' else ''}　"+"　".join(links))
for k,(name,hint) in groups.items():
    doc += ["",f"## {k}　{name}","",hint,""]
    for r in sorted((r for r in rows if r["cat"]==k),key=lambda r:r["p"]):
        urls = " · ".join(f"[{j} {Path(u).stem}](../../qa/evidence/sweep/{u})" for j,u in enumerate(r["urls"],1))
        if k in ("A", "D"):
            urls = f"[本轮改动与实机对照](../../qa/evidence/ad/index.html#{r['id']}) · " + urls
        elif k in ("B", "C"):
            urls = f"[本轮改动与实机对照](../../qa/evidence/bc/index.html#{r['id']}) · " + urls
        elif k in ("E", "G"):
            urls = f"[本轮改动与实机对照](../../qa/evidence/eg/index.html#{r['id']}) · " + urls
        doc += [f'<a id="{r["id"]}"></a>',"",
                f"- [ ] **{r['p']}　{r['id']}　{areas[r['area']]}　{r['title']}**　{r['status']}",
                "  - "+r["seen"],"  - **复核**　"+r["check"],"  - "+urls,""]
if "--html-only" not in sys.argv:
    (here/"complete.md").write_text("\n".join(doc), encoding="utf-8")
view = dict(groups=groups, areas=areas, rows=rows, frames=frames, summary=summary, scope=scope,
            limits=limits, legend=legend, neon=neon, coverage=coverage, matrix=matrix)
html = read(here/"index.template.html").replace("__DATA__",json.dumps(view,ensure_ascii=False).replace("</","<\\/"))
(out/"index.html").write_text(html+"\n", encoding="utf-8")
print(summary, dict(stats))
print(matrix)
