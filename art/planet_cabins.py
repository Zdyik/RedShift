"""Planet craft. Deck / door datums match kestrel_living and ShoreLeave, in metres.
Run blender -b --factory-startup -P art/planet_cabins.py [-- Zhaoshui Nightbell Nacre].
Room groups sit in the sprung hull frame. The moving leaves and dash use local origins.
"""
import sys
from pathlib import Path
from math import pi, cos, sin, sqrt, exp
import random
import bpy
sys.path.insert(0, str(Path(__file__).resolve().parent))
import kestrel_frame as k
from kestrel_frame import box, side, crown, longitudinal, shaft, ring, solid
from planet_ships import lathe, rod, dot, tube

TAU = 2*pi
J, B, N = 'Zhaoshui', 'Nightbell', 'Nacre'
ROOMS = {'mess': (-1, -12.92, 2.92, -5.), 'quarters': (1, -12.92, 2.92, -5.),
         'armory': (1, 3.08, 15.92, 9.5), 'medbay': (-1, 3.08, 15.92, 9.5),
         'captain': (1, -24.855, -13.08, -18.92), 'nav': (-1, -24.855, -13.08, -18.92)}

def finish(kind, rgb):
    return k.material('Cab'+kind+rgb, tuple((int(rgb[i:i+2],16)/255.)**2.2 for i in (0,2,4)))

# The bevel operation assigns fresh corner faces to material zero.
# Use a burnished edge instead of the frame generator's default white paint.
k.MATS.clear()
finish('Metal','845635')
gold = finish('Metal','efbd68')
bronze = finish('Metal','bd793b')
copper = finish('Metal','f2b6a1')
red = finish('Wood','862119')
lacquer = finish('Wood','501617')
oak = finish('Wood','824127')
walnut = finish('Wood','44201c')
green = finish('Wood','18433a')
jade = finish('Shell','74bbac')
rose = finish('Shell','b27eaa')
pearl = finish('Shell','ece2fa')
night = finish('Shell','193152')
blue = finish('Shell','31578b')
ink = finish('Wood','1e1a25')
bone = finish('Glaze','fff5da')
celadon = finish('Glaze','addbd2')
cobalt = finish('Glaze','2b4781')
black = finish('Glaze','181422')
canvas = finish('Silk','e3c894')
linen = finish('Silk','f3dec6')
claret = finish('Silk','7a2631')
wine = finish('Silk','671423')
moss = finish('Silk','1e544b')
indigo = finish('Silk','382b66')
aqua = finish('Silk','1b606b')
warm = finish('Glow','ffbf65')
ivory = finish('Glow','ffe5aa')
fire = finish('Glow','ff4922')
ice = finish('Glow','80f9ff')
lily = finish('Glow','ffa2dc')
paper = finish('Shade','ffda92')
amber = finish('Shade','ff6c27')
mint = finish('Shade','4ee4b4')
violet = finish('Shade','977fff')
sky = finish('Shade','8de0fc')
print_silk = finish('Scroll','ffe29c')
dial = finish('Glaze','ffe2a1')
glass = finish('Leaded','73cab9')
stars = finish('Stars','76b8fb')
petals = finish('Silk','ffb3a3')
coral = finish('Silk','d84049')
leaf = finish('Silk','546537')
giant = finish('Planet','d1ab8a')
ocean = finish('Planet','45adc6')
sun = finish('Planet','ffc058')

# Upholstery, floor coverings, inlaid surfaces and art have their own finish.
elm = finish('Plank','85482c')
parquet = finish('Parquet','78412a')
basalt = finish('Stone','192446')
brocade = finish('Lotus','1e544b')
damask = finish('Silk','126154')
seat_hide = finish('Leather','822133')
oxblood = finish('Tuft','882337')
welt = finish('Leather','45151a')
painted = finish('Porcelain','d1e3dd')
cloth = finish('Cloth','e1cba4')
felt = finish('Felt','114236')
silk_screen = finish('Landscape','ffebbb')
irises = finish('Iris','62debc')
chart = finish('Chart','448cbb')
cushion = finish('Velour','126777')
teawood = finish('Table','995033')
tea = finish('Glaze','5c2311')

# Each leaded panel or circular silk screen has a different size and centre.
# Remap UV0 only for its artwork. The surrounding frame keeps metre-scale UVs.
artwork = {}
def panel_uv(name, mesh, uv):
    windows = artwork.get(name)
    if not windows and style!=N: return
    for face in mesh.faces:
        if style==N and face.material_index==0:
            face.material_index=k.MATS[copper]
        if not windows or face.material_index not in windows: continue
        cy = face.calc_center_median().y
        z, y, w, h, flip = min(windows[face.material_index], key=lambda a: abs(cy+a[0]))
        for loop in face.loops:
            p = loop.vert.co
            loop[uv].uv = (.5+(p.y+z)*flip/w, .5+(p.z-y)/h)

def register_art(material, z, y, width, height):
    panes = artwork.setdefault(k.group, {}).setdefault(k.MATS[material], [])
    panes.append((z, y, width, height, k.mirror))

def palette(ship):
    global style, frame, trim, wall, wainscot, seat, runner, beam, line, panel, veil, deck
    style = ship
    frame, trim, wall, wainscot, seat, runner, beam, line, panel, veil, deck = {
        J: (lacquer, gold, canvas, oak, moss, damask, red, warm, print_silk, paper, elm),
        B: (walnut, gold, green, oak, claret, wine, green, ivory, glass, mint, parquet),
        N: (night, copper, pearl, blue, aqua, indigo, pearl, ice, stars, violet, basalt)
    }[ship]

def oval(c, axis, thickness, a, b, mat, n=40):
    def point(t, delta):
        p = list(c)
        p[axis] += delta
        p[(axis+1)%3] += a*cos(t)
        p[(axis+2)%3] += b*sin(t)
        return tuple(p)
    solid([[point(TAU*i/n,d) for i in range(n)] for d in (-thickness*.5, thickness*.5)],mat,0)

def hoop(c, axis, a, b, radius, mat, n=44, phase=0., arc=TAU):
    points = []
    for j in range(n+1):
        p = list(c)
        p[(axis+1)%3] += a*cos(phase+arc*j/n)
        p[(axis+2)%3] += b*sin(phase+arc*j/n)
        points.append(p)
    tube(points,radius,mat,6,tuple(int(k==axis) for k in range(3)))

def plaque(x, y, z, w, h, m, d=.014):
    box((x,y,z),(d,h,w),m,0.)

def bead(x, y, z, w, h, m, d=.023):
    for s in [-1,1]:
        plaque(x,y+s*h*.5,z,w+d,d,m,d)
        plaque(x,y,z+s*w*.5,d,h,m,d)

def tassel(x,y,z,length):
    rod((x,y,z),(x,y-length*.35,z),.006,gold)
    dot((x,y-length*.31,z),length*.09,jade)
    lathe((x,y-length,z),1,[(0,length*.089),(length*.55,length*.048),(length*.61,length*.07)],red,8)

def lamp(x,y,z,s=1.):
    """Mount at the ceiling and work down to the finial."""
    def p(t): return x,y-t*s,z
    def part(m, profile, n=14):
        lathe(p(0),1,[(-t*s,r*s) for t,r in profile],m,n)
    shaft(p(.038),1,.076*s,.122*s,trim,12)
    shaft(p(.14),1,.24*s,.017*s,trim,8)
    if style==J:
        part(ink,[(.18,.072),(.25,.15),(.27,.15)],8)
        part(amber,[(.27,.131),(.33,.189),(.62,.189),(.68,.131)],8)
        part(ink,[(.68,.15),(.70,.15),(.759,.066)],8)
        for j in range(8):
            u,v=cos(j*pi/4)*s,sin(j*pi/4)*s
            rod((x+.191*u,y-.33*s,z+.191*v),(x+.191*u,y-.62*s,z+.191*v),.006*s,lacquer,5)
        for t in (.33,.62): shaft(p(t),1,.017*s,.194*s,gold,8)
        tassel(*p(.756),.251*s)
    elif style==B:
        part(bronze,[(.16,.045),(.22,.086),(.245,.064),(.335,.162)])
        part(ivory,[(.335,.158),(.37,.175),(.464,.175),(.556,.142),(.627,.059)],18)
        for t,r in [(.34,.17),(.466,.182),(.626,.067)]: shaft(p(t),1,.024*s,r*s,gold,18)
        dot(p(.676),.043*s,bronze)
    else:
        part(sky,[(.13,.034),(.29,.124),(.4,.127),(.47,.053),(.49,.021)],16)
        for t,r,m in [(.244,.184,copper),(.32,.218,ice),(.39,.178,copper)]:
            hoop(p(t),1,r*s,r*s,.012*s,m,18)
        dot(p(.53),.038*s,lily)

def leaves():
    # Fit inside the pockets while leaving the lock telltale at +.30 visible.
    k.group='Door'
    for hand in (-1,1):
        x = .029*hand
        plaque(x,0,0,1.293,2.292,frame,.007)
        for y,h in [(-.431,1.231),(.733,.624)]:
            plaque(.035*hand,y,0,1.123,h,wainscot,.006)
            bead(.042*hand,y,0,1.11,h-.012,trim,.012)
            if style==J:
                plaque(.04*hand,y,0,.976,h-.11,paper if y>0 else red,.008)
                if y>0:
                    for i in range(-3,4): plaque(.051*hand,y,i*.133,.017,.514,lacquer)
                    for v in [-.16,.16]: plaque(.051*hand,y+v,0,.976,.018,lacquer)
                else:
                    hoop((.052*hand,y,0),0,.328,.328,.018,gold,32)
                    bead(.055*hand,y,0,.28,.28,gold,.024)
                    dot((.053*hand,y,0),.045,bronze)
            elif style==B:
                plaque(.04*hand,y,0,.997,h-.115,glass if y>0 else green,.008)
                bead(.05*hand,y,0,.982,h-.13,gold,.013)
                if y<0:
                    for j in (-1,1): bead(.052*hand,y,j*.238,.37,h-.253,bronze,.019)
            else:
                oval((.044*hand,y,0),0,.01,h*.435,.465,stars)
                hoop((.048*hand,y,0),0,h*.435,.465,.014,copper,32)
                if y<0:
                    hoop((.056*hand,y,0),0,.32,.31,.011,ice,28)
                    dot((.063*hand,y,0),.063,pearl)
    k.group='Gate'
    for s in [-1,1]:
        box((0,0,s*.031),(.844,2.289,.015),frame,0)
        box((0,0,s*.043),(.704,2.115,.016),wainscot,0)
        for x in [-.352,.352]: box((x,0,s*.054),(.019,2.14,.018),trim,0)
        if style==N:
            oval((0,.03,.057*s),2,.014,.301,.953,stars)
            hoop((0,.03,.068*s),2,.305,.959,.016,ice,32)
        else:
            for h in [-.57,.49]:
                box((0,h,.054*s),(.589,.84,.012),panel if h>0 else beam,0)
                for a in [-.42,.42]: box((0,h+a,.071*s),(.627,.024,.022),trim,0)
            for x in [-.19,0,.19]: box((x,.49,.07*s),(.019,.84,.018),frame,0)

def corridor(start,end,door):
    k.group='Gallery'
    length=end-start
    mid=(end+start)/2
    box((0,4.012,mid),(2.45,.025,length),deck,0)
    box((0,4.028,mid),(1.32,.01,length),runner,0)
    box((0,7.048,mid),(2.46,.089,length),frame,0)
    for s in (-1,1):
        k.mirror=s
        for x,w in [(1.071,.028),(.645,.014),(.582,.028),(.544,.009)]:
            box((x,4.034,mid),(w,.004,length),trim,0)
        for a,b in [(start,door-.697),(door+.697,end)]:
            z=(a+b)/2
            plaque(1.226,5.552,z,b-a,3.104,frame,.033)
            for y,h,m in [(4.13,.184,wainscot),(4.89,.103,beam),(4.96,.021,trim),(6.664,.118,beam),(6.728,.023,trim)]:
                plaque(1.178,y,z,b-a,h,m,.082)
            count=round((b-a)/2.55)
            for i in range(count):
                w=(b-a)/count
                t=a+(i+.5)*w
                plaque(1.202,4.529,t,w-.105,.56,wainscot)
                plaque(1.202,5.788,t,w-.105,1.582,wall)
                if style==J:
                    plaque(1.189,5.78,t,w-.34,1.358,print_silk)
                    bead(1.16,5.78,t,w-.32,1.377,red,.064)
                    bead(1.126,5.78,t,w-.345,1.35,trim,.01)
                    for q in [-1,1]:
                        for d in (.19,.34):
                            plaque(1.143,5.78,t+q*(w*.5-d),.034,1.38,lacquer,.034)
                            plaque(1.147,5.78+q*(.845-d),t,w-.35,.032,lacquer,.036)
                    bead(1.185,4.53,t,w-.34,.388,bronze,.017)
                elif style==B:
                    for j in (-1,1):
                        p=t+w*.219*j
                        bead(1.176,4.539,p,w*.359,.378,bronze,.023)
                        bead(1.177,5.79,p,w*.385,1.438,gold,.022)
                        plaque(1.19,5.785,p,w*.335,1.31,walnut)
                        plaque(1.177,5.785,p,w*.301,1.201,glass)
                        for v in (-.43,.43): plaque(1.15,5.79+v,p,w*.334,.027,gold)
                    plaque(1.104,5.086,t,w-.18,.035,gold,.037)
                    for e in (-1,1): rod((1.107,5.086,t+e*w*.41),(1.211,5.086,t+e*w*.41),.026,bronze)
                else:
                    oval((1.184,5.788,t),0,.033,.711,w*.42,stars)
                    hoop((1.156,5.788,t),0,.715,w*.422,.038,copper,32)
                    hoop((1.143,5.788,t),0,.669,w*.398,.011,ice,32)
                    for d in (-1,1):
                        u=t+w*d*.17
                        oval((1.172,4.501,u),0,.032,.216,.129,pearl,14)
                if i:
                    q=t-w*.5
                    plaque(1.173,5.5,q,.127,2.97,beam,.134)
                    plaque(1.102,5.54,q,.025,2.76,trim)
        for t in (door,):
            plaque(1.218,6.687,t,1.473,.736,frame,.054)
            # Brass name holder stands proud of the barrel ceiling.
            plaque(1.088,6.571,t,1.239,.286,ink,.136)
            bead(1.013,6.571,t,1.235,.284,trim,.022)
            for j in [-1,1]:
                plaque(1.176,5.49,t+j*.741,.152,2.98,beam,.152)
                plaque(1.092,5.49,t+j*.741,.026,2.98,trim)
                for y in [4.188,6.238]: plaque(1.16,y,t+j*.741,.192,.068,trim,.193)
            plaque(1.148,6.385,t,1.76,.127,beam,.141)
            plaque(1.112,6.327,t,1.689,.018,line,.046)
        if style==J:
            for x in (.362,.746,1.): box((x,6.93,mid),(.115,.168,length),red,0)
            box((.362,6.84,mid),(.05,.018,length),trim,0)
        elif style==B:
            for j in range(6):
                x=.25+j*.164
                y=7.02-.172*x*x
                box((x,y,mid),(.199,.093,length),oak,0)
                box((x+.07,y-.054,mid),(.026,.015,length),trim,0)
        else:
            box((.569,6.983,mid),(.259,.07,length),violet,0)
            box((.698,6.943,mid),(.023,.024,length),ice,0)
    k.mirror=1
    for i in range(5):
        z=start+(i+.5)*(end-start)/5
        if style==J:
            box((0,6.822,z),(2.365,.16,.15),lacquer,.012)
            for s in (-1,1):
                for j in range(3):
                    box((s*(1.029-.065*j),6.426+j*.13,z),(.26+j*.13,.138,.214-.03*j),[red,green,red][j],.012)
                box((s*.655,6.678,z),(.241,.065,.164),gold,.006)
            lamp(0,6.75,z,.59)
        elif style==B:
            arch=[(-1.17+j*.14625,6.925-.201*(-1.17+j*.14625)**2,z) for j in range(17)]
            tube(arch,.062,bronze,8,(0,0,1))
            lamp(0,6.897,z,.72)
        else:
            hoop((0,5.75,z),2,1.185,1.171,.069,pearl,24,.49,pi-.98)
            hoop((0,5.75,z+.057),2,1.158,1.156,.017,copper,24,.49,pi-.98)
            for side_sign in [-1,1]:
                box((1.124*side_sign,6.512,z),(.188,.479,.211),pearl,.054)
                box((1.124*side_sign,6.312,z),(.187,.043,.207),copper,.008)
            lamp(0,6.9,z,.65)
        # A small inlaid direction mark leads back to the cargo ramp.
        for s in (-1,1):
            crown([(0,z+.098),(s*.158,z-.062),(s*.158,z-.021),(0,z+.158)],4.036,4.039,trim,0)

def feature(x,y,z,scale=1.):
    """A recessed artwork hung on an outboard bulkhead. Positive X faces in."""
    t=scale
    if style==J:
        register_art(silk_screen,z,y,1.862*t,1.862*t)
        shaft((x,y,z),0,.029,.926*t,silk_screen,72)
        for d,r,b,m in [(.022,.943,.057,lacquer),(.064,.912,.013,gold),(.053,.996,.019,red)]:
            hoop((x+d,y,z),0,r*t,r*t,b*t,m,60)
        for q in [-1,1]:
            for j in (0,1,2):
                zz=z+q*t*(1.059+j*.164)
                plaque(x+.038,y,zz,.035,1.98*t,lacquer,.039)
            for a in [-.81,-.53,.53,.81]:
                plaque(x+.044,y+a*t,z+q*1.221*t,.502*t,.031,lacquer,.034)
            # Geometric key fret, two side leaves of the moon window.
            bead(x+.052,y,z+q*1.22*t,.363*t,.71*t,red,.039)
            bead(x+.055,y,z+q*1.22*t,.203*t,.494*t,gold,.014)
    elif style==B:
        for a in [-1,0,1]:
            c=z+a*1.255*t
            plaque(x,y-.129*t,c,1.17*t,1.66*t,frame,.06)
            shaft((x,y+.435*t,c),0,.057,.579*t,frame,32)
            register_art(irises,c,y+.032*t,1.005*t,1.796*t)
            shaft((x+.036,y+.426*t,c),0,.018,.496*t,irises,40)
            plaque(x+.055,y-.217*t,c,.992*t,1.287*t,irises,.012)
            hoop((x+.079,y+.426*t,c),0,.5*t,.5*t,.025,gold,24,-pi*.5,pi)
            for u in [-.5,.5]: plaque(x+.079,y-.22*t,c+u*t,.05,1.34*t,gold,.043)
            for u in [-.88,.421]: plaque(x+.077,y+u*t,c,1.035*t,.05,gold,.047)
            for j in range(-2,3):
                rod((x+.077,y+.426*t,c),(x+.077,y+(.426+.484*cos(j*.545))*t,c+.484*sin(j*.545)*t),.014,bronze)
            for s in [-1,1]: plaque(x+.069,y-.235*t,c+s*.33*t,.015,1.26*t,bronze,.022)
        plaque(x+.111,y-.972*t,z,3.85*t,.085,oak,.194)
    else:
        oval((x,y,z),0,.059,.94*t,1.71*t,stars,60)
        for j in [0,1,2]:
            hoop((x+.064,y,z),0,(.894+j*.052)*t,(1.61+j*.06)*t,[.018,.062,.014][j],[ice,pearl,copper][j],64)
        for j in [0,1]:
            hoop((x+.059,y,z),0,(.38+j*.257)*t,(.741+j*.52)*t,.009,copper)
        for j in range(9):
            a=j*.771
            dot((x+.068,y+.637*t*cos(a),z+1.261*t*sin(a)),[.045,.024,.069][j%3]*t,[lily,ice,pearl][j%3])

def room(name,s,a,b,d):
    k.group=name
    k.mirror=-s
    width=b-a
    z=(a+b)/2
    box((-3.3,4.004,z),(3.755,.01,width),deck,0.)
    box((-3.3,7.081,z),(3.754,.085,width),wall if style!=J else oak,0)
    central=name in ("mess","quarters")
    for x in ([-5.16] if central else [-5.16,-1.436]):
        sign=1 if x< -3 else -1
        outer=x < -3
        for lo,hi in ([(a,b)] if outer else [(a,d-.694),(d+.694,b)]):
            p=(lo+hi)/2
            w=hi-lo
            plaque(x-sign*.013,5.583,p,w,3.167,wall,.023)
            plaque(x,4.553,p,w,1.084,wainscot,.022)
            plaque(x+sign*.019,5.082,p,w,.085,frame,.041)
            plaque(x+sign*.033,5.128,p,w,.017,trim)
            plaque(x+sign*.011,4.098,p,w,.174,frame,.036)
            n=round(w/1.895)
            for j in range(n):
                q=lo+(j+.5)*w/n
                bead(x+.015*sign,4.555,q,w/n-.154,.652,frame,.023)
                if style!=N:
                    plaque(x+.012*sign,5.899,q-.5*w/n,.066,1.552,frame,.035)
                else:
                    plaque(x+.012*sign,5.899,q-.5*w/n,.021,1.552,copper,.025)
        plaque(x+sign*.074,6.861,z,width,.322,frame,.195)
        plaque(x+sign*.174,6.75,z,width,.037,trim,.019)
        plaque(x+sign*.082,6.691,z,width,.018,line,.08)
        if not outer:
            plaque(x,6.539,d,1.568,.431,frame,.033)
            for q in [-1,1]: plaque(x-.018,5.326,d+q*.738,.099,2.65,frame,.06)
    for p,u in [(a,1),(b,-1)]:
        box((-3.3,5.535,p+.005*u),(3.74,3.07,.016),wall,0)
        box((-3.3,4.553,p+.018*u),(3.74,1.084,.015),wainscot,0)
        box((-3.3,5.077,p+.031*u),(3.74,.069,.027),trim,0)
        box((-3.3,6.86,p+.083*u),(3.74,.259,.165),frame,0)
        for i in [-1,0,1]:
            x=-3.298+i*1.139
            for v in [-1,1]:
                box((x+v*.484,5.903,p+.032*u),(.037,1.319,.033),frame,0)
                box((x,5.903+v*.661,p+.032*u),(1.,.041,.036),frame,0)
            if style==N:
                oval((x,5.947,p+.041*u),2,.034,.385,.561,stars,24)
                hoop((x,5.947,p+.069*u),2,.385,.561,.017,copper,24)
            elif style==B or name in ('nav','quarters','mess'):
                box((x,5.903,p+.026*u),(.859,1.212,.012),panel,0)
    n=0 if central else round(width/2.6)
    for i in range(n):
        p=a+(i+.5)*width/n
        # Keep the springing points off both the header and the sliding pocket.
        if abs(p-d)<.934: p=d-1.021 if p<d else d+1.021
        if style==J:
            box((-3.3,6.898,p),(3.74,.193,.165),lacquer,.012)
            for x in [-4.937,-1.663]:
                box((x,6.7,p),(.493,.133,.25),red,.018)
                box((x,6.806,p),(.459,.099,.21),green,.009)
                box((x,6.638,p),(.348,.048,.273),gold,0)
        elif style==B:
            tube([(-3.3+1.842*sin(u*pi/20),6.909-.381*(1-cos(u*pi/20)),p) for u in range(-10,11)],.066,bronze,8,(0,0,1))
        else:
            hoop((-3.3,6.164,p),2,1.861,.8,.071,pearl,20,0,pi)
            hoop((-3.3,6.164,p+.057),2,1.825,.778,.018,copper,20,0,pi)
            for x in [-5.097,-1.503]:
                box((x,6.524,p),(.145,.862,.19),pearl,.038)
                box((x,6.144,p),(.163,.077,.213),copper,.016)
        if name=='captain' and abs(p+21.5)<1.51: continue
        if name=='medbay' and abs(p-9.)<1.6: continue
        if name=='mess' and abs(p+6.)<2.52: continue
        if style==J and name in ('mess','captain','nav'):
            for x in (-4.559,-2.041): lamp(x,6.815,p,.634)
        else:
            lamp(-3.3,6.855,p,.681)
    for x in ([] if central else [-4.443,-2.157]):
        box((x,6.976,z),(.076,.164,width),frame,0)
        box((x,6.886,z),(.029,.021,width),trim,0)
        box((x,4.013,z),(.019,.006,width-.08),trim,0)
    if name=='captain':
        feature(-5.123,5.816,-16.,.692)
        feature(-5.123,5.83,-21.5,.7)
        for end in [-1,1]:
            x=-3.117
            shaft((x,5.29,-21.5+end*1.123),1,2.565,.047,frame)
            shaft((x,6.496,-21.5+end*1.123),1,.107,.081,trim)
            rod((x,6.531,-21.5+end*1.123),(-5.128,6.531,-21.5+end*1.123),.046,frame)
        box((-4.127,6.558,-21.5),(2.129,.081,2.359),frame,.014)
        box((-4.127,6.503,-21.5),(1.916,.043,2.01),panel,0)
        box((-3.066,6.459,-21.5),(.081,.121,2.352),beam,.01)
        if style==J:
            for q in [-1,1]: tassel(-3.052,6.485,-21.5+q*1.117,.38)
        for i in [-1,1]: box((-3.028,4.021,-18.81),(.049,.007,2.346),trim,0)
    if name=='nav': feature(-5.113,5.824,-19.614,.927)
    if name=='quarters':
        feature(-5.118,5.811,-3.257,.657)
        for p in [-1,-5.6]:
            for q in [-1,1]:
                shaft((-3.127,5.18,p+q*.511),1,2.354,.042,frame)
                for y in [4.096,5.24,6.28]: shaft((-3.127,y,p+q*.511),1,.064,.052,trim)
            box((-3.147,6.361,p),(.132,.115,1.139),beam,.011)
    k.mirror=1

def tea_service(x,y,z):
    # Draining slats sit between a pair of mortised rails on the tray.
    box((x,y+.017,z),(.46,.034,.649),walnut,.012)
    box((x,y+.034,z),(.412,.004,.558),ink,0)
    for i in range(-6,7):
        box((x+i*.03,y+.042,z),(.020,.016,.56),oak,.003)
    for side in (-1,1):
        box((x+side*.211,y+.039,z),(.031,.025,.638),lacquer,.007)
        box((x,y+.04,z+side*.296),(.404,.024,.044),lacquer,.008)
        for end in (-1,1):
            shaft((x+side*.21,y+.053,z+end*.295),1,.004,.007,bronze,12)
    y+=.05
    lathe((x,y,z),1,[(0,.059),(.007,.064),(.014,.062),(.021,.077),(.04,.101),
          (.058,.11),(.085,.111),(.104,.104),(.121,.086),(.131,.07),(.137,.073)],painted,48)
    lathe((x,y,z),1,[(.135,.078),(.14,.08),(.147,.072),(.16,.052),(.164,.025),(.169,.018)],celadon,40)
    for h,r,m in [(.013,.063,cobalt),(.034,.096,cobalt),(.119,.09,cobalt),(.136,.078,gold),(.144,.078,gold)]:
        hoop((x,y+h,z),1,r,r,.0021,m,40)
    lathe((x,y,z),1,[(.168,.019),(.173,.011),(.183,.017),(.192,.013),(.195,.005)],gold,20)
    # Gradually taper and flare the mouth, with a recessed bore.
    tube([(x-.068,y+.048,z),(x-.126,y+.065,z),(x-.153,y+.126,z),(x-.192,y+.138,z)],.018,celadon,16)
    shaft((x-.191,y+.139,z),0,.008,.019,cobalt,20)
    shaft((x-.196,y+.139,z),0,.003,.013,black,20)
    hoop((x+.106,y+.079,z),2,.058,.052,.012,celadon,32,-pi*.61,pi*1.22)
    for a in [-.32,-.28,.28,.32]:
        dot((x+.106+.058*cos(a),y+.079+.052*sin(a),z),.0128,cobalt)
    for dx,dz in [(-.343,-.247),(.35,-.169),(.341,.654),(-.33,.695)]:
        cup(x+dx,4.808,z+dz,.888,True)

def cup(x,y,z,s,chinese=False):
    def spin(seq,material):
        lathe((x,y,z),1,[(a*s,b*s) for a,b in seq],material,32)
    spin([(0,.042),(.004,.045),(.01,.085),(.016,.092),(.019,.091),(.012,.073),(.009,.039)],bone)
    spin([(.009,.034),(.016,.033),(.023,.036),(.032,.047),(.05,.056),(.077,.063),
          (.084,.067),(.085,.065),(.084,.063),(.077,.06),(.056,.054)],celadon if chinese else bone)
    for h,r,m in [(.016,.087,gold),(.022,.036,cobalt),(.069,.061,cobalt),(.076,.063,cobalt),(.084,.066,gold)]:
        hoop((x,y+h*s,z),1,r*s,r*s,.0016*s,m,28)
    spin([(.064,.056),(.069,.0585),(.067,.056)],tea)
    if not chinese: hoop((x+.065*s,y+.053*s,z),2,.025*s,.024*s,.006*s,gold,18,-pi*.56,pi*1.19)

def petal(c, angle, tilt, reach, width, mat):
    # The central crease rises above the folded petal. A separate normal
    # for each blossom keeps both sides legible when walking round the vase.
    ca,sa=cos(angle),sin(angle)
    ct,st=cos(tilt),sin(tilt)
    rows=[]
    for t,w,bend in [(0,.14,.0),(.43,.74,.076),(.76,1.,.185),(.95,.72,.268),(1.,.15,.224)]:
        row=[]
        for j in range(6):
            a=TAU*j/6
            u,v=t*reach,cos(a)*w*width
            lift=(bend+.069*sin(a)+.146*abs(cos(a)))*reach
            dy=sa*u+ca*v
            row.append((c[0]+ca*u-sa*v,c[1]+dy*ct-lift*st,c[2]+dy*st+lift*ct))
        rows.append(row)
    solid(rows,mat,0.)

def blossom(x,y,z):
    lathe((x,y,z),1,[(0,.071),(.021,.064),(.097,.107),(.18,.086),(.262,.039),(.32,.039),(.35,.052)],painted,40)
    for h,r in [(.019,.067),(.084,.105),(.116,.106),(.318,.043),(.347,.055)]:
        shaft((x,y+h,z),1,.009,r,cobalt,24)
    hoop((x,y+.35,z),1,.051,.051,.0025,gold,36)
    shaft((x,y+.352,z),1,.001,.046,ink,28)
    rng=random.Random(17)
    for j,(u,v,h) in enumerate([(-.385,-.087,.817),(.336,-.078,.603),(-.048,.14,1.024),(.079,-.323,.896)]):
        path=[(x+u*t+.019*sin(12*t),y+.352+(h-.352)*t,z+v*t) for t in (0,.18,.48,.785,1.)]
        tube(path,.0068,walnut,6)
        for i,p in enumerate(path[2:]):
            dx=(1 if (i+j)%2 else -1)*rng.uniform(.082,.142)
            end=(p[0]+dx,p[1]+.071,p[2]+rng.uniform(-.11,.11))
            rod(p,end,.0036,walnut,5)
            petal(p,rng.uniform(0,pi),rng.uniform(-1.,1.),.066,.012,leaf)
            bud=tuple(a*.42+b*.58 for a,b in zip(end,p))
            dot(bud,.011,coral)
            for c in (end,p):
                tilt=rng.uniform(-1.39,.64)
                offset=rng.uniform(.0,pi)
                for a in range(5):
                    q=TAU*a/5+offset
                    petal(c,q,tilt,rng.uniform(.031,.044),.015,coral if (i+j)%3==0 else petals)
                    petal(c,q+.55,tilt,.023,.008,petals)
                dot((c[0],c[1]-.011*sin(tilt),c[2]+.011*cos(tilt)),.006,gold)

def globe(c,r,m):
    # Latitudes give the enamel miniatures a smooth rim against the lit sky.
    lathe(c,1,[(r*sin(j*pi/16),r*cos(j*pi/16)) for j in [ -7.85,*range(-7,8),7.85 ]],m,28)

def orrery(x,y,z,s):
    shaft((x,y+.423*s,z),1,.827*s,.016*s,copper)
    if s>1: globe((x,y,z),s*.157,sun)
    else: dot((x,y,z),s*.157,ivory)
    hoop((x,y,z),1,.169*s,.169*s,.008*s,lily)
    for j in range(4):
        r=(.317+j*.163)*s
        def orbit(a):
            u,v=r*cos(a),r*sin(a)
            angle=j*.664
            return x+u*cos(angle)-v*sin(angle), y+v*(.52-.27*j), z+u*sin(angle)+v*cos(angle)
        tube([orbit(i*TAU/48) for i in range(49)],.009*s,copper,6)
        ball=globe if s>1 else dot
        primary=orbit(j*1.73+.4)
        radius=(.039+j*.016)*s
        ball(primary,radius,[ice,ocean,pearl,giant][j] if s>1 else [ice,violet,pearl,sky][j])
        ball(orbit(j*1.73+3.6),.032*s,[rose,lily,ice,lily][j])
        if s>1 and j==3:
            for w,b in [(1.28,.005),(1.45,.009),(1.64,.0026)]:
                hoop(primary,1,radius*w,radius*w,b,pearl if w<1.3 else copper,40)
    hoop((x,y,z),2,s*.839,s*.839,.018*s,copper,64)
    hoop((x,y,z),2,s*.815,s*.815,.006*s,ice,64)
    if s>1:
        for j in range(72):
            a=TAU*j/72
            def radial(d):return x+s*d*cos(a),y+s*d*sin(a),z
            rod(radial(.798),radial(.741 if j%6==0 else .776),.0034,copper,5)
            if j%6==0:dot(radial(.74),.012,ice)
        for side_sign in (-1,1):
            lathe((x,y+side_sign*s*.839,z),1,[(side_sign*h,r) for h,r in
                  [(-.059,.018),(-.027,.047),(.0,.05),(.029,.041),(.048,.013)]],copper)
        for j in (1,2,3):
            hoop((x,y,z),0,s*(.171+.013*j),s*(.171+.013*j),.003,copper,48)

def trunk(x,y,z,m):
    box((x,y+.139,z),(.39,.278,.564),m,.034)
    for u in [-1,1]:
        box((x,y+.139,z+u*.178),(.399,.289,.04),bronze,.006)
        box((x+.211,y+.128,z+u*.178),(.039,.079,.056),gold,.005)
    tube([(x+.19,y+.122,z-.088),(x+.234,y+.122,z-.088),(x+.234,y+.122,z+.088),(x+.19,y+.122,z+.088)],.012,ink)

def railway_clock(x,y,z):
    # Stepped turned case, two chapter rings and an enamel minute track.
    lathe((x,y,z),0,[(-.063,.312),(.031,.334),(.052,.331),(.071,.312),
          (.085,.317),(.091,.307),(.09,.286)],bronze,64)
    shaft((x+.088,y,z),0,.014,.293,dial,64)
    for radius,wire,m in [(.329,.006,gold),(.308,.004,black),(.293,.009,gold),
                          (.274,.002,bronze),(.247,.0014,black),(.175,.0016,bronze),(.163,.002,gold)]:
        hoop((x+.096,y,z),0,radius,radius,wire,m,64)
    for j in range(60):
        t=TAU*j/60
        def at(d,u=0.,depth=.097):
            return x+depth,y+d*cos(t)-u*sin(t),z-d*sin(t)-u*cos(t)
        rod(at(.249 if j%5 else .245),at(.268),.00145 if j%5 else .0033,black,5)
        if j%5: continue
        numerals=('XII','I','II','III','IV','V','VI','VII','VIII','IX','X','XI')
        hours=numerals[j//5]
        for index,digit in enumerate(hours):
            u=.023*(index-(len(hours)-1)*.5)
            if digit=='I':
                rod(at(.188,u),at(.233,u),.0031,black,6)
            else:
                spread=.009 if digit=='X' else 0.
                rod(at(.188,u-spread),at(.233,u+.009),.0021,black,5)
                rod(at(.188,u+spread),at(.233,u-.009),.0034,black,6)
            for d in [.188,.233]:rod(at(d,u-.009),at(d,u+.009),.0016,black,5)
        dot(at(.156),.0045,bronze)
    for t,length,width,d in [(.834,.238,.0065,.108),(-1.104,.17,.009,.124)]:
        rod(at(-.052,0,d),at(length,0,d),width,black)
        for e in (-1,1):
            rod(at(.046,0,d),at(length*.71,e*.016,d),.004,black)
            rod(at(length*.71,e*.016,d),at(length*.92,0,d),.004,black)
    shaft((x+.129,y,z),0,.027,.024,bronze,20)
    dot((x+.142,y,z),.012,gold)

def pullman_back(p,i,t):
    # Cut the leather long and draw it down between buttons. Six diagonal
    # rows, a radiused bolster, and a separate rolled welt against the wood.
    box((p+i*.205,4.811,t),(.095,.767,.652),walnut,.03)
    vertices,faces,slots=k.groups[k.group][0.]
    base=len(vertices)
    nx,ny=32,48
    for row in range(ny+1):
        for col in range(nx+1):
            u,v=col/8,row/8
            a=sin((u-v)*pi*.5)**2
            b=sin((u+v)*pi*.5)**2
            edge=min(u,4.-u,v,6.-v)
            tuck=exp(-6.*(a+b))
            profile=.102-.023*sqrt(a*b)+.016*exp(-10.*min(a,b))+.023*tuck
            profile+=(.159-profile)*exp(-7.*edge)
            vertices.append((p+i*profile, -(t+(u-2.)*.164),4.433+v*.126))
            if not (row and col): continue
            j=base+row*(nx+1)+col
            faces.append((j-nx-2,j-nx-1,j,j-1))
            slots.append(k.MATS[oxblood])
    # Close the shell around the perimeter so the normal pass can reliably
    # distinguish the outward-facing side on both banks of seats.
    stride=nx+1
    perimeter=([base+c for c in range(nx)]+[base+r*stride+nx for r in range(ny)]+
               [base+ny*stride+c for c in range(nx,0,-1)]+[base+r*stride for r in range(ny,0,-1)])
    back=len(vertices)
    for n,j in enumerate(perimeter):
        vertices.append((p+i*.174,*vertices[j][1:]))
        m=(n+1)%len(perimeter)
        faces.append((j,perimeter[m],back+m,back+n))
        slots.append(k.MATS[welt])
    faces.append(tuple(range(back,len(vertices))))
    slots.append(k.MATS[welt])
    for u in (-1,1):
        rod((p+i*.137,4.456,t+u*.322),(p+i*.137,5.166,t+u*.322),.008,welt)
        rod((p+i*.138,4.811+u*.372,t-.321),(p+i*.138,4.811+u*.372,t+.321),.008,welt)
    for row in range(1,6):
        for dz in ([-.164,.164] if row%2 else [0]):
            c=(p+i*.132,4.433+row*.126,t+dz)
            shaft(c,0,.017,.014,gold,16)
            shaft((c[0]-i*.01,c[1],c[2]),0,.006,.01,welt,12)

def setting(t,p,i):
    # The knife and fork face the diner, on opposite sides of the plate.
    for side in (-1,1):
        z=p+i*side*.207
        box((t+.068*i,4.828,z),(.135,.008,.018),bronze,.003)
        box((t+.068*i,4.832,z),(.097,.0018,.007),bone,.0006)
        box((t-.017*i,4.828,z),(.053,.006,.009),gold,.002)
        if side<0:
            box((t-.084*i,4.828,z),(.111,.004,.021),gold,.0018)
        else:
            box((t-.054*i,4.828,z),(.031,.007,.029),gold,.003)
            for f in (-3,-1,1,3):
                rod((t-.068*i,4.828,z+.004*f),(t-.131*i,4.834,z+.004*f),.0025,gold,6)
    lathe((t,4.824,p),1,[(0,.098),(.009,.15),(.027,.156),(.031,.139),(.015,.09)],bone,48)
    for r,h,m in [(.15,.028,gold),(.138,.031,green),(.127,.027,gold),(.102,.019,gold)]:
        hoop((t,4.825+h,p),1,r,r,.0017,m,44)
    cup(t-i*.122,4.824,p+.342,1.)
    for j in range(3):
        box((t+.006*j*i,4.844+.008*j,p),(.112-j*.011,.009,.175-j*.006),claret,.004)
    for e in (-1,1):
        box((t+i*.012,4.865,p+e*.068),(.087,.0018,.003),gold,0)
    hoop((t+.006*i,4.853,p),2,.059,.018,.0052,gold,24)

def table_lamp(x,p):
    lathe((x,4.831,p),1,[(0,.112),(.013,.115),(.023,.102),(.027,.077),(.047,.067),
          (.054,.046),(.081,.019),(.117,.025),(.146,.016),(.298,.014),(.328,.046)],gold,36)
    for h,r in [(.024,.099),(.076,.026),(.148,.017),(.278,.016)]:
        hoop((x,4.832+h,p),1,r,r,.004,bronze,28)
    lathe((x,4.831,p),1,[(.302,.154),(.319,.177),(.411,.149),(.47,.075)],mint,36)
    for h,r in [(.31,.176),(.32,.178),(.41,.15),(.468,.082)]:
        hoop((x,4.831+h,p),1,r,r,.0045,bronze,36)
    for j in range(12):
        a=TAU*j/12
        tube([(x+r*cos(a),4.831+h,p+r*sin(a)) for h,r in [(.319,.177),(.411,.149),(.47,.075)]],.0028,bronze,6)
    lathe((x,5.3,p),1,[(0,.078),(.009,.073),(.021,.032),(.048,.016)],gold,20)
    dot((x,5.351,p),.016,bronze)

def mess():
    k.group='Saloon'
    x,z=-3.4,-6.
    feature(-5.093,5.722,z,.915)
    if style==J:
        for u in [-1,1]:
            lamp(x,7.021,z+u*1.215,.96)
            for e in [-1,1]:
                box((x+e*.558,4.349,z+u*1.762),(.115,.67,.121),lacquer,.021)
                box((x+e*.558,4.199,z+u*1.762),(.123,.058,.123),gold,.006)
                box((x+e*.558,4.093,z+u*1.762),(.153,.175,.153),red,.021)
            box((x+.539*u,4.647,z),(.07,.128,3.672),red,.012)
            box((x+.546*u,4.627,z),(.094,.017,3.644),gold,0)
            for i in range(-4,5): bead(x+.587*u,4.638,z+i*.401,.248,.069,bronze,.012)
        box((x,4.74,z),(1.399,.123,3.98),lacquer,.026)
        box((x,4.752,z),(1.402,.021,3.982),gold,.005)
        box((x,4.802,z),(1.316,.012,3.919),teawood,.006)
        box((x,4.811,z),(.481,.015,3.915),brocade,.002)
        for u in [-1,1]:
            for d,w in [(.218,.005),(.208,.002)]:
                box((x+u*d,4.819,z),(w,.0017,3.886),gold,0)
            # Twin boxwood stringers flush with the top and narrow end grain.
            for d in [.621,.634]: box((x+u*d,4.808,z),(.003,.0013,3.83),bronze,0)
            for d in [1.902,1.915]: box((x,4.808,z+u*d),(1.268,.0013,.003),bronze,0)
        blossom(x,4.82,z-1.22)
        tea_service(x,4.8185,z+.171)
        for n in range(2):
            u=x-.127+n*.204
            lathe((u,4.8185,z+1.41),1,[(0,.059),(.006,.068),(.016,.071),(.134,.071),(.142,.065)],celadon,32)
            for h in [.019,.027,.127]: hoop((u,4.819+h,z+1.41),1,.071,.071,.002,cobalt,32)
            lathe((u,4.96,z+1.41),1,[(0,.071),(.019,.073),(.023,.061),(.027,.022),(.04,.014)],bronze,32)
        for i in [-1,1]:
            p=x+1.15*i
            box((p,4.337,z),(.521,.112,3.951),lacquer,.01)
            for j in range(4):
                t=z-1.482+j*.988
                box((p,4.422,t),(.488,.082,.948),brocade,.032)
                box((p,4.404,t),(.493,.012,.945),canvas,.004)
                for e in (-1,1):
                    rod((p+.242*e,4.423,t-.446),(p+.242*e,4.423,t+.446),.004,canvas)
            for u in [-1.763,0,1.763]: box((p,4.163,z+u),(.381,.313,.13),red,.024)
    if style==B:
        # Port parcel shelf and luggage, two separate, fully laid tables.
        for i in range(5): rod((-5.111+i*.111,6.553,z-2.36),(-5.111+i*.111,6.553,z+2.36),.019,bronze)
        rod((-4.659,6.635,z-2.36),(-4.659,6.635,z+2.36),.019,gold)
        for q in [-2.32,-.98,.98,2.32]:
            tube([(-5.128,6.941,z+q),(-4.741,6.854,z+q),(-4.651,6.652,z+q),(-4.651,6.518,z+q),(-5.147,6.518,z+q)],.027,gold)
        for u,b in [(-1.94,walnut),(-1.329,green),(.169,claret),(1.621,oak)]: trunk(-4.903,6.57,z+u,b)
        railway_clock(-5.026,5.877,z)
        for u in [-1,1]:
            p=z+u*1.015
            lamp(x,7.027,p,.94)
            lathe((x,4.,p),1,[(.01,.331),(.055,.34),(.095,.212),(.172,.082),(.68,.069),(.728,.24)],bronze)
            box((x,4.762,p),(1.396,.093,1.944),walnut,.026)
            box((x,4.76,p),(1.401,.018,1.945),gold,.006)
            box((x,4.816,p),(1.28,.016,1.858),cloth,.006)
            box((x,4.827,p),(.273,.009,1.864),felt,0)
            for i in (-1,1):
                for e in [.113,.124]: box((x+i*e,4.832,p),(.003,.0016,1.858),gold,0)
                setting(x+i*.391,p,i)
            table_lamp(x,p)
        for i in [-1,1]:
            p=x+i*1.141
            box((p,4.166,z),(.5,.323,3.964),walnut,.021)
            for j in range(6):
                t=z-1.64+j*.656
                box((p,4.394,t),(.5,.151,.652),seat_hide,.072)
                rod((p-i*.249,4.403,t-.264),(p-i*.249,4.403,t+.264),.007,welt)
                pullman_back(p,i,t)
            rod((p+i*.18,5.187,z-1.982),(p+i*.18,5.187,z+1.982),.022,gold)

# The middle 15.84 m of the pressure liner is removable. Re-use the service
# connections at the two ends, with a different plan between them. Coordinates
# are shared between a partition and its low-poly walk blocker.
def block(c, extent):
    group=k.group
    k.group='PartitionCollider'
    box(c,extent,ink,0)
    k.group=group

def divider(x,a,b):
    z=(a+b)*.5
    w=b-a
    block((x,5.555,z),(.168,3.11,w))
    plaque(x,5.555,z,w,3.11,frame,.168)
    n=max(1,round(w/1.434))
    for i in range(n):
        p=a+(i+.5)*w/n
        v=w/n
        for s in [-1,1]:
            u=x+s*.09
            plaque(u,4.646,p,v-.053,.879,wainscot)
            plaque(u,5.865,p,v-.053,1.347,wall)
            bead(u+s*.016,4.642,p,v-.183,.706,trim,.019)
            if style==J:
                plaque(u+s*.01,5.865,p,v-.15,1.255,print_silk)
                bead(u+s*.021,5.865,p,v-.096,1.296,red,.034)
                for y in [5.426,6.304]: plaque(u+s*.028,y,p,v-.099,.025,lacquer,.024)
            elif style==B:
                plaque(u+s*.009,5.845,p,v-.198,1.19,glass)
                bead(u+s*.018,5.845,p,v-.17,1.214,bronze,.035)
                for y in [5.511,6.178]:plaque(u+s*.018,y,p,v-.195,.021,gold)
            else:
                oval((u+s*.022,5.84,p),0,.036,.594,v*.405,stars,36)
                hoop((u+s*.037,5.84,p),0,.602,v*.421,.016,copper,36)
    for h,r,m in [(4.13,.134,beam),(5.139,.039,trim),(6.584,.062,trim),(6.804,.233,beam)]:
        plaque(x,h,z,w,r,m,.222)

def portal(x,z,face):
    # The leaves slide clear of this aperture inside the double wall.
    plaque(x,6.675,z,1.354,.748,frame,.164)
    plaque(x,6.38,z,1.467,.15,beam,.218)
    for s in (-1,1):
        plaque(x,5.492,z+s*.716,.136,3.019,beam,.279)
        plaque(x,5.492,z+s*.716,.024,2.826,trim,.31)
    plaque(x+.172*face,6.571,z,1.241,.288,ink,.104)
    bead(x+.225*face,6.571,z,1.235,.278,trim,.018)

def crosswall(l,r,z):
    mid=(l+r)*.5
    w=r-l
    block((mid,5.53,z),(w,3.06,.139))
    box((mid,5.547,z),(w,3.094,.139),frame,0)
    box((mid,4.601,z),(w-.03,1.02,.151),wainscot,0)
    for y in [4.15,5.115,6.663]:
        box((mid,y,z),(w,.052,.179),trim,0)
    count=max(1,round(w/.97))
    for i in range(count):
        a=l+w/count*(i+.5)
        box((a,5.895,z),(w/count-.075,1.44,.151),panel,0)
        for e in (-1,1):
            box((a+e*(w/count-.084)*.5,5.894,z),(.042,1.464,.168),beam,0)
            box((a,5.895+e*.689,z),(w/count-.069,.031,.171),trim,0)
        if style==J:
            for j in [-1,1]:
                for y in [5.394,6.411]:
                    box((a, y, z), (w/count,.036,.176),lacquer,0)
                box((a+j*w/count*.264,5.894,z),(.024,1.468,.178),lacquer,0)

def carpet(cx,a,b,w):
    box((cx,4.031,(a+b)*.5),(w,.015,b-a),runner,0)
    for side_sign in (-1,1):
        for dx in [.042,.104]:
            box((cx+side_sign*(w*.5-dx),4.04,(a+b)*.5),(.021,.004,b-a-.016),trim,0)

def pavilion():
    # Two parallel walks. Enter the tea pavilion through either moon gate,
    # or bypass it via the gallery to starboard.
    divider(1.30,-12.97,-5.665)
    divider(1.30,-4.335,2.97)
    portal(1.30,-5.,-1)
    carpet(0,-13.011,3.01,1.346)
    for z in [-9.435,-2.596]:
        crosswall(-5.163,-4.674,z)
        crosswall(-1.795,-.984,z)
        hoop((-3.236,5.369,z),2,1.462,1.462,.096,lacquer,58,-1.091,pi+2.182)
        for s in [-1,1]:
            hoop((-3.236,5.369,z+s*.079),2,1.469,1.469,.017,gold,58,-1.09,pi+2.18)
        box((-1.934,6.914,z),(6.144,.179,.261),red,.027)
        block((.975,5.38,z),(.204,2.76,.204))
        for x in [-4.849,-1.16,.975]:
            shaft((x,5.413,z),1,2.815,.102,lacquer,16)
            for h in [4.186,6.44]: shaft((x,h,z),1,.099,.113,gold,16)
            for j in range(3):box((x,6.541+j*.122,z),(.341+j*.159,.116,.307),[red,green,lacquer][j],.008)
        # Knee-height infill under the curve. Keep a generous level sill.
        for s in [-1,1]:
            x=-3.236+s*1.15
            block((x,4.258,z),(.531,.481,.145))
            pts=[(-3.236+s*.773,4.015),(-3.236+s*1.469,4.015),(-3.236+s*1.469,5.36)]
            pts.extend([(-3.236+s*1.491*cos(t),5.369-1.491*sin(t)) for t in [.253,.526,.771,1.016]])
            longitudinal(pts,z-.07,z+.07,oak,0)
    for x in [-1.192,1.018]:
        box((x,6.748,-5.),(.168,.182,15.899),lacquer,.012)
        box((x,6.646,-5.),(.09,.026,15.901),trim,0)
    for q in [-11.31,-8.079,-4.126,-.03,2.108]:
        box((-1.976,6.894,q),(6.154,.168,.137),red,.016)
        lamp(0,6.826,q,.698)
    for x in [-4.291,-2.712]:
        box((x,6.966,-5.),(.118,.164,15.89),lacquer,.009)
    for t in [-11.351,.645]:
        for x in [-3.16,-1.417]:lamp(x,7.035,t,.69)

def pullman():
    # An offset corridor serves the sleeper and the restaurant. Cross
    # vestibules open out beyond each end of the two-table dining car.
    divider(.251,-9.273,-6.665)
    divider(.251,-5.335,-2.855)
    portal(.251,-6.,1)
    for z in (-9.275,-2.861):
        crosswall(-5.164,-2.075,z)
        crosswall(-.418,.35,z)
        box((-1.241,6.689,z),(1.793,.685,.163),green,.012)
        for s in [-1,1]:
            x=-1.241+s*.839
            shaft((x,5.294,z),1,2.592,.071,bronze,12)
            shaft((x,4.652,z),1,1.189,.092,walnut,12)
        hoop((-1.241,6.124,z),2,.837,.624,.062,gold,32,0,pi)
        for dx in [-.248,.248]:
            box((-1.241+dx,6.73,z),(.462,.38,.191),glass,0)
    for z in [-11.576,-8.896,-6.05,-3.161,-.566,1.825]:
        # Separate barrel vaults over the tables and the coach corridor.
        tube([(-2.468+2.596*sin(j*pi/24),6.953-.454*(1-cos(j*pi/24)),z) for j in range(-12,13)],.067,bronze,8,(0,0,1))
        lamp(1.134,6.93,z,.742)
    for x in [.534,1.786]:
        box((x,6.884,-5.),(.141,.153,15.89),walnut,.009)
        box((x,6.795,-5.),(.034,.028,15.891),gold,0)
    for x in [-4.103,-1.46]:
        box((x,6.966,-5.),(.113,.154,15.886),frame,.012)
    carpet(1.151,-9.273,-2.854,1.381)
    carpet(-1.188,-11.398,1.594,1.051)
    for z in [-11.403,.758]:
        lamp(-3.137,7.01,z,.841)
    for z in [-10.66,-1.511]:
        box((.571,4.031,z),(2.576,.011,1.451),wine,0)
        for i in [-1,1]:
            box((.571,4.04,z+.624*i),(2.466,.006,.025),gold,0)

def sleeper():
    # A dogleg at the bathroom door keeps a continuous route to the bunks.
    divider(2.052,-7.714,-4.049)
    divider(2.052,-2.719,.815)
    portal(2.052,-3.384,-1)
    if style==B:
        divider(2.052,-12.923,-7.714)
        crosswall(1.222,2.136,-12.844)
    else:
        crosswall(1.972,5.159,-7.714)
    crosswall(1.216,2.136,.815)
    divider(1.30,.815,2.943)
    for z in [-11.496,-8.659,-5.539,-2.256,.264,2.094]:
        lamp(3.291,7.017,z,.696)
    for x in [2.596,4.422]:
        box((x,6.956,-5.),(.119,.159,15.89),frame,.014)

def atrium():
    # A round island replaces the rectangular table and port bulkhead.
    # Both floor lanes return to the same pair of pressure thresholds.
    x,z=-1.062,-5.896
    k.group='Armillary'
    orrery(0,0,0,1.139)
    k.group='PartitionCollider'
    shaft((x,4.473,z),1,.915,1.341,ink,36)
    k.group='Saloon'
    # The pivot is also the mounting point, in the ship frame.
    shaft((x,6.939,z),1,.19,.046,copper)
    shaft((x,4.028,z),1,.042,2.83,basalt,96)
    for r,m in [(1.472,ice),(1.63,copper),(2.612,copper),(2.826,pearl)]:
        hoop((x,4.047,z),1,r,r,.018,m,80)
    for j in range(48):
        a=j*TAU/48
        def polar(d,y):return x+d*cos(a),y,z+d*sin(a)
        rod(polar(2.29 if j%6==0 else 2.552,4.051),polar(2.746,4.051),.011,trim)
    lathe((x,4.,z),1,[(.036,1.302),(.148,1.24),(.381,.748),(.67,.756),(.813,1.282),(.884,1.32)],pearl,64)
    for r,y,m in [(1.312,4.094,copper),(.762,4.45,copper),(.782,4.668,ice),(1.325,4.879,copper)]:
        hoop((x,y,z),1,r,r,.027,m,64)
    # Sloping nacre apron, brass flutes and turned rim of the horizontal dial.
    lathe((x,4.91,z),1,[(-.034,1.315),(-.006,1.32),(.006,1.305),(.011,1.274),
          (.005,1.245),(-.006,1.242)],copper,96)
    for j in range(36):
        a=TAU*j/36
        path=[(x+r*cos(a),y,z+r*sin(a)) for r,y in [(.758,4.531),(.761,4.666),(1.284,4.815),(1.32,4.872)]]
        tube(path,.006,copper,5)
        if j%3==0:
            dot((x+1.29*cos(a),4.921,z+1.29*sin(a)),.012,night)
    shaft((x,4.893,z),1,.03,1.248,chart,96)
    for r in [.386,.82,1.176]:
        hoop((x,4.91,z),1,r,r,.006,copper,96)
    for r in [.083,.121,.759,1.131,1.234]:
        hoop((x,4.909,z),1,r,r,.0024,pearl,96)
    lathe((x,4.907,z),1,[(0,.066),(.012,.067),(.016,.047),(.022,.029)],copper)
    dot((x,4.93,z),.018,ice)
    for i in range(7):
        a=i*TAU/7
        u,v=x+1.171*cos(a),z+1.171*sin(a)
        lathe((u,4.908,v),1,[(0,.049),(.013,.043),(.021,.035)],copper)
        globe((u,4.927,v),.032,[rose,pearl,ice][i%3])
    # Recessed ribbed canopy. Each radial lands on an illuminated frieze.
    shaft((x,6.968,z),1,.068,2.877,stars,72)
    for r,m,th,y in [(2.913,pearl,.12,6.815),(2.812,copper,.029,6.719),(2.711,ice,.032,6.805),(.945,copper,.064,6.859)]:
        hoop((x,y,z),1,r,r,th,m,72)
    for i in range(16):
        a=i*TAU/16
        rod((x+.909*cos(a),6.851,z+.909*sin(a)),(x+2.821*cos(a),6.806,z+2.821*sin(a)),.028,pearl)
    for z0 in [-11.567,-9.864,-1.754,1.362]:
        hoop((-1.635,6.141,z0),2,3.506,.793,.066,pearl,32,0,pi)
        lamp(-1.596,6.896,z0,.959)
        for p in [-5.067,1.79]:
            shaft((p,6.631,z0),1,.807,.038,copper)
            dot((p,6.255,z0),.099,pearl)
    # The former wall seats are a continuous curved banquette along the hull.
    for q in range(15):
        u=(q-7)/7.
        t=z+u*2.53
        p=-4.743+.494*u*u
        box((p,4.272,t),(.6,.461,.375),pearl,.044)
        box((p,4.53,t),(.609,.133,.37),aqua,.045)
        length=.444-.193*u*u
        # Bowl the cushions and carry the piping around their visible face.
        rows=[]
        for dx,scale in [(-.081,.91),(-.064,1.),(-.036,1.),(.04,.98),(.071,.90),(.092,.67),(.102,.4),(.08,.08)]:
            rows.append([(p-.208+dx,4.829+length*scale*cos(j*TAU/32),t+.213*scale*sin(j*TAU/32)) for j in range(32)])
        solid(rows,cushion,0)
        hoop((p-.169,4.829,t),0,length*.981,.208,.008,copper,32)
        shaft((p-.116,4.829,t),0,.027,.021,copper,16)
        dot((p-.103,4.829,t),.014,pearl)
        box((p+.293,4.275,t),(.027,.315,.29),blue,.006)
        bead(p+.307,4.275,t,.265,.278,copper,.01)
        block((p,4.336,t),(.577,.659,.379))

def middle():
    k.group='Gallery'
    # The stock liner uses a single quad from one door edge to the next.
    # Close the retained portions in the two unchanged sets of rooms.
    for x in (-1.3,1.3):
        for a,b in [(-18.268,-12.926),(2.926,8.848)]:
            p=(x,5.597,(a+b)/2)
            size=(.16,3.192,b-a)
            box(p,size,frame,0)
            block(p,size)
    k.group='Commons'
    # The continuous floor conceals the centreline arrows of the former liner.
    box((0,4.012,-5.),(2.852,.016,16.051),deck,0)
    box((0,7.082,-5.),(2.886,.087,16.083),oak if style==J else wall,0)
    for z in [-13.013,3.013]:
        for s in [-1,1]: box((s*1.27,5.508,z),(.165,3.046,.198),frame,.012)
        box((0,6.861,z),(2.616,.321,.217),beam,.012)
        box((0,6.686,z),(2.519,.021,.208),trim,0)
    if style==J:
        pavilion()
        for z in [-11.35,-8.521,-5.0,-1.931,.921]:
            box((3.3,6.938,z),(3.72,.163,.163),red,.018)
            lamp(3.3,6.857,z,.723)
    else:
        sleeper()
        if style==B:pullman()
        else:atrium()
    if style!=N:
        block((-3.4,4.397,-6.),(1.392,.795,3.969))
        for x in (-4.55,-2.25):
            block((x,4.237,-6.),(.487,.435,3.924))
            if style==B:block((x+(.182 if x>-3 else -.182),4.776,-6.),(.136,.783,3.924))

def helm():
    k.group='Dash'
    box((0,-.286,-.919),(1.49,.057,.021),frame,.005)
    for y in [-.31,-.26]: box((0,y,-.906),(1.495,.005,.006),trim,.001)
    for s in [-1,1]:
        k.mirror=s
        # The outer ends of the glare shield are outside the central sight cone.
        box((.63,-.258,-1.06),(.226,.028,.239),frame,.008)
        box((.63,-.24,-1.06),(.216,.01,.233),trim,.003)
        box((.63,-.235,-1.06),(.195,.008,.208),beam,.002)
        for j in range(4):
            x=.218+j*.107
            if s==1: continue  # the call sign is engraved on the starboard rail
            if style==J:
                for off in (-.019,.019): box((x+off,-.286,-.904),(.003,.033,.004),gold,0)
                for y in [-.302,-.27]: box((x,y,-.904),(.104,.003,.004),bronze,0)
            elif style==B:
                shaft((x,-.287,-.902),2,.009,.012,gold,12)
                box((x,-.287,-.896),(.014,.003,.002),walnut,0)
            else:
                oval((x,-.286,-.904),2,.007,.032,.013,pearl,20)
        if style==J:
            box((.63,-.21,-1.047),(.141,.04,.145),lacquer,.006)
            shaft((.63,-.182,-1.047),1,.018,.068,bronze,8)
            lathe((.63,-.15,-1.047),1,[(-.024,.058),(.014,.073),(.078,.073),(.118,.056)],amber,8)
            for j in range(8):
                a=j*TAU/8
                shaft((.63+.073*cos(a),-.103,-1.047+.073*sin(a)),1,.098,.003,red,6)
            lathe((.63,-.035,-1.047),1,[(-.011,.09),(.009,.077),(.035,.02)],lacquer,8)
            for h in [-.143,-.074,-.044]: shaft((.63,h,-1.047),1,.005,.078,gold,8)
            dot((.63,.009,-1.047),.012,gold)
        elif style==B:
            shaft((.63,-.201,-1.04),1,.078,.033,bronze)
            shaft((.63,-.125,-1.058),2,.107,.113,black,40)
            shaft((.63,-.125,-1.003),2,.017,.107,bronze,40)
            shaft((.63,-.125,-.99),2,.011,.094,dial,40)
            hoop((.63,-.125,-.983),2,.099,.099,.009,gold,44)
            for j in range(-12,13):
                def mark(t): return .63+t*sin(j*.183),-.125+t*cos(j*.183),-.981
                rod(mark(.061 if j%3==0 else .072),mark(.082),.0023,red if j>8 else black,6)
            dot((.63,-.125,-.974),.011,black)
        else:
            shaft((.63,-.20,-1.06),1,.066,.035,pearl)
            orrery(.63,-.119,-1.06,.124)
    k.mirror=1
    if style==B:
        k.group='Needle'
        longitudinal([(-.0041,-.012),(-.0045,.014),(0.,.086),(.0045,.014),(.0041,-.012)],-.001,.001,ink,0.)
        box((0,.044,.0013),(.0027,.058,.001),red,0.)

def bridge():
    k.group='Wheelhouse'
    box((0,4.028,-29.615),(3.47,.014,8.584),deck,0)
    box((0,4.04,-29.615),(2.517,.013,8.579),runner,0)
    for s in [-1,1]:
        k.mirror=s
        for x in [1.14,1.213,1.493]:
            box((x,4.05,-29.615),(.026,.006,8.529),trim,0)
        for x in [1.181,4.202]:
            if style==J:
                shaft((x,5.462,-25.766),1,2.911,.168,red,18)
                for y in [4.137,4.347,6.251,6.371]:
                    shaft((x,y,-25.766),1,.076,.182,gold,18)
                for j in range(3):
                    box((x,6.524+j*.161,-25.766),(.475+.341*j,.174,.43),[green,red,lacquer][j],.014)
            elif style==B:
                box((x,5.41,-25.732),(.269,2.8,.322),walnut,.019)
                for dx in [-.083,0,.083]:
                    shaft((x+dx,5.368,-25.886),1,2.228,.033,gold,10)
                for h in [4.166,6.583]: box((x,h,-25.735),(.406,.291,.408),green,.017)
            else:
                for j in range(3):
                    tube([(x-.06+j*.067+.159*sin(q*pi/10),4.04+q*.283,-25.79+j*.019) for q in range(11)],.069,[copper,pearl,blue][j],10)
        box((2.609,6.409,-25.735),(2.62,.865,.101),frame,.019)
        box((2.609,6.409,-25.797),(2.493,.711,.041),panel,0)
        for y in [6.035,6.787]: box((2.609,y,-25.841),(2.62,.036,.059),trim,.008)
        for j in [-1,1]:
            box((2.609+j*1.224,6.395,-25.843),(.039,.714,.042),trim,.004)
        if style==J:
            for j in range(3):
                x=1.849+j*.755
                for u in [-1,1]: box((x+u*.31,6.409,-25.832),(.036,.731,.069),red,.006)
                for y in [6.133,6.673]: box((x,y,-25.837),(.758,.029,.044),lacquer,.004)
        elif style==B:
            for i in range(7):
                x=1.666+i*.316
                hoop((x,6.408,-25.854),2,.149,.313,.016,gold,24)
        else:
            for j in range(7): dot((1.734+j*.29,6.409+.147*sin(j*1.083),-25.896),.052,[ice,lily,pearl][j%3])
        # Parallel skylights behind the helm.
        box((1.89,6.997,-28.172),(.268,.184,5.284),beam,.018)
        box((1.89,6.898,-28.172),(.092,.031,5.254),trim,.005)
        for z in [-26.557,-29.605]: lamp(1.89,6.879,z,1.073)
        if style==J:
            box((1.055,7.085,-28.214),(.176,.214,5.395),red,.018)
            for i in range(3):
                z=-26.045-i*1.829
                box((.525,6.995,z),(1.21,.166,.167),lacquer,.018)
                box((1.224,6.926,z),(.728,.123,.107),green,.016)
                box((1.57,6.93,z),(.472,.169,.169),gold,.014)
        elif style==B:
            for v in [-.4,.4]: rod((1.89+v,6.989,-30.79),(1.89+v,6.989,-25.601),.067,bronze,12)
        else:
            for q in range(3):
                z=-26.096-1.69*q
                hoop((0,5.665,z),2,2.556,1.462,.065,pearl,20,.69,pi*.5-.69)
                hoop((0,5.665,z-.056),2,2.556,1.462,.021,ice,20,.69,pi*.5-.69)
                box((1.926,6.827,z),(.252,.561,.183),copper,.054)
                box((1.927,7.248,z),(.123,.498,.106),night,.025)
    k.mirror=1
    if style==N:
        hoop((0,5.705,-25.997),2,1.196,1.331,.064,copper,32,0,pi)
    elif style==B:
        hoop((0,5.778,-25.994),2,1.298,1.216,.069,gold,32,0,pi)
    box((0,6.603,-26.103),(2.846,.368,.087),ink,.019)
    for u in [-1,1]:
        box((0,6.603+.182*u,-26.147),(2.86,.021,.022),trim,.004)
        box((u*1.328,6.94,-26.084),(.043,.366,.046),trim,.008)
    for z in [-26.798,-29.611]:
        hoop((0,4.058,z),1,.69,.69,.014,trim,44)
        for i in range(8):
            a=i*pi/4
            def at(r,t): return r*cos(t),z+r*sin(t)
            crown([at(.173,a),at(.446,a-.182),at(.641,a),at(.446,a+.182)],4.053,4.057,trim,0)

def hold():
    k.group='Landing'
    for s in [-1,1]:
        k.mirror=s
        box((1.348,5.52,15.941),(.219,3.02,.145),beam,.02)
        box((1.348,5.547,16.022),(.052,2.77,.044),trim,0)
        lamp(2.548,7.038,16.613,.961)
        for p in [19.54,24.424,28.93]:
            lamp(3.014,7.02,p,1.008)
        for p in [16.613,19.54,24.424,28.93]:
            box((1.873,7.141,p),(4.228,.236,.196),frame,.014)
            box((1.873,7.018,p),(4.228,.028,.141),trim,.004)
        for z in (22.127,26.586,30.99):
            box((4.258,3.34,z),(.165,6.68,.263),frame,0)
            box((4.143,3.34,z),(.058,6.68,.067),trim,0)
        for y in [2.267,4.687]:
            plaque(4.246,y,26.547,8.711,1.937,wall,.192)
            plaque(4.134,y,26.547,8.553,1.679,print_silk if style==J else panel,.028)
            for q in [-2.632,0,2.632]: bead(4.092,y,26.547+q,2.546,1.596,beam,.067)
        box((2.79,.018,26.786),(.088,.019,10.184),trim,0)
    k.mirror=1
    box((0,6.88,15.941),(3.528,.239,.189),frame,.017)
    box((0,6.749,15.957),(3.328,.024,.172),trim,0)
    box((-.57,3.919,19.286),(7.615,.396,.158),beam,.012)
    box((-.57,3.926,19.377),(7.412,.239,.037),panel,0)
    for h in [3.738,4.084]: box((-.57,h,19.366),(7.61,.041,.042),trim,0)
    k.group='below'
    # Lower drive gallery. The original core, switches, access panels and stairs remain.
    for i in range(3):
        hoop((0,.018,8.),1,1.893+i*.169,1.893+i*.169,.014,[trim,line,trim][i],64)
    for u in [-1,1]:
        for x in [1.748,1.861,3.825]:
            box((x*u,3.057,8.048),(.091,.141,15.857),frame,0)
            box((x*u,2.977,8.048),(.037,.021,15.826),trim,0)
        for z in [2.02,5.955,10.045,14.032]:
            lamp(1.805*u,2.968,z,.603)
        for z in [3.33,12.67]:
            box((u*2.164,.019,z),(.05,.013,5.681),trim,0)
    for j in range(10):
        a=j*TAU/10
        x,z=1.174*cos(a),8.+1.174*sin(a)
        if style==J:
            shaft((x,1.61,z),1,2.502,.052,red)
            for h in [.596,2.568]: shaft((x,h,z),1,.129,.067,gold)
        elif style==B:
            for e in [-.056,.056]:
                shaft((x+e*sin(a),1.59,z+e*cos(a)),1,2.313,.042,bronze)
                for h in [.676,1.58,2.495]: shaft((x+e*sin(a),h,z+e*cos(a)),1,.093,.055,gold)
        else:
            tube([(1.189*cos(a+i*.082),.46+.186*i,8.+1.189*sin(a+i*.082)) for i in range(13)],.045,pearl)
    for h in [.459,.563,2.61,2.711]: hoop((0,h,8.),1,1.213,1.213,.027,trim,56)

if __name__=='__main__':
    selected=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for name in (J,B,N):
        if selected and name not in selected: continue
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.object.delete()
        k.TARGET=k.TARGET.with_name(name.lower()+'_cabin.glb')
        k.groups.clear()
        k.mirror=1
        artwork.clear()
        palette(name)
        leaves()
        corridor(-24.8,-13.011,-18.92)
        corridor(3.011,16.,9.5)
        middle()
        for key, dimensions in ROOMS.items(): room(key,*dimensions)
        mess()
        helm()
        bridge()
        hold()
        k.build(uv_layout=panel_uv)
