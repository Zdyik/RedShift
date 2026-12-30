"""Chapter 1 fleet. Export the interchangeable outer shells in vessel metres.

blender -b --factory-startup --python-exit-code 1 -P art/fleet_hulls.py
"""
import sys
from math import sin, cos, pi, radians
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import kestrel_frame as k
from kestrel_frame import (box, side, crown, loft, solid, cut, shaft, ring, longitudinal,
                           PEARL, TITANIUM as TI, CARBON as C, BLACK as B, GLASS, LIGHT,
                           COPPER as CU, CABIN)

# The base cabin, landing legs and drive mechanisms are instances of the
# original kit. Only the model-specific outer parts are stored here.
k.TARGET = k.TARGET.with_name("fleet_hulls.glb")
k.groups.clear()
A = k.material("Mark", (.85,.23,.06))
W = k.material("Ceramic", (.72,.78,.81))
L = k.material("Pulse", (.18,.84,.93))

def vane(profile, inner, outer, coat, slope=0., bevel=.066):
    solid([[(x+slope*(y-profile[0][1]),y,z) for z,y in profile]
           for x in (inner,outer)],coat,bevel)

def scoop(pos, w, h, rear=False, glow=L):
    x,y,z=pos
    d = 1 if rear else -1
    for m,a,inset in [(TI,1.,0.),(B,.89,.12),(C,.73,.21)]:
        longitudinal(cut(x,y,w*a,h*a,h*.136),z+d*inset-.1,z+d*inset+.1,m,.035)
    for j in range(5):
        box((x+(j-2)*w*.135,y,z+d*.362),(.116,h*.65,.237),B,.023)
    box((x,y-h*.181,z+d*.486),(w*.62,.103,.099),glow,.02)

def hatch(x,z,y,w,h):
    for mat,dy,scale in [(B,0,1.),(C,.071,.91)]:
        crown(cut(x,z,w*scale,h*scale,min(w,h)*.14),y-.18,y+.046+dy,mat,.028)
    for j in range(6):
        box((x,y+.134,z+(j-2.5)*h*.132),(w*.73,.178,h*.062),TI if j==0 else B)
    for j in [-1,1]:
        for m in [-1,1]:
            shaft((x+w*.396*j,y+.146,z+h*.34*m),1,.06,.061,TI,8)

def sweep(rows,mat,r=.077):
    # Spanwise cut sections, not planar wing polygons.
    solid([[(x,y+v,z) for z,v in cut((a+b)*.5,0,b-a,t,min(t*.31,(b-a)*.22))]
           for x,a,b,y,t in rows],mat,r)

def pod_pin(x,y,z,rad=1.):
    shaft((x,y,z),0,.28,rad,B,20,.024)
    ring((x+.15,y,z),0,.11,rad*.86,rad*.65,TI,24)
    shaft((x+.23,y,z),0,.12,rad*.46,CU,10,.022)

def beam(poly,mat,depth,bevel=.05):
    solid([[(x,y+v,z) for x,y,z in poly] for v in (-depth,0)],mat,bevel)

# SHRIKE / hard-chined cranked delta, two canted thermal blades.
for k.mirror in (1,-1):
    k.group="ShrikeShell"
    # The swept leading edges grow from the sides of the windscreen.
    sweep([(7.7,-40.7,-19.4,3.54,2.5),(11.8,-30.84,10.9,5.22,6.25),
           (17.1,-21.42,9.72,5.64,7.3),(23.8,-8.47,7.47,6.43,4.06),
           (29.69,3.4,7.47,7.21,1.36)],B,.116)
    sweep([(8.8,-38.7,-22.9,4.46,1.34),(12.6,-29.83,4.93,7.16,4.28),
           (17.3,-21.34,6.8,8.75,4.23),(22.6,-10.91,7.1,8.27,2.42),
           (29.68,3.05,6.73,7.76,1.23)],PEARL,.112)
    sweep([(9.6,-37.22,-34.55,4.96,.6),(13.1,-29.74,-26.61,7.66,1.42),
           (18.2,-20.46,-17.73,9.14,1.14),(23.,-10.75,-8.37,8.65,1.02),
           (29.7,2.66,4.72,7.98,.79)],A,.059)
    sweep([(9.6,-35.9,-34.,4.72,.55),(14.,-27.1,-24.2,6.98,.51),
           (22.8,-10.36,-7.8,8.12,.44),(29.5,2.84,5.41,7.48,.36)],TI,.043)
    # Overlapping thermal panels, a deep inlet and witness stripes.
    loft([(-25.,12.47,7.82,2.89,2.27,.6),(-13.,14.65,8.98,6.7,5.38,1.76),
          (-1.17,14.72,9.32,7.4,5.95,1.76),(3.12,15.06,9.73,7.01,4.9,1.1)],PEARL)
    scoop((12.47,7.82,-25.14),2.92,2.)
    for j in range(6):
        z=-11.47+1.24*j
        beam([(12.69,11.99+.043*j,z),(16.4,11.94+.043*j,z+1.28),
              (16.65,11.93+.043*j,z+2.06),(12.69,11.99+.043*j,z+.77)],B,.66)
    for j in range(3):
        x=20.25+j*1.34
        beam([(x,10.47-j*.31,-11+j*2.6),(x+.78,10.31-j*.31,-9.38+j*2.6),
              (x+.78,10.31-j*.31,-6+j*2.6),(x,10.47-j*.31,-7.61+j*2.6)],W if j==0 else A,1.1,.023)
    # Carbon spine, recessed long heat channel and crossbar behind the cabin.
    loft([(-25.4,4.73,10.56,1.4,.9,.27),(-8.9,5.84,12.66,3.,2.37,.54),
          (8.,6.84,13.12,3.69,3.41,.71),(12.4,6.79,13.43,3.32,3.11,.72)],PEARL)
    sweep([(7.5,26.,49.,7.86,5.25),(11.2,32.,49.92,7.34,4.07),
           (11.63,39.,48.1,7.3,2.71)],PEARL)
    side([(27.9,7.4),(35.2,8.96),(49.4,8.78),(46.,7.2)],10.79,11.37,A)
    # Physical keel fins, radiator slats and a narrow ceramic edge.
    vane([(23.,12.46),(39.5,21.36),(44.07,21.36),(43.08,18.),(38.4,11.31)],
         4.1,5.66,PEARL,.39,.114)
    vane([(25.2,13.58),(39.52,21.54),(44.11,21.54),(43.39,20.16),(39.8,20.1)],
         5.88,6.34,A,.39)
    vane([(31.6,15.35),(38.95,19.31),(42.,19.4),(39.1,15.17)],6.36,6.93,B,.39)
    for j in range(4):
        y=15.7+j*.61
        box((7.13+j*.24,y,37.41+.64*j),(.21,.21,4.2-.61*j),TI)
    # Angular front cheek and black break at the top of the razor bow.
    loft([(-57.85,2.,3.03,.79,1.88,.24),(-48.,5.07,3.11,3.75,2.25,.65),
          (-39.,7.16,3.24,3.43,2.81,.86),(-31.,9.43,3.01,2.87,3.8,.84)],PEARL)
    beam([(2.25,4.,-57.9),(6.86,4.22,-48.),(8.79,4.64,-39.3),(7.6,4.66,-39.3)],A,.46)
k.mirror=1
k.group="ShrikePod"
# Deep wedge thrust casings with long swept strakes at the outer trailing edges.
vane([(2.9,4.04),(12.7,10.67),(20.94,11.85),(19.74,8.6),(16.02,4.12),(8.71,2.71)],
     3.13,4.86,PEARL,.197,.107)
vane([(4.76,5.04),(12.94,10.85),(21.11,12.03),(20.55,10.71),(13.1,9.7)],
     4.94,5.24,A,.197)
vane([(10.41,6.41),(14.54,8.92),(18.27,9.41),(16.2,6.74)],5.39,5.55,B,.197,.028)
for j in range(3):
    vane([(12.1+j*1.12,6.93),(13.69+j*1.12,8.23),(14.22+j*1.12,8.24),
          (12.94+j*1.12,6.93)],5.55,5.8,TI,.197,.019)
side([(6.,-3.68),(13.7,-1.49),(21.9,1.22),(25.4,.96),(14.46,-2.52),(6.27,-4.4)],
     6.95,7.51,A,.044)
box((1.57,4.22,21.29),(6.18,.18,.46),A)
for i in range(3):
    x=3.72+i*.67
    box((x,3.69-.32*i,24.46),(.38,.38,1.62),L)

# MASTIFF / two forward load beams with three removable pallet cassettes per side.
for k.mirror in (-1,1):
    k.group="MastiffShell"
    loft([(-28.4,10.31,5.13,3.,5.6,.91),(-22.48,14.1,5.39,10.84,9.49,1.26),
          (1.45,14.7,5.51,10.83,10.52,1.57),(6.68,14.1,6.48,8.34,9.51,1.62)],B,.104)
    loft([(-45.09,18.84,5.65,12.16,10.96,2.11),
          (-34.,19.,5.59,12.34,11.41,2.12),(-15.9,19.,5.68,12.24,11.59,2.06),
          (-.6,19.19,5.64,12.93,11.62,1.76),(5.04,18.2,6.18,8.89,8.91,1.82)],C,.19)
    longitudinal(cut(19.,5.52,12.8,12.1,2.04),-45.43,-44.91,TI)
    longitudinal(cut(19.,5.52,11.45,10.41,1.89),-45.69,-45.42,B)
    # A visible bridge at each end of the pocket between the keel and the clamps.
    for z in [-35.7,-10.37]:
        sweep([(8.2,z-2.3,z+2.41,3.3,3.58),(14.87,z-4.52,z+4.3,3.47,5.51)],TI)
        for j in range(3):
            box((11.27,5.54,z+(j-1)*.78),(4.18,.62,.44),B)
    for j in range(3):
        z=-38.71+j*13.61
        m=PEARL if j!=1 else W
        # Corner rails project past the corrugated infill and clamp each pallet.
        longitudinal(cut(21.23,5.95,15.31,13.43,1.79),z-6.44,z+6.44,B,.109)
        longitudinal(cut(21.8,6.,15.26,13.96,1.6),z-5.93,z+5.93,m,.129)
        side(cut(z,6.14,10.56,10.32,1.39),29.23,29.61,C,.08)
        side(cut(z,6.14,10.16,9.79,1.24),29.44,29.69,m,.061)
        for r in range(8):
            zz=z-4.+r*1.141
            box((29.77,6.2,zz),(.23,7.61,.397),C if j==1 else B,.079)
            box((29.95,6.17,zz),(.31,7.43,.293),m,.072)
        for d in (-1,1):
            box((30.07,6.1,z+d*5.62),(.77,11.28,.86),B,.09)
            for y in [1.36,10.76]:
                side(cut(z+5.53*d,y,1.49,2.42,.33),29.7,30.65,TI,.079)
                pod_pin(30.56,y,z+5.54*d,.43)
            box((21.76,13.18,z+d*5.66),(12.61,.83,.94),C,.093)
            for x in (16.43,26.73):
                box((x,13.27,z+5.63*d),(1.33,1.09,1.12),TI,.08)
                shaft((x,13.88,z+5.63*d),1,.26,.39,B,8,.03)
        box((26.61,13.,z),(1.66,.19,10.53),B)
        for b in range(6):
            zz=z-4.15+b*1.46
            crown([(26.,zz),(27.18,zz+.49),(27.18,zz+1.17),(26.,zz+.68)],13.02,13.21,A)
        hatch(20.39,z,13.08,6.76,7.86)
        box((30.24,6.46,z),( .21,1.38,4.13),B,.045)
        for n in range(j+1):
            box((30.37,6.49,z-.61*n+.31*j),(.072,.74,.31),LIGHT)
    # Heavy vented bridge, supply lines, stepped ladder to the crane superstructure.
    loft([(-6.2,7.6,11.83,4.,2.7,.65),(.26,7.66,14.71,6.9,6.54,1.12),
          (10.9,7.6,14.97,6.92,7.43,1.11),(23.5,7.32,14.31,5.88,5.44,.91),
          (34.95,5.46,12.2,4.79,2.71,.57)],PEARL,.119)
    for x in [6.25,9.34]:
        shaft((x,15.42,8.),2,17.7,1.79,TI,16,.084)
        for z in (2.,5.98,10.3):
            ring((x,15.45,z),2,.72,2.,1.63,C,20)
    hatch(7.8,5.46,18.72,4.11,7.)
    for z in range(6):
        box((11.01,15.29,1.23+z*1.48),(.48,4.57,.63),B)
    loft([(25.41,9.18,7.61,3.14,4.7,.56),(32.1,10.2,6.77,6.17,10.32,1.07),
          (46.63,9.61,6.68,5.98,10.14,1.27),(49.37,9.5,6.35,5.24,8.76,1.23)],C,.142)
    for z in [31.6,38.25,45.68]:
        longitudinal(cut(9.88,6.92,6.63,10.77,1.41),z-.64,z+.64,PEARL,.076)
    scoop((9.5,6.58,49.48),4.3,6.1,True,LIGHT)
k.mirror=1
# Starboard forecarriage, yawing crosshead and two opposed grapples.
# The grapples lie on the pallet rails when stowed, with clear deck space.
k.mirror=1
k.group="MastiffSlide"
longitudinal(cut(19.,5.52,7.72,7.88,1.36),-48.65,-30.65,C,.12)
for d in [-1,1]:
    for y in (3.1,7.94):
        x=19.+d*3.91
        shaft((x,y,-39.56),2,16.8,.94,TI,20,.067)
        ring((x,y,-45.84),2,.76,1.13,.91,CU,20)
        ring((x,y,-32.81),2,1.12,1.14,.89,B,20)
    box((19.+4.01*d,5.47,-39.),(.42,1.44,13.),B)
    for j in range(7):
        box((19.+4.24*d,5.49,-43.+j*1.49),(.16,.47,.69),A)
    box((19.,5.56+d*3.99,-39.),(2.1,.47,14.),TI)
    for j in range(9):
        box((19.,5.56+d*4.25,-44.+1.23*j),(1.56,.11,.52),B)
shaft((19.,5.5,-46.5),1,12.61,2.81,C,24,.076)
for d in [-1,1]:
    shaft((19.,5.5+6.36*d,-46.5),1,.43,2.33,TI,24,.03)
    ring((19.,5.5+6.63*d,-46.5),1,.12,1.84,1.14,A,24)

k.group="MastiffPalm"
for d in (-1,1):
    y=15.46 if d>0 else -3.52
    side([(-53.7,5.4),(-53.14,y-.93*d),(-50.18,y+1.3*d),(-48.02,y+.51*d),
          (-46.27,5.43)],15.1,22.72,PEARL,.116)
    for x in [15.65,22.47]:
        shaft((x,5.5+5.56*d,-49.73),1,6.88,.74,B,16,.037)
        ring((x,5.5+7.25*d,-49.73),1,.87,.96,.7,TI,20)
    shaft((19.,y,-50.55),0,11.42,1.76,B,20,.064)
    shaft((19.,y,-50.55),0,11.73,1.26,TI,24,.042)
    pod_pin(24.97,y,-50.55,1.31)
    k.group="MastiffUpper" if d>0 else "MastiffLower"
    # Unequal-depth fingers on a common cross shaft, with replaceable teeth.
    for j,x in enumerate([15.43,22.57]):
        span=16. if j else 14.46
        a=-50.55
        height=2.51 if d>0 else 1.78
        tip=a+span
        ring((x,y,a),0,2.99,1.99 if d>0 else 1.78,1.46,TI,24)
        pts=[(a-1.03,.79),(a+1.9,1.59),(tip-4.33,1.04),
             (tip-1.42,height),(tip,height-.12),(tip,-.37),(tip-3.8,-.97),
             (a+2.19,-1.29),(a-.91,-.91)]
        side([(z,y+b*d) for z,b in pts],x-1.37,x+1.37,PEARL,.111)
        side([(a+2.,y+.92*d),(tip-4.,y+.49*d),(tip-2.,y-.1*d),
              (a+2.21,y-.77*d)],x+1.25,x+1.57,C,.044)
        for i in range(4):
            box((x+1.59,y+.14*d,a+3.1+i*1.45),(.11,.38,.92),A if i!=0 else L)
        side([(tip-3.93,y+.97*d),(tip-1.36,y+height*d),(tip+.14,y+(height-.16)*d),
              (tip+.21,y+(height-.94)*d)],x-1.46,x+1.46,TI,.076)
        for i in range(3):
            box((x+(i-1)*.84,y+(height-.02)*d,tip-.71),(.61,.39,1.47),B)
    for i in range(2):
        shaft((19.,y,-46.52+6.64*i),0,5.5,.77,TI,16,.04)
    longitudinal(cut(19.,y,5.,1.37,.4),-47.65,-39.21,B)
    for i in range(4):
        box((19.,y+.68*d,-46.5+1.89*i),(4.71,.28,.84),C)
    k.group="MastiffPalm"

# Protected snub grapple sockets and landing lamps.
loft([(-55.47,18.14,4.64,8.11,6.74,1.83),(-53.25,18.15,4.61,9.41,8.3,1.89),
      (-47.43,18.85,5.81,13.,11.82,2.1),(-45.62,18.93,5.91,13.38,12.,2.1)],PEARL,.134)
longitudinal(cut(18.14,4.66,6.79,5.34,1.34),-55.69,-55.4,B)
for y in (3.31,5.91):
    for x in (16.82,19.44):
        ring((x,y,-55.89),2,.73,1.07,.75,TI,16)
        shaft((x,y,-55.93),2,.27,.64,B,16,.024)
        shaft((x,y,-56.12),2,.24,.32,CU,8,.012)
for x in [15.58,20.72]:
    box((x,7.03,-55.47),(1.26,.46,.33),B)
    box((x,7.02,-55.69),(.88,.22,.17),W)
for j in range(5):
    side([(-53+j*.72,7.46),(-52.69+j*.72,7.46),(-51.2+j*.72,5.33),(-51.5+j*.72,5.33)],
         22.91+.22*j,23.82+.19*j,B,.026)

k.group="MastiffPod"
for d in (-1,1):
    x=1.57+3.39*d
    loft([(4.68,x,3.82,4.66,2.71,.79),(7.37,x,5.32,5.43,4.28,.71),
          (20.71,x,4.71,5.4,4.31,.8),(25.44,x,3.21,5.1,2.68,.78)],PEARL,.124)
    for j in range(4):
        z=8.12+3.59*j
        longitudinal(cut(x,5.2-j*.14,5.64,4.85,.74),z,z+.72,C,.09)
        box((x,7.63-j*.14,z+.34),(3.44,.21,.52),TI)
    scoop((x,4.13,25.33),3.7,1.27,True,LIGHT)
side([(6.22,-4.69),(13.78,-4.84),(16.5,-2.8),(16.2,-1.31),(7.23,-1.07)],
     6.37,8.36,PEARL,.124)
for j in range(5):
    box((8.4,-2.86,8.47+j*1.29),(.24,2.17,.52),B,.053)

# LUMEN / counterweighted rotating aperture carried by two fixed saddles.
# The rotor has its own origin above the accommodation deck.
def arc(r0,r1,z0,z1,lo,hi,mat,n=9,r=.045):
    m=min(.23,(r1-r0)*.23,(z1-z0)*.23)
    outline=[(r0,z0+m),(r0+m,z0),(r1-m,z0),(r1,z0+m),(r1,z1-m),
             (r1-m,z1),(r0+m,z1),(r0,z1-m)]
    solid([[(rad*cos(a),rad*sin(a),z) for rad,z in outline]
           for a in [lo+(hi-lo)*j/n for j in range(n+1)]],mat,r)

k.group="LumenArray"
ring((0.,0.,0.),2,2.4,14.4,12.45,C,88)
for z in [-1.24,1.24]:
    ring((0,0,z),2,.29,13.47,13.29,L,88)
    ring((0,0,z),2,.26,12.92,12.6,TI,88)
for j in range(12):
    a=j*pi/6
    arc(12.36,15.47,-2.54,2.54,a+.032,a+.491,PEARL)
    for d in [-1,1]:
        z=2.51*d
        arc(12.91,14.62,z-.14,z+.14,a+.061,a+.46,B)
        arc(13.21,13.47,z-.16,z+.16,a+.072,a+.438,L)
        for i in range(4):
            t=a+.095+i*.094
            arc(13.71,14.41,z-.19,z+.19,t,t+.054,TI,3,.016)
    arc(11.34,12.63,-1.31,1.31,a-.039,a+.082,CU,4)
    arc(11.19,11.71,-1.48,1.48,a-.025,a+.049,L,4,.02)
    if j%3==0:
        arc(14.,16.28,-3.,3.,a+.19,a+.41,W)
        arc(15.95,16.42,-1.58,1.58,a+.20,a+.40,A)
for k.mirror in (-1,1):
    k.group="LumenShell"
    # Twin bearing housings. The aperture rotates through the enclosed
    # bearing slot over the roof, with its lowest tile above the crew ceiling.
    sweep([(8.04,-24.,5.,8.06,6.1),(13.6,-21.52,4.88,9.3,4.6),
           (17.5,-15.39,.29,9.98,3.76),(20.5,-12.61,-1.28,10.63,4.25)],PEARL,.12)
    vane([(-14.2,9.05),(-9.21,21.72),(-3.05,21.72),(-.73,9.25)],18.86,21.18,PEARL)
    shaft((19.22,19.4,-6.3),0,4.32,2.3,TI,24,.058)
    pod_pin(21.43,19.4,-6.3,2.12)
    k.group="LumenYoke"
    shaft((17.23,19.4,-6.3),0,1.98,2.97,B,20,.05)
    shaft((17.42,19.4,-6.3),0,1.74,2.37,TI,20,.05)
    for d in (-1,1):
        z=-6.3+d*4.65
        vane([(z-1.8,16.07),(z-1.21,21.83),(z+1.88,23.6),(z+2.23,16.79)],
             11.48,17.69,W,.038)
        vane([(z-.67,17.16),(z-.42,21.39),(z+1.08,22.6),(z+1.28,17.11)],
             17.12,18.22,TI,.038)
        shaft((15.36,20.36,z),2,4.2,1.58,B,22,.063)
        shaft((15.36,20.36,z+d*2.12),2,.34,1.22,TI,20,.042)
        ring((15.36,20.36,z+d*2.34),2,.24,.99,.65,L,24)
    k.group="LumenShell"
    loft([(-16.9,15.52,5.48,7.88,7.41,1.92),(-6.3,15.33,10.25,9.43,9.43,1.87),
          (-.46,15.35,8.2,8.39,5.27,1.25)],PEARL,.105)
    sweep([(7.96,-20.7,-9.,3.41,3.4),(14.41,-16.9,-9.,3.76,4.39)],C)
    loft([(12.2,6.64,11.61,3.04,2.25,.59),(19.74,8.33,12.,4.81,4.37,1.22),
          (34.18,9.6,12.2,5.44,5.86,1.54),(40.,9.96,11.58,5.86,5.98,1.23),
          (48.66,8.9,10.94,3.02,3.03,.86)],PEARL,.14)
    for z in [25.,27.,29.,31.,33.,35.]:
        shaft((9.24,12.46,z),2,.56,3.11,W,12,.072)
    scoop((8.91,11.,48.75),2.,1.81,True)
# The probe yoke slides clear of the fixed housing. The second rotary
# joint compensates the first so both optical ends can sight the same object.
k.mirror=1
k.group="LumenSlide"
longitudinal(cut(15.52,5.48,5.81,4.31,1.11),-19.8,-8.15,C,.084)
for x in (13.42,17.62):
    shaft((x,5.48,-13.6),2,11.21,1.02,TI,20,.063)
    for z in [-11.,-15.,-17.21]:
        ring((x,5.48,z),2,.56,1.23,.93,W,20)
shaft((15.52,5.48,-18.57),1,8.4,3.08,TI,28,.053)
for d in [-1,1]:
    shaft((15.52,5.48+4.34*d,-18.57),1,.67,2.56,W,28,.07)
    ring((15.52,5.48+4.7*d,-18.57),1,.31,1.82,1.17,L,24)
k.group="LumenLink"
loft([(-31.,15.88,4.78,6.27,5.41,1.43),(-26.,15.88,4.84,7.7,6.78,1.45),
      (-20.,15.52,5.48,7.97,7.25,1.83),(-18.58,15.52,5.48,6.,6.3,1.45)],PEARL,.103)
ring((15.52,5.48,-18.57),1,6.77,3.87,2.94,PEARL,24)
loft([(-30.1,15.72,7.27,3.48,.96,.31),(-25.,15.9,8.,5.52,1.48,.39),
      (-22.,15.75,8.15,5.29,1.76,.67)],W)
for j in range(5):
    z=-27.93+1.18*j
    for x in [11.87,19.26]:
        side([(z,4.24),(z+.39,4.44),(z+1.02,6.47),(z+.61,6.48)],
             x-.52,x+.63,L if j==1 else TI,.031)
shaft((15.88,4.78,-31.),1,6.73,2.73,C,24,.051)
for d in (-1,1):
    shaft((15.88,4.78+3.4*d,-31.),1,.44,2.46,TI,24,.045)
    ring((15.88,4.78+3.68*d,-31.),1,.33,1.66,1.18,L,24)
    shaft((15.88,4.78+3.59*d,-31.),1,.31,.78,B,8)
k.group="LumenTine"
loft([(-51.,13.26,1.82,1.76,1.71,.48),(-45.52,14.64,2.84,4.56,4.97,1.48),
      (-34.1,15.88,4.46,6.27,6.11,1.43),(-31.42,15.88,4.78,4.39,4.06,.74)],PEARL,.105)
ring((15.88,4.78,-31.),1,4.99,3.12,2.72,W,28)
loft([(-49.6,13.69,2.5,1.8,.75,.18),(-42.7,14.69,5.31,4.41,1.31,.51),
      (-34.24,15.71,7.46,4.91,1.43,.61)],W)
loft([(-50.93,13.54,2.62,.91,.73,.19),(-42.,14.72,5.94,2.3,1.02,.27),
      (-34.35,15.64,8.03,2.36,.98,.23)],GLASS)
longitudinal(cut(13.24,1.97,.78,.75,.16),-51.25,-50.86,L,.036)
for i in range(5):
    box((17.21+.12*i,4.2+.185*i,-42.+1.57*i),(.5,.79,1.01),L if i==0 else TI)

k.group="LumenPod"
k.mirror=1
for d in (-1,1):
    x=1.6+3.36*d
    loft([(6.01,x,4.15,3.52,1.89,.67),(12.3,x,5.2,4.21,2.94,.93),
          (19.,x,5.82,4.37,4.11,1.04),(27.4,x,4.57,2.51,2.01,.61)],W)
    loft([(8.51,x,5.47,.61,.43,.13),(12.,x,6.57,1.11,.83,.25),
          (19.,x,7.74,1.23,.96,.24),(27.61,x,5.41,.74,.64,.21)],GLASS)
    for i in range(4):
        box((x,7.18+.16*i,14.+1.1*i),(1.37,.19,.21),L)
    box((x,4.57,27.41),(1.33,.24,.12),L)
for j in range(4):
    z=6.94+j*1.79
    side([(z,-2.3),(z+.57,-2.1),(z+1.22,1.2),(z+.76,1.3)],6.68,7.99,W if j!=1 else A)
k.build()
