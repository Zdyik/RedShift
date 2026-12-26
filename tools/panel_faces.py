"""Draw the original fixed legends of the sixteen station instruments.
The active sweep is drawn by relay_prop.gdshader. No external art inputs.
Run from the repository root using Python and Pillow.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
from math import sin, cos, pi

root=Path(__file__).resolve().parents[1]/"game/assets"
units=[
    ("CANOPY","IRRIGATION","FLOW","PH","FEED"),
    ("PIPIT","LIVERY","BOOTH","PUMP","COAT"),
    ("REEF","HABITAT","TIDE","OXYGEN","LIGHT"),
    ("VITALS","DIAGNOSTICS","SCAN","PULSE","CORE"),
    ("DYNAMO","POWER BUS","PHASE","LOAD","GRID"),
    ("SURVEY","PARALLAX","AZIMUTH","PITCH","LOCK"),
    ("ORBITAL","FLIGHT LINK","BAY","RADAR","DOCK"),
    ("RELAY","FIND A DECK","LIFT","TRAIN","BAY"),
    ("INDEX","ARCHIVES","LOGS","NOTES","MAP"),
    ("TRANSIT","LINE 03","WEST","LOOP","EAST"),
    ("ACCESS","BAY CONTROL","PASS","LINK","SCAN"),
    ("ATLAS","PROJECTION","AXIS","VIEW","LENS"),
    ("VITALS","TELEMETRY","WAVE","SPO2","ECG"),
    ("PORT","DECK STATUS","BERTH","PAD","GATE"),
    ("ORBIT","QUICK PAY","ID","SCAN","PAY"),
    ("CARGO","TRANSFER","LOCK","DOOR","LIFT")]
atlas=Image.new("RGB",(2048,1024),"#081926")
fonts={s: ImageFont.truetype(str(root/"fonts/ui_bold.ttf"),s) for s in (11,13,15,19,24)}
def put(x,y,text,size=15,c="#dae8e5"):
    d.text((x,y),text,font=fonts[size],fill=c,anchor="lm")
def line(p,c,w=1):
    d.line(p,fill=c,width=w)
white="#e0f1f2"
muted="#90aebb"
shadow="#203b49"
amber="#ffa75b"
for i,(name,mode,*labels) in enumerate(units):
    tile=Image.new("RGB",(512,256),"#081722")
    d=ImageDraw.Draw(tile)
    tone=["#4ee5be",amber,"#54c6eb","#8aebd4","#f9ae6d","#adadfc"][i%6]
    d.rounded_rectangle((10,9,501,246),radius=7,outline="#395360",width=2)
    d.rectangle((25,23,31,43),fill=tone)
    put(44,32,name,24,white)
    put(212,34,mode,15,tone)
    put(431,33,"SYS  %02d"%(i+1),13,muted)
    line([22,56,488,56],shadow,2)
    for t in range(12):
        line([27+t*24,71,27+t*24,199],shadow)
    for t in range(7):
        line([27,71+t*21,291,71+t*21],shadow)
    if i in [1,5,6,11,13]:
        for r in (12,32,51,64):
            d.ellipse((157-r,134-r,157+r,134+r),outline="#56747f")
        for a in range(0,360,15):
            q=a*pi/180
            line([157+cos(q)*56,134+sin(q)*56,157+cos(q)*64,134+sin(q)*64],tone,2)
        for t in range(5):
            x=99+int(sin(37*i+t)*56)+t*23
            y=134+int(sin(29*i-t)*41)
            d.rectangle((x,y,x+5,y+5),fill=amber)
        line([157,134,217,114],tone,2)
    elif i in [7,8,9,10,14]:
        for k in range(3):
            y=95+k*43
            line([45,y,135,y,156,y-18,265,y-18],tone if k!=1 else amber,4)
            for x in (46,88,128,175,222,263):
                a=y-18*(x>160)
                d.ellipse((x-5,a-5,x+5,a+5),fill="#081722",outline=white,width=2)
    else:
        for k in range(2):
            line([(x,110+54*k+12*sin(.111*x+.3*i)+8*cos(x*.052+.1*i)
                    - (18 if (x+25*k)%67 in (0,1,2) else 0)) for x in range(28,293)],tone if k==0 else amber,2)
    for j,label in enumerate(labels):
        y=75+48*j
        put(318,y+5,label,15,white)
        put(454,y+6,"0"+str(j+1),13,muted)
        for k in range(22):
            col=shadow if (i+2*j)%11+10<k else (amber if j==2 else tone)
            d.rectangle((319+7*k,y+22,323+7*k,y+31),fill=col)
    line([22,211,488,211],shadow,2)
    put(26,227,"R E L A Y    /    0 1",13,muted)
    put(320,227,"LOCAL   CHANNEL",13,tone)
    atlas.paste(tile,(i%4*512,i//4*256))
atlas.save(root/"ui/panel_faces.png",optimize=True)

