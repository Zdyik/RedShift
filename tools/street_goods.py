"""Original packaging for the mission vendors and open-air exchange.

Run with Pillow. The 8 x 8 tile order matches StreetGoods and PropPrint.
"""
from math import cos, sin, pi
from random import Random
from pathlib import Path
from functools import lru_cache
from PIL import Image, ImageDraw, ImageFont, ImageColor

assets = Path(__file__).resolve().parents[1] / "game/assets"
paper, gold, dark = "#eddaac", "#dcac60", "#162e2d"
colours = ["#376153", "#693831", "#294959", "#ad592e", "#454863", "#934449", "#9b6931", "#286367"]
rows = [
    "MOONBEAN|RIVER MINT|SUN PEPPER|RED LEAF|IRIS|ROSELLE|RYE|SAGE",
    "SUNSTAR|ASTER|LILY|DAISY|ROSE|CLOVER|IRIS|ORCHID",
    "SATSUMA|GALA|D'ANJOU|CITRON|SILVERFIN|CORAL COD|ICE TROUT|REEF BASS",
    "CITRUS|TAMARI|SESAME|CHILLI|PONZU|GINGER|SHISO|PEPPER",
    "PHOTON|CARRIER|RECORDER|RANGE|TRANSIT|R-47|OPTICS|TUNER",
    "COTTON|TWILL|LINEN|INDIGO|SATIN|WOOL|VELVET|RAMIE",
]
size = 256
atlas = Image.new("RGB", (size*8, size*8))
@lru_cache(None)
def font(px, bold):
    return ImageFont.truetype(str(assets/"fonts"/("ui_bold.ttf" if bold else "ui.ttf")), px)

def text(y, value, px, fill, x=128, width=214, bold=False):
    while font(px, bold).getlength(value)>width:
        px-=1
    d.text((x,y),value,anchor="mm",fill=fill,font=font(px,bold))

def oval(x, y, a, b, angle, tint):
    path = []
    for i in range(20):
        u, v = a*cos(i*pi/10), b*sin(i*pi/10)
        path.append((x+u*cos(angle)-v*sin(angle), y+v*cos(angle)+u*sin(angle)))
    d.polygon(path,fill=tint)


# Draw the botanical plates at three times print size. All coordinates are
# local to a 256 px label. Lettering and the outlines use the same dark ink.
ink, vein, leaf_green = "#25392c", "#b9b775", "#537749"
blossoms = ["#ffae28", "#b887d4", "#ffefe2", "#fff6e2",
            "#dd3846", "#ec98b5", "#7d63cd", "#db649b"]


def mix(a, b, t):
    return tuple(round(x + (y-x)*t) for x, y in zip(rgb(a), rgb(b)))


@lru_cache(None)
def rgb(c):
    return ImageColor.getrgb(c) if isinstance(c, str) else c


class Plate:
    scale = 3

    def __init__(self, row, i):
        self.random = Random(3721 + row*8 + i)
        self.paper = ["#f1e0bc", "#f2dfc9", None, "#efdbaf"][row]
        self.img = Image.new("RGB", (size*self.scale,)*2, self.paper)
        self.draw = ImageDraw.Draw(self.img)

    def path(self, points, c=ink, width=1, fill=None):
        p = [(round(x*self.scale), round(y*self.scale)) for x, y in points]
        if fill is not None:
            self.draw.polygon(p, fill=fill)
            p.append(p[0])
        if c:
            self.draw.line(p, fill=c, width=max(1, round(width*self.scale)), joint="curve")

    def ellipse(self, x, y, a, b, tint, stroke=ink, angle=0., weight=.85):
        points = []
        for j in range(32):
            u, v = a*cos(pi*j/16), b*sin(pi*j/16)
            points.append((x+u*cos(angle)-v*sin(angle), y+u*sin(angle)+v*cos(angle)))
        self.path(points, stroke, weight, tint)

    def text(self, x, y, label, height, color, width=210, bold=True):
        px = height*self.scale
        while font(px, bold).getlength(label) > width*self.scale:
            px -= 1
        self.draw.text((x*self.scale, y*self.scale), label, fill=color,
                       font=font(px, bold), anchor="mm")

    def stalk(self, *points, width=3.4):
        self.path(points, ink, width+1)
        self.path(points, "#85914c", width-.6)
        self.path(points, "#cbc67d", .45)

    def blade(self, x, y, end_x, end_y, w, tint=leaf_green, bow=0., serrate=False, petal=False):
        """Bent midrib with engraved lateral veins or radial petal folds."""
        dx, dy = end_x-x, end_y-y
        length = max(.1, (dx*dx + dy*dy)**.5)
        def point(t, offset=0.):
            arc = sin(t*pi)
            breadth = max(0, arc)**(.59 if petal else .83)
            breadth *= (.62+.81*t if petal else 1.17-.33*t)
            if serrate:
                breadth *= .862 if round(t*28) % 2 else 1.
            a = bow*arc + offset*breadth*w
            return x+dx*t-dy*a/length, y+dy*t+dx*a/length
        edge = [point(j/28., 1.) for j in range(29)]
        back = [point(j/28., -1.) for j in range(28, -1, -1)]
        spine = [point(j/14.) for j in range(15)]
        shade = mix(tint, ink, .32)
        self.path(edge+back, None, fill=tint)
        self.path(spine+back, None, fill=mix(tint, ink, .115))
        self.path(edge+back, ink, .87)
        if petal:
            for j in range(-3, 4):
                self.path([point(t, j*.23) for t in (.05,.2,.37,.59,.77 if j%2 else .64)],
                          shade if j%2 else mix(tint, "#fff2d4", .48), .53)
        else:
            self.path(spine, vein, .88)
            for side in [-1, 1]:
                for j in range(1, 10):
                    t = j*.081
                    self.path([point(t), point(t+.056, side*.42), point(t+.12, side*.94)],
                              vein if j%2 else shade, .61)
                    self.path([point(t+.032, side*.42), point(t+.089, side*.96)], ink, .39)

    def berry(self, x, y, rx, ry, tint, angle=0.):
        self.ellipse(x, y, rx, ry, tint, angle=angle, weight=1.2)
        def spot(u,v):
            return (x+u*rx*cos(angle)-v*ry*sin(angle), y+v*ry*cos(angle)+u*rx*sin(angle))
        # The cut of the burin follows the fruit, with a second run of
        # crossing strokes at the shaded heel.
        for j in range(7):
            arc = [spot(cos(a)*(1.-.055*j), sin(a)*(1.-.049*j))
                   for a in [(-.61+j*.175)+k*.105 for k in range(25-3*j)]]
            self.path(arc, mix(tint, ink, .57), .7)
        for j in range(9):
            a = .38+j*.139
            self.path([spot(.96*cos(a),.96*sin(a)),spot(.83*cos(a)-.121,.84*sin(a)-.041)], ink, .44)
        self.ellipse(*spot(-.39,-.41), rx*.136, ry*.244, mix(tint, "#fff5cb", .67), None, angle+.61)

    def flower(self, x, y, radius, species):
        tone = blossoms[species]
        counts = [(11,11), (17,13), (3,3), (15,), (6,5,4,3), (10,8,6), (3,3), (3,2)][species]
        broad = [.16,.15,.35,.127,.51,.257,.34,.385][species]
        for layer, n in enumerate(counts):
            for j in range(n):
                a = (2*j+layer)*pi/n - 1.57 + .06*sin(j*3.8+layer)
                reach = radius*(1-layer*.19)*self.random.uniform(.924,1.049)
                w = reach*broad
                if species in (2,6,7):
                    a += (.17 if species==2 else pi/3)
                if species in (4,5):
                    a += layer*.8
                col = mix(tone, "#fff0c8", self.random.uniform(0,.31))
                if species in (6,7) and layer:
                    col = mix(col, "#ffeed1", .43)
                self.blade(x,y,x+reach*cos(a),y+reach*sin(a),w,col,
                           (.41 if species==4 else .17*cos(j*3.4))*reach,petal=True)
        if species in (2,6,7):
            if species==7:
                self.blade(x,y-6,x+2,y+radius*.66,radius*.245,"#b22d50",petal=True)
            for j in range(6):
                a = j*pi/3+.19
                tip = (x+.33*radius*cos(a),y+.33*radius*sin(a))
                self.path([(x,y),tip], "#793632", 1.6)
                self.ellipse(*tip, radius*.099, radius*.042, "#e7a53a", angle=a+.5)
        else:
            rr = radius*(.286 if species in (0,3) else .176)
            self.ellipse(x,y,rr,rr,"#663623" if species==0 else ("#9e2141" if species in (4,5) else "#cb812c"))
            for j in range(42):
                r = rr*(j/51.)**.5
                self.ellipse(x+r*cos(2.4*j),y+r*sin(2.4*j),rr*.063,rr*.099,
                             "#f2b861" if j%3 else ink,None,j)

    def flowers(self, i):
        self.stalk((81,167),(116,133),(128,94),(126,81))
        self.blade(102,145,43,91,15,leaf_green,-10)
        self.blade(114,136,201,120,17,"#587b4a",12)
        self.blade(110,143,144,169,9,"#65904c",4)
        self.stalk((117,134),(170,103),(187,65),width=2.7)
        self.blade(171,103,208,79,8,"#618048",7)
        self.berry(186,65,8,13,blossoms[i],.49)
        self.blade(181,79,181,60,4,"#527747",3)
        self.blade(181,79,196,67,4,"#527747",2)
        self.flower(119,91,47,i)

    def citrus(self, x, y, r, skin, flesh):
        self.berry(x,y,r,r,skin)
        self.ellipse(x,y,r*.861,r*.86,"#f8e9be",None)
        for j in range(10):
            a = (j+.05)*pi/5
            def ray(delta, reach):
                return x+reach*r*cos(a+delta),y+reach*r*sin(a+delta)
            self.path([ray(.27,.092),ray(.016,.719),ray(.131,.779),ray(.39,.783),ray(.539,.716)],
                      mix(flesh, ink, .34),.54,flesh)
            for k in range(4):
                t = .084+.103*k
                self.path([ray(t,.24),ray(t,.48+.073*cos(k+j))], "#ffda88",.87)

    def pod(self, x, y, dx, dy, width, tone, bend):
        def point(t, side):
            offset = sin(t*pi)*bend
            radius = width*(sin(t*pi)**.56)*(1.56-1.22*t)
            return x+dx*t+offset+side*radius,y+dy*t
        self.path([point(j/28,1) for j in range(29)] +
                  [point(j/28,-1) for j in range(28,-1,-1)],ink,1.25,tone)
        for j in range(5):
            self.path([point(k/24,.53+j*.086) for k in range(2+j,23)],
                      mix(tone,ink,.68),.63)
        self.path([point(k/24,-.62) for k in range(4,13)],mix(tone,"#fff6d5",.68),2.6)
        self.path([(x,y),(x+4,y-8),(x+13,y-13)], ink, 3)
        for j in [-1,0,1]:
            self.blade(x,y-4,x+j*width*.67,y+9+j,3.8,"#63853c",j)

    def specimen(self, row, i):
        if row==1 or (row==0 and i==4):
            self.flowers(i if row==1 else 6)
            return
        if row==0 and i==6:  # Rye awns and two staggered rows of kernels.
            for x,dx,c in [(84,-17,"#bf8a32"),(117,12,"#daaa46"),(143,44,"#bf8031")]:
                self.stalk((126,166),(x,127),(x+dx,54),width=2.5)
                self.blade(122,158,x+dx*1.64,98,6,"#859044",7)
                for j in range(9):
                    for s in [-1,1]:
                        u = j/9+s*.019
                        a,b = x+u*dx,127-73*u
                        tip = (a+s*9+dx*.09,b-14)
                        self.path([tip,(tip[0]+s*6+dx*.19,max(39,tip[1]-22))],ink,.64)
                        self.blade(a,b,*tip,4.15,c,s,petal=True)
            return
        if (row,i)==(3,2):
            self.stalk((97,159),(140,97),(134,54))
            self.blade(105,146,43,76,13,leaf_green,12)
            self.blade(127,115,199,73,16,leaf_green,-5)
            for k in range(4):
                a,b=113+8*k,133-19*k
                self.blade(a,b,a-17,b-33,7,"#b89b5e",-3)
                self.blade(a,b,a+13,b-33,7,"#c7b477",2)
            for j in range(35):
                self.berry(125+8*(j%9)+4*cos(j*3.45),138+(j//9)*6+4*sin(j),4,2.5,"#eccf98",j)
            return
        if (row,i) in [(0,1),(0,3),(0,7),(3,6)]:
            hue = {(0,1):"#3d8a62",(0,3):"#993745",(0,7):"#789375",(3,6):"#783753"}[row,i]
            self.stalk((119,168),(132,124),(118,81),(135,50))
            w = 12 if i==7 else 20
            for k,(x,y,a,b) in enumerate([(128,134,43,123),(130,128,209,100),(124,102,52,70),
                                          (123,86,190,55),(125,66,104,48)]):
                self.blade(x,y,a,b,w if k<4 else 9,mix(hue, "#cfbd6c",.085*k),(-1)**k*8,i!=7)
            if i==7:
                for j in range(11):
                    self.ellipse(125+j%2*9,77-j*3,4,2.9,"#88749a",angle=.6)
            return
        self.stalk((96,168),(147,91),(156,61),(178,50))
        self.blade(137,102,49,57,18,leaf_green,-9)
        self.blade(145,87,211,72,17,"#648143",8)
        self.blade(129,123,206,145,14,"#3f6249",9)
        self.blade(117,132,55,147,13,"#848c3e",4)
        if row==0 and i==5:  # Roselle calyx and cream blossom.
            self.flower(100,86,35,2)
            self.berry(155,116,22,32,"#aa273a",.28)
            for k in range(6):
                self.blade(147,146,132+12*k,87+sin(k*3.2)*11,7,
                           "#9a2237" if k%2 else "#cc3641",k-3,petal=True)
        elif (row==0 and i==0) or (row==3 and i==1):
            tint = "#b1ba5c" if row==0 else "#9d9d48"
            self.pod(146,65,-74,55,15,tint,-6)
            self.pod(145,65,9,82,18,tint,10)
            for j in range(4):
                self.berry(151+8*sin(j*.72),80+16*j,6,7,mix(tint,"#fff1c5",.64))
            for j in range(3):
                self.berry(62+18*j,151+5*sin(j),8,6,"#e2c283" if i!=1 else "#a88856",.71*j)
        elif row==0:
            for x,y,a,b,t in [(148,115,24,36,-.26),(99,112,21,33,.29),(124,119,24,39,.08)]:
                self.berry(x,y,a,b,"#ee8826",t)
            for j in [-1,0,1]:
                self.blade(124,74,124+19*j,92-8*abs(j),5,"#56783c",j+2)
            self.stalk((124,78),(130,64),(144,57))
        elif i==3:
            tone = "#cc3027"
            self.pod(121,75,-61,70,15,tone,-15)
            self.pod(148,66,-34,95,15,tone,12)
            self.pod(147,69,48,61,11,mix(tone, "#fe9812",.35),-12)
        elif i in (0,4):
            self.berry(104,103,41,39,"#ec8b20" if i==0 else "#95a734",-.36)
            self.citrus(150,126,37,"#dd8021" if i==0 else "#748530","#eb8822" if i==0 else "#e2b734")
        elif i==5:
            for x,y,a,b,t in [(104,108,41,20,-.45),(91,84,14,24,-.41),(151,117,35,23,.27),
                              (170,94,16,28,.55),(127,135,26,15,-.87)]:
                self.berry(x,y,a,b,"#c78f55",t)
            self.ellipse(107,150,17,11,"#efc572",angle=-.37)
        else:
            self.stalk((157,56),(133,78),(112,101),(114,133),(129,156))
            for j in range(23):
                y=73+j*3.55
                x=119+22*cos(j*.785)+.012*(y-123)**2
                self.berry(x,y,7.1,7.5,["#9f302a","#b65539","#526041","#364a37"][j%4],j)

    def label(self, r, i, title):
        accent = ["#2e5847","#7f3243",None,"#9d4928"][r]
        if r==1:
            accent=mix(blossoms[i],ink,.56)
        if r==3:
            accent=["#ac5920","#633124","#896125","#a12c24","#657528","#a14b24","#6b364f","#34453c"][i]
        head=["P E L L    /    0%d"%(i+1),"I N E S   •   R 3",None,"HOUSE   /   BREW"][r]
        foot=["HERITAGE   /   20 SEEDS","CUT   •   DECK 03",None,"FERMENTED    0.3 L"][r]
        self.path([(9,9),(247,9),(247,247),(9,247),(9,9)],accent,2.8)
        self.path([(14,14),(242,14),(242,242),(14,242),(14,14)],accent,.92)
        self.path([(14,216),(242,216),(242,242),(14,242)],None,fill=accent)
        self.text(128,28,head,15,accent)
        for x in [39,217]:
            self.path([(x-17,28),(x+17,28)],accent,.88)
            self.path([(x-6,28),(x,24),(x+6,28),(x,32)],accent,.67,accent)
        self.path([(23,39),(233,39)],accent,.75)
        self.specimen(r,i)
        self.path([(23,173),(233,173)],accent,.85)
        self.text(128,194,title,32,ink,211)
        self.text(128,228,foot,13,self.paper)
        # Broken ink and fibre flecks are baked into the label itself.
        # A fixed seed makes regeneration byte-stable.
        for _ in range(7200):
            x,y=self.random.randrange(self.img.width),self.random.randrange(self.img.height)
            c = self.img.getpixel((x,y))
            self.draw.line((x,y,x+self.random.randrange(1,6),y),
                           fill=mix(c,self.paper if self.random.random()<.53 else ink,.23))
        return self.img.resize((size,size), Image.Resampling.LANCZOS)


for slot in range(64):
    r, i = divmod(slot,8)
    c = colours[i]
    bg, fg = (paper, dark) if r in (0,3,5) else (c,paper)
    tile = Image.new("RGB",(size,size),bg)
    d = ImageDraw.Draw(tile)
    if r<6:
        title = rows[r].split("|")[i]
        d.rectangle((9,9,246,246),outline=fg,width=2)
    if r in (0,1,3):
        tile = Plate(r,i).label(r,i,title)
    elif r in (2,4,5):
        text(37,["","","RELAY     /     M2","","CERTIFIED   USED","T E X T I L E"][r],18,fg)
        d.line((23,59,233,59),fill=fg,width=2)
        text(109,title,48,fg,bold=True)
        if r==2:
            text(181,"%02d  CR   /   KG"%(6+(i*7)%17),31,gold,bold=True)
            text(220,"FRESH    •    TODAY",15,fg)
        else:
            for n in range(46):
                x=23+n*4.5
                d.line((x,151,x,190),fill=fg,width=1+(n*n+slot*n)%3)
            text(218,"M2  /  37-%02d  /  %02d"%(slot,i+15),16,fg)
    elif r==7:
        # Surface pigments for the orchard and fish counter. S and T follow
        # the lathe on fruit, and the fork-to-head axis and girth on fish.
        seed = Random(700+i)
        pix = tile.load()
        citrus = [(208,96,21), (164,41,24), (141,151,54), (216,173,41)]
        scales = [(38,63,89), (159,53,40), (33,98,93), (46,47,64)]
        for y in range(256):
            v = y/255
            for x in range(256):
                u = x/255
                angle = 2*pi*u
                if i<4:
                    tint = citrus[i]
                    blush = sin(3*angle+v*4)*.52 + cos(angle*2-v*3)*.44
                    grain = (seed.random()-.5)*.125
                    vein = .025*cos(25*angle+sin(5*angle+v*3)*2) if i in (1,2) else 0
                    amt = .82+.2*sin(pi*v)+.1*blush+grain+vein
                    pigment = [tint[0]*amt+11*blush,tint[1]*amt+15*sin(2*angle+v*5),tint[2]*amt]
                else:
                    tint = scales[i-4]
                    fall = cos(2*pi*v)
                    amount = max(0,min(1,.35-.66*fall))
                    stripe = .23*abs(sin(u*33+v*4))**12*max(fall,0)
                    line = max(0,1-abs(fall-.13-.063*cos(u*3))/.048)*.26
                    gleam = 1.-stripe+line+seed.uniform(-.041,.041)
                    pigment = [(a*(1-amount)+b*amount)*gleam for a,b in zip(tint,(185,184,162))]
                pix[x,y]=tuple(min(255,max(0,round(ch))) for ch in pigment)
        if i<4:
            for j in range([1710,310,1030,875][i]):
                x,y=seed.randrange(256),seed.randrange(256)
                color=tuple(round(ch*.55) for ch in pix[x,y])
                d.point((x,y),fill=color)
                if i==2 and j%7==0:
                    d.ellipse((x,y,x+1,y+1),fill=color)
        else:
            for y in range(31,224,6):
                for x in range(39+(y//6)%2*4,191,8):
                    color=tuple(min(248,round(ch*1.16+5)) for ch in pix[x,y])
                    d.arc((x,y,x+8,y+7),134,243,fill=color,width=1)
    else:
        # Jacquard samples. The motif repeats horizontally on draped panels.
        base = c
        d.rectangle((0,0,255,255),fill=base)
        dye = tuple(int(c[j:j+2],16) for j in (1,3,5))
        accent = tuple(round(v*.73+b*.27) for v,b in zip(dye,(228,190,127)))
        for y in range(-30,290,30):
            for x in range(-32,290,32):
                cx=x + (y//30%2)*16
                if i%3==0:
                    d.polygon([(cx,y-12),(cx-12,y),(cx,y+12),(cx+12,y)],outline=accent,width=2)
                    oval(cx,y,3,5,0,accent)
                elif i%3==1:
                    for radius in [6,11,16]:
                        d.arc((cx-radius,y-radius,cx+radius,y+radius),180,360,fill=accent,width=2)
                else:
                    for k in range(4):
                        a=pi*(k+.5)/2
                        oval(cx+7*cos(a),y+7*sin(a),6,2,a,accent)
        for y in (12,17,235,242):
            d.line((0,y,255,y),fill=paper,width=2)
    atlas.paste(tile, (i*size,r*size))
atlas.save(assets/"ui/street_goods.png",optimize=True)
