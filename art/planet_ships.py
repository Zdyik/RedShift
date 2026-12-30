"""Three complete fixed silhouettes in vessel metres. Local +Z points aft.
The cabin, boarding well and landing gear have the same datums on all three.
Only the locomotive's driving wheels and rods have moving mesh origins.
Pass -- Zhaoshui, -- Nightbell or -- Nacre to rebuild just one vessel.
"""
from pathlib import Path
import sys
from math import sin, cos, sqrt, pi, radians
from mathutils import Vector
sys.path.insert(0, str(Path(__file__).resolve().parent))
import kestrel_frame as k
from kestrel_frame import box, solid, side, crown, longitudinal, shaft, ring, loft, cut
import bpy

def paint(code, metal=.35, rough=.32, style='Enamel'):
    rgb = [int(code[i:i+2],16) for i in (0,2,4)]
    return k.material('Port'+style+code, tuple((v/255.)**2.2 for v in rgb), metal, rough)

DARK=paint("1b232c",.57,.39)
IRON=paint("434449",.69,.38)
STEEL=paint("b5c2cc",.77,.29)
GOLD=paint("edb95d",.73,.263)
BRASS=paint("bc7a37",.72,.34)
VERM=paint("a1251d",.22,.32)
ROSE=paint("62191f",.26,.35)
TEAL=paint("334844",.33,.32)
JADE=paint("52695f",.43,.31)
TILE=paint("222d32",.26,.43)
SILK=paint("efdfba",.19,.28)
AZURE=paint("6fffee",.12,.22,'Light')
AMBER=paint("ffae48",.09,.27,'Light')
FIRE=paint("fa4b19",.15,.27,'Light')
GLOW=paint("ffd597",.04,.39,'Paper')
PINE=paint("164337",.46,.25)
INK=paint("161725",.46,.23)
OPAL=paint("eee8fa",.32,.19,'Shell')
LILAC=paint("8478b4",.43,.24,'Shell')
PINK=paint("fb77c5",.08,.22,'Light')
GLASS=k.GLASS
TAU=2*pi

def tube(pts,r,m,n=7,normal=(0,1,0)):
    # A swept section maintains thickness around the curved rails and piping.
    axis=Vector(normal)
    path=list(map(Vector,pts))
    rows=[]
    for i,p in enumerate(path):
        v=(path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized()
        u=v.cross(axis)
        if u.length<.001: u=v.orthogonal()
        u.normalize()
        axis=u.cross(v)
        rows.append([p+r*(u*cos(TAU*j/n)+axis*sin(TAU*j/n)) for j in range(n)])
    solid(rows,m,0.)

def rod(a,b,r,m,n=7):
    tube([a,b],r,m,n)

def lathe(c,axis,profile,m,n=24):
    rows=[]
    for shift,r in profile:
        row=[]
        for j in range(n):
            p=list(c)
            p[axis]+=shift
            p[(axis+1)%3]+=r*cos(j*TAU/n)
            p[(axis+2)%3]+=r*sin(j*TAU/n)
            row.append(p)
        rows.append(row)
    solid(rows,m,0.)

def dot(p,r,m):
    lathe(p,1,[(-.97*r,.26*r),(-.68*r,.74*r),(0.,r),(.68*r,.74*r),(.97*r,.26*r)],m,9)

def strip(path,depth,height,m,bevel=.014):
    solid([[(x+a,y+b,z) for a,b in cut(0,0,depth,height,min(.15,depth*.21,height*.21))]
            for x,y,z in path],m,bevel)

def lantern(x,y,z,s):
    # Suspended from the purlin. Bronze caps, scarlet silk and a knotted tassel.
    def at(h): return x,y+h*s,z
    lathe(at(-1.42),1,[(s*h,s*r) for h,r in [(-.84,.42),(-.66,.64),(-.33,.78),
          (.38,.78),(.68,.59),(.84,.37)]],FIRE,14)
    for h in [-2.26,-.56]:
        shaft(at(h),1,.23*s,.53*s,GOLD,12)
    shaft(at(-.28),1,.57*s,.074*s,BRASS,7)
    shaft(at(-2.61),1,.56*s,.105*s,GOLD,7)
    lathe(at(-3.15),1,[(-.58*s,.18*s),(.23*s,.076*s),(.33*s,.19*s)],VERM,8)
    ring(at(-1.41),1,.18*s,.798*s,.76*s,AMBER,14)
    for j in range(6):
        a=j*TAU/6
        tube([(x+s*r*cos(a),y+s*h,z+s*r*sin(a)) for h,r in
              [(-.66,.51),(-1.06,.78),(-1.76,.78),(-2.16,.55)]],.036*s,ROSE,4)

def roof(cx,cz,wide,long,y,rise,lip):
    # Four curved slopes converge on a short ridge. Turn up the corner
    # rafters independently of the concave pitch of the tiled surface.
    ridge=long-min(wide*.74,long*.76)
    def point(t,u,panel,h=0):
        lift=lip*abs(u)**4*t*t
        ht=y+rise*max(0.,1-t)**1.82+lift+h
        if abs(panel)==1: return (cx+panel*wide*t,ht,cz+(ridge+(long-ridge)*t)*u)
        return (cx+wide*t*u,ht,cz+(panel/2)*(ridge+(long-ridge)*t))
    for f in [-1,1,-2,2]:
        n=int((long if abs(f)==1 else wide)/.62)
        rows=[]
        for j in range(9):
            t=.001+.999*j/8.
            rows.append([point(t,i/n,f) for i in range(-n,n+1)] +
                        [point(t,i/n,f,-.42) for i in range(n,-n-1,-1)])
        solid(rows,TILE,0.)
        for i in range(-n,n+1):
            u=i/n
            hip=abs(i)==n
            if abs(f)==2 and hip: continue
            start=.0 if abs(f)==1 else .23
            tube([point(start+(1.-start)*j/10,u,f,.068) for j in range(11)],
                 .194 if hip else .115,BRASS if hip else (JADE if i%3==0 else TEAL),6)
            if not hip: dot(point(1,u,f,-.074),.132,BRASS if i%4==0 else TEAL)
        for h,mat,r in [(-.46,ROSE,.24),(-.29,GOLD,.106),(-.66,TEAL,.09)]:
            tube([point(1,j/16,f,h) for j in range(-16,17)],r,mat,8)
        if abs(f)==1:
            for u in [-1,1]:
                tube([point(t,u,f,h) for t,h in [(.82,.16),(.95,.28),(1.,.39),(1.07,.84),(1.095,1.48)]],.145,GOLD)
                for j in range(3):
                    x1,y1,z1=point(.77+.08*j,u,f,.4)
                    lathe((x1,y1,z1),1,[(-.25,.16),(.08,.21),(.38,.065)],GOLD,7)
    shaft((cx,y+rise,cz),2,2*ridge+.87,.346,TEAL,12)
    for d in [-1,1]:
        start=cz+d*ridge
        tube([(cx,y+rise+h,start+d*off) for off,h in
              [(-1.02,.21),(0,.33),(.72,.66),(1.,1.21)]],.17,GOLD)
        shaft((cx,y+rise,start),2,.31,.427,GOLD,12)

def lattice(cx,cy,cz,w,h,front=False):
    def at(u,v,d):
        return (cx+u,cy+v,cz-d) if front else (cx+d,cy+v,cz+u)
    def plank(u,v,d,a,b,c,m):
        box(at(u,v,d),(a,b,c) if front else (c,b,a),m,0.)
    plank(0,0,0,w,h,.30,ROSE)
    plank(0,0,.18,w-.41,h-.46,.12,GLOW)
    for u in [-.46,0,.46]:
        plank(u*w,0,.28,.13,h,.18,VERM)
    for t in [-.45,-.29,.29,.45]: plank(0,t*h,.28,w,.115,.15,BRASS)
    for d in [-1,1]:
        x=w*.227*d
        corners=[at(x+w*.17*a,h*.24*b,.28) for a,b in [(0,1),(1,0),(0,-1),(-1,0),(0,1)]]
        tube(corners,.069,ROSE,4)
        for j in [-1,1]:
            plank(x+j*w*.138,h*.373,.29,.089,h*.175,.155,ROSE)


TEAK=paint("88442a",.035,.5,'Wood')
CEDAR=paint("b77743",.032,.44,'Wood')
SANDAL=paint("4f271e",.08,.41,'Wood')
EBONY=paint("2d1a17",.06,.47,'Wood')
CORD=paint("cba771",.06,.59)
MOSS=paint("255142",.18,.39)
PAPER=paint("ffdda1",.03,.36,'Paper')
PORCELAIN=paint("c1d3dc",.16,.24,'Shell')
NIGHT=paint("223451",.43,.21)
CHAMPAGNE=paint("efa46f",.67,.265)
SEA=paint("4cb8b7",.29,.22,'Shell')

def skin(frames,paints):
    # A hollow port and starboard skin with a genuine aperture for the aft ramp.
    # Each station specifies the chine, gunwale, bilge bottom and weather deck.
    for k.mirror in [-1,1]:
        rows=[]
        for z,b,w,y,h in frames:
            r=min(b*.73,3.56)
            rows.append([(0,y,z),(r,y,z),(b,y,z),(b+.58*(w-b),y+.21*(h-y),z),
                (w-.12,y+.57*(h-y),z),(w,h-.44,z),(w-.13,h,z),(0,h,z)])
        # Give each strake a return surface. An open half-hull can get its
        # normals flipped on import and expose the pressure liner from below.
        for a in range(7):
            runs=[]
            wall=[]
            for i,row in enumerate(rows):
                if a==0 and frames[i][0]>20.8 and frames[i][0]<39.: continue
                if a==0 and frames[i][0]==39.:
                    runs.append(wall)
                    wall=[]
                x,y,z=row[a]
                u,v,_=row[a+1]
                dx,dy=[(0,.14),(0,.14),(-.07,.14),(-.15,.07),(-.17,0),(-.11,-.09),(0,-.16)][a]
                wall.append([(x,y,z),(u,v,z),(u+dx,v+dy,z),(x+dx,y+dy,z)])
            runs.append(wall)
            for run in runs: solid(run,paints[a],0.)
        for i in [0,-1]:
            z=frames[i][0]
            longitudinal([(x,h) for x,h,_ in rows[i]],z-.09,z+.09,paints[2],0.)
        for z,b,w,y,h in frames:
            if 20.8<=z<=39.: assert b*.73>3.45
        for z in (20.8,39.):
            y=next(q[3] for q in frames if q[0]==z)
            box((1.76,(y-.53)*.5,z),(3.52,abs(y)-.53,.19),paints[0],.02)
        y0=next(q[3] for q in frames if q[0]==20.8)
        box((3.5,(y0-.53)*.5,29.9),(.22,abs(y0)-.53,18.2),paints[1])
    k.mirror=1

def zhaoshui():
    k.group="ZhaoshuiShell"
    # Twin-ended river hull. The oak keel rises into a cutwater. The open
    # foredeck and the after steering gallery are lower than the saloon roof.
    frames=[(-58.84,.19,.86,7.6,13.34),(-56.,.91,3.43,3.21,11.86),
        (-51.,2.46,6.92,.25,10.17),(-45.,4.83,8.92,-1.13,9.45),
        (-39.,6.42,10.43,-1.94,9.35),(-33.,7.5,11.53,-2.24,9.35),
        (-26.,8.27,12.23,-2.51,9.35),(-14.,8.8,12.58,-2.64,9.35),
        (0.,8.98,12.62,-2.71,9.35),(14.,8.82,12.61,-2.63,9.35),
        (20.8,8.8,12.42,-2.51,9.35),(32.,7.84,11.96,-2.28,9.35),
        (39.,7.04,10.71,-1.84,9.35),(46.,5.85,9.48,-.93,9.89),
        (51.,4.72,8.27,.21,10.86),(55.4,3.96,7.07,1.52,12.32)]
    skin(frames,[EBONY,SANDAL,EBONY,SANDAL,ROSE,TEAK,CEDAR])
    def at(z):
        for a,b in zip(frames,frames[1:]):
            if a[0]<=z<=b[0]:
                t=(z-a[0])/(b[0]-a[0])
                return [x*(1-t)+y*t for x,y in zip(a[1:],b[1:])]
        raise ValueError(z)
    for k.mirror in [-1,1]:
        # Rounded sheer strakes and individually laid planks above the waterline.
        for v,d,r,mat in [(.02,.29,.43,TEAK),(-.34,.36,.14,BRASS),
                          (-.68,.23,.35,EBONY),(-2.93,.2,.14,GOLD),(-3.29,.31,.36,MOSS)]:
            strip([(w,h+v,z) for z,_,w,y,h in frames],d,r,mat,.02)
        for a in [.12,.21,.33,.446,.566]:
            def chine(b,w):
                if a<.21: return b+(w-b)*.58*a/.21
                return b+(w-b)*.58+((w-b)*.42-.12)*(a-.21)/.36
            strip([(chine(b,w),y+a*(h-y),z) for z,b,w,y,h in frames],.18,.143,TEAK if a!=.21 else EBONY)
        for j in range(1,14):
            path=[(w*j/14.,h+.03,z) for z,b,w,y,h in frames]
            strip(path,.058,.077,SANDAL,0.)
        # Carved quatrefoils set between the dark rubbing strakes.
        for j in range(23):
            z=-43.4+4.12*j
            def inset(a,b):
                _,w,_,h=at(z+a)
                return (w+.084,h-1.91+b,z+a)

            for d in [-1,1]:
                tube([inset(d*(1.58-.38*u),.72*(1-u*u)) for u in (-1.,-.5,0.,.5,1.)],.065,BRASS)
                tube([inset(d*(.85-.58*(1-.63*t)*cos(t*TAU)),.43*(1-.57*t)*sin(t*TAU))
                      for t in (n/14 for n in range(19))],.066,GOLD,6)
                tube([inset(d*x,y) for x,y in [(.16,-.09),(.38,-.47),(.95,-.59),(1.39,-.41)]],.071,BRASS)
            for n in range(5):
                a=n*TAU/5
                dot(inset(.227*sin(a),.13+.227*cos(a)),.131,CEDAR)
            dot(inset(0,.13),.126,GOLD)
        # Balustrade follows the deck sheer from stem to stern. Short posts,
        # turned caps and open geometric panels leave long strips of daylight.
        def rail(z):
            _,w,_,h=at(z)
            return (max(.39,w-.64),h+.08,z)
        stations=[rail(-56.2+111.45*i/33) for i in range(34)]
        for x,h,z in stations:
            shaft((x,h+1.11,z),1,2.26,.175,VERM,8)
            for dy in (.23,1.84,2.12): shaft((x,h+dy,z),1,.145,.228,BRASS,8)
            dot((x,h+2.35,z),.248,GOLD)
        for dy,r,m in [(.42,.111,ROSE),(.75,.122,VERM),(1.78,.124,VERM),(2.06,.165,VERM)]:
            tube([(x,h+dy,z) for x,h,z in stations],r,m,7)
        for a,b in zip(stations,stations[1:]):
            def point(t,y):
                return tuple(v+t*(w-v)+y*(j==1) for j,(v,w) in enumerate(zip(a,b)))
            tube([point(t,h) for t,h in [(.12,.75),(.12,1.46),(.34,1.46),(.34,1.03),
                  (.66,1.03),(.66,1.46),(.88,1.46),(.88,.75)]],.079,TEAK,5)
        # Lacquered stem, two mooring bitts, hemp line and a low lantern.
        tube([(1.16,4.34,-56.41),(.65,9.66,-58.84),(.55,13.3,-58.73),
              (1.22,14.1,-57.45),(1.97,14.28,-55.86)],.202,BRASS)
        shaft((3.57,11.03,-49.4),1,2.08,.397,SANDAL,12)
        for h in (10.73,11.06,11.36): ring((3.57,h,-49.4),1,.264,.65,.34,CORD,18)
        shaft((3.57,11.82,-49.4),1,.34,.59,BRASS,12)
        tube([(3.63,11.07,-49.5),(3.83,10.92,-50.86),(4.5,10.53,-51.67),
              (5.7,10.06,-51.68),(6.77,9.22,-51.3),(6.86,7.51,-50.95)],.136,CORD)
        for j in range(4):
            ring((3.6,9.68,-45.51),1,.19,.64+.25*j,.44+.25*j,CORD,26)
        for z in [-42.6,42.3]:
            x=7.58
            shaft((x,11.92,z),1,5.72,.19,ROSE,12)
            shaft((x,14.05,z),1,.33,.33,GOLD,10)
            rod((x,14.42,z),(x-.02,14.42,z-1.32),.159,TEAK)
            lantern(x,14.39,z-1.09,.94)
        # Brass bosses down the stern transom.
        for j in range(5):
            box((.77+j*1.32,10.84,55.56),(.87,1.64,.21),MOSS,.034)
            dot((.77+j*1.32,10.91,55.72),.26,GOLD)
    k.mirror=1
    tube([(0,7.49,-58.73),(0,13.44,-59.),(0,14.07,-58.84),(0,14.36,-58.)],.35,EBONY,10)
    for z,base,w,depth,height,bays in [(-27.8,9.41,7.79,9.3,6.76,4),
            (2.84,9.41,8.51,18.21,7.16,8),(30.89,9.41,7.51,8.48,6.23,4),
            (5.7,18.62,5.94,11.91,5.36,5)]:
        # Recessed window walls, shadowed verandas and cantilevered brackets.
        top=base+height
        box((0,base+height*.5,z),(w*2,height,depth*2),SANDAL,.138)
        for y,d,l,m in [(base+.27,.58,.69,ROSE),(base+1.23,.16,.77,BRASS),
                        (top-.99,.67,.91,MOSS),(top-.6,.22,1.17,VERM),(top-.11,.41,1.57,SANDAL)]:
            box((0,y,z),(w*2+l,d,depth*2+l),m,.031)
        dz=2*depth/bays
        for k.mirror in [-1,1]:
            for j in range(bays+1):
                p=z-depth+dz*j
                x=w+1.24
                shaft((x,base+.5*height,p),1,height,.231,VERM,12)
                for y in (base+.18,base+.45,top-1.04):
                    shaft((x,y,p),1,.16,.32,BRASS,12)
                for q,m in enumerate([MOSS,ROSE,TEAL]):
                    box((x+.32*q,top-.84+.31*q,p),(.91+q*.52,.27,1.08+q*.57),m,.037)
                if j<bays:
                    lattice(w+.04,base+height*.51,p+dz*.5,dz-.13,height*.609)
                if j%2==0:
                    lantern(w+2.06,top-.43,p,.83 if height>6. else .62)
            if height<6.:
                box((w+.61,base-.23,z),(3.24,.56,depth*2+1.74),TEAK)
                for j in range(14):
                    shaft((w+1.91,base+.62,z-depth+1.82*j),1,1.36,.105,VERM,8)
                for y in [.36,1.21]:
                    box((w+1.91,base+y,z),(.19,.18,depth*2),GOLD if y>1 else ROSE)
        k.mirror=1
        for d in [-1,1]:
            p=z+d*depth
            for x in [-w*.72,w*.72]:
                lattice(x,base+height*.51,p+.49 if d>0 else p-.06,w*.53,height*.61,True)
            # A circular carved screen at the end of the reception hall.
            r=height*.378
            cy=base+height*.488
            shaft((0,cy,p+d*.54),2,.28,r,PAPER,28)
            ring((0,cy,p+d*.7),2,.31,r+.28,r-.04,BRASS,32)
            for a in [-.72,-.47,.47,.72]:
                b=sqrt(1-a*a)*r
                rod((a*r,cy-b,p+d*.78),(a*r,cy+b,p+d*.78),.083,ROSE)
            for a in [-.4,.4]:
                rod((-r*.9,cy+a*r,p+d*.78),(r*.9,cy+a*r,p+d*.78),.085,TEAK)
        upper=height<6.
        roof(0,z,w+2.87,depth+(2.01 if upper else 1.75),top,2.28 if upper else 2.71,1.06)
    # Shaded passage between pavilions with doors open to the foredeck.
    for z in (-17.13,21.74):
        box((0,11.89,z),(9.21,5.14,3.33),SANDAL,.1)
        box((0,14.69,z),(11.14,.51,3.43),MOSS,.08)
    # Long sculling sweep resting in the stern fork, never a drive nacelle.
    rod((-3.34,11.55,52.24),(3.39,9.37,43.48),.19,TEAK)
    for d in [-1,1]:
        rod((d*4.8,10.88,51.),(d*4.8,13.84,51.),.32,SANDAL)
        rod((d*4.8,13.22,50.),(d*4.8,13.22,52.),.22,BRASS)
    for y,m in [(12.77,ROSE),(13.92,VERM)]: box((0,y,55.23),(13.1,.22,.28),m)
    for j in range(9): shaft(((j-4)*1.54,13.13,55.23),1,1.81,.123,VERM,8)

def nightbell():
    k.group="NightbellShell"
    # Steel plate frame, with a waist between locomotive and coach.
    skin([(-54.87,5.9,7.4,.28,7.71),(-49.,7.42,8.21,-.35,9.21),
          (-41.,7.58,9.47,-1.2,9.26),(1.,7.66,9.65,-1.42,9.48),
          (13.,7.65,9.51,-1.43,9.53),(15.,6.38,8.44,-1.23,9.53),
          (16.,6.76,8.66,-1.35,9.57),(20.8,7.6,9.62,-1.43,9.58),
          (39.,7.6,9.62,-1.43,9.58),(50.5,7.58,9.61,-1.42,9.53)],
          [IRON,DARK,DARK,DARK,PINE,BRASS,DARK])
    # Long boiler saddle, smokebox door, dogs and a brass escutcheon.
    loft([(-56.,0.,5.7,10.1,4.7,1.21),(-49.,0,7.3,17.58,7.6,1.91),
          (-43.,0,10.6,17.91,4.42,1.66),(-28.,0.,11.76,21.,4.85,1.83),
          (2.,0.,12.16,20.4,5.08,1.48)],PINE,.174)
    lathe((0,16.34,0),2,[(-52.66,5.12),(-52.18,6.58),(-50.4,7.28),(-44.,7.3),
          (-38.,6.93),(-30.,6.89),(-27.,6.96),(3.,6.97)],DARK,48)
    for j in range(7):
        z=-38.92+6.28*j
        shaft((0,16.34,z),2,6.02,7.05,PINE,44,.061)
        for t,m in [(-.32,BRASS),(.15,GOLD)]:
            ring((0,16.34,z-3.09+t),2,.28,7.29,6.9,m,48)
    for z,r in [(-51.,7.45),(-49.6,7.46),(-45.,7.54),(-42.,7.19)]:
        ring((0,16.34,z),2,.41,r,r-.47,BRASS if z!=-49.6 else IRON,48)
    for z,r,mat in [(-52.64,6.63,BRASS),(-52.92,6.13,DARK),(-53.21,5.82,IRON),
                    (-53.47,5.44,DARK),(-53.92,2.74,GOLD),(-54.11,2.43,ROSE)]:
        shaft((0,16.34,z),2,.6,r,mat,48,.105)
    ring((0,16.34,-53.81),2,.27,4.38,4.16,GOLD,48)
    for i in range(24):
        a=i*TAU/24
        x,y=cos(a),sin(a)
        shaft((x*5.8,16.34+y*5.8,-53.69),2,.45,.23,GOLD,8,.047)
        if i%2==0:
            rod((x*4.8,16.34+y*4.8,-53.82),(x*5.65,16.34+y*5.65,-53.65),.153,STEEL)
    # Enamel number plate. The raised numerals follow the round front casting.
    for pts in [[(-1.56,1.19),(-.63,1.19),(-.38,.86),(-.38,-.92),(-.61,-1.2),
                (-1.45,-1.2),(-1.71,-.91),(-1.71,.98),(-1.54,1.19)],
                [(1.63,1.19),(.4,1.19),(.4,.04),(1.45,.04),(1.69,-.29),
                 (1.69,-.89),(1.41,-1.2),(.37,-1.2)]]:
        tube([(-x,y+16.34,-54.54) for x,y in pts],.172,GLOW,8,(0,0,1))
    # Red buffer beam and the load-bearing V of the pilot.
    box((0,4.16,-55.59),(21.34,2.49,2.21),VERM,.179)
    box((0,5.42,-55.65),(21.67,.26,2.36),IRON,.07)
    for k.mirror in [-1,1]:
        for j in range(10):
            x=.51+j*.985
            rod((x,3.08,-55.69),(x,-.37,-59.15+.24*x),.196,IRON if j%3 else BRASS)
            shaft((x,4.24,-56.78),2,.16,.184,BRASS,8)
        rod((0,-.38,-59.14),(10.06,-.38,-56.66),.31,VERM,10)
        for z,l,r,m in [(-56.93,1.36,1.04,DARK),(-57.54,.74,.86,BRASS),(-58.,.54,1.43,IRON),
                        (-58.32,.16,1.24,DARK)]:
            shaft((6.8,4.33,z),2,l,r,m,24,.054)
        for z,r,m in [(-53.01,1.62,DARK),(-53.51,1.45,BRASS),(-53.97,1.16,GLOW)]:
            shaft((6.93,8.05,z),2,1.11,r,m,22,.089)
        box((6.93,6.41,-52.89),(1.48,2.09,2.1),IRON)
        # Boiler pipes are independent bends with packing glands and stays.
        for x,h,r,m in [(6.71,18.67,.217,GOLD),(7.18,16.18,.47,BRASS),(7.71,13.46,.261,STEEL)]:
            tube([(5.81,12.,-50.),(x,13.,-48.7),(x,h,-46.),(x,h,-2.),
                  (8.12,13.69,.95)],r,m,12)
            for j in range(7):
                shaft((x,h,-43.+6.36*j),2,.49,r+.155,DARK,10)
        # Drive frame. A continuous footboard covers the four quartered flywheels.
        loft([(-52.5,8.4,6.49,4.32,2.72,.66),(-45.,10.49,7.21,6.84,5.66,1.18),
              (-34.,11.85,6.33,4.84,8.67,1.04),(1.,12.,6.69,4.5,9.18,1.05),
              (6.,11.71,6.69,3.72,7.14,.95)],DARK,.106)
        for h,y,w,m in [(.62,9.81,7.12,VERM),(.51,10.39,7.47,DARK),(.14,10.73,7.66,IRON)]:
            box((12.35,y,-21.37),(w,h,47.11),m,.046)
        for x in (11.3,15.94):
            box((x,10.86,-21.37),(.28,.18,47.),GOLD)
        for n in range(42):
            box((14.13,10.84,-43.68+1.1*n),(3.48,.17,.86),DARK,.028)
            for x in (12.76,15.52): shaft((x,10.955,-43.69+1.1*n),1,.09,.123,BRASS,7)
        for z in (-33.,-23.,-13.,-3.):
            shaft((12.71,4.58,z),0,3.06,1.53,BRASS,24,.062)
            for a in [-1,1]:
                box((14.62,8.92,z+4.35*a),(1.51,1.33,.66),IRON,.064)
            rod((14.85,10.74,z-3.85),(14.85,11.79,z-3.85),.088,GOLD)
        rod((14.85,11.79,-42.5),(14.85,11.79,.8),.113,BRASS)
        for j in range(22):
            shaft((15.98,9.77,-42.3+j*1.99),0,.36,.134,GOLD,7)
        shaft((16.88,4.58,-43.06),2,7.42,1.03,STEEL,18,.066)
        shaft((16.88,4.58,-45.5),2,4.46,2.13,DARK,26,.123)
        for z in [-47.32,-45.9,-43.49]:
            ring((16.88,4.58,z),2,.37,2.23,1.99,BRASS,28)
        box((12.7,5.56,-44.15),(6.,5.1,4.27),PINE,.19)
        # Raised driver's cab under a curved roof, separate clerestory coach.
        for z in [4.22,9.09]:
            box((10.19,18.94,z),(.23,6.5,4.11),BRASS,.12)
            box((10.32,18.94,z),(.22,6.02,3.74),DARK,.12)
            box((10.44,18.94,z),(.16,5.56,3.3),PAPER,.11)
            for d in [-1,1]:
                box((10.6,18.94+1.16*d,z),(.16,.158,3.54),PINE)
        # Glazed coach panels with varnished lower panels.
        for j in range(7):
            z=18.61+4.54*j
            for x,w,h,m in [(9.58,3.94,6.47,GOLD),(9.74,3.58,5.98,SANDAL),(9.89,3.3,5.4,GLOW if j%3!=1 else NIGHT)]:
                box((x,14.66,z),(.247,h,w),m,.082)
            box((10.,15.66,z),(.136,.215,3.65),TEAK)
            box((10.,14.6,z),(.136,5.55,.18),TEAK)
            box((9.84,8.04,z),(.318,4.01,4.21),BRASS,.132)
            box((10.03,8.04,z),(.21,3.68,3.84),PINE,.11)
            box((10.17,8.04,z),(.21,2.97,3.21),TEAK,.11)
            for u in (-.91,0.,.91): box((10.35,8.04,z+u),(.12,2.64,.073),BRASS)
        for h in [5.76,10.68,18.73]:
            box((9.88,h,32.12),(.55,.28,32.91),GOLD,.065)
        # Coach bogies, leaf springs, spoked wheels and axle boxes.
        for z in [5.32,11.74,20.3,26.6,40.7,47.]:
            y=2.94
            x=10.82
            shaft((x-.54,y,z),0,3.46,.92,IRON,18,.082)
            ring((x,y,z),0,1.27,3.02,2.45,IRON,30)
            ring((x+.68,y,z),0,.21,3.,2.82,STEEL,30)
            ring((x+.56,y,z),0,.28,2.72,2.39,VERM,30)
            for j in range(10):
                a=j*TAU/10.
                rod((x+.33,y,z),(x+.33,y+2.57*cos(a),z+2.57*sin(a)),.143,VERM)
            shaft((x+1.14,y,z),0,.37,.65,BRASS,12,.078)
            for j in range(3):
                tube([(x+1.24,5.13+.21*j+.52*t*t,z+2.62*t) for t in [-1,-.5,0,.5,1]],.162,IRON)
        for z in [8.49,23.48,43.8]:
            box((11.32,6.53,z),(2.51,.74,12.23),DARK,.15)
            box((11.95,6.81,z),(1.42,.24,12.26),VERM,.042)
        box((10.17,12.72,12.74),(.32,6.44,1.39),DARK)
        for j in range(6): shaft((10.63,7.86+j*1.06,13.),2,2.42,.125,GOLD,9)
        for j in range(4):
            box((9.86,12.34,-9.-j*6.74),(3.95,1.42,5.99),PINE,.19)
            for n in range(6):
                box((11.86,12.34,-6.81-j*6.74-n*.83),(.21,.86,.29),BRASS)
    k.mirror=1
    box((0,17.39,7.57),(20.39,11.86,13.21),PINE,.29)
    box((0,10.99,7.68),(20.,3.2,13.),IRON,.13)
    box((0,14.03,15.2),(16.,9.,2.41),DARK,.13)
    for j in range(5):
        box((0,14.03,14.33+j*.42),(16.8,9.71,.25),IRON,.06)
    box((0,13.74,32.44),(19.06,10.38,32.66),SANDAL,.21)
    for z,r,h,d in [(7.49,11.21,22.91,7.68),(32.94,10.61,18.63,17.12)]:
        box((0,h,z),(2*r,.65,2*d),BRASS,.104)
        roofline=[(r*cos(i*pi/22),h+.29+2.36*sin(i*pi/22)) for i in range(23)]
        longitudinal(roofline,z-d,z+d,DARK,.084)
        for j in range(int(d/2.)+1):
            tube([(x,y,z-d+.37+j*3.92) for x,y in roofline],.115,IRON,6,(0,0,1))
    for d in [-1,1]:
        for z in [.84,14.22]:
            box((d*5.12,19.17,z),(5.84,5.61,.31),GOLD,.12)
            box((d*5.12,19.17,z-.22),(5.38,5.08,.34),PAPER,.12)
        box((d*5.78,21.12,33.),(.31,2.13,27.6),TEAK)
        for j in range(12):
            box((d*5.97,21.25,20.66+j*2.22),(.16,1.21,1.66),PAPER)
        shaft((d*6.71,7.08,51.58),2,2.88,.93,DARK,20,.07)
        shaft((d*6.71,7.08,53.05),2,.57,1.62,IRON,20,.13)
        for h in [7.9,9.89]:
            box((d*6.57,h,50.53),(5.83,.172,.22),BRASS)
        for j in range(6): shaft((d*(4.01+j),8.85,50.49),1,2.31,.098,TEAK,8)
        shaft((d*8.53,11.,50.87),2,.66,.61,FIRE,14)
    box((0,22.26,33.),(12.35,.59,28.53),PINE,.16)
    box((0,5.11,50.68),(20.,1.66,1.95),VERM,.13)
    for i in range(5):
        x=(i-2)*3.44
        box((x,14.46,48.88),(3.02,6.27,.53),BRASS,.12)
        box((x,14.46,49.23),(2.55,5.82,.24),PAPER,.083)
        box((x,15.7,49.43),(2.7,.16,.16),TEAK)
    # One fixed stovepipe with a broad spark arrestor, steam dome and bell.
    for z in [-28.4,-14.6]:
        lathe((0,22.,z),1,[(-1.3,3.4),(.81,3.45),(1.16,2.56),(2.85,2.53),
              (3.74,2.11),(4.25,.78),(4.32,.22)],BRASS,36)
        ring((0,24.29,z),1,.36,2.67,2.5,GOLD)
    z=-44.31
    lathe((0,20.02,z),1,[(.16,3.9),(2.91,3.63),(3.51,2.38),(4.98,2.31),
          (6.89,4.23),(7.26,4.18),(7.34,3.46)],DARK,36)
    ring((0,27.29,z),1,.48,4.23,3.49,GOLD,36)
    ring((0,23.56,z),1,.35,2.62,2.36,BRASS)
    for j in range(6):
        shaft((0,27.49,z-2.46+.93*j),0,4.77,.096,IRON,7)
    tube([(-1.7,22.5,-36.),(-1.61,25.74,-36.),(0.,26.74,-36.),
          (1.61,25.74,-36.),(1.7,22.5,-36.)],.172,GOLD)
    lathe((0,24.,-36.),1,[(-.68,1.31),(.13,.91),(1.34,.65),(2.61,.13)],GOLD,16)
    k.group="NightbellWheel"
    # Keep the space between the spokes open. The balance weight sits
    # opposite the crank pin. X points outboard on the right bank.
    for x,l,a,b,m in [(.0,1.4,4.72,3.68,IRON),(.36,1.22,4.23,3.55,VERM),
                      (.77,.24,4.65,4.31,STEEL),(.91,.18,4.23,4.08,GOLD)]:
        ring((x,0,0),0,l,a,b,m,40)
    shaft((.18,0,0),0,2.41,1.39,VERM,30,.092)
    shaft((1.42,0,0),0,.37,.97,BRASS,28,.05)
    shaft((1.66,0,0),0,.26,.71,DARK,10,.04)
    for j in range(14):
        t=TAU*j/14
        pts=[(r*sin(t+u),r*cos(t+u)) for u,r in [(-.18,.88),(-.069,3.69),(.069,3.69),(.18,.88)]]
        side(pts,-.58,.76,VERM,.051)
        shaft((.93,3.84*cos(t),3.84*sin(t)),0,.19,.127,GOLD,8)
    for j in range(7):
        t=pi+(j-3)*.275
        rod((.65,2.96*cos(t),2.96*sin(t)),(.67,3.53*cos(t),3.53*sin(t)),.47,DARK,8)
    shaft((1.11,2.57,0),0,2.5,.64,BRASS,22,.061)
    k.group="NightbellLink"
    side([(0,-.42),(30.,-.42),(30.,.42),(0,.42)],1.96,2.47,STEEL,.056)
    box((2.45,0,15.),(.08,.28,29.6),VERM)
    for j in range(4):
        shaft((2.29,0,j*10.),0,.9,.98,BRASS,20,.042)
        shaft((2.79,0,j*10.),0,.27,.62,IRON,16,.054)
        shaft((3.,0,j*10.),0,.27,.36,GOLD,6)
    k.group="NightbellPiston"
    shaft((2.74,0,-4.65),2,9.3,.416,STEEL,16,.059)
    shaft((2.74,0,-8.9),2,2.61,.662,BRASS,16,.044)
    ring((2.86,0,0),0,.58,1.24,.66,IRON,22)

def shell(frames,m,trim=None,flutes=0):
    # Smooth asymmetric lenticular plates. Porcelain cap, overhung rim
    # and a different, darker ventral surface follow one control curve.
    path=[]
    for j in range(len(frames)-1):
        spline=[frames[max(0,min(len(frames)-1,t))] for t in (j-1,j,j+1,j+2)]
        for n in range(5):
            u=n/5.
            path.append([.5*((2*b)+(c-a)*u+(2*a-5*b+4*c-d)*u*u+(-a+3*b-3*c+d)*u*u*u) for a,b,c,d in zip(*spline)])
    path.append(frames[-1])
    def point(row,u):
        z,x,y,w,h,roll=row
        return (x+w*cos(u),y+h*sin(u)+roll*cos(u),z)
    solid([[point(row,TAU*i/24) for i in range(24)] for row in path],[m]*12+[INK]*12,0.)
    if trim:
        for a in [0,pi]: tube([point(row,a) for row in path],.16,trim,7)
    if flutes:
        for j in range(flutes):
            a=(j+1)*pi/(flutes+1)
            tube([point(row,a+.049*sin(t*.49)) for t,row in enumerate(path[2:-2])],
                 .123 if j%2==0 else .094,GOLD if j%2==0 else OPAL,6)


def nacre():
    k.group="NacreShell"
    # A fixed promenade around an opaline planetarium. Each successive
    # balcony has the scalloped plan of the rain canopies over Nacre Plaza.
    path=[(-54.9,.55,1.05,4.24,8.84),(-51.,4.02,7.81,1.9,9.27),
          (-44.,5.98,10.32,-.6,9.74),(-39.,6.68,10.94,-1.55,9.64),
          (-29.,7.92,12.16,-2.21,9.57),(-17.,9.91,17.4,-2.43,9.63),
          (-4.,11.67,21.36,-2.61,9.72),(9.,12.91,22.36,-2.62,9.76),
          (20.8,11.17,20.37,-2.49,9.74),(30.,10.19,17.43,-2.18,9.57),
          (39.,8.34,12.91,-1.7,9.44),(48.,5.83,9.19,.27,9.29),
          (53.,2.42,5.38,2.17,8.61),(55.1,.71,1.,4.09,8.37)]
    skin(path,[NIGHT,LILAC,OPAL,NIGHT,INK,CHAMPAGNE,PORCELAIN])
    for k.mirror in [-1,1]:
        for v,r,m in [(0.,.28,OPAL),(-.45,.122,CHAMPAGNE),(-2.98,.14,PINK),(-3.4,.48,LILAC)]:
            tube([(w,h+v,z) for z,b,w,y,h in path],r,m,9)
        for start,end in zip(path[1:-2],path[2:-1]):
            n=max(2,int((end[0]-start[0])/1.62))
            for i in range(n):
                z,b,w,y,h=[a+(c-a)*(i/n) for a,c in zip(start,end)]
                rod((w-.13,h-2.94,z-.37),(w+.016,h-.44,z),.117,CHAMPAGNE)
        tube([(1.,8.5,-54.92),(5.7,10.06,-51.),(8.14,11.65,-41.),
              (8.91,12.84,-31.),(12.46,14.41,-19.),(18.41,13.57,-12.)],.45,OPAL,10)
    k.mirror=1
    # A long teardrop of smoked glass runs into the viewing drum.
    shell([(-54.96,0.,8.48,.46,.37,0.),(-51.,0.,9.76,6.04,.69,0.),
           (-42.,0.,10.74,8.24,1.52,0.),(-32.,0.,11.26,9.27,2.,0.),
           (-14.,0.,12.02,13.7,2.57,0.),(12.,0.,12.21,16.04,2.76,0.),
           (36.,0.,10.97,10.77,2.01,0.),(51.,0.,9.6,6.26,1.15,0.),
           (55.16,0.,8.38,.46,.22,0.)],NIGHT,CHAMPAGNE,7)
    # Tapered sweep of the gallery. Closed, no moving segments or hinges.
    def station(a,h,scale,flute=0.):
        size=scale*(1+flute*cos(12*a))
        return (30.4*size*sin(a),h,3.86-40.76*size*cos(a))
    def trace(h,scale,depth,m,flute=0.):
        tube([station(i*TAU/192,h,scale,flute) for i in range(193)],depth,m,7)
    for h1,h2,s1,s2,m in [(8.39,10.05,.54,.87,OPAL),(9.83,13.52,.88,.86,NIGHT),
                            (13.52,14.04,.86,.43,LILAC)]:
        solid([[station(i*TAU/144,h,s) for i in range(144)] for h,s in [(h1,s1),(h2,s2)]],m,.04)
    for j in range(72):
        a=j*TAU/72
        rod(station(a,9.91,.888),station(a+.022,13.86,.872),.127,CHAMPAGNE)
        if j%3!=2:
            rod(station(a+.02,10.52,.887),station(a+.072,10.52,.887),.074,PAPER)
    trace(10.01,.89,.36,CHAMPAGNE)
    trace(9.53,.869,.115,PINK)
    trace(13.22,.877,.14,PORCELAIN)
    # Broad ridges fan away from the oculus like the ribs of a shell.
    def canopy(a,t):
        flute=.5+.5*cos(12*a)
        return station(a,17.55-3.91*t**.67+(1.21*t+.54*t**5)*flute,
                       .34+.636*t,.019*t)
    for j in range(12):
        def panel(u,t): return canopy((j+u-.5)*TAU/12,t)
        rows=[]
        for b in range(15):
            t=b/14.
            upper=[panel(i/14.,t) for i in range(15)]
            rows.append(upper+[(x,y-.85,z) for x,y,z in reversed(upper)])
        solid(rows,[OPAL if j%3!=1 else PORCELAIN]*14+[LILAC]*16,.0)
        for u,m,r in [(0.,CHAMPAGNE,.17),(.21,LILAC,.112),(.5,CHAMPAGNE,.123),(.79,LILAC,.112)]:
            tube([panel(u,b/14.) for b in range(15)],r,m,7)
        tube([panel(i/20.,1.) for i in range(21)],.207,CHAMPAGNE,9)
        tube([(x,y-.59,z) for x,y,z in [panel(i/20.,1.) for i in range(21)]],.152,PINK,7)
    for r,h,d,m in [(13.9,17.69,.63,INK),(12.98,18.17,.33,CHAMPAGNE),
                     (12.17,18.43,.3,PORCELAIN),(10.2,18.79,.72,NIGHT)]:
        shaft((0,h,3.86),1,d,r,m,80)
    for i in range(48):
        a=i*TAU/48.
        rod((11.9*sin(a),18.57,3.86-11.9*cos(a)),(11.2*sin(a),18.57,3.86-11.2*cos(a)),
            .104,AMBER if i%4==0 else BRASS)
    # Glass planetarium and fixed, inclined brass ecliptics.
    lathe((0,18.8,3.86),1,[(7.85*sin(i*pi/34),9.78*cos(i*pi/34)) for i in range(17)],SEA,48)
    for j in range(12):
        a=j*pi/6
        tube([(9.86*sin(a)*cos(i*pi/32),18.82+7.88*sin(i*pi/32),3.86+9.86*cos(a)*cos(i*pi/32))
              for i in range(17)],.092,CHAMPAGNE)
    for r,g in [(14.4,.43),(16.,-.39)]:
        def orbit(t): return (r*cos(t),20.2+g*r*sin(t),3.86+r*sin(t))
        tube([orbit(i*TAU/80) for i in range(81)],.17,GOLD,9)
        for j in range(3):
            x,y,z=orbit(.39+j*1.09 if g>0 else 3.48+j*1.16)
            dot((x,y,z),.7 if j!=1 else .88,[PORCELAIN,PAPER,LILAC][j])
    dot((0,26.71,3.86),.42,OPAL)

if __name__=="__main__":
    selected = sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
    for name,author in [("Zhaoshui",zhaoshui),("Nightbell",nightbell),("Nacre",nacre)]:
        if selected and name not in selected: continue
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.object.delete()
        k.TARGET=k.TARGET.with_name(name.lower()+".glb")
        k.groups.clear()
        k.mirror=1
        author()
        k.build()
