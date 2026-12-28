"""Repeatable paired Brumere screen-space review. Uses the station audit primitives.

python tools/brumere_forms.py --root qa/evidence/brumere/form
Inputs are untouched game frames (craft and form/after) and test-only L8 camera
depth (form/depth). OpenCV and NumPy are offline review dependencies only.
"""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import csv
import json
import math
from pathlib import Path

import cv2 as cv
import numpy as np

import surface_audit as station

cv.setNumThreads(1)
BASE = 1600*900
# This camera set includes genuinely dark undercarriages. Keep measurable
# shadows in a separate band. Exclude the toe and clipped lamp cores.
RULE = dict(reference=[1600,900], area=station.MIN_PATCH, width=station.MIN_WIDTH,
            delta=station.MAX_DELTA, windows=[11,27], rms=[.95,1.85],
            residual=.62, ramp=.032, floor=3, shadow=8, ceiling=96, length=station.MIN_LINE,
            contrast=station.MIN_CONTRAST, support=.72, straight_p80=1.25,
            side=station.FLAT_SIDE, side_rms=1.35, hard_length=480,
            parallel_deg=2., parallel_gap=148,
            repeat_area=8400)
# Capture-only frames have no unambiguous world-only image or depth.
SKIP = {"loading", "rail_map", "waypoint", "viaduct"}


def decode(file, gray=False):
    im = cv.imdecode(np.fromfile(file, np.uint8), cv.IMREAD_GRAYSCALE if gray else cv.IMREAD_COLOR)
    if im is None:
        raise ValueError(f"Invalid screenshot: {file}")
    return im


def fields(img, s):
    # Keep the station's CIELAB convention. Remove single-pixel dither first.
    lab = cv.cvtColor(img.astype(np.float32)/255., cv.COLOR_BGR2Lab)
    lab = cv.GaussianBlur(lab, (0,0), max(.55,s))
    rgb_sum = np.ones((1,3), np.float32)
    sq = cv.transform(lab*lab, rgb_sum)

    def rms_sq(span):
        size = (station.odd(span*s),)*2
        avg = cv.blur(lab, size)
        return cv.blur(sq, size) - cv.transform(avg*avg, rgb_sum)

    short, broad = RULE["windows"]
    # Band-pass response rejects grain even on a dark, slowly shaded surface.
    residual = lab - cv.GaussianBlur(lab,(0,0), max(1.,3.*s))
    power = cv.blur(cv.transform(residual*residual, rgb_sum),(station.odd(13*s),)*2)
    local = rms_sq(short)
    # Exclude a steadily changing lighting ramp. Otherwise the median
    # colour clip can leave an arbitrary stripe across an unbroken gradient.
    avg = cv.GaussianBlur(lab[:,:,0],(0,0),max(2.,s*6))
    drift = cv.magnitude(cv.Sobel(avg,-1,1,0,scale=s/8),cv.Sobel(avg,-1,0,1,scale=s/8))
    ramp = (drift>RULE["ramp"]) & (power<.25**2)
    low = (local<=RULE["rms"][0]**2) & (power<=RULE["residual"]**2) & ~ramp
    return lab, local<=RULE['side_rms']**2, low & (rms_sq(broad)<=RULE["rms"][1]**2)


def sample(lab, a, b, offsets, scale):
    tangent = (b-a) / np.linalg.norm(b-a)
    normal = np.array([-tangent[1],tangent[0]])
    row = np.linspace(a,b,max(4,round(np.linalg.norm(b-a)/(2*scale))))
    pts = row[:,None,:]+np.outer(offsets,normal)[None,:,:]*scale
    x,y = np.rint(pts).astype(np.int32).transpose(2,0,1)
    h,w = lab.shape[:2]
    valid = (0<=x)&(x<w)&(0<=y)&(y<h)
    np.clip(x,0,w-1,out=x)
    np.clip(y,0,h-1,out=y)
    return x,y,valid


def inspect_lines(img, lab, low, allowed, mask, s):
    result = []
    lines = station.measure_edges(img,lab,low & allowed,s)
    for line in lines:
        a,b = np.reshape(line["xy"],(2,2)).astype(float)
        x,y,valid = sample(lab,a,b,np.arange(-5,6),s)
        valid &= allowed[y,x]
        col = lab[y,x]
        power = np.linalg.norm(col[:,2:]-col[:,:-2],axis=2)
        strength = np.linalg.norm(col[:,8]-col[:,2],axis=1)
        # At a silhouette only one side needs valid foreground depth. Demand
        # that the same edge continues through most of the segment.
        use = (strength>=RULE["contrast"]) & (valid[:,2] | valid[:,8])
        if use.mean() < RULE["support"]:
            continue
        # Measure displacement of the strongest local edge instead of
        # accepting a straight chord drawn across a curved silhouette.
        peak = np.argmax(power[use],axis=1).astype(float)-4.
        err = float(np.percentile(np.abs(peak-np.median(peak)),80))
        if err > RULE["straight_p80"]:
            continue
        x,y,ok = sample(lab,a,b,[-29,-16,-9,9,16,29],s)
        near = (mask[y,x]!=0) & ok
        linked = float(near.any(axis=1).mean())
        # A very long unbroken edge deserves inspection even beside textured
        # wood. Count it once, regardless of how many tests it passed.
        line['suspect'] = line['suspect'] or line['length']>=RULE['hard_length']*s
        line.update(error=round(err*s,2), support=round(float(use.mean()),3),
                    linked=round(linked,3), parallel=0,
                    contrast=round(float(np.median(strength[use])),2))
        result.append(line)

    # Detect runs of parallel unrelieved rails or cabinet fronts. Test the
    # overlap of the actual intervals, so unrelated collinear edges do not count.
    for i,line in enumerate(result):
        if not line["suspect"]:
            continue
        a,b = np.reshape(line["xy"],(2,2)).astype(float)
        t = (b-a)/np.linalg.norm(b-a)
        for other in result[i+1:]:
            if not other["suspect"]:
                continue
            c,d = np.reshape(other["xy"],(2,2)).astype(float)
            if abs(np.dot(t,d-c))/np.linalg.norm(d-c)<math.cos(math.radians(RULE["parallel_deg"])):
                continue
            gap = abs(np.dot((c+d)*.5-a,[-t[1],t[0]]))
            u,v = sorted([np.dot(t,c-a),np.dot(t,d-a)])
            overlap = min(line["length"],v)-max(0,u)
            if 9*s <= gap <= RULE["parallel_gap"]*s and overlap>.45*min(line["length"],other["length"]):
                line["parallel"] += 1
                other["parallel"] += 1
        line["priority"] = bool(line["both"] or line["linked"]>=.20 or
                                line["parallel"] or line["length"]>=RULE['hard_length']*s)
    return result


def measure(img, foreground):
    s = math.sqrt(foreground.size/BASE)
    lab,low,field = fields(img,s)
    allowed = foreground & (lab[:,:,0]>=RULE["floor"]) & (lab[:,:,0]<=RULE["ceiling"])
    # Station component splitter checks the distance from the median colour,
    # splits again at gaps and requires an inscribed disc, not just a long bbox.
    areas,mask = station.measure_patches(lab,field & allowed,s)
    # A dark crevice beside a bright roll can be a real visible edge even
    # when the crevice is too dark for reliable colour measurements.
    edges = inspect_lines(img,lab,low,foreground,mask,s)
    flags = [e for e in edges if e['suspect']]
    priority = [e for e in flags if e['priority']]
    # No input PNG is ever modified.
    n = int(foreground.sum())
    dark = sum(p['pixels'] for p in areas if p['zone']=='dark')
    total = sum(p['pixels'] for p in areas)
    for p in areas:
        p['priority'] = p['pixels']>=round(RULE['repeat_area']*s*s)
    stats = dict(visible=n, measurable=int(allowed.sum()), flat=total, dark=dark,
                 largest=max((p['pixels'] for p in areas),default=0),
                 patches=len(areas), large=sum(p['priority'] for p in areas),
                 share=round(100*total/n,3) if n else None,
                 long=len(edges), lines=len(flags), both=sum(e['both'] for e in flags),
                 repeated=sum(e['parallel']>0 for e in flags), priority=len(priority),
                 length=round(sum(e['length'] for e in flags),1),
                 longest=max((e['length'] for e in flags),default=0.))
    return dict(stats=stats,areas=areas,edges=edges),mask


def pair(name,before,root):
    file = name+'.png'
    old,new = decode(before/file),decode(root/'after'/file)
    if old.shape!=new.shape:
        raise ValueError('Resolution mismatch: '+name)
    h,w = old.shape[:2]
    meta = json.loads((root/'depth'/(name+'.json')).read_text())
    depth = decode(root/'depth'/file,True)
    if depth.shape!=(h,w):
        depth = cv.resize(depth,(w,h),interpolation=cv.INTER_NEAREST)
    limit = min(56.,max(4.5,1.7*meta['target_m']+1.2))
    # Pair the EXACT same mask for both colour images. It comes from the
    # new render. Scene changes behind motion, glass or steam need review.
    focus = (depth>0)&(depth<=limit/meta["unit_m"])
    values = dict(name=name,site=meta["site"],size=[w,h],limit=round(limit,2))
    if focus.mean()<.035:
        return dict(name=name,skip='distant',limit=round(limit,2))
    for key,img in [('before',old),('after',new)]:
        values[key],mask = measure(img,focus)
        # Transparent diagnostic overlays, separate from the original renders.
        rgba = np.zeros((h,w,4),np.uint8)
        rgba[mask==1] = (54,82,255,137)
        rgba[mask==2] = (253,134,155,130)
        rgba[~focus] = (13,11,6,100)
        cv.imencode('.png',rgba,[cv.IMWRITE_PNG_COMPRESSION,3])[1].tofile(root/'masks'/(name+'_'+key+'.png'))
    return values


def save(root,before,shots,skipped):
    import os
    def relative(p):
        return Path(os.path.relpath(p,root)).as_posix()
    data = dict(rules=RULE,before=relative(before),shots=shots,skipped=skipped)
    summary = {}
    for key in ['before','after']:
        stats = [x[key]['stats'] for x in shots]
        summary[key] = {k:round(sum(m[k] for m in stats),2) for k in
                        ['visible','measurable','flat','dark','patches','large','lines','length','priority','repeated','both']}
        summary[key]['share'] = round(100*summary[key]['flat']/summary[key]['visible'],3)
    data['summary'] = summary
    print(json.dumps(summary))
    (root/'report.json').write_text(json.dumps(data,indent=1),encoding='utf8')
    rows = [dict(shot=x['name'],version=key,limit_m=x['limit'],**x[key]['stats'])
            for x in shots for key in ['before','after']]
    with (root/'measurements.csv').open('w',encoding='utf-8-sig',newline='') as out:
        writer=csv.DictWriter(out,rows[0].keys())
        writer.writeheader()
        writer.writerows(rows)
    template = Path(__file__).with_name('brumere_forms.html')
    if template.exists():
        (root/'index.html').write_text(template.read_text(encoding='utf8').replace(
            '/*AUDIT_DATA*/null',json.dumps(data,ensure_ascii=True).replace('</','<\\/')),encoding='utf8')


def run(root,before,names,workers):
    files = sorted(names or (f.stem for f in before.glob('*.png')))
    if not files:
        raise ValueError(f'Empty baseline {before}')
    (root/'masks').mkdir(parents=True,exist_ok=True)
    skipped = [dict(name=n,skip='interface') for n in files if n in SKIP or n.startswith('arrival')]
    keys = [n for n in files if n not in SKIP and not n.startswith('arrival')]
    shots=[]
    with ThreadPoolExecutor(max_workers=workers) as pool:
        for x in pool.map(lambda n:pair(n,before,root),keys):
            if 'skip' in x:
                skipped.append(x)
                continue
            shots.append(x)
            a,b=(x[k]['stats'] for k in ['before','after'])
            print(f"{x['name']:18} flat {a['flat']:7} {b['flat']:7}   lines {a['length']:6} {b['length']:6}",flush=True)
    if not shots:
        raise ValueError('No measurable camera pairs.')
    save(root,before,shots,skipped)


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root',type=Path,default=Path('qa/evidence/brumere/form'))
    parser.add_argument('--before',type=Path,default=Path('qa/evidence/brumere/craft'))
    parser.add_argument('--workers',type=int,default=3)
    parser.add_argument('--shots',nargs='+')
    parser.add_argument('--refresh',action='store_true',help='Regenerate the viewer from saved measurements')
    args=parser.parse_args()
    if args.refresh:
        data=json.loads((args.root/'report.json').read_text(encoding='utf8'))
        if data['rules']!=RULE:
            raise ValueError("Measurement rules have changed. Run a new audit.")
        save(args.root,args.root/data['before'],data['shots'],data['skipped'])
    else:
        run(args.root,args.before,args.shots,args.workers)
