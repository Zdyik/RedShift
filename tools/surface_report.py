"""Build a paired local report from Godot captures. No web server required.

From the repository root run python tools/surface_report.py --scan.
Two sets use vector_<group>_{before,after} in qa/evidence/surfaces.
"""
from pathlib import Path
import argparse
import json
import os
from surface_audit import run

LABELS = {
    "release":"紧急解锁", "cabin":"舱内通道", "jamb":"气密门", "lounge":"休息区",
    "booth":"卡座", "coffee_bar":"咖啡吧台", "supper":"晚餐", "bar":"酒吧",
    "room9":"书房", "notes":"阅读桌", "porcelain":"茶杯", "binding":"书架",
    "room13":"工作室", "drawing":"光学工作台", "camera":"相机", "pull":"柜门",
    "desk_detail":"笔筒", "dining":"餐厨", "tea":"茶室", "sleep":"卧室",
    "luggage":"床头近景", "blocks":"街区", "crowns":"建筑顶部", "roofscape":"天际线",
    "highstreet":"主街", "street":"夜市", "eave":"雨棚", "laneway":"巷道", "night_row":"橱窗",
    "kerb":"路缘", "park":"公园", "cycle":"单车", "hall":"大厅", "airborne":"飞行视角",
    "cab":"车头", "line":"站台", "roof":"车顶", "saloon":"列车客舱", "doors":"车门",
    "passenger":"副驾", "drive":"驾驶位", "tail":"车尾", "express":"列车前侧", "rail_side":"车厢外侧",
    "flank":"悬浮车侧面", "aft":"车后部", "pods":"推进器", "taxi":"街边车辆", "wheel":"车轮"
}
FOCUS = ["drawing", "dining", "saloon", "passenger", "coffee_bar", "release", "drive",
         "doors", "jamb", "cabin", "camera", "sleep", "luggage", "desk_detail", "room13",
         "line", "express", "tail", "roof", "rail_side", "cab", "airborne"]
NOTES = {
    "drawing":"原来是纯色底板加几组线圈。现在用原创光学装配图展示光圈、镜组、光路与校准读数。观察斜视角的玻璃反光。",
    "camera":"注意相机背后的屏幕。镜组截面和曲线由同一张仪器图提供，远处使用缩小纹理。",
    "desk_detail":"观察屏幕下沿、指示灯与笔筒后方的留白。",
    "saloon":"看上方的分段灯板、通风回风口，以及织物座椅和地板防滑层。过道内的长直线有导向作用。",
    "doors":"滑门增加检修结构和踢脚耐磨板，站台有防滑带、伸缩缝和排水槽。黄色安全线必须连续。",
    "passenger":"留意副驾靠背侧翼、中央扶手、门饰、顶棚和遮阳板。后视镜采用静态环境反射。",
    "drive":"比较天窗周围和挡风玻璃上缘。仪表、导航和 HUD 的清晰度优先。",
    "release":"解锁器增加压边、检修销、说明牌和指示灯。左侧挡住部分视野的深色立柱单独复核。",
    "dining":"比较靠墙釉砖、灶上器具、分段灯带、拼接桌面和盘边。窗外的高光与阴影单独记录。",
    "coffee_bar":"货架增加托架、木压框、倒挂杯及抽屉。吧台补杯垫和登船票，留出服务空间。",
    "sleep":"床头采用分组木饰面和收边，床尾增加嵌入式储物抽屉。床品与空墙保留安静的区域。",
    "hall":"对照区。石材有低对比纹理，伸缩缝与导向灯本来就需要平直，先不改动。",
    "pull":"对照区。旧木的柔和纹理和反光会被标记。结合木纹方向与原图再判断。",
    "line":"站台与列车同时入镜。近处的标牌和立柱可能遮挡部分车身。",
    "tail":"核对站台铺装、边沿排水缝和列车车窗。保留挡风玻璃连续的反射面。"
}


def make(src, out, groups, scan):
    out.mkdir(parents=True, exist_ok=True)
    rows = []
    for group in groups:
        parts = []
        for stage in ("before", "after"):
            tag = group + "_" + stage
            folder = src / ("vector_" + tag)
            mark = out / tag
            if scan:
                run(folder, mark)
            log = out / (tag + ".log")
            if log.exists():
                lines = log.read_text(encoding="utf-8-sig", errors="replace").splitlines()
                if any("ERROR:" in line for line in lines) or "DISTRICTS OK" not in lines:
                    raise ValueError(f"Review failed or incomplete capture {log}")
            info = json.loads((mark/"regions.json").read_text(encoding="utf8"))
            for key, data in info.items():
                image = folder/data.pop("file")
                audit = mark/(key+".jpg")
                if not image.exists() or not audit.exists():
                    raise FileNotFoundError(f"Missing pair for {tag} / {key}")
                data["src"] = Path(os.path.relpath(image, out)).as_posix()
                data["mask"] = Path(os.path.relpath(audit, out)).as_posix()
                data["areas"] = data["areas"][:12]
                data["edges"] = sorted(data["edges"], key=lambda e: (not e["suspect"], -e["length"]))[:10]
            parts.append(info)
        before, after = parts
        if before.keys() != after.keys():
            raise ValueError(f"Mismatched shots in {group}")
        for k in before:
            a, b = before[k], after[k]
            for dim in ("width","height"):
                if a["stats"][dim] != b["stats"][dim]:
                    raise ValueError(f"Mismatched sizes in {k}")
            title = LABELS.get(k, k)
            if k == "optics":
                title = "光学实验室" if group == "photo" else "车灯"
            rows.append(dict(id=group+"-"+k, group=group, name=title,
                             info=NOTES.get(k, ""), rank=FOCUS.index(k) if k in FOCUS else 999,
                             a=a, b=b))
    rows.sort(key=lambda row: (row["rank"], -row["a"]["stats"]["share"]))
    template = Path(__file__).with_suffix(".html").read_text(encoding="utf8")
    payload = json.dumps(rows, ensure_ascii=False, separators=(",", ":")).replace("<", r"\u003c")
    (out/"index.html").write_text(template.replace("__PAIRS__", payload), encoding="utf8")
    print("Matched pairs", len(rows))
    for label, group in [("all",rows)] + [(g,[r for r in rows if r["group"]==g]) for g in groups]:
        print(label, len(group))
        for side in "ab":
            sets = [r[side]["stats"] for r in group]
            print(side, round(sum(st["share"] for st in sets)/len(group), 3),
                  {key:round(sum(st[key] for st in sets),1) for key in ["area","candidates","length","both","repeats"]})


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("--source", type=Path, default=Path("qa/evidence/surfaces"))
    p.add_argument("--out", type=Path, default=Path("qa/evidence/vector"))
    p.add_argument("--groups", nargs="+", default=["photo","vehicles"])
    p.add_argument("--scan", action="store_true")
    args = p.parse_args()
    make(args.source, args.out, args.groups, args.scan)

