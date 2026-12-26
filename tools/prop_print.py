"""Build the original 8 x 8 print sheet for cargo, shop displays and books.

Run with Python 3 and Pillow from the repository root. No external art inputs.
Cell numbers are shared with prop_print.gd and cargo_field_models.gd.
"""
from functools import lru_cache
from math import cos, pi, sin
from pathlib import Path
import random
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[1] / "game/assets"
W, H = 384, 448
sheet = Image.new("RGB", (W*8, H*8))
ivory, ink, gold = "#f1e1bd", "#142733", "#d7ab68"
colours = ["#6a261b","#16475a","#38251f","#b3441d","#40553e","#10463c","#1d4769","#482239"]
food = ["CINDER","BLUE TONIC","NIGHT ROAST","SUNRISE","ALMOND","CEDAR","GLACIER","IRON CHAI",
        "FIELD RATION","MUSHROOM","TROUT","MISO","PEACHES","CUSTARD","MINERALS","COCOA",
        "KELP CRISPS","BERRIES","RESCUE","RYE WAFERS","CASHEWS"]
notes = ["FRUIT CORDIAL","BITTER HERBS","COLD BREW","MANDARIN FIZZ","CULTURED MILK","WOODLAND NECTAR",
         "SPRING WATER","SPICED TEA","TWO DAY SUPPLY","FOREST BROTH","SMOKED  /  OAK","BARLEY PASTE",
         "WHITE PEACH","RICE & VANILLA","RECOVERY SALTS","DARK  /  78%","SEA SALT","AIR DRIED","ENERGY PASTE",
         "STONE GROUND","DRY ROASTED"]
titles = ["THE FAR GARDEN","TRANSIT FOLIO","ROOFTOP ATLAS","HOUSE RECIPES","SKYLINE STUDY"]
books = ["#22463e","#15334c","#862f26","#3b4030","#393349"]
byline = ["THE LAST ORCHARD","RING RAILWAY","A FIELD GUIDE","THE KILN KITCHEN","LIGHT & STRUCTURE"]
tech = ["PULSE GEL","FLUX CELL","SEED BANK","REEF LAB","LOGIC","BLACK BOX","SHIFT","FLIGHT PATH",
        "TRANSIT","BEACON","CUSTOMS","CLINIC","FOUNDERS","ORBIT","CIPHER","ARC","VECTOR","HELIO",
        "CIRCUIT","HARNESS","TRIAGE","GYRO","FUSION","SERVICE","CAUTION","NORTH","MERIDIAN",
        "FREQUENCY","MODEL 07","ELECTRIC"]

@lru_cache(None)
def font(size, bold):
    return ImageFont.truetype(str(ROOT / "fonts" / ("ui_bold.ttf" if bold else "ui.ttf")),size)

def text(y, value, size, colour, x=192, width=334, bold=False, anchor="mm"):
    while font(size,bold).getlength(value)>width and size>6:
        size-=1
    d.text((x,y),value,font=font(size,bold),fill=colour,anchor=anchor,stroke_width=1 if bold and size>=32 else 0,stroke_fill=colour)

def rule(y,c=gold,x=36,w=2):
    d.line((x,y,W-x,y),c,w)

def circle(x,y,r,c,width=1,fill=None):
    d.ellipse((x-r,y-r,x+r,y+r),outline=c,width=width,fill=fill)

def landscape(i,c,accent,bg):
    # An engraved circular vignette. Clip contour hatching to the medallion.
    x,y=192,197
    circle(x,y,95,accent,3)
    circle(x,y,89,c,1)
    if i%4==0:
        for a in range(0,360,6):
            b=a*pi/180
            dr=77 if a%30 else 85
            d.line((x+cos(b)*55,y+sin(b)*55,x+cos(b)*dr,y+sin(b)*dr),accent,2)
        for t in [-1,1]:
            for k in range(6):
                a=k*.38
                d.arc((x-46+a*11,y-52,x+46-a*11,y+52),90 if t<0 else -90,270 if t<0 else 90,c,2)
        d.line((x,y-51,x,y+51),c,2)
        d.polygon([(x-5,y-42),(x+12,y-68),(x+32,y-65),(x+19,y-47)],fill=c)
    elif i%4==1:
        for k in range(14):
            u=k*7-17
            span=(79*79-u*u)**.5
            pts=[(x+j,y+u+sin(j*.085+k*.31)*6) for j in range(-int(span),int(span)+1,2)]
            d.line(pts,c,3 if k%4 else 1)
        circle(x-18,y-46,19,accent,1,accent)
        for k in range(4):
            d.arc((x+4+k*8,y-65+k*6,x+32+k*8,y-38+k*6),191,270,c,2)
    elif i%4==2:
        for a in [0,pi*.67,pi*1.34]:
            for k in range(9):
                pts=[]
                for j in range(40):
                    b=j*pi/39
                    u=8+sin(b)*72
                    v=sin(2*b)*(k-4)*6
                    pts.append((x+cos(a)*u-sin(a)*v,y+sin(a)*u+cos(a)*v))
                d.line(pts,c if k%2 else accent,2)
        circle(x,y,7,c,2,c)
    else:
        circle(215,155,23,accent,1,accent)
        for j in range(14):
            span=int((77**2-(j*7-28)**2)**.5)
            d.line([(x+k,y+5+j*5-33*abs(sin(k*.039+j*.04))-16*cos(k*.06)) for k in range(-span,span,2)],c,2)

def barcode(x,y,width,h,c):
    for j in range(x,x+width,5):
        d.rectangle((j,y,j+rng.randint(1,4),y+h-rng.choice((0,1,3))),fill=c)

def cover(index):
    bg=books[index]
    for x in (19,25):
        d.rectangle((x,17,W-x,H-17),outline=gold,width=2)
    text(52,"R E L A Y    E D I T I O N S",14,ivory)
    rule(74)
    text(107,titles[index],34,ivory,bold=True)
    text(142,byline[index],16,gold)
    # Cut-paper evening skyline.
    circle(194,257,86,gold,2)
    circle(227,219,36,gold,1,gold)
    for j in range(36):
        x=36+9*j
        top=rng.randrange(237,290)+int(21*sin(x*.054))
        d.rectangle((x,top,x+8,335),fill=bg,outline=ivory,width=1)
        for y in range(top+6,330,8):
            if rng.random()>.4:d.line((x+2,y,x+5,y),gold,2)
    for j in range(7):
        d.line([(x,315+j*5+12*cos(x*.02+j*.23)) for x in range(34,354,2)],gold,2)
    rule(366)
    text(390,"Nº 0"+str(index+1)+"   •   CEDAR RISE",17,ivory)

# The small labels have their own artwork, separate from the generic
# cargo marks. Draw at three times the pixel density before mipmapping.
class Plate:
    scale = 3

    def __init__(self, item, paper):
        self.item = item
        self.random = random.Random(300 + item)
        self.paper = paper
        self.art = Image.new("RGB", (W*self.scale, H*self.scale), paper)
        self.pen = ImageDraw.Draw(self.art)

    def xy(self, points):
        return [(round(x*self.scale), round(y*self.scale)) for x, y in points]

    def line(self, points, c, w=1):
        self.pen.line(self.xy(points), fill=c, width=round(w*self.scale), joint="curve")

    def poly(self, points, c):
        self.pen.polygon(self.xy(points), fill=c)

    def box(self, left, top, right, bottom, c):
        self.pen.rectangle(self.xy([(left,top),(right,bottom)]), fill=c)

    def disc(self, x, y, r, c, w=0):
        shape = self.xy([(x-r,y-r),(x+r,y+r)])
        self.pen.ellipse(shape, fill=None if w else c, outline=c, width=round(w*self.scale))

    def name(self, y, word, size, c, wide=328, heavy=True, x=192, spacing=0):
        n = size*self.scale
        gap = round(spacing*self.scale)
        while font(n,heavy).getlength(word) + (len(word)-1)*gap > wide*self.scale:
            n -= 1
        face = font(n,heavy)
        pos = x*self.scale - (face.getlength(word) + (len(word)-1)*gap)*.5
        if not gap:
            self.pen.text((x*self.scale,y*self.scale), word, c, face, anchor="mm",
                          stroke_width=int(heavy and size>=34), stroke_fill=c)
            return
        for char in word:
            self.pen.text((pos, y*self.scale), char, c, face, anchor="lm")
            pos += face.getlength(char)+gap

    def border(self, c, inset=16, radius=0, width=2):
        self.pen.rounded_rectangle(self.xy([(inset,inset),(W-inset,H-inset)]),
                                   radius=radius*self.scale, outline=c, width=width*self.scale)

    def star(self, x, y, r, c, n=4, a=0):
        self.poly([(x+r*d*cos(a+k*pi/n),y+r*d*sin(a+k*pi/n))
                   for k in range(2*n) for d in [1 if k%2==0 else .26]],c)

    def rays(self, x, y, inner, outer, c, count=56):
        for j in range(count):
            t = j*2*pi/count
            length = outer if j%3==0 else outer*.902
            self.line([(x+cos(t)*d,y+sin(t)*d) for d in [inner,length]],c,1.8 if j%3==0 else .9)

    def leaf(self, p, q, radius, c, veins, bow=0, ribs=5):
        x,y = p
        dx,dy = q[0]-x,q[1]-y
        length = (dx*dx+dy*dy)**.5
        def point(t, side):
            distance = (bow+radius*side)*max(0,sin(pi*t))**.86
            return x+dx*t-dy*distance/length, y+dy*t+dx*distance/length
        self.poly([point(i/16,1) for i in range(17)] + [point(i/16,-1) for i in range(16,-1,-1)],c)
        self.line([point(i/17,0) for i in range(17)], veins, 1.4)
        for k in range(ribs):
            u = .12+.63*k/ribs
            for s in [-1,1]:
                self.line([point(u,0),point(u+.09,s*.51),point(u+.175,s*.83)],veins,.82)

    def flower(self, x, y, r, c, heart):
        for petal in range(5):
            a=petal*2*pi/5
            self.disc(x+r*.53*cos(a),y+r*.53*sin(a),.44*r,c)
        self.disc(x,y,r*.23,heart)
        for n in range(9):
            self.disc(x+.45*r*cos(.698*n),y+.45*r*sin(.698*n),r*.043,heart)

    def orchard(self):
        # Cherry cordial and dried berry conserve have different forms,
        # scales, paper and type hierarchy, but share the botanical press.
        cherry = self.item==0
        if cherry:
            self.border("#7f2c29",13,10,3)
            self.border("#ae844d",20,8,1)
            self.name(42,"EMBER MESA",15,"#943631",spacing=4)
            self.disc(192,181,106,"#76212b")
            self.rays(192,181,105,121,"#c2874d",75)
            for y in (65,280):
                for x in [49,335]:
                    self.star(x,y,11,"#98382a")
            self.star(249,193,49,"#b64835",13)
            for u,v in [(120,228),(226,214),(277,258)]:
                self.line([(u,v),((u+158)*.5,136),(167,93)],"#b99c4d",5)
            self.leaf((170,104),(49,191),25,"#193c3c","#e3be79",19,10)
            self.leaf((167,104),(335,126),36,"#355343","#e8c97d",-23,12)
            self.leaf((208,120),(317,184),20,"#466658","#d9be73",-9,8)
            for x,y,r in [(275,255,39),(120,220,57),(217,212,62)]:
                self.disc(x,y,r+1,"#f2cd83")
                self.disc(x,y,r-2,"#781f2e")
                self.disc(x-r*.1,y-r*.09,r*.82,"#bf3236")
                self.disc(x-r*.19,y-r*.2,r*.6,"#dc4c34")
                for k in range(6):
                    t=r*(.37+.09*k)
                    self.line([(x+t*cos(a*.062),y+t*sin(a*.062)) for a in range(6,28)],"#762227",1.2)
                self.leaf((x-r*.56,y-r*.17),(x-r*.17,y-r*.63),r*.09,"#ffce75","#ffce75",r*-.06,0)
            self.name(341,food[0],71,"#7b2326",spacing=1)
            self.name(392,notes[0],22,"#633522",spacing=3)
        else:
            self.box(0,0,W,146,"#8d2141")
            self.name(43,"ORCHARD SELECTION",16,"#ffdca2",spacing=3)
            self.name(93,food[17],68,"#fff1da",spacing=1)
            for x in range(0,405,21):
                self.disc(x,145,11,"#8d2141")
            self.disc(204,262,101,"#f0aa9a")
            for a in range(7):
                angle=a*.898
                self.leaf((196,258),(196+151*cos(angle),258+95*sin(angle)),25,
                          "#194344" if a%2 else "#307465","#e6c787",14)
            for x,y in [(104,283),(230,316),(183,202),(291,257)]:
                self.disc(x,y,38,"#292244")
                self.disc(x-6,y-6,31,"#52517c")
                self.star(x-7,y-8,17,"#211f40",6)
                self.disc(x-18,y-22,5,"#ddd0dc")
            for x,y,lean in [(155,279,-.31),(235,232,.38)]:
                for j, count in enumerate([3,5,6,5,4,2]):
                    for k in range(count):
                        dx=16*(k-(count-1)*.5)+self.random.randrange(-3,4)
                        dy=j*14-36
                        u=x+dx*cos(lean)-dy*sin(lean)
                        v=y+dy*cos(lean)+dx*sin(lean)
                        self.disc(u,v,12,"#821639")
                        self.disc(u-1,v-2,10,"#cc2950")
                        self.disc(u-4,v-6,3,"#ffad84")
                for k in [-1,0,1]:
                    self.leaf((x+lean*35,y-31),(x+lean*8+24*k,y-53+6*abs(k)),
                              7,"#1c574b","#77a15e",k*4,2)
            self.flower(108,188,26,"#fff8e2","#eea43e")
            self.flower(272,316,24,"#fff8e2","#eea43e")
            self.name(396,notes[17],28,"#75213c",spacing=4)
            self.border("#ddb183",13,0,2)

    def ocean(self):
        tonic=self.item==1
        turquoise="#5ac9b6"
        cream="#f7edc7"
        if tonic:
            self.name(45,"LOW TIDE WORKS",17,turquoise,spacing=4)
            self.rays(192,173,89,109,"#2b8f9d",70)
            self.disc(192,173,79,"#96dfcf")
            self.disc(206,159,68,self.paper)
            for j in range(18):
                self.star(self.random.randrange(51,333),self.random.randrange(84,200),
                          self.random.randrange(2,8),cream)
            for s in [-1,1]:
                for i in range(4):
                    self.leaf((192+s*85,249),(192+s*(52+31*i),117+20*i),13,
                              turquoise if i%2 else "#3f9eaa",self.paper,11*s,7)
            for j in range(14):
                curve=[(x,216+j*6+13*sin(x*.04+j*.28)+11*cos(x*.015+j*.13)) for x in range(18,368,2)]
                self.poly(curve+[(366,330),(18,330)],"#16456b")
                self.line(curve,cream if j%4==0 else turquoise,3 if j%4==0 else 1)
            self.box(18,313,366,426,cream)
            self.name(349,food[1],56,self.paper)
            self.name(398,notes[1],19,"#115466",spacing=4)
            self.border(turquoise,12,6,3)
        else:
            self.disc(192,231,133,cream)
            self.disc(192,231,124,"#d28239",2)
            for s in [-1,1]:
                for k in range(5):
                    x=192+s*(119+k*12)
                    self.leaf((192+s*144,451),(x,41+30*k),16,"#196e60" if k%2 else "#52986b",turquoise,37*s,12)
            for j in range(3):
                x,y=161+39*j,132-7*j
                self.poly([(x-8,y),(x,y-6),(x+12,y),(x,y+6),(x-8,y),(x-16,y+6),(x-16,y-6)],"#165563")
            self.name(64,"LOW TIDE",24,cream,spacing=6)
            self.name(187,"KELP",66,self.paper)
            self.name(251,"CRISPS",59,self.paper,219)
            self.name(306,notes[16],20,"#7e4318",spacing=2)
            for j in range(11):
                self.line([(x,377+j*6+7*sin(x*.07+j*.41)) for x in range(0,385,2)],turquoise,2)
            self.border(cream,15,22)

    def highlands(self):
        # Four different silhouettes, each laid out around its own horizon.
        night=self.item==2
        cedar=self.item==5
        ice=self.item==6
        if night:
            tones=["#cd6742","#84403a","#472338","#151929"]
            self.name(52,"M I D N I G H T   /   0 7",15,gold)
            self.disc(180,170,76,"#f9b969")
            self.disc(211,148,64,self.paper)
            for j in range(37):
                self.star(self.random.randrange(27,355),self.random.randrange(84,204),
                          self.random.choice([2,3,4,6]),"#ffe6b1")
        elif cedar:
            tones=["#638471","#3a715d","#174f49","#0b3332"]
            self.disc(188,195,149,"#efc880")
            for j in range(17):
                self.line([(20,101+j*7),(364,101+j*7)],"#df9865",1)
            self.disc(192,157,53,"#fff0b8")
        elif ice:
            tones=["#b2e1ec","#6bbfdc","#257eb6","#174e83"]
            self.box(0,0,W,313,"#c7eff3")
            self.disc(267,122,72,"#fcfaf0")
            self.star(89,89,37,"#217e9e",8)
            self.disc(89,89,26,"#217e9e",2)
        else:
            tones=["#ed8850","#de4c28","#ac2828","#252834"]
            self.disc(183,185,92,"#ffc756")
        for j,c in enumerate(tones):
            peaks=[(x,204+j*19+21*sin(x*.029+j*2.1)+11*sin(.063*x+j)+3*sin(.32*x))
                   for x in range(-1,390,2)]
            self.poly(peaks+[(390,H),(-1,H)],c)
            if night or cedar:
                for offset in [5,11,16]:
                    self.line([(x,y+offset) for x,y in peaks],gold,.85)
            if ice:
                x,y=[(45,170),(293,147),(163,74),(227,198)][j]
                w=133 if j==2 else 96
                self.poly([(x-w,288),(x,y),(x+w,277)],c)
                self.poly([(x-w,288),(x,y),(x-23,y+85),(x-34,y+77)],"#f9f4dd")
                self.poly([(x,y),(x+36,y+109),(x+14,y+79),(x+19,y+115),(x-7,y+56)],"#f9f4dd")
                for k in range(4):
                    self.line([(x-8,y+20+k*15),(x-59,y+131+k*10)],"#f8faee",1)
        if cedar:
            for x,y,h in [(49,282,177),(317,288,155),(129,313,119),(227,308,161),(192,313,224)]:
                for j in range(12):
                    v=y-h+j*h/14
                    w=h*(.037+j*.014)
                    self.poly([(x-w,v+.17*h),(x,v),(x+w,v+.17*h),(x,v+.119*h)],tones[-1])
                self.line([(x,y),(x,y-h*.72)],"#b79859",1.6)
            self.name(344,food[5],68,"#fbdda6",spacing=2)
            self.name(397,notes[5],20,gold,spacing=2)
            self.border(gold,15,31,2)
        elif night:
            for i in range(3):
                self.line([(113+i*35+13*sin(j*.049+i*.55),122+j) for j in range(135)],"#ffdd9a",2)
            self.name(332,food[2],51,"#ffe8b7")
            self.name(392,notes[2],23,"#f69850",spacing=4)
            self.border("#d99249",17,0)
            for x in (35,349): self.star(x,52,12,gold)
        elif ice:
            for j in range(9):
                self.line([(0,255+j*5),(W,261+j*5)],"#88d9ef" if j%2 else "#dcf5ed",1+j%3)
            self.box(0,302,W,H,"#f8f5dd")
            self.name(351,food[6],68,"#0d507c",spacing=2)
            self.name(402,notes[6],22,"#196890",spacing=4)
            self.border("#145381",14,0)
        else:
            self.box(0,0,W,68,"#fc532e")
            self.name(37,"FIELD SUPPLY    /    R-18",20,"#171c2b",spacing=1)
            for j in range(3):
                self.line([(44+j*12,106),(44+j*12,193)],"#dd4723",3)
                self.line([(340-j*12,106),(340-j*12,193)],"#dd4723",3)
            shield=[(192,76),(282,129),(282,230),(192,282),(102,230),(102,129)]
            self.poly(shield,"#252834")
            self.line(shield+[shield[0]],"#ffdca1",5)
            self.poly([(165,110),(219,110),(190,165),(247,165),(145,254),(182,189),(132,189)],"#f95126")
            self.poly([(166,110),(191,110),(164,174),(204,174),(146,251),(182,189),(132,189)],"#ffbc36")
            for x in (125,258):
                self.star(x,212,10,"#fff4de")
            self.box(0,293,W,H,"#252834")
            self.name(336,food[18],74,"#fff4de",spacing=1)
            self.name(393,notes[18],23,"#ff9d55",spacing=2)
            for x in range(-30,401,26):
                self.poly([(x,451),(x+19,428),(x+32,428),(x+13,451)],"#fc532e")

    def sunrise(self):
        orange="#eb581b"
        dark="#a03619"
        pale="#ffeab5"
        self.rays(192,241,103,237,"#fabe50",60)
        self.box(0,0,W,116,orange)
        self.name(61,food[3],63,pale,spacing=1)
        self.line([(23,107),(361,107)],pale,3)
        for x,y,r in [(249,206,71),(145,260,94)]:
            self.disc(x,y,r,dark)
            self.disc(x,y,r-3,orange)
            self.disc(x,y,r-12,pale)
            for j in range(11):
                a=j*.5712
                self.poly([(x+9*cos(a+.28),y+9*sin(a+.28))]+[(x+(r-19)*cos(a+k*.062),y+(r-19)*sin(a+k*.062)) for k in range(9)],orange)
                for k in range(3):
                    b=a+.13*k+.1
                    self.line([(x+length*cos(b),y+length*sin(b)) for length in (r*.29,r*.61)],"#ffb843",2)
        self.leaf((166,175),(57,129),22,"#165849",pale,-19,7)
        self.leaf((229,304),(339,250),24,"#216550",pale,31,7)
        self.box(34,370,350,417,orange)
        self.name(392,notes[3],23,pale,spacing=2)
        self.border(dark,13,16,3)

    def almond(self):
        dark="#164537"
        ochre="#bd894c"
        self.border(ochre,17,12)
        self.name(61,food[4],65,dark,spacing=1)
        self.name(111,notes[4],23,"#774624",spacing=3)
        self.disc(192,269,127,ochre,2)
        self.disc(192,269,119,ochre,1)
        for j,(x,y,r,bow) in enumerate([(46,170,19,-47),(56,274,22,-27),(122,130,29,-9),(300,137,22,10),
                                        (347,224,19,36),(321,326,26,37),(114,374,27,-16)]):
            self.leaf((181,311),(x,y),r,["#365545","#537657",dark][j%3],"#f2d29c",bow,9)
        for x,y,r in [(112,218,30),(251,218,39),(297,273,25)]:
            self.flower(x,y,r+2,ochre,ochre)
            self.flower(x,y,r,"#fff8dd",ochre)
        for n in range(2):
            p,q=(122+150*n,373-n*7),(155+72*n,242+11*n)
            self.leaf(p,q,42,"#673624",ochre,10-15*n,0)
            for j in range(-5,6):
                self.line([(p[0]+(q[0]-p[0])*t+sin(pi*t)*(10-15*n+j*6.1),p[1]+t*(q[1]-p[1]))
                           for t in [k/36 for k in range(37)]],"#dda762" if j%2==0 else "#bd7337",2.8)
        self.name(410,"EMBER MESA   •   CREAMERY",14,dark,spacing=1)

    def chai(self):
        plum="#331d38"
        warm="#e59441"
        self.border(gold,14,5)
        self.disc(192,184,142,plum)
        self.disc(192,184,136,gold,1)
        self.disc(192,184,126,gold,3)
        for j in range(24):
            a=j*pi/12
            self.leaf((192+cos(a)*87,184+sin(a)*87),(192+cos(a)*120,184+sin(a)*120),9,
                      warm if j%2 else "#c34b35",plum,1,0)
            self.disc(192+cos(a)*132,184+sin(a)*132,3,gold)
        # Star anise, eight split seed pods.
        self.disc(192,184,83,"#9d3a38")
        for j in range(8):
            a=j*pi/4
            self.leaf((192,184),(192+cos(a)*83,184+sin(a)*83),19,gold,plum,0,0)
            self.leaf((192+cos(a)*16,184+sin(a)*16),(192+cos(a)*66,184+sin(a)*66),10,
                      "#632232","#c5803b",1,0)
            self.disc(192+cos(a)*47,184+sin(a)*47,6,warm)
        self.star(192,184,21,plum,8)
        for x in [51,333]:
            self.star(x,56,20,gold,8)
            self.star(x,298,17,gold,8)
        self.name(351,food[7],64,"#ffe4a7")
        self.name(402,notes[7],21,"#fcb965",spacing=5)

    def cocoa(self):
        self.box(0,0,W,121,"#562339")
        self.name(61,food[15],80,"#ffe1b8",spacing=5)
        self.poly([(0,121),(384,121),(192,320)],"#c77a5b")
        for p,q,b in [((146,336),(59,125),-63),((129,277),(334,154),-15),((186,312),(367,279),18)]:
            self.leaf(p,q,43,"#21433e","#b48052",b,13)
        for k in range(9):
            self.leaf((260,139),(137,338),71-k*8,"#71282c" if k%2==0 else "#d66425","#ffb541",10,0)
        self.leaf((260,139),(137,338),9,"#d78c30","#fcc468",3,0)
        for i in range(3):
            x=65+i*28
            self.leaf((x,344),(x+8,291),14,"#632935","#dc9258",7,0)
        self.name(382,notes[15],32,"#552435",spacing=2)
        self.border("#edaf6c",15,0,2)
        self.border("#edaf6c",22,0,1)

    def mill(self):
        self.disc(192,192,118,"#ae502d")
        self.disc(192,192,110,"#edab45")
        self.disc(192,192,105,"#fadc84",2)
        for j in range(10):
            self.line([(x,226+j*9+16*cos(.025*x+.11*j)) for x in range(33,354,4)],self.paper,4)
        self.poly([(154,258),(172,144),(213,144),(231,258)],self.paper)
        self.poly([(160,144),(191,118),(222,144)],self.paper)
        self.box(183,224,201,259,"#efbd69")
        for j in range(4):
            a=.58+j*pi*.5
            def xy(u,v):
                return 192+u*cos(a)-v*sin(a),157+u*sin(a)+v*cos(a)
            self.line([xy(0,0),xy(97,0)],self.paper,5)
            self.line([xy(25,0),xy(25,15),xy(97,15),xy(97,0)],self.paper,3)
            for m in range(31,97,7):
                self.line([xy(m,0),xy(m,15)],self.paper,2)
        for s in [-1,1]:
            for j in range(13):
                x=192+s*(138+11*sin(j*.18))
                y=277-15*j
                for k in [-1,1]:
                    self.leaf((x,y),(x+16*k,y-32),5,gold,"#c07f34",0,0)
        self.name(48,notes[19],21,"#f6d599",spacing=3)
        self.name(344,food[19],55,"#ffefc2")
        self.name(398,"CEDAR RISE   /   MILL 04",15,gold,spacing=2)
        self.border(gold,13,0)

    def cashews(self):
        deep="#3b3722"
        for i in range(12):
            a=i*pi/6
            self.leaf((192,244),(192+202*cos(a),244+195*sin(a)),29,
                      "#285842" if i%2 else "#52905b","#e0ae61",30,11)
        self.box(0,0,W,124,deep)
        self.name(53,food[20],66,"#fbe2a7")
        self.name(101,notes[20],18,"#edb353",spacing=3)
        for x,y,a in [(142,217,.39),(244,224,2.14),(179,313,-1.7)]:
            for offset,col,width in [(6,"#713a1c",49),(0,"#e18d32",47),(-4,"#f5c474",39),(-8,"#ffedb6",27)]:
                for j in range(32):
                    theta=a+j*.112
                    self.disc(x+38*cos(theta),offset+y+40*sin(theta),
                              width*(.42+.09*cos(.16*j)),col)
        self.box(64,383,320,421,deep)
        self.name(401,"EMBER MESA     •     NO.20",16,"#ffdda5",spacing=1)
        self.border("#f7cc89",15,15)

    def finish(self):
        # Local seeded ink flecks. Keep other tiles byte-for-byte unchanged.
        dust = ImageDraw.Draw(self.art,"RGBA")
        for _ in range(6500):
            x,y=self.random.randrange(W*self.scale),self.random.randrange(H*self.scale)
            r=self.random.choice([1,2,3])
            dust.ellipse((x,y,x+r,y+r),fill=self.random.choice([(35,17,8,26),(252,224,165,39)]))
        return self.art.resize((W,H), Image.Resampling.LANCZOS)


# Entries not in this table use the original artwork and deterministic RNG.
packaging = {
    0: ("#f5deb2",Plate.orchard), 1: ("#122f50",Plate.ocean),
    2: ("#151929",Plate.highlands), 3: ("#fde39b",Plate.sunrise),
    4: ("#f6eacd",Plate.almond), 5: ("#0b3332",Plate.highlands),
    6: ("#e5f5f1",Plate.highlands), 7: ("#652035",Plate.chai),
    15: ("#eab487",Plate.cocoa), 16: ("#0c4843",Plate.ocean),
    17: ("#f8cfb6",Plate.orchard), 18: ("#ffdcb3",Plate.highlands),
    19: ("#293340",Plate.mill), 20: ("#f8c258",Plate.cashews),
}

for i in range(64):
    rng=random.Random(i+481)
    base=colours[i%8]
    light=i in (0,3,4,6,9,12,14,15,17,20)
    bg,fg=(ivory,base) if light else (base,ivory)
    if 21<=i<26:bg=books[i-21]
    if 26<=i<29:bg=ivory
    if 29<=i<34:bg=books[i-29]
    if i==34:bg="#173f39"
    if i>34:bg=ink if i%3 else "#d6d3b6"
    tile=Image.new("RGB",(W,H),bg)
    d=ImageDraw.Draw(tile)
    if i in packaging:
        paper, draw = packaging[i]
        label = Plate(i, paper)
        draw(label)
        tile = label.finish()
    elif i<len(food):
        line=base if light else gold
        d.rounded_rectangle((20,18,364,430),radius=29,outline=line,width=3)
        d.rounded_rectangle((28,26,356,422),radius=24,outline=line,width=1)
        for x in (43,341):
            for y in range(90,326,12):
                d.polygon([(x,y-3),(x+3,y),(x,y+3),(x-3,y)],fill=line)
        text(56,["EMBER   •   MESA","LOW  TIDE  WORKS","KIT  /  07","CEDAR   RISE"][i%4],19,fg)
        rule(78,line,62)
        landscape(i,fg,"#bb672e" if light else gold,bg)
        text(326,food[i],44,fg,width=292,bold=True)
        text(367,notes[i],18,fg)
        rule(387,line,70,1)
        text(403,"BATCH   %03d     /     RING   01"%(13*i+23),12,fg)
    elif i<26:cover(i-21)
    elif i<29:
        d.rectangle((16,16,367,431),outline=base,width=3)
        d.rectangle((23,23,360,92),fill=base)
        text(56,["AIR MAIL","BOARDING PASS","SERVICE DOCKET"][i-26],31,ivory,bold=True)
        text(128,["CEDAR RISE","RELAY  →  KESTREL","DRIVE ASSY."][i-26],29,ink,bold=True)
        for j,word in enumerate(["ORIGIN   /   NORTH PORT","DISTRIBUTION   /   RING 01","DESK   /   06     SHIFT   /   28","HOLD FOR COLLECTION","LOGGED   /   04  MAY"]):
            rule(157+j*34,base,36,1)
            text(174+j*34,word,15,ink,x=45,anchor="lm")
        barcode(46,348,150,42,ink)
        text(405,"01  388  205  40",12,ink,122)
        circle(286,356,53,"#ac3d23",4)
        circle(286,356,45,"#ac3d23",1)
        text(354,"PORT",22,"#ac3d23",286,bold=True)
        text(377,"R-01",12,"#ac3d23",286)
    elif i<34:
        for x in [18,29]:d.rectangle((x,21,384-x,427),outline=gold,width=4)
        text(221,titles[i-29],43,ivory,width=307,bold=True)
        text(334,"VOL   /   0"+str(i-28),38,gold)
        for y in (133,289):rule(y,gold,57,5)
        text(84,"R E L A Y",36,ivory)
    elif i==34:
        landscape(2,ivory,gold,bg)
        text(331,"K E S S A R I",32,ivory,bold=True)
        for y in (33,415):rule(y,gold,0,6)
    else:
        fg=ivory if bg==ink else ink
        accent=["#dd6737","#4aa899","#c49249"][i%3]
        d.rectangle((12,14,370,432),outline=fg,width=3)
        d.rectangle((28,31,118,123),fill=accent)
        for x in [38,58,78]:
            d.polygon([(x,106),(x+13,106),(x+29,47),(x+16,47)],fill=ivory)
        text(53,"R E L A Y",26,fg,x=235,width=200,bold=True)
        text(95,"UNIT   /   %05d"%(i*29),21,fg,x=234)
        rule(139,fg,26,3)
        text(188,tech[i-35],42,fg,width=310,bold=True)
        if i==42:
            for k in range(4):
                d.line([(x,279+sin(x*.034+k)*27) for x in range(27,352,2)],["#b8d5db",accent,"#dc8139",fg][k],3)
        else:
            for j,s in enumerate(["SPEC   D2    /    LOT   4319","STATION    SUPPLY    CO.","TRACE    •    %05d"%(i*413)]):
                text(246+32*j,s,18,fg,31,312,anchor="lm")
        rule(338,fg,26,2)
        barcode(32,356,214,48,fg)
        text(375,"R%02d"%i,30,accent,299,bold=True)
    sheet.paste(tile,(i%8*W,i//8*H))
sheet.save(ROOT/"ui/prop_print.png",optimize=True)

