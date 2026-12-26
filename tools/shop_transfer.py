"""Meridian blackboard, baked goods cards and underglaze transfer sheets.
Procedural original artwork. From root run python tools/shop_transfer.py.
"""
from functools import lru_cache
from math import cos, sin, pi
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw, ImageFont

assets = Path(__file__).resolve().parents[1] / "game/assets"
sheet = Image.new("RGB", (2048,2048))
ochre,cream,ivory,ink = "#d5a252","#e7d6b7","#fff4cd","#1a302e"
rng=Random(134)
@lru_cache(None)
def font(px,bold):
    return ImageFont.truetype(str(assets/"fonts"/("ui_bold.ttf" if bold else "ui.ttf")),px)

def caption(x,y,s,sz,col,bold=False,anchor="mm",width=426):
    while font(sz,bold).getlength(s)>width:
        sz-=1
    d.text((x,y),s,fill=col,font=font(sz,bold),anchor=anchor)

def disk(x,y,r,col):
    d.ellipse((x-r,y-r,x+r,y+r),fill=col)

def brush(points,col,width):
    d.line(points,col,width,joint="curve")
    for x,y in points[::4]:
        disk(x,y,width*.49,col)

def petal(x,y,angle,length,width,base,vein):
    def xy(t,h):
        a=length*t
        b=width*(sin(t*pi)**.78*h+.23*sin(t*4))
        return (x+a*cos(angle)-b*sin(angle),y+a*sin(angle)+b*cos(angle))
    d.polygon([xy(j/16,k) for k in (1,-1) for j in (range(17) if k>0 else range(16,-1,-1))],fill=base)
    for k in [-.63,-.28,.11,.42]:
        d.line([xy(j/16,k) for j in range(2,rng.randint(8,16))],vein,2)

def transfer(i):
    ground,dark,mid,bloom,light=[
        ("#e9e6d5","#123057","#3f6590","#264e7d","#a6c0c8"),
        ("#173e40","#8b6e35","#c8a05c","#efddd0","#b65643"),
        ("#ecddbb","#4e4233","#799276","#b13f25","#e79960"),
        ("#172035","#887143","#dcaf66","#dac89a","#fff1bf"),
        ("#89ac99","#295857","#507363","#e1e3c3","#89ae9a"),
        ("#a63c24","#571f17","#efb656","#fae9c1","#e8ab58")][i]
    d.rectangle((0,0,511,511),fill=ground)
    for y in (40,462):
        for k,w in [(-23,6),(-16,2),(24,5)]:
            d.line((0,y+k,512,y+k),dark if i%2==0 else mid,w)
        for x in range(-32,560,32):
            d.line([(x-16,y+9),(x,y-10),(x+16,y+9)],mid,3)
            disk(x,y+5,4,mid)
    if i in (0,3,4):
        # Layered peaks over water, with irregular pen strokes in each ridge.
        disk(329,163,64,bloom)
        for j in range(7):
            y=211+j*23
            points=[(x,y-47*sin(x*.012+j*.57)-32*abs(sin(x*.037-j))**.4+4*cos(x*.18)+rng.uniform(-2,2)) for x in range(-2,518,3)]
            tone=[light,mid,dark,mid,dark,mid,dark][j]
            d.polygon(points+[(518,394),(-2,394)],fill=tone)
            for x,v in points:
                d.line((x,v,x+10+rng.randrange(26),v+23),ground if x%2 else bloom,1)
        for y in range(355,438,6):
            for x in range(-16,550,26):
                xx=x+rng.randrange(22)
                d.line((xx,y,xx+rng.randrange(32),y-2),mid,3)
        for x,y in [(119,142),(178,113),(202,159)]:
            brush([(x-24,y-5),(x-8,y-2),(x,y+7),(x+6,y-3),(x+19,y-12)],dark,4)
        for x,side in [(20,1),(495,-1)]:
            for h in range(6):
                a=x+side*rng.randint(0,62)
                b=340-25*h
                brush([(x,379),(a,b)],dark,4)
                for j in range(7):
                    petal(a,b,side*(j-3)*.45-pi*.5,44+rng.randrange(42),4,dark,mid)
    else:
        for k in range(4):
            pts=[(245+244*sin(a*.046+k*.11),454-a*3.95) for a in range(96)]
            brush(pts,mid if k%2==1 else dark,5 if k==0 else 3)
        for x,y,n in [(97,208,9),(364,172,12),(236,331,10),(453,336,7)]:
            for j in range(12):
                petal(x,y,j*pi/6+.38,rng.randrange(58,112),rng.randrange(8,19),mid,dark)
            for j in range(n):
                petal(x,y,j*2*pi/n,rng.randrange(51,81),16,bloom,light)
            for j in range(n-2):
                petal(x,y,j*2*pi/(n-2),45,12,light,bloom)
            disk(x,y,19,dark)
            for j in range(25):
                a=j*2.4
                disk(x+4*j**.5*cos(a),y+4*j**.5*sin(a),3,ochre)
    # Porcelain transfer speckle, not wear on the glaze itself.
    for _ in range(530):
        x,y=rng.randrange(512),rng.randrange(512)
        disk(x,y,rng.random(),mid)

def wheat(x,y):
    for sense in [-1,1]:
        for i in range(6):
            petal(x+sense*(24+i*13),y-4*i,sense*-.93+(pi if sense<0 else 0),21,5,ochre,ivory)
            petal(x+sense*(24+i*13),y-4*i,sense*.23+(pi if sense<0 else 0),21,5,ochre,ivory)
        d.line((x+sense*9,y+5,x+sense*108,y-24),ochre,2)

menu=[("Country loaf","6.50"),("Honey roll","4.00"),("Croissant","3.50"),
      ("Espresso","3.00"),("Flat white","4.50"),("Cafe latte","5.00")]
for i in range(16):
    tile=Image.new("RGB",(512,512),ink)
    d=ImageDraw.Draw(tile)
    if i==0:
        for j in range(3300):
            x,y=rng.randrange(512),rng.randrange(512)
            d.line((x,y,x+rng.randrange(31),y+rng.choice([-1,0,1])),"#203733")
        caption(256,65,"M E R I D I A N",49,ivory,True)
        wheat(256,130)
        for j,(name,cost) in enumerate(menu):
            y=174+44*j
            caption(54,y,name,29,cream,False,"lm")
            caption(458,y,cost,28,ivory,True,"rm")
            for x in range(72+int(font(29,False).getlength(name)),366,9):
                disk(x,y+8,1,ochre)
        d.line((42,429,470,429),ochre,3)
        caption(256,463,"OPEN   •   06.30   –   21.00",21,ochre,True)
    elif i==1:
        # Four tiles, one block-printed corner motif repeated radially.
        for x in (128,384):
            for y in (128,384):
                d.rounded_rectangle((x-125,y-125,x+125,y+125),radius=6,fill="#cecdb1",outline=ochre,width=3)
                for k in range(8):
                    angle=pi*k/4
                    petal(x,y,angle,110,20,"#27615e" if k%2==0 else "#66887d",cream)
                    disk(x+cos(angle)*96,y+sin(angle)*96,7,ochre)
                disk(x,y,30,ink)
                disk(x,y,18,ochre)
    elif 2<=i<=8:
        d.rectangle((0,0,511,511),fill=cream)
        d.rectangle((20,22,492,490),outline=ink,width=8)
        d.rectangle((32,34,480,478),outline=ink,width=2)
        name,cost=(menu[i-2] if i<=4 else [("Honey roll","4.00"),("Porcelain","68.00"),("Bottled","8.50"),("Pantry","12.00")][i-5])
        caption(256,92,"M E R I D I A N" if i<6 else "N I G H T   /   M 2",36,ink,True)
        caption(256,201,name,84,ink,True,width=395)
        d.line((62,278,450,278),"#964024",6)
        caption(256,364,cost,118,"#84321c",True)
    elif i<15:transfer(i-9)
    else:
        d.rectangle((0,0,511,511),fill="#1f514c")
        for r in (230,218,187):
            d.ellipse((256-r,256-r,256+r,256+r),outline=ochre,width=5)
        wheat(256,170)
        caption(256,243,"M E R I D I A N",41,ivory,True)
        caption(256,305,"B R E A D    &    B R E W",21,cream)
        caption(256,364,"•    R 3    •",24,ochre)
    sheet.paste(tile,(i%4*512,i//4*512))
sheet.save(assets/"ui/shop_transfer.png",optimize=True)
