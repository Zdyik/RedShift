"""Build the Chapter 1 Kestrel hard surface kit. Coordinates are in ship metres.

blender --background --factory-startup --python-exit-code 1 --python art/kestrel_frame.py
godot --headless --path game --import
Each object is a draw group or a rigid moving part. Keep the mounting faces at
their local origins. Materials are resolved by the vessel at import time.
"""
from collections import defaultdict
from math import cos, sin, pi
from pathlib import Path

import bpy
import bmesh

TARGET = Path(__file__).resolve().parents[1] / 'game/assets/models/kestrel_frame.glb'
bpy.ops.wm.read_factory_settings(use_empty=True)
MATS = {}


def material(name, rgb, metallic=.3, rough=.38):
    m = bpy.data.materials.new('R7_' + name)
    m.diffuse_color = (*rgb, 1)
    m.metallic = metallic
    m.roughness = rough
    MATS[m] = len(MATS)
    return m


PEARL = material('Pearl', (.78, .81, .85))
TITANIUM = material('Titanium', (.49, .46, .43), .94)
BLACK = material('Graphite', (.045, .055, .073))
CARBON = material('Indigo', (.083, .096, .125))
GLASS = material('Window', (.013, .032, .052), .54, .15)
CABIN = material('Accommodation', (.86, .47, .14))
COPPER = material('Strike', (.55, .235, .052), .84)
LIGHT = material('AmberStrip', (1., .53, .12))
COIL = material('Flux', (.31, .87, 1.))
# Keep a separate enamel slot for the badge. Its projection is confined to
# the two broad cheeks and will never wrap around the brow or the cockpit.
BADGE = material('Livery', (.78, .81, .85))
groups = defaultdict(lambda: defaultdict(lambda: [[], [], []]))


def solid(rows, mat, radius, caps=True, omit=None):
    """Join the ordered rings of a part. Defer bevels and normals to the batch."""
    vertices, faces, slots = groups[group][radius]
    base, count = len(vertices), len(rows[0])
    for i, row in enumerate(rows):
        assert len(row) == count
        vertices.extend((mirror*x, -z, y) for x, y, z in row)
        if i == 0:
            continue
        for k in range(count):
            if omit and omit(i,k):
                continue
            j = (k+1) % count
            p = base + (i-1)*count
            faces.append((p+k, p+j, p+j+count, p+k+count))
            slots.append(MATS[mat[k % count] if isinstance(mat, list) else mat])
    if caps:
        cap = mat[0] if isinstance(mat, list) else mat
        faces.extend((tuple(range(base, base+count)), tuple(range(len(vertices)-count, len(vertices)))))
        slots.extend([MATS[cap]]*2)


def box(c, size, mat, r=.024):
    x, y, z = c
    a, b, h = (s/2 for s in size)
    solid([[(x-a,y-b,t), (x+a,y-b,t), (x+a,y+b,t), (x-a,y+b,t)]
           for t in (z-h, z+h)], mat, min(r, a*.52, b*.52, h*.52))


def cut(a, b, w, h, chamfer):
    # An eight-sided aperture with straight runs between the mitres.
    x, y, s = w*.5, h*.5, chamfer
    return [(a+u,b+v) for u,v in ((-x+s,-y),(x-s,-y),(x,-y+s),(x,y-s),
                                   (x-s,y),(-x+s,y),(-x,y-s),(-x,-y+s))]


def side(poly, x0, x1, mat, r=.04):
    # A cheek plate, drawn in the longitudinal/vertical plane.
    solid([[(x,y,z) for z,y in poly] for x in (x0,x1)], mat, r)


def crown(poly, y0, y1, mat, r=.04):
    solid([[(x,y,z) for x,z in poly] for y in (y0,y1)], mat, r)


def longitudinal(shape, start, end, mat, r=.04):
    solid([[(x,y,z) for x,y in shape] for z in (start,end)], mat, r)


def shaft(c, axis, length, radius, mat, n=12, r=0.):
    rows=[]
    for offset in [-.5*length,.5*length]:
        ring=[]
        for i in range(n):
            v=list(c)
            v[axis]+=offset
            v[(axis+1)%3]+=radius*cos(2*pi*i/n)
            v[(axis+2)%3]+=radius*sin(2*pi*i/n)
            ring.append(v)
        rows.append(ring)
    solid(rows,mat,r)


def build(uv_layout=None):
    for name, batches in groups.items():
        dest = bpy.data.meshes.new(name)
        for m in MATS:
            dest.materials.append(m)
        total=bmesh.new()
        for width, (points, faces, ids) in batches.items():
            src=bpy.data.meshes.new('_parts')
            src.from_pydata(points, [], faces)
            src.polygons.foreach_set('material_index', ids)
            bm=bmesh.new()
            bm.from_mesh(src)
            bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces))
            if width:
                bmesh.ops.bevel(bm,geom=list(bm.edges),offset=width,segments=3 if width>.06 else 2,
                                affect='EDGES',profile=.54,clamp_overlap=False)
            bm.normal_update()
            bm.to_mesh(src)
            total.from_mesh(src)
            bm.free()
            bpy.data.meshes.remove(src)
        total.normal_update()
        # UV0 maintains a consistent metre scale. Project along the dominant
        # face axis, including mitred returns and the inside of each recess.
        uv=total.loops.layers.uv.new('Metres')
        for f in total.faces:
            a=max(range(3),key=lambda k:abs(f.normal[k]))
            f.smooth=True
            for loop in f.loops:
                v=loop.vert.co
                loop[uv].uv=(v[(a+1)%3]*.25,v[(a+2)%3]*.25)
        if uv_layout:
            uv_layout(name, total, uv)
        for edge in total.edges:
            edge.smooth=edge.calc_face_angle(0.) < .93
        total.to_mesh(dest)
        total.free()
        dest.update()
        obj=bpy.data.objects.new(name,dest)
        bpy.context.collection.objects.link(obj)
        mod=obj.modifiers.new("Weighted edges","WEIGHTED_NORMAL")
        mod.keep_sharp=True
        mod.weight=70
        print(name,len(dest.vertices),'vertices')
    bpy.ops.export_scene.gltf(filepath=str(TARGET),export_format='GLB',export_apply=True,
                              export_yup=True,export_tangents=False,export_cameras=False,
                              export_lights=False,export_animations=False,export_materials='EXPORT')


# The lower keel is open in the middle from the cargo hatch aft. Never run
# the cosmetic shell through the ramp, landing struts or ventral lift ducts.
group='Citadel'
mirror=1
# z, half-breadth, lower deck, chin, brow, roof
frames=[
    (-57.84, 2.14, .92, 3.14, 3.86, 4.26),
    (-53.06, 4.56, .32, 3.36, 3.92, 4.36),
    (-51., 5.19, .16, 3.46, 4.02, 4.51),
    (-44.6, 6.83, -.36, 3.62, 6.66, 7.29),
    (-42.4, 7.22, -.48, 3.67, 7.75, 8.63),
    (-32.0, 9.31, -1.04, 3.86, 8.26, 10.75),
    (-23., 10.23, -1.38, 3.92, 8.24, 11.68),
    (-18.4,10.55,-1.38,3.92,8.24,11.76),
    (2.2, 10.55,-1.38,3.92,8.24,11.76),
    (14., 10.28,-1.38,3.92,8.24,11.65),
    (21.46, 10.,-1.38,3.78,8.24,11.47)]
# A solid dark pressure liner carries the recessed glass and the lower sill.
def section(z,w,b,k,h,t):
    # Tuck the liner under the glass while keeping its outside faces
    # beyond the flight deck. Only the original vessel has an inner lining.
    shoulder=.82 if z<=-23. else .94
    half=[(w*.64,b),(w*.86,b+.42),(w,k-.63),(w,k),(w*shoulder,h),(w*.64,t-.12),(w*.41,t)]
    return [(x,y,z) for x,y in half]+[(-x,y,z) for x,y in half[::-1]]

# One uninterrupted liner, with no transverse end caps inside the hold.
# Omit the belly across the entire ramp travel. The original Keel has
# the machined opening and takes over on both sides of the hatch.
frames.extend([(30.,9.55,-.52,3.64,8.,11.43),(35.,8.71,-.08,3.34,7.7,11.34),
               (45.4,5.1,1.64,3.32,7.1,10.75)])
solid([section(*f) for f in frames],BLACK,.061,omit=lambda i,k: k==13 and frames[i-1][0]>=21.46)

# Reinforced stem and keel. Recessed sensor lens and two thin sill rails.
solid([[(x,y,z) for x,y in cut(0,cy,w,h,b)] for z,cy,w,h,b in [
    (-57.94,2.91,4.62,2.32,.49),(-53.1,3.0,9.8,3.18,.69),(-44.6,3.29,14.49,3.1,.69),
    (-40.92,2.74,15.81,1.81,.55),(-31.9,2.64,19.35,1.52,.44),(-23.14,2.58,20.98,1.61,.48)]],PEARL,.104)
longitudinal(cut(0,2.84,3.71,1.29,.29),-57.998,-57.69,BLACK,.044)
longitudinal(cut(0,2.84,2.56,.74,.18),-58.03,-57.89,GLASS,.025)
for s in (-1,1):
    box((s*1.55,2.89,-58.04),(.185,.38,.17),TITANIUM)
# Smoked wraparound bridge glazing, below the projecting brow.
glass_frames=[(-51.0,5.34,4.28,4.67),(-43.6,7.34,4.53,8.13),
              (-32.2,9.49,4.32,8.47),(-23.08,10.47,4.08,8.58),(-19.8,10.79,4.01,8.56)]
def screen(z,x,y,t):
    return [(a,b,z) for a,b in [(-x,y),(x,y),(.896*x,t),(-.896*x,t)]]
solid([screen(*p) for p in glass_frames[:2]],GLASS,.048)
# The pilot's console is at y=4 beneath this belt. The returns are two
# separate rails, never a single slab running through the crew's heads.
def glazing(z,x,y,t):
    return [(x,y,z),(x*.896,t,z),(x*.896-.16,t,z),(x-.16,y,z)]
for mirror in (-1,1):
    solid([glazing(*p) for p in glass_frames[1:]],GLASS,.034)
mirror=1
# Bridge crown on a separate flange. The longest facets do not cross a window.
def roof(z,w,y,h):
    return [(x,t,z) for x,t in [(-w,y),(w,y),(w*.99,y+.33),(w*.67,h-.125),
                                   (w*.41,h),(-w*.41,h),(-w*.67,h-.125),(-w*.99,y+.33)]]
solid([roof(*f) for f in [(-47.7,4.08,6.31,7.04),(-43.4,7.46,8.06,9.17),
                          (-32.,9.15,8.37,11.37),(-23.,10.,8.41,12.12),
                          (-12.,10.48,8.5,12.52),(6.,10.06,8.6,12.53),
                          (14.,9.98,8.7,12.34),(33.,9.,8.6,11.93)]],PEARL,.078)
# Dorsal reinforcement follows the bridge roof, with a graphite step at its aft end.
for z0,z1,wa,wb,ya,yb in [(-43.55,-32.2,2.08,3.38,9.19,11.4),(-31.95,-22.84,3.36,4.07,11.4,12.2),
                          (-22.69,-9.85,4.08,4.16,12.21,12.69),(-9.68,4.67,4.17,3.36,12.7,12.77),
                          (4.84,14.24,3.35,2.54,12.77,12.6)]:
    solid([[(k*w,h+v,z) for k,v in [(-1,-.39),(1,-.39),(.94,.03),(.82,.23),
                                    (-.82,.23),(-.94,.03)]] for z,w,h in ((z0,wa,ya),(z1,wb,yb))], PEARL,.045)

# The bridge's visible pillars follow the rake of the screen, including the
# change of slope at the back of the windscreen.
for z,w,y,h in glass_frames[1:-1]:
    for mirror in (1,-1):
        solid([glazing(z+t,w+.115+t*.175,y-.075,h+.055) for t in (-.23,.23)],BLACK,.028)
        solid([glazing(z+t,w+.153+t*.175,y-.05,h+.05) for t in (-.052,.052)],TITANIUM,.016)

for mirror in (1,-1):
    sill=[(-51,5.41,4.42),(-43.6,7.44,4.64),(-32.2,9.68,4.46),(-23.08,10.64,4.24)]
    for v,t,m in [(.0,.197,PEARL),(-.235,.085,BLACK)]:
        solid([[(w+u,y+v+b,z) for u,b in ((-1.25,-t),(.0,-t),(.035,t*.4),(-.19,t),(-1.25,t))]
               for z,w,y in sill],m,.033)
    # Dark underside with an angled return to the flight deck and a recessed rub strip.
    solid([[(w+u,y+b,z) for u,b in [(-1.9,-1.76),(-.69,-1.44),(.09,-.31),(.0,.19),(-1.65,.19)]]
           for z,w,y in [(-56.9,2.76,1.88),(-53.,4.86,1.77),(-44.6,7.16,1.69),
                         (-32.,9.66,2.19),(-22.9,10.51,2.57)]],CARBON,.056)
    solid([[(w+u,y+b,z) for u,b in ((-.8,-.06),(.0,-.06),(.0,.06),(-.8,.06))]
           for z,w,y in [(-56.88,2.88,2.12),(-53.,5.00,1.98),(-44.6,7.36,1.99),
                         (-32.,9.77,2.37),(-23.,10.59,2.65)]],TITANIUM,.024)
    # The aft drop of the bridge frame covers the end of the glass.
    side([(-25.5,4.12),(-21.1,8.57),(-17.68,8.78),(-17.68,3.52),(-24.75,3.46)],9.18,10.82,CARBON)
    side([(-24.91,4.2),(-20.4,8.67),(-19.92,8.67),(-24.32,4.2)],10.68,10.9,TITANIUM)
    side([(-23.52,3.59),(-18.92,8.46),(2.2,8.46),(6.73,5.78),(4.,3.48)],9.33,10.86,BLACK,.061)
    # Four recessed crew windows with a thermally isolated gasket.
    for z in [-16.9,-12.56,-8.22,-3.88]:
        for x,w,h,mat in [(10.94,3.44,1.99,CARBON),(11.,3.15,1.78,TITANIUM),
                          (11.064,3.02,1.64,BLACK),(11.105,2.69,1.32,CABIN)]:
            side(cut(z,5.96,w,h,h*.19),x-.135,x,mat,.032)
    # Overhanging cheek. A recessed nameplate, bevelled returns and wing saddle.
    cheek=[(-27.5,8.85),(-23.03,7.69),(-.86,7.69),(2.55,9.46),(8.92,9.46),
           (7.13,11.08),(1.33,11.97),(-18.8,11.99),(-24.2,10.37)]
    side(cheek,7.07,11.46,BADGE,.124)
    side([(-26.9,8.85),(-23.,7.51),(-.65,7.51),(2.69,9.32),(8.48,9.32),(8.48,10.),(-22.97,9.37)],
         8.23,11.36,TITANIUM,.042)
    # Shoulder service register, two fasteners and fore/aft clearance around the hatch.
    for z,y in [(.16,10.47),(-22.53,9.25)]:
        for w,h,x,mat in [(1.54,.85,11.492,CARBON),(1.44,.75,11.528,PEARL)]:
            side(cut(z,y,w,h,.153),11.31,x,mat,.023)
        for u in (-.49,.49):
            shaft((11.534,y,z+u),0,.034,.066,BLACK,6)
    side([(-28.,3.59),(-16.89,3.85),(2.1,3.85),(4.44,1.38),(-21.75,1.37)],9.26,11.16,CARBON,.092)
    side([(-22.9,1.35),(-20.7,.14),(5.72,.14),(6.83,1.39)],8.72,10.76,BLACK,.057)
    side([(-20.34,.22),(-17.88,-.63),(5.43,-.63),(6.01,.22)],8.13,10.17,TITANIUM,.045)
    for z in (-17.,-12.55,-8.1,-3.65,.8):
        side(cut(z,.70,3.94,.61,.12),10.72,10.82,CARBON,.033)
        for u in (-1.62,1.62):
            shaft((10.85,.7,z+u),0,.08,.086,TITANIUM,6)
    # Short inspection lights under the sill in two banks.
    for z in (-14.,-4.1):
        side(cut(z,-.126,3.3,.44,.09),10.04,10.31,BLACK)
        box((10.324,-.13,z),(.06,.11,2.59),LIGHT,.018)


# Two-piece bonnet over the nose radar and graphite maintenance hatch.
solid([[(w*a,h+b,z) for a,b in [(-1.,-.61),(1.,-.61),(.83,-.114),
                                  (.61,.0),(-.61,.0),(-.83,-.114)]]
       for z,h,w in [(-57.87,4.32,2.296),(-53.11,5.18,4.85),(-50.02,5.21,5.38)]],PEARL,.057)
for mirror in (1,-1):
    for z0,z1,y0,y1,w in [(-56.31,-53.49,4.59,5.10,.72),(-53.34,-50.68,5.15,5.19,.99)]:
        solid([[(x,y+dy,z) for x,dy in [(w,-.11),(w+.125,-.11),(w+.125,.06),(w,.06)]]
               for z,y in [(z0,y0),(z1,y1)]],TITANIUM,.014)
    # Tapered hatch below the first passenger bay. A titanium drain and
    # exposed earthing strap are recessed between the two bands of armour.
    side([(-18.04,1.52),(-2.57,1.52),(-1.22,3.71),(-16.42,3.71)],11.,11.235,BLACK,.049)
    side([(-17.84,1.61),(-2.64,1.61),(-1.4,3.59),(-16.37,3.59)],11.09,11.29,CARBON,.04)
    for z in (-15.9,-4.11):
        side(cut(z,2.65,1.29,.49,.089),11.2,11.34,BLACK,.021)
        box((11.36,2.57,z),(.11,.078,.87),TITANIUM,.016)
    # Longitudinal reinforcement at the break to the shoulder. Each section
    # stands proud of the roof, leaving the dark gap at the intake mouth.
    for z0,z1,w0,w1,h0,h1 in [(-24.6,-15.9,5.83,6.81,11.92,12.38),
                              (-15.69,-2.6,6.81,7.,12.38,12.59),
                              (-2.37,6.48,7.,7.15,12.59,12.75),
                              (6.82,13.28,7.18,7.03,12.75,12.43)]:
        solid([[(w+u,h+v,z) for u,v in [(-1.83,-1.21),(2.13,-1.71),(1.86,-.84),(.62,.02),
                                           (-1.3,.02),(-1.86,-.32)]]
               for w,z,h in [(w0,z0,h0),(w1,z1,h1)]],PEARL,.071)
    # Low profile service plates keep the pressure spine legible in chase.
    for z0,z1 in [(-10.51,-.48),(.01,7.41)]:
        crown(cut(2.27,(z1+z0)/2,1.89,z1-z0,.44),12.56,13.016,CARBON,.048)
        crown(cut(2.27,(z1+z0)/2,1.75,z1-z0-.15,.35),12.72,13.059,PEARL,.043)
    for k in range(8):
        box((2.19,13.065,-8.44+.56*k),(1.05,.102,.209),BLACK,.022)

# Vector drive. Local +Z is aft. Only one nacelle is exported: the second
# carriage shares its buffers, including the moving hydraulic stages.
def loft(frames, mat, bevel=.062):
    """Offset octagonal sections, ordered from nose to tail."""
    solid([[(x,y,z) for x,y in cut(cx,cy,w,h,c)] for z,cx,cy,w,h,c in frames],mat,bevel)


def ring(c, axis, length, outer, inner, mat, n=32, chamfer=.036):
    # Annular end faces: a closed cylinder would cap the nozzle bore.
    x,y,z=c
    d=length/2
    b=min(chamfer,d*.55,(outer-inner)*.37)
    section=[(-d,inner+b),(-d,outer-b),(-d+b,outer),(d-b,outer),
             (d,outer-b),(d,inner+b),(d-b,inner),(-d+b,inner)]
    def point(u,r,a):
        v=[x,y,z]
        v[axis]+=u
        v[(axis+1)%3]+=cos(a)*r
        v[(axis+2)%3]+=sin(a)*r
        return v
    solid([[point(u,r,i*2*pi/n) for u,r in section] for i in range(n+1)],mat,0.,caps=False)


def disk_pack(c,axis,layers,n=28):
    for offset,length,radius,mat in layers:
        pt=list(c)
        pt[axis]+=offset
        shaft(pt,axis,length,radius,mat,n,.028)


# Above the full-width stair and cargo compartments the white spine falls
# away in three steps. The keel ends in one high, short pair of nozzles.
group='Backbone'
mirror=1
loft([(32.81,0,5.56,18.48,12.83,3.65),(38.9,0,5.9,16.68,11.69,3.11),
      (46.32,0,6.3,13.94,9.84,2.46),(48.05,0,6.58,13.35,8.82,2.18)],BLACK,.107)
loft([(5.,0,11.98,7.2,1.04,.34),(14.3,0,12.54,9.8,2.57,.87),
      (27.,0,12.5,9.21,3.38,1.06),(39.,0,11.51,6.43,1.69,.69),
      (45.4,0,10.24,3.91,1.36,.58),(49.52,0,9.85,2.42,.57,.22)],CARBON)
loft([(6.,0,12.66,5.9,.62,.2),(15.4,0,13.63,5.76,1.17,.46),
      (20.8,0,13.81,5.45,1.28,.42)],PEARL)
for z,h in [(21.35,14.18),(27.9,14.12),(34.3,13.18)]:
    for i in range(7):
        y=h-i*(.013 if z<26 else .106)
        box((0,y,z+.68*i),(3.36,.19,.32),TITANIUM if i==0 else BLACK,.043)
for mirror in (-1,1):
    # The underside follows the outline of the machined ramp aperture.
    side([(19.8,.52),(23.8,-.87),(32.1,-.46),(39.,1.1),(45.7,3.26),
          (36.2,3.8),(19.8,2.1)],5.9,8.83,CARBON,.086)
    side([(19.81,4.88),(23.33,7.92),(34.62,7.64),(42.,5.6),(39.,3.84),
          (24.,2.06)],8.2,9.98,BLACK,.075)
    for z in (25.33,28.23,31.13,34.03):
        side(cut(z,5.59,2.63,1.45,.28),9.85,10.08,TITANIUM,.018)
        side(cut(z,5.59,2.46,1.32,.24),10.,10.14,CARBON,.014)
        side(cut(z,5.59,2.13,.89,.16),10.11,10.2,CABIN,.017)
    # Broken diagonal crown, with visible steps, a tapered shoulder and
    # a dark channel bracketing the centreline louvers.
    for a,b in [(0,3),(3,5),(5,8)]:
        stations=[(3.4,5.1,4.4,12.59),(9.6,6.04,7.29,13.99),(14.7,6.41,8.1,14.61),
                  (18.8,6.72,8.14,14.49),(25.7,6.48,7.81,14.77),(31.79,5.99,7.53,13.74),
                  (40.58,5.38,7.66,12.53),(46.2,4.19,6.14,11.48),(50.19,3.48,5.06,10.64)]
        solid([[(x+k*w,h+v,z+(.115 if j==a else 0)+.97*k)
                for k,v in [(-.5,-1.96),(.48,-4.),(.51,-2.55),(.27,-.89),
                            (-.15,.0),(-.43,-.08),(-.50,-.36)]]
               for j,(z,x,w,h) in enumerate(stations) if a<=j<=b],PEARL,.069)
    # Integrated heat exchangers, broad at their bases and swept at the top.
    start_fin = {k:len(b[0]) for k,b in groups[group].items()}
    side([(11.8,12.38),(19.9,17.74),(23.,17.73),(21.6,13.12),(17.,11.1)],7.4,9.93,BLACK,.083)
    side([(10.9,12.55),(19.68,18.08),(23.1,18.08),(22.82,17.36),
          (19.76,17.22),(13.9,12.51)],7.12,10.09,PEARL,.068)
    side([(17.58,14.02),(20.23,16.79),(22.21,16.79),(21.32,14.08)],9.88,10.03,CARBON)
    for j in range(4):
        z=19.21+.68*j
        side([(z,14.21),(z+.66,15.93),(z+.87,15.93),(z+.21,14.21)],10.,10.12,TITANIUM,.02)
    box((9.94,17.92,22.42),(.51,.23,1.12),LIGHT,.046)
    # Lean the fins outboard with increasing height.
    for k,batch in groups[group].items():
        pts=batch[0]
        for j in range(start_fin.get(k,0),len(pts)):
            x,z,y=pts[j]
            pts[j]=(x+mirror*max(y-12.5,0.)*.47,z,y)
    # Main shoulder. The trunnion sits between a bevelled saddle and the
    # twin rod guides. Keep the space aft of the guides open for the stroke.
    side([(-1.99,5.61),(3.18,10.79),(12.,11.66),(18.93,8.77),(20.,3.34),
          (14.2,.24),(3.15,.7)],8.12,13.28,BLACK,.123)
    loft([(-1.61,10.5,6.,2.1,2.57,.76),(3.04,12.94,6.62,7.2,10.07,2.71),
          (8.7,14.44,6.72,10.24,10.77,2.08),(10.,14.8,6.53,9.26,9.04,2.26)],CARBON,.106)
    for z,w in [(8.89,4.32),(9.77,3.95),(10.39,3.62)]:
        shaft((16.8,6.55,z),2,1.21,w,BLACK,36,.073)
    ring((16.8,6.55,9.03),2,.6,4.53,4.05,TITANIUM)
    ring((16.8,6.55,9.81),2,.63,4.16,3.81,COPPER)
    ring((16.8,6.55,10.89),2,.33,3.62,3.22,TITANIUM)
    for i in range(16):
        a=i*pi/8
        shaft((16.8+3.43*cos(a),6.55+3.43*sin(a),11.1),2,.153,.12,BLACK,6,.012)
    # Ramp into the two overlapping armoured brows above the central bells.
    loft([(40.04,4.68,9.06,6.51,4.14,1.32),(46.47,3.95,9.23,5.56,2.71,1.04),
          (50.63,3.51,9.17,5.18,1.52,.64)],CARBON)
    side([(40.01,7.32),(44.24,4.37),(48.64,3.86),(50.74,5.58),
          (50.78,8.23),(46.18,9.57),(39.3,9.73)],5.98,6.81,CARBON,.071)
    side([(42.6,7.39),(46.28,9.12),(49.94,8.35),(50.12,7.63),(46.72,8.43)],
         6.76,6.97,TITANIUM,.026)
    # Split carapace. The outer white knuckle does not cross the chrome rams.
    solid([[(x+w*k,y+v,z+1.51*k) for k,v in [(-.5,-1.83),(.44,-4.83),(.54,-3.52),
              (.37,-1.32),(.02,-.16),(-.34,.07),(-.5,-.32)]]
           for z,x,y,w in [(-3.,9.21,11.87,3.22),(2.68,11.41,13.14,9.97),
                           (7.27,13.74,13.36,12.34),(11.32,15.31,12.88,10.94),
                           (14.54,15.61,12.62,9.21)]],PEARL,.092)
    side([(-.42,3.62),(2.76,.11),(11.5,-.28),(13.2,1.68),(5.32,2.46)],10.5,16.03,PEARL,.084)
    # Machined shoulder turntable and castellated brass index.
    disk_pack((18.,6.48,6.),0,[(0.,1.36,4.51,BLACK),(.85,.58,4.06,CARBON),
                               (1.43,.63,3.37,BLACK),(1.83,.38,2.03,TITANIUM),
                               (2.09,.34,1.73,CARBON),(2.28,.19,1.01,BLACK)])
    ring((19.36,6.48,6.),0,.48,4.,3.49,TITANIUM,36)
    ring((19.77,6.48,6.),0,.44,3.32,2.61,COPPER,36)
    ring((20.24,6.48,6.),0,.19,1.43,1.23,TITANIUM)
    for i in range(18):
        a=pi*i/9
        shaft((20.03,6.48+2.97*cos(a),6+2.97*sin(a)),0,.159,.171,BLACK,6,.014)
        if i%3==0:
            shaft((20.13,6.48+2.97*cos(a),6+2.97*sin(a)),0,.16,.09,LIGHT,8)
    # Side thruster outlets are bolted to the fixed shoulder, so their moment
    # arms do not change when the two main drives vector.
    for y in (-.31,12.48):
        shaft((15.,y,6.),1,.48,.98,BLACK,20,.024)
        ring((15.,y,6.),1,.61,.96,.66,TITANIUM,20)

mirror=1

# The cradle moves forward on the twin rams. Its horizontal axle is
# concentric with the nacelle pivot. All of these parts use pod-local metres.
group='Cradle'
side([(-3.8,1.74),(-1.6,3.37),(1.46,3.37),(3.23,1.96),(3.24,-1.62),
      (1.56,-3.08),(-2.12,-3.08),(-3.8,-1.74)],-7.47,-3.6,CARBON,.14)
disk_pack((0,0,0),0,[(-4.86,3.9,3.57,BLACK),(-6.92,1.14,3.14,TITANIUM),
                    (-7.54,.4,2.56,BLACK),(-7.75,.27,1.74,COPPER),(-7.94,.27,1.19,CARBON)])
for d in (-1,1):
    # Two rigid radial guides mount to the non-rotating centre pin. They
    # capture the shoe without putting a crossbar through the tilting pod.
    side([(0,.46*d),(-1.11,.32*d),(-2.74,2.7*d),(-2.37,4.71*d),(-.82,5.01*d),
          (-.31,4.27*d),(-1.11,3.82*d),(-1.62,2.71*d)],7.21,7.69,CARBON,.057)
    side([(-.84,.98*d),(-1.23,1.02*d),(-2.41,2.7*d),(-2.15,4.31*d),
          (-1.71,4.36*d),(-1.9,2.73*d)],7.58,7.83,TITANIUM,.031)
    shaft((7.49,d*2.7,-2.21),0,.94,.528,BLACK,16,.029)
    shaft((8.,d*2.7,-2.21),0,.17,.341,COPPER,10,.018)
    box((7.27,d*4.91,-.74),(.72,1.35,1.44),BLACK,.092)
    shaft((-5.2,d*1.37,-3.48),2,1.62,1.08,BLACK,24,.053)
    ring((-5.2,d*1.37,-4.18),2,.33,1.075,.82,COPPER,24)
shaft((6.99,0.,0.),0,1.29,.81,BLACK,24,.041)
shaft((7.68,0.,0.),0,.44,1.05,TITANIUM,16,.038)
shaft((7.94,0.,0.),0,.22,.77,CARBON,16,.019)
shaft((8.11,0.,0.),0,.19,.55,COPPER,8,.029)

# The main spar carries thrust into the keel. Both rigid sections remain
# engaged even at the furthest extension of the outboard bearing.
group='Yoke'
loft([(-1.44,0.,0.,4.83,6.37,1.28),(5.34,0.,0.,5.68,6.59,1.51),
      (9.23,0.,0.,5.19,5.97,1.19)],BLACK,.12)
loft([(-2.,-.4,2.31,5.87,4.78,1.14),(2.64,0.,2.21,5.92,4.41,1.02),
      (8.66,0.,2.54,5.83,2.43,.96),(10.4,0.,3.,4.79,1.01,.37)],PEARL,.081)
for z in (3.57,4.49,5.41,6.33):
    box((.03,4.29-(z-3.57)*.118,z),(3.09,.29,.39),CARBON,.03)
loft([(8.6,0.,0.,5.56,6.21,1.13),(9.39,0.,0.,5.42,6.1,1.13)],TITANIUM,.061)
group='Tongue'
loft([(-9.6,0.,0.,3.39,4.63,1.06),(.42,0.,0.,3.48,4.7,1.06)],CARBON,.077)
box((0,2.26,-4.6),(.88,.22,8.8),TITANIUM,.037)
for i in range(3):
    z=-2.64-i*.85
    loft([(z,0.,0.,3.83,4.81,.91),(z+.41,0.,0.,3.88,4.81,.91)],BLACK,.034)
shaft((0.,0.,0.),0,4.41,2.67,BLACK,24,.047)
ring((-2.19,0.,0.),0,.46,2.42,1.81,TITANIUM)
shaft((-2.46,0.,0.),0,.35,1.34,CARBON,16,.036)

# Rigid hydraulic cylinders. The moving chrome section telescopes inside
# the barrel. Neither the radial detail nor the bolt heads stretch.
group='Barrel'
disk_pack((0,0,0),2,[(3.56,7.22,.887,BLACK),(3.34,5.11,.904,CARBON),(.6,.71,1.07,TITANIUM),
                    (6.8,.88,1.02,BLACK),(6.21,.23,.97,COPPER),(7.29,.19,.973,TITANIUM)],20)
for a in (0.,pi):
    box((.89*cos(a),0,3.7),(.093,.28,4.42),TITANIUM,.019)
group='Piston'
shaft((0,0,-4.33),2,8.8,.68,TITANIUM,20,.026)
for z in [-.07,-1.32,-2.14]:
    shaft((0,0,z),2,.24,.76,BLACK,20,.028)
shaft((0,0,-.65),2,.97,.72,COPPER,20,.018)

# A rotating locking dog rides just outboard of the bronze shoulder bearing.
# It retracts radially before the joint releases and seats in the next detent.
group='Dog'
side([(-2.48,-.4),(-1.68,.65),(.72,.69),(1.86,-.42),(.63,-.64),(-1.4,-.64)],-.49,.51,BLACK,.059)
side([(-2.21,-.32),(-1.62,.52),(.51,.57),(1.61,-.32)],.42,.67,TITANIUM,.046)
box((.703,.116,-.35),(.16,.21,1.62),COIL,.035)
for z in (-1.52,.79):
    shaft((.63,.06,z),0,.26,.182,CARBON,8,.018)

# Tapered blade housings. The nose overhang sits outside both pistons.
# The bottom of the heat shield stops short of the gimbal's swept volume.
group='Pod'
loft([(-12.22,.59,2.04,3.73,1.36,.47),(-6.,.33,1.16,8.28,7.19,1.97),
      (.0,.23,-.12,10.12,9.23,2.37),(8.,1.06,-.74,12.34,10.8,2.79),
      (14.93,1.61,-.78,12.11,10.14,2.62),(16.38,1.55,-.75,11.74,9.08,2.45)],BLACK,.136)
# Armoured saddle covering the two elbow bearings.
loft([(13.7,1.55,2.15,11.52,3.45,1.32),(20.12,1.55,1.93,11.56,2.34,.86),
      (24.32,1.55,1.88,10.64,1.29,.54),(25.74,1.55,1.65,9.42,.46,.17)],CARBON,.073)
# A broken, swept facet across the whole nacelle. The black heat exchanger
# stays visibly below the two raised shoulders instead of a printed texture.
for d in [-1,1]:
    for stations in [
        [(-14.,.74,2.22,1.71,.18),(-7.3,.55,5.35,4.69,.68),(-2.23,.46,6.28,5.91,1.)],
        [(-2.04,.46,6.28,5.91,1.),(5.7,1.02,5.91,7.21,1.06),(12.38,1.46,5.09,7.1,1.)],
        [(12.56,1.46,5.06,7.1,1.),(18.5,1.58,4.66,6.95,.81),(24.76,1.55,3.73,6.98,.73),
         (26.84,1.55,3.12,6.01,.52)]]:
        solid([[(cx+d*w*u,y+h*v,z+u*d*(1.68 if z<16 else 1.18)) for u,v in
                [(.006,-1.83),(.85,-5.41),(1.,-4.89),(1.,-3.54),
                 (.8,-1.57),(.52,-.09),(.04,0.),(.006,-.41)]]
               for z,cx,y,w,h in stations],PEARL,.076)
    # Deep charcoal exhaust eyebrow, carried by the two outer cheek guards.
    solid([[(1.55+d*u,y+v,z+.27*d*u) for u,v in
            [(.13,-.48),(5.37,-1.37),(5.71,-.81),(3.21,.11),(.13,.16)]]
           for z,y in [(22.81,4.36),(24.1,4.11),(26.89,3.53),(27.54,2.97)]],CARBON,.052)
    side([(22.8,-2.18),(26.97,.16),(27.83,-1.74),(24.88,-4.95),(22.3,-5.06)],
         1.55+d*6.2-.33,1.55+d*6.2+.33,BLACK,.052)
    # Blade-shaped guard outside the elbow axle. The throat remains open.
    x=1.55+d*6.03
    side([(15.32,1.81),(20.91,1.96),(26.94,1.42),(27.25,-.58),(23.22,-3.67),
          (22.45,-3.09),(23.33,-.56),(20.86,1.16)],x-.52,x+.52,CARBON,.061)
    side([(15.36,2.46),(20.16,2.43),(27.28,1.62),(26.74,.31),(22.1,.52)],
         x-.68,x+.68,PEARL,.045)
    # Paired scissor cheeks continue the main diagonal toward each bell.
    x=1.55+d*6.15
    side([(14.11,-.67),(17.43,2.37),(20.46,2.27),(22.62,.13),(22.82,-2.07),
          (20.2,-4.69),(16.15,-4.31)],x-.47,x+.47,BLACK,.084)
    shaft((x,-1.65,19.8),0,1.2,2.04,CARBON,24,.051)
    ring((x+d*.61,-1.65,19.8),0,.21,1.83,1.45,TITANIUM,24)
    shaft((x+.72*d,-1.65,19.8),0,.19,.97,BLACK,12,.048)
    shaft((x+.86*d,-1.65,19.8),0,.15,.67,COPPER,8,.026)
    side([(5.64,-4.14),(12.91,-4.06),(16.1,-2.41),(16.46,-4.61),(12.22,-6.04),
          (8.24,-6.41)],x-.24,x+.24,TITANIUM,.06)
    # Inlaid fasteners traverse the side panels below the white chine.
    for j in range(5):
        z=7.3+1.28*j
        side([(z,-3.63),(z+.87,-3.48),(z+1.35,-1.15),(z+.44,-1.23)],
             x-.37,x+.37,CARBON,.032)
        shaft((x+.38*d,-2.962,z+.62),0,.18,.113,TITANIUM,8)
    box((x,-.27,13.94),(1.15,.21,1.48),LIGHT,.029)
# The forward bank of cooling fins is the flush roof of a retractable
# equipment rack. Keep the mounting sockets and the moving rails rigid.
box((.71,6.04,1.37),(3.48,.53,5.94),BLACK,.086)
for d in (-1,1):
    box((.71+d*1.62,6.29,1.37),(.13,.16,5.68),TITANIUM,.029)
    box((.71+d*1.16,6.31,1.37),(.29,.1,3.18),CARBON,.023)
    for j in range(4):
        box((.71+d*1.16,6.37,.47+j*.62),(.24,.07,.31),COPPER,.012)
group='Elevator'
# The slide dovetails into the fixed collar. A pair of triangular cheeks
# transfers load from the equipment pin into the wide foot of the slide.
side([(-2.56,-4.28),(-2.42,-2.71),(-1.14,-.6),(-.67,-.19),(.52,-.11),
      (1.35,-.97),(2.64,-3.61),(2.68,-4.28)],-1.18,1.18,CARBON,.073)
for d in (-1,1):
    side([(-2.63,-4.17),(-2.55,-3.06),(-.84,-.31),(.19,-.49),
          (-.99,-3.07),(-1.69,-4.17)],d*1.2-.16,d*1.2+.16,PEARL,.051)
    side([(-.82,-4.14),(.69,-1.23),(1.33,-1.68),(2.53,-3.66),(2.39,-4.14)],
         d*1.21-.14,d*1.21+.14,BLACK,.044)
    for j in range(3):
        z=.03+j*.51
        side([(z,-3.31),(z+.36,-2.41),(z+.6,-2.41),(z+.34,-3.31)],
             d*1.34-.067,d*1.34+.067,TITANIUM,.021)
    x=d*.81
    box((x,-2.01,0),(.67,4.58,1.24),BLACK,.07)
    box((x+d*.31,-1.91,0),(.15,4.21,.83),TITANIUM,.024)
    box((x,-2.,-.6),(.32,4.05,.13),COPPER,.023)
shaft((0,0,0),0,2.94,.5,CARBON,16,.036)
group='Hardpoint'
loft([(-3.04,0.,.23,2.34,1.18,.31),(-1.75,0.,.12,3.09,1.85,.41),
      (1.61,0.,.1,3.21,1.86,.34),(2.92,0.,.31,2.61,.89,.23)],BLACK,.091)
for d in (-1,1):
    side([(-2.69,.57),(-2.13,.85),(2.62,.68),(2.88,.22),(1.58,-.36),(-1.37,-.39)],
         1.42*d-.2,1.42*d+.2,PEARL,.05)
    shaft((d*1.61,0,0),0,.23,.63,CARBON,20,.03)
    ring((d*1.75,0,0),0,.16,.51,.35,TITANIUM,20)
    shaft((d*1.85,0,0),0,.12,.22,COPPER,8,.018)
    ring((d*.61,.21,-3.07),2,.36,.488,.305,TITANIUM,16)
    shaft((d*.61,.21,-3.11),2,.087,.3,CARBON,12)
    box((d*.7,.32,2.92),(.66,.25,.14),LIGHT,.032)
    box((d*1.44,.91,.16),(.32,.24,5.51),CARBON,.039)
for j in range(8):
    box((0,1.01,-2.51+j*.72),(2.49,.29,.32),TITANIUM if j==0 else CARBON,.036)
group='Pod'
# Aft heat exchanger under the stepped shoulder.
for start,y0,k,n in [(12.71,5.32,-.096,7)]:
    def sink_row(z,w,y):
        c=.63+.05*min(z,18.)
        return [(c+u*w,y+v,z+u*.54) for u,v in [(-1,-.52),(1,-.52),(1,.06),(-1,.06)]]
    solid([sink_row(start,1.53,y0),sink_row(start+n*.72,1.68,y0+n*.72*k)],BLACK,.043)
    for j in range(n):
        z=start+.16+j*.72
        solid([sink_row(t,1.34,y0+(t-start)*k+.17) for t in (z,z+.26)],
              TITANIUM if j==0 else CARBON,.021)
# Shoulder axle and recessed outer gimbal, visible in the close-up.
disk_pack((0,0,0),0,[(4.61,1.6,4.35,BLACK),(5.46,1.,3.91,CARBON),
                    (6.06,.48,3.41,BLACK),(6.39,.43,2.28,CARBON),
                    (6.66,.19,1.69,TITANIUM),(6.82,.31,1.33,BLACK)])
ring((5.92,0,0),0,.42,4.08,3.75,TITANIUM,40)
ring((6.14,0,0),0,.35,3.68,3.34,COPPER,40)
ring((6.56,0,0),0,.2,2.45,2.14,TITANIUM)
shaft((7.,0,0),0,.18,.78,COPPER,8,.05)
for j in range(20):
    a=pi*j/10
    shaft((6.36,2.91*sin(a),2.91*cos(a)),0,.21,.183,TITANIUM,8,.015)
    if j%5==0:
        shaft((6.51,2.91*sin(a),2.91*cos(a)),0,.16,.094,COIL,8)
# Side claw eclipses the rear segment of the bearing. Angular slash cut
# with a dark secondary plane and a narrow polished lower bevel.
side([(4.35,3.55),(7.57,3.53),(14.46,1.44),(18.89,1.84),(22.6,.61),
      (19.43,.42),(12.96,-1.88),(5.71,-3.67),(4.52,-2.74),(4.91,.07)],5.,7.2,PEARL,.092)
side([(-13.,2.16),(-8.46,3.07),(-4.84,.78),(-4.23,-2.61),(-2.92,-4.61),
      (-5.44,-4.07),(-10.7,-.34)],2.,5.16,PEARL,.071)
side([(4.79,2.7),(10.57,1.49),(8.88,.24),(5.71,.53)],6.75,8.7,BLACK,.057)
for j in range(4):
    z=5.67+.81*j
    side([(z,2.23-.162*j),(z+.27,2.15-.162*j),(z+.65,.71),(z+.4,.72)],8.63,8.79,TITANIUM,.026)
side([(6.2,-3.6),(13.86,-1.73),(16.4,-.79),(13.66,-2.23),(6.81,-4.04)],6.21,7.08,TITANIUM,.047)
for z in (9.,10.3,11.6):
    box((7.,-4.24,z),(.68,.26,.91),LIGHT,.033)
# Combustion chambers. Each movable bell starts at the elbow axis.
# Local exit plane +5.8 and clear bore radius 2.13 match KestrelArc.
group='Bell'
disk_pack((0.,0.,0.),2,[(-1.64,3.94,2.58,BLACK),(.48,3.37,2.42,CARBON),
                          (1.97,.62,2.69,BLACK),(2.72,1.02,2.4,TITANIUM),
                          (3.61,1.38,2.46,BLACK),(4.25,.42,2.39,CARBON)],32)
ring((0,0,.26),2,.44,2.66,2.17,TITANIUM,32)
ring((0,0,1.49),2,.22,2.56,2.34,COPPER,32)
ring((0,0,4.89),2,1.42,2.54,2.133,CARBON,36)
ring((0,0,5.67),2,.23,2.51,2.135,TITANIUM,36)
ring((0,0,5.88),2,.29,2.42,2.125,BLACK,36)
for i in range(14):
    a=i*pi/7
    def petal(z,r,w):
        return [(cos(a)*u-sin(a)*v,sin(a)*u+cos(a)*v,z)
                for u,v in [(r,-w),(r+.217,-w*.89),(r+.217,w*.89),(r,w)]]
    solid([petal(2.02,2.61,.564),petal(3.58,2.6,.559),petal(5.64,2.47,.511)],CARBON,.036)
    shaft((2.39*cos(a),2.39*sin(a),5.86),2,.24,.074,COPPER,8)

# The six old synchronizing gears carry solid backplates. Replace the mesh
# at each original gear pivot with a proper open annulus and toothed race.
group='IrisRace'
ring((0.,0.,0.),2,.68,2.71,2.022,BLACK,42)
ring((0.,0.,.36),2,.19,2.55,2.38,TITANIUM,42)
ring((0.,0.,.39),2,.134,2.22,2.064,COIL,42)
for i in range(21):
    a=i*pi*2/21
    def tooth(z):
        return [(cos(a)*r-sin(a)*w,sin(a)*r+cos(a)*w,z)
                for r,w in [(2.53,-.162),(2.85,-.136),(2.85,.136),(2.53,.162)]]
    solid([tooth(-.21),tooth(.379)],CARBON,.029)
    shaft((2.62*cos(a),2.62*sin(a),.39),2,.068,.071,COPPER,8)

if __name__ == '__main__':
    build()
