"""Draw the optical bench instrument face. Run from the project root."""
from pathlib import Path
import math
import cv2 as cv
import numpy as np

W, H = 2048, 1104
frame = np.empty((H, W, 3), np.uint8)
ink = (10, 22, 31)
sea = (51, 93, 104)
rule = (77, 119, 132)
paper = (202, 222, 218)
mint = (87, 203, 187)
sun = (241, 161, 83)
faint = (32, 56, 69)
frame[:] = ink


def line(x, y, u, v, c=rule, t=1):
    cv.line(frame, (round(x), round(y)), (round(u), round(v)), c, t, cv.LINE_AA)


def box(x, y, w, h, c, t=-1):
    cv.rectangle(frame, (x, y), (x+w, y+h), c, t, cv.LINE_AA)


def text(x, y, label, c=paper, size=.6, thick=1):
    cv.putText(frame, label, (x, y), cv.FONT_HERSHEY_SIMPLEX, size, c, thick, cv.LINE_AA)


def trace(points, c, t=1):
    cv.polylines(frame, [np.rint(points).astype(np.int32)], False, c, t, cv.LINE_AA)


def radial(cx, cy, r, angle):
    return cx + r * math.cos(angle), cy + r * math.sin(angle)


def dot(x, y, r, c, t=-1):
    cv.circle(frame, (round(x), round(y)), r, c, t, cv.LINE_AA)


def optics(cx, cy, radius):
    # Reflective finish sampled analytically on the revolved housing.
    y, x = np.mgrid[-radius:radius, -radius:radius] / radius
    d = np.hypot(x, y)
    a = np.arctan2(y, x)
    catch = .52 + .28*np.sin(a*2+.5) + .15*np.cos(a*5-.24)
    metal = np.array((109, 146, 151))*(catch*(.87+.11*np.cos(d*550)))[:, :, None]
    area = frame[cy-radius:cy+radius, cx-radius:cx+radius]
    area[d < 1.] = metal[d < 1.]
    for f, c in [(.993, rule), (.954, ink), (.949, paper), (.923, ink),
                 (.835, sea), (.817, ink), (.791, mint), (.768, sea),
                 (.757, ink), (.724, paper), (.667, ink), (.62, rule)]:
        dot(cx, cy, int(radius*f), c, 2)
    for j in range(120):
        a0 = j*math.tau/120
        line(*radial(cx, cy, radius*.665, a0),
             *radial(cx, cy, radius*(.72 if j%5 == 0 else .687), a0), paper)
    for j in range(12):
        a0 = j*math.pi/6
        u, v = radial(cx, cy, radius*.879, a0)
        dot(u, v, 14, ink)
        dot(u, v, 11, rule, 2)
        line(*radial(u, v, -7, a0*1.7), *radial(u, v, 7, a0*1.7), paper, 2)
    glass = np.zeros_like(metal)
    glass[:] = (9, 23, 36)
    for w, tint in [(1, (25, 58, 74)), (4, (24, 87, 77)), (16, (12, 48, 69))]:
        glass += (d/.61)[:, :, None]**w*np.array(tint)[None, None, :]
    glass += np.exp(-17*((x+.22)**2+(y+.25)**2))[:, :, None]*(49, 94, 93)
    area[d < .61] = glass[d < .61].clip(0,255)
    for j in range(9):
        a0 = j*math.tau/9
        pts = [radial(cx, cy, radius*r, a0+.61*(1.-(r/.61)**2)) for r in np.linspace(.26,.606,50)]
        trace(pts, sea, 3)
        trace(np.asarray(pts)+(1.,-1.), mint)
    dot(cx, cy, int(radius*.26), ink)
    for j in [4, 12, 44, 72]:
        dot(cx, cy, j, sea if j>4 else sun, 1)
    for start, end in [(235, 301), (32, 62)]:
        cv.ellipse(frame,(cx,cy),(int(radius*.56),)*2,0,start,end,(164,225,211),5,cv.LINE_AA)
    for j in range(4):
        a0 = j*math.pi*.5
        line(*radial(cx,cy,12,a0), *radial(cx,cy,radius*1.09,a0), mint)


box(0, 0, W, 88, (19, 41, 53))
for x in range(32, 2018, 24):
    line(x, 180, x, 934, faint if x%120 == 32 else (20, 39, 51))
for y in range(180, 935, 24):
    line(32, y, 2015, y, faint if y%120 == 60 else (20, 39, 51))
for x in (32, 823, 1510, 2016):
    line(x, 109, x, 1012, sea)
line(32, 178, 2016, 178)
line(32, 935, 2016, 935)
line(32, 1012, 2016, 1012)
for i in range(3):
    line(36+i*15, 55, 49+i*15, 26, mint, 6)
text(106, 55, "KESTREL    /    IMAGING SYSTEMS", paper, 1.06, 2)
text(869, 54, "ASSEMBLY   /   AXIAL SECTION   /   KX-84", mint, .86, 2)
dot(1802, 45, 6, mint)
text(1825, 51, "ON BENCH", mint, .76, 2)
for x, label, sub in [(56,"01   FRONT CELL","1 : 1"), (847,"02   OPTICAL PATH","1 : 2"), (1534,"03   ALIGNMENT","RMS")]:
    text(x, 150, label, paper, .82, 2)
    text(x+({56:652, 847:556, 1534:398}[x]), 150, sub, rule, .74, 2)
optics(425, 551, 289)
for a, da, label in [(5.47, 651, "M 2.5"), (2.48, 61, "B  07"), (.691, 662, "A  08")]:
    x, y = radial(425, 551, 252, a)
    u, v = radial(425, 551, 378, a)
    trace([(x,y),(u,v),(da,v)],sun,2)
    dot(x,y,4,sun)
    text(da,int(v)-9,label,sun,.65,2)
for y in (235, 874):
    for x in range(72, 780, 14):
        line(x, y, x, y+(-1 if y<500 else 1)*(13 if (x-72)%70==0 else 5), rule)
# Lens cross section and measured line spread.
line(848, 523, 1484, 523, sea, 2)
for x, y, width in [(896,198,78),(975,182,55),(1031,172,119),(1151,166,56),(1208,156,88),(1297,130,62),(1360,116,49)]:
    for sign in [-1,1]:
        top = 523 + sign*y
        box(x, top-18, width-2, 36, sea)
        for u in range(x+2, x+width-15, 7):
            line(u, top+17, u+14, top-17, ink, 2)
        box(x, top-18, width-2, 36, paper, 1)
        line(x, top-23, x+width-2, top-23, mint)
for x, r, thick in [(930,169,28),(1039,143,20),(1145,126,16),(1220,112,34),(1326,91,13)]:
    cv.ellipse(frame, (x,523), (thick,r),0,0,360,(38,85,96),-1,cv.LINE_AA)
    cv.ellipse(frame, (x,523), (thick,r),0,0,360,mint,2,cv.LINE_AA)
    line(x, 524-r, x, 522+r, sea)
for v in [-1.,-.7,-.4,.4,.7,1.]:
    trace([(855,523+v*117),(930,523+v*117),(1039,523+v*80),
           (1145,523+v*64),(1220,523+v*52),(1326,523+v*28),(1456,523)],sun,1)
line(1458,452,1458,594,paper,4)
for y, x0, x1, title in [(265,900,1458,"84.00 mm"),(791,928,1326,"59.94 mm")]:
    for x in [x0,x1]:
        line(x,y-16,x,y+19)
        line(x-7,y+7,x+7,y-7,paper,2)
    line(x0,y,x1,y,paper)
    text((x0+x1)//2-53,y-11,title,paper,.65,2)
text(888,878,"F/2.8     |     48.0 MM     |     530 NM",mint,.74,2)
for i in range(2):
    y = 240 + 334*i
    text(1544,y,["RADIAL ERROR   /   um","MTF   /   lp mm"][i],sun,.65,2)
    for j in range(6):
        line(1556,y+40+j*40,1982,y+40+j*40,sea)
    for j in range(9):
        line(1556+j*53,y+40,1556+j*53,y+240,sea)
        if j%2==0: text(1552+j*53,y+265,str(j*10),rule,.52)
    for k, col in enumerate([mint,paper,sun]):
        x = np.linspace(0.,1.,225)
        values = (1./(1+(x*(1.24+.32*k))**(2.8+.6*k))) if i else (
            .54+np.sin((2+k*.7)*x*6+.43*k)*(.046+.21*x)+.017*np.cos(x*171+k*.8))
        trace(np.column_stack([1556+x*424, y+240-196*values]),col,2)
for x, label, value in [(54,'MOUNT','KX  /  SERIES  84'), (501,'STOP','16.8 MM'), (849,'FOCUS','INFINITY'),
                        (1187,'LENS SET','05   /   05'), (1535,'PEAK','0.84'), (1801,'TILT','0.06')]:
    text(x,982,label,rule,.6,2)
    text(x+108,982,value,paper,.64,2)
text(36,1067,"REDSHIFT   +   BAY 06     /     CELL INSPECTION",rule,.72,2)
text(1560,1067,"REFERENCE    530  /  590  /  650",mint,.65,2)
out = Path(__file__).resolve().parents[1]/"game/assets/ui/optical_bench.png"
cv.imencode(".png", cv.cvtColor(frame, cv.COLOR_RGB2BGR))[1].tofile(out)

