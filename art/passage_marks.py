"""Typeset the embossed locker labels with the onboard display fonts.
Run python art/passage_marks.py alongside passage.py. No source bitmaps.
Top 1280 px are printing plates. The lower band is a contact finish mask.
"""
import math, os, sys, random
from PIL import Image, ImageDraw
from displays import OUT, font, HEAD, TEXT

DARK = (39, 49, 55)
ICE = (208, 217, 215)
MILK = (225, 224, 208)
GREY = (152, 165, 166)
ORANGE = (231, 113, 47)
KITS = [
    ('FLIGHT LOGS', 'CHARTS'), ('SURVEY', 'OPTICS'), ('TOOL ROLL', 'CABIN LINEN'),
    ('WATER', 'LINERS'), ('GALLEY', 'PACKS'), ('RATIONS', 'BEDDING'), ('RESERVES', 'SUITS'),
    ('CANTEENS', 'GLOVES'), ('INSULATION', 'HELMETS'), ('SPARE PARTS', 'REPAIR'),
    ('WASH KIT', 'FILTERS'), ('FIRST AID', 'SENSORS'), ('OXYGEN', 'RIGGING'), ('TRAUMA KIT', 'EVA KIT')]
def sheet():
    atlas = Image.new("RGB",(2048,2048), DARK)
    d=ImageDraw.Draw(atlas)
    def text(x,y,label,h,fg=MILK,face=HEAD):
        d.text((x,y),label,font=font(face,h),fill=fg,anchor='lm')
    def box(x,y,w,h,c):
        d.rectangle((x,y,x+w-1,y+h-1),fill=c)
    # Navigation convention. Looking forward, port is on the left.
    for i in range(28):
        x, y = 16+i%4*512, 16+i//4*128
        side = i//14
        n = i%14+1
        box(x+1,y+3,107,90,ICE)
        text(x+20,y+43,'%02d'%n,79,DARK)
        box(x+116,y+3,7,90,ORANGE)
        text(x+142,y+24,'STBD    /    LOCKER' if side else 'PORT    /    LOCKER',23,GREY,TEXT)
        text(x+141,y+62,KITS[n-1][side],41)
        # A stamped part number also distinguishes the short and long bays.
        text(x+389,y+23,'K-%03d'%(805+i),23,ICE,TEXT)
        for j in range(18):
            box(x+391+j*4,y+47,1+((31*i+j*j)%3),37,GREY)
    text(86,946,'LIFT',62,ICE)
    d.line([(35,968),(35,930),(20,945),(35,930),(50,945)],fill=ORANGE,width=6)
    text(286,948,'12 KG   /   MAX LOAD',41,ICE)
    text(696,948,'RETURN AIR    /    02',44,ICE)
    text(1144,947,'AIR      +      48 V',42,ICE)
    text(1720,948,'SYSTEMS   /   AUX',37,ICE)
    box(16,1038,500,238,MILK)
    box(28,1050,476,60,DARK)
    text(42,1076,'SEAL INSPECTION',38)
    text(47,1132,'HOLD  0.70 BAR',27,DARK)
    text(325,1132,'PASS',27,DARK)
    box(40,1156,441,2,GREY)
    text(47,1176,'TESTED     14  /  09',30,DARK,TEXT)
    text(325,1176,'J . H.',31,DARK)
    box(40,1202,441,2,GREY)
    text(47,1229,'NEXT        14  /  03',30,DARK,TEXT)
    d.line([(390,1142),(410,1150),(454,1117)],width=6,fill=(34,96,123))
    text(571,1085,'SERVICE   /   48 V',53)
    text(1558,1086,'+   FIRST AID',65)
    # Latch test tool. Reserve the last two strips for the mechanical
    # indicator on suit and oxygen cases and the mark on the test button.
    text(572,1203,'SEAL TEST',55)
    text(790,1207,'bar',45,GREY,TEXT)
    box(895,1189,429,12,(199,89,52))
    box(1128,1189,121,12,(111,197,169))
    for i in range(21):
        box(895+i*21,1202,3,14 if i%2 else 23,ICE)
    for x,n in [(896,'0'),(1106,'0.5'),(1316,'1')]:
        d.text((x,1240),n,font=font(HEAD,32),fill=ICE,anchor='mm')
    text(1395,1203,'PRESS',59)
    text(1585,1204,'TO CHECK',48,GREY)
    # Actual size of the repeating field on metal is 44 by 15 cm.
    # The red channel records small abrasions. Green carries grease ridges.
    box(0,1280,2048,768,(0,0,0))
    rng = random.Random(31072)
    for i in range(390):
        x,y=rng.randrange(24,1900),rng.randrange(1303,2019)
        length=rng.expovariate(.053)+3
        a=rng.uniform(-1.,1.) if i%4 else rng.uniform(-3.,3.)
        d.line((x,y,x+math.cos(a)*length,y+math.sin(a)*length),fill=(rng.randint(42,211),0,0),width=1+i%2)
    for cx,cy in [(133,1560),(225,1613),(268,1770),(682,1520),(1035,1686),(1101,1650),(1447,1799),(1848,1591)]:
        a=rng.random()*4
        for i in range(22):
            radius=i*2.11+2.4
            start=rng.random()*1.8+a
            for j in range(38):
                t=start+j*.134
                x=radius*math.cos(t)
                y=radius*math.sin(t)*1.41+math.cos(x*.109)*2.38
                u=cx+x*math.cos(a)+y*math.sin(a)
                v=cy+y*math.cos(a)-x*math.sin(a)
                if j and rng.random()>.12:
                    d.line((last[0],last[1],u,v),fill=(0,int((22-i)*8.5),0),width=1)
                last=(u,v)
    return atlas

if __name__ == '__main__':
    sheet().save(os.path.join(sys.argv[1] if len(sys.argv)>1 else OUT,"passage_marks.webp"),
                 lossless=True, quality=90, method=5)
