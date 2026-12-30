"""Compare Jinglan's fixed cameras against a shared reference depth pass.

Run python tools/jinglan_audit.py --scan after capturing photo all_views
and photo all_views zones. The station detector supplies Lab and pixel units.
"""
from pathlib import Path
import argparse
import csv
import json
import cv2 as cv
import numpy as np
import surface_audit as common

REPO = Path(__file__).resolve().parents[1]
EVIDENCE = REPO / "qa/evidence"
PHOTOS = EVIDENCE / "jing_photo"
ROOT = EVIDENCE / "jing_audit"
ORDER = """knocker threshold tea_table teahouse landing boat entrance fish tiled_eave lantern
porcelain kiln censer shop steps gutter storefront tea_late planks teahall tea_inside
wharf mooring street gate bordergate watergate canopy grove roots fern spring track
quay river wake dusk night mist rice harvest cliff hills tower needle ravine wish
boulder brook stump""".split()
LABELS = """铜环与门板 铺门门槛 茶盘与拼板 临街茶摊 山门踏步 乌篷船与绞盘 茶舍入口 鱼市砧板 斗拱与旗面 檐下灯笼
青瓷摊 窑铺 铜香炉 翰墨居 山门全景 长街边沟 夜间铺面 灯下茶摊 栈桥铺板 茶舍首层 夜间茶席
水市栈道 泊船点 绛京长街 绛京南门 雁回关 澄江水关 城外牌楼 绛京南郊 林下盘根 低处蕨丛 太虚宫泉眼 南郊车辙
青窑埠 五孔桥 行舟尾波 绛京晚照 夜间灯市 晨雾悬山 金穗梯田 稻田近景 问剑崖 山谷远眺 太虚宫 问剑石柱 雁回峡口 千愿古树
山路岩块 瀑布崖口 林下裸地""".split()
assert len(ORDER) == len(LABELS) == len(set(ORDER))


def read(path):
    a = cv.imdecode(np.fromfile(path, np.uint8), cv.IMREAD_COLOR)
    if a is None:
        raise ValueError(f"Unreadable {path}")
    return a


def compact(lab, eligible, scale):
    # Detect a second, stricter class on small hardware. A single pixel or
    # hairline never qualifies. No component may be counted twice.
    w = common.odd(13 * scale)
    avg = cv.blur(lab, (w, w))
    var = (cv.blur(lab * lab, (w, w)) - avg * avg).sum(2)
    mask = (eligible & (var <= .82 ** 2)).astype(np.uint8)
    _, ids, stats, _ = cv.connectedComponentsWithStats(mask, connectivity=8)
    found = []
    minimum = max(32, round(960 * scale ** 2))
    for i, (x,y,b,h,n) in enumerate(stats[1:], 1):
        if n < minimum or min(b,h) < 16 * scale:
            continue
        section = np.s_[y:y+h,x:x+b]
        part = ids[section] == i
        sample = lab[section][part]
        ref = np.median(sample, axis=0)
        dist = np.linalg.norm(sample - ref, axis=1)
        if ref[0] < 8 or ref[0] > 96 or np.percentile(dist, 95) > 2.5:
            continue
        radius_field = cv.distanceTransform(np.pad(part.astype(np.uint8), 1), cv.DIST_L2, 5)
        _, rad, _, peak = cv.minMaxLoc(radius_field)
        if 2 * rad < round(16 * scale):
            continue
        mask[section][part] = 2
        found.append(dict(box=list(map(int,(x,y,b,h))), pixels=int(n),
                          center=[int(x+peak[0]-1), int(y+peak[1]-1)],
                          radius=round(rad,1), L=round(float(ref[0]),1), zone="compact"))
    return found, mask == 2


def qualify(line, near, low, scale):
    # Evaluate the smooth side itself. Sky beside a textured roof or a river
    # next to a hull is not evidence of a featureless building or boat.
    a,b = np.asarray(line["xy"], float).reshape(2,2)
    normal = np.array([a[1]-b[1], b[0]-a[0]]) / max(np.linalg.norm(b-a), .001)
    steps = np.linspace(a,b,max(2,round(line["length"]/(2*scale))))
    offset = np.array([-21,-13,-7,7,13,21])
    xy = np.rint(steps[:,None,:]+normal*offset[None,:,None]*scale).astype(int)
    x,y = xy[:,:,0],xy[:,:,1]
    h,w = near.shape
    valid = (x>=0)&(x<w)&(y>=0)&(y<h)
    x,y = x.clip(0,w-1),y.clip(0,h-1)
    valid &= near[y,x]
    line["foreground"] = bool(max(valid[:,:3].mean(),valid[:,3:].mean())>=.60)
    side = low[y,x] & valid
    ratios = [float(side[:,:3].mean()),float(side[:,3:].mean())]
    line.update(raw=line["suspect"], sides=[round(q,3) for q in ratios],
                suspect=bool(line["suspect"] and max(ratios)>=.60),
                both=bool(line["both"] and min(ratios)>=.60))


def inspect(img, zones):
    if img.shape != zones.shape:
        raise ValueError("The depth reference must have the same dimensions as the capture")
    # Dominant channel is invariant to the display transfer and exposure.
    # Keep a 2px guard against antialiasing and slight silhouette movement.
    labels = zones.argmax(2)
    lab, smooth, low, s = common.local_field(img)
    near = cv.erode((labels==1).astype(np.uint8), np.ones((common.odd(5*s),)*2,np.uint8))!=0
    _, full_mask = common.measure_patches(lab,smooth,s)
    blocks, mask = common.measure_patches(lab,smooth & near,s)
    extras, tiny = compact(lab, near & (mask==0), s)
    main = [p for p in blocks if p["zone"]=="body"]
    excluded = [p for p in blocks if p["zone"]!="body"]
    items = sorted(main+extras+excluded, key=lambda p:(p["zone"] not in ("body","compact"),-p["pixels"]))
    lines = common.measure_edges(img,lab,low,s)
    for line in lines:
        qualify(line,near,low,s)
    foreground = [e for e in lines if e["foreground"]]
    repeat_groups = common.repeats(foreground,s)
    for group in repeat_groups:
        for idx in group["indices"]:
            foreground[idx]["periodic"] = group["pitch"]
    suspects = [l for l in lines if l["suspect"]]
    area = int((mask==1).sum())
    pixels = int(near.sum())
    metrics = dict(width=img.shape[1],height=img.shape[0],near=pixels,
                   full_area=int((full_mask==1).sum()),water=int((labels==2).sum()),
                   area=area,share=round(100*area/pixels,3) if pixels else None,regions=len(main),
                   largest=max((p["pixels"] for p in main),default=0),
                   small=len(extras),small_area=int(tiny.sum()),excluded=int((mask==2).sum()),
                   long_edges=len(lines),foreground=len(foreground),candidates=len(suspects),
                   length=round(sum(l["length"] for l in suspects),1),both=sum(e["both"] for e in lines),
                   repeats=len(repeat_groups))
    # Red for primary regions, orange for compact ones, violet for exposure
    # extremes. In the report all areas, not only the first 12, are selectable.
    vis = common.overlay(img,mask,items,foreground,s)
    vis[tiny] = vis[tiny]*.52 + np.array([25,142,253])*.48
    lines.sort(key=lambda e:(not e["suspect"],not e["foreground"],-e["length"]))
    return dict(stats=metrics,areas=items,edges=lines),vis


def scan(tag,suffix,whole=False):
    folder=ROOT/(tag+"_frame" if whole else tag)
    folder.mkdir(parents=True,exist_ok=True)
    report={}
    for key in ORDER:
        img=read(PHOTOS/f"{key}_{suffix}.png")
        if whole:
            zones=np.zeros_like(img)
            zones[:,:,1]=255
        else:
            zones=read(ROOT/"zones"/(key+".png"))
        row,marked=inspect(img,zones)
        cv.imencode(".jpg",marked,[cv.IMWRITE_JPEG_QUALITY,93])[1].tofile(folder/(key+".jpg"))
        report[key]=row
        print(tag,key,row["stats"]["share"],row["stats"]["candidates"],flush=True)
    (folder/"regions.json").write_text(json.dumps(report,indent=1),encoding="utf8")
    with (folder/"summary.csv").open("w",encoding="utf-8-sig",newline="") as fh:
        writer=csv.DictWriter(fh,["shot",*report[ORDER[0]]["stats"]])
        writer.writeheader()
        for key,row in report.items():
            writer.writerow(dict(shot=key,**row["stats"]))


NOTES = {
    "knocker":"沿每块门板看木纹、钉孔和局部崩口。长缝本身有结构用途。",
    "threshold":"比较压条、木槛端头、胡麻色的踏石和右侧柱基。",
    "landing":"近看凿点、磨低的踏鼻和补石。整段台阶仍需保持规则的级高。",
    "steps":"比较层与层之间的分界。成排台阶有意保留受力直边。",
    "tea_table":"看燕梅茶壶、四款杯面、带印花的酥饼和后方罐签。薄亮边属于釉面反光。",
    "teahouse":"对比摊台侧板、托盘和后方茶罐。蒸汽随时间变化。",
    "entrance":"沿褶皱检查仙鹤纹样、染边和茶舍木匾。布会随风摆动。",
    "fish":"对照菜刀、厚砧板与摊台前缘。盘子上的连续反光保留。",
    "tiled_eave":"近看幡面金线、檐下梁枋彩绘和透光灯纸。天空不计入近景。",
    "boat":"绞盘加了轮毂和铁箍，绳圈改为连续螺旋。船篷竹篾之间保留暗缝。",
    "mooring":"查看绞盘轮辐的端头与船篷。红色水面仅在距离图中表示遮挡。",
    "censer":"看炉腹莲瓣、石座积痕和炉脚。背光面仍有深色区域。",
    "lantern":"观察有背光的窗纸和匾额包角。夕照薄雾会把不同材质的暗部连在一起。",
    "gutter":"沿沟边检查石材刻纹和接缝。沟渠的方向与路面排水相符。",
    "porcelain":"检查瓶腹的釉下画、茶碟和壶身曲面。保留瓷釉本身的高光。",
    "kiln":"注意深色门板、摊面、瓶腹三种来源。杯盘与釉面的留白有意保留。",
    "roots":"对照老树背阴面的树皮、地衣与土壤。极暗区域另计，需结合原图判读。",
    "grove":"对照林下落叶覆盖与表土的交界，天空不计入近景。",
    "wish":"愿牌与树梢会随风摆动。观察根部和近处裸地。",
    "night":"灯笼之间的悬绳和天空分界属于长边，近景无纹理面单独统计。",
    "planks":"长木板的顺纹缝是船埠结构的一部分，重点检查相邻的木纹与板端。",
    "tea_inside":"看柜门的接缝和茶罐签。夜景暗部单列，不作为可疑大块。",
    "wake":"行舟、水波和飞鸟会移动。检测范围按同一距离参考图固定。",
    "river":"在距离图中核对桥拱与水面的交界，避免大片水色误报。",
}


def build():
    raw = [json.loads((ROOT/folder/"regions.json").read_text(encoding="utf8"))
           for folder in ("before","after")]
    frame = [json.loads((ROOT/folder/"regions.json").read_text(encoding="utf8"))
             for folder in ("before_frame","after_frame")]
    rows=[]
    for key,name in zip(ORDER,LABELS):
        left,right = (r[key] for r in raw)
        zfile = "zones/"+key+".png"
        zones = read(ROOT/zfile)
        full_left,full_right = (r[key] for r in frame)
        for row,folder,suffix in [(left,"before","v6"), (right,"after","photo"),
                                  (full_left,"before_frame","v6"), (full_right,"after_frame","photo")]:
            row["src"] = "../jing_photo/"+key+"_"+suffix+".png"
            row["mask"] = folder+"/"+key+".jpg"
            for f in ("src","mask"):
                if not (ROOT/row[f]).is_file():
                    raise FileNotFoundError(row[f])
            if (row["stats"]["height"],row["stats"]["width"])!=zones.shape[:2]:
                raise ValueError("Image dimensions changed for "+key)
        if left["stats"]["near"]!=right["stats"]["near"]:
            raise ValueError("Recompute both scans after updating the zone reference: "+key)
        if any(view["stats"]["full_area"]!=wide["stats"]["area"]
               for view,wide in [(left,full_left),(right,full_right)]):
            raise ValueError("Frame and depth scans are not paired: "+key)
        fallback="检查地面、边缘和背光面。移动物体的瞬间位置可能不同。"
        if not left["stats"]["near"]:
            fallback="此镜头只覆盖远景。近景占比留空，可在全部长边和原图中复核。"
        rows.append(dict(id=key,name=name,info=NOTES.get(key,fallback),a=left,b=right,zones=zfile,
                         wide=dict(a=full_left,b=full_right)))
    template=Path(__file__).with_suffix(".html").read_text(encoding="utf8")
    if template.count("__REPORT__")!=1:
        raise ValueError("Invalid report template")
    data=json.dumps(rows,ensure_ascii=False,separators=(",",":"))
    (ROOT/"index.html").write_text(template.replace("__REPORT__",data),encoding="utf8")
    for tag,report in zip(("before","after"),raw):
        total={k:sum(r["stats"][k] for r in report.values()) for k in
               ("near","full_area","area","regions","small_area","small","excluded","long_edges",
                "foreground","candidates","length","both","repeats")}
        total["length"]=round(total["length"],1)
        total["share"]=round(100*total["area"]/total["near"],3) if total["near"] else None
        print(tag,total)
    print("Wrote",len(rows),"pairs to",ROOT/"index.html")


if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--scan", choices=["before","after","both"], nargs="?",const="both")
    parser.add_argument("--frame-only",action="store_true",help="Rebuild full-frame layer from existing pairs")
    opt=parser.parse_args()
    if opt.scan in ("before","both"):
        if not opt.frame_only: scan("before","v6")
        scan("before","v6",True)
    if opt.scan in ("after","both"):
        if not opt.frame_only: scan("after","photo")
        scan("after","photo",True)
    if opt.scan!="before":
        build()
