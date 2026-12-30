"""Living deck pressings. All dimensions in metres, +Z faces the aisle.
Imported by passage.py inside Blender. The drawing origin is the centre of
one locker bay. Inner, moving parts are mirrored, printed plates stay upright.
"""
from smith import Matrix, bmesh, put, rrect

# UV rectangles in passage_marks.py. Outer bleed is excluded.
CATCH = (16, 912, 224, 76)
BRACE = (272, 912, 382, 76)
FILTER = (684, 912, 416, 76)
POWER = (1132, 912, 298, 76)
TEST = (548, 1156, 803, 108)
INSPECT = (1374, 1156, 418, 108)
TERMINAL = (1708, 912, 316, 76)
CHECK = (16, 1038, 500, 238)
BAND = (548, 1038, 448, 100)
MED = (1536, 1038, 480, 110)
LATCH_Y = 1.908

def print_face(p, rect, c, w, finish="ink", turn=0):
    """UVs stay in atlas space. The source art is read top to bottom."""
    x, y, u, v = rect
    h = w*v/u
    bm = bmesh.new()
    a = bm.loops.layers.uv.new("UVMap")
    b = bm.loops.layers.uv.new("UV2")
    # Paper is held at the top. Give the free end a shallow curl.
    last = None
    bends = 6 if finish == 'papers' else 1
    for row in range(bends+1):
        t = row/bends
        lift = .012*t**3 if bends>1 else 0
        edge = [bm.verts.new(((s-.5)*w,(.5-t)*h,lift*(1.3-.6*s))) for s in (0,1)]
        if last:
            face = bm.faces.new((edge[0],edge[1],last[1],last[0]))
            for loop,(s,f) in zip(face.loops,[(0,t),(1,t),(1,t-1/bends),(0,t-1/bends)]):
                loop[a].uv = ((x+s*u)/2048,1-(y+f*v)/2048)
                loop[b].uv = (0,1)
        last = edge
    p.take(bm,finish,put(*c,rz=turn),True)

def die(w,h,b=.028,a=None):
    """Folded corners. One long shear at the lower edge faces the lock."""
    x,y = w*.5,h*.5
    a = b if a is None else a
    return [(-x+b,-y),(x-a,-y),(x,-y+a),(x,y-b),(x-b,y),(-x+b,y),(-x,y-b),(-x,-y+b)]

def lip(p,mat,centre,outline,rings):
    """Loft an open channel between concentric tool passes, outer rim first."""
    bm = bmesh.new()
    prev = None
    for inset,depth in rings:
        row = [bm.verts.new((x,y,depth)) for x,y in outline(inset)]
        if prev:
            for i in range(len(row)):
                bm.faces.new((prev[i-1],prev[i],row[i],row[i-1]))
        prev = row
    p.take(bm,mat,Matrix.Translation(centre))

def fastener(p,x,y,z,r=.0085):
    p.lathe('steel',[(r,0),(r,.0015),(r*.84,.0027),(r*.43,.0027),(r*.36,.0005),(0,.0005)],8,put(x,y,z,90))

def catch(p,x):
    """A safety tab, recessed finger well, transverse pivot and spring lever.
    The moving lever is bridged between the cheeks, free at the bottom."""
    y = LATCH_Y
    def rim(e):
        return rrect(.129-2*e,.325-2*e,.029-e*.67,3)
    at=(x,y,0)
    lip(p,'rubber',at,rim,[(0,.025),(.003,.049),(.008,.050)])
    lip(p,'galv',at,rim,[(.008,.050),(.011,.0535),(.014,.0535),(.018,.051)])
    lip(p,'graphite',at,rim,[(.018,.051),(.024,.029),(.027,.027)])
    p.slab('dark',rim(.026),.024,.027,0,xf=put(x,y,0))
    # Orange mechanical safety can be pressed down before lifting.
    p.slab('rubber',die(.075,.047,.007),.026,.049,.002,1,put(x,y+.100,0))
    p.slab('orange',die(.063,.033,.006),.047,.054,.002,2,put(x,y+.101,0))
    for offset in [-.006,.002,.010]:
        p.box('steel',(x,y+.1+offset,.0543),(.042,.002,.0013),0)
    # Cast spine, satin cover, elastomer grip. A real gap behind the pull.
    p.cyl('steel',(x-.047,y+.055,.056),(x+.047,y+.055,.056),.011,n=12,edge=0)
    arm=[(-.027,.059),(-.027,-.071),(-.020,-.084),(.020,-.084),(.027,-.071),(.027,.059)]
    p.slab('alu',arm,.048,.071,.004,2,put(x,y,0,-5))
    p.slab('graphite',die(.041,.093,.005),.068,.073,.0015,1,put(x,y-.009,0,-5))
    for j in range(5):
        p.box('steel',(0,-.034+j*.008,.0734),(.029,.0017,.0015),0,1,put(x,y-.009,0,-5))
    for side in [-1,1]:
        p.box('galv',(x+side*.036,y+.056,.047),(.013,.036,.038),.002,1)
    for e in [-1,1]:
        fastener(p,x+e*.052,y-.107,.05,.0054)
        fastener(p,x+.056,y+e*.202,.0255,.010)

def hinge(p,x,y):
    # Knuckles recessed in the frame. The thin removable pin has two end caps.
    p.slab('graphite',die(.058,.154,.009),.025,.052,.002,1,put(x,y,0))
    for a,b in [(-.067,-.040),(-.036,.036),(.040,.067)]:
        p.cyl('galv' if a==-.036 else 'steel',(x-.011,y+a,.054),(x-.011,y+b,.054),.012,n=10,edge=0)
    p.box('alu',(x+.010,y,.052),(.022,.071,.011),.002,1)
    for s in [-1,1]:fastener(p,x+.012,y+s*.056,.052,.005)

def door_blank(p,w,screen):
    """Separate the continuous gasket, perimeter extrusion and stamped skin.
    The deep notch gives a gloved hand full access to the lever."""
    h=1.142
    y=1.986
    # The shoulder is wider near the hinge than along the closing edge.
    p.slab('rubber',die(w,h,.029),.016,.020,.0015,1,put(0,y,0))
    p.slab('galv',die(w-.016,h-.016,.029),.020,.025,.002,1,put(0,y,0))
    if not screen:
        p.slab('graphite',die(.205,.516,.067),.025,.026,0,xf=put(w*.5-.117,LATCH_Y,0))
    if screen:
        p.slab('graphite',die(w-.036,h-.04,.058),.024,.057,.006,2,put(0,y,0))
        return
    x0=-w*.5+.064; x1=w*.5-.024
    y0=1.445; y1=2.525
    def press(i):
        a,b,l,u=x0+i,x1-i,y0+i,y1-i
        return [(a+.038,l),(b-.121,l),(b,l+.121),(b,1.622-i),
                (x1-.169-i,1.735-i),(x1-.169-i,2.09+i),(b,2.199+i),
                (b,u-.039),(b-.039,u),(a+.074,u),(a,u-.074),(a,l+.038)]
    lip(p,'white',(0,0,0),press,[(0,.025),(.008,.054),(.018,.061),(.024,.062)])
    p.slab('ceramic',press(.024),.058,.062,0)
    # The pressed bead stays continuous across the main field of the door.
    xmid=(x0+x1-.136)*.5
    def bead(i):return die(w-.343-2*i,.591-2*i,.048-i*.5,.143-i)
    lip(p,'ceramic',(xmid,1.964,0),bead,[(0,.062),(.025,.070),(.033,.071)])
    p.slab('ceramic',bead(.033),.066,.071,0,xf=put(xmid,1.964,0))
    catch(p,w*.5-.097)
    for yy in [1.663,2.303]:hinge(p,-w*.5+.028,yy)
    for yy in [1.485,2.471]:
        fastener(p,x0+.078,yy,.0615)
    fastener(p,x1-.074,2.471,.0615)
    # Extruded grab lip. Brushed strike face and a black undercut.
    p.slab('graphite',die(w-.357,.050,.009,.036),.061,.071,.002,1,put(-.035,1.521,0))
    p.slab('alu',die(w-.376,.023,.004,.019),.070,.078,.002,1,put(-.038,1.528,0))

def nameplate(p,number,side,hand,w,screen):
    # One number per actual bay, legible reading order on both sides.
    ix = number-1+(14 if side>0 else 0)
    flat_x=-hand*(w*.5-.32)
    if hand>0:
        plate=(16+512*(ix%4),16+128*(ix//4),480,96)
        if screen:
            loc=(0,2.414,.057)
        else:
            loc=(flat_x,2.366,.062)
        x,y,z=loc
        p.slab('graphite',die(.396,.094,.009),z-.001,z+.005,.001,1,put(x,y,0))
        print_face(p,plate,(x,y,z+.0056),.381)
    elif number%3==2:
        p.slab('steel',die(.227,.112,.006),.061,.066,.0015,1,put(flat_x,2.363,0))
        print_face(p,CHECK,(flat_x,2.363,.0667),.214)
    else:
        print_face(p,BRACE,(flat_x,2.362,.0628),.264)
    if not screen:
        # Pivot legend sits on the lower ledge of the casting.
        print_face(p,CATCH,(hand*(w*.5-.097),LATCH_Y-.109,.0278),.061)

def console(p,w,screen_id):
    # The glass remains in the original plane. The shroud only covers the bezel.
    p.slab('galv',die(.928,.678,.046),.056,.082,.006,2,put(0,1.907,0))
    p.slab('rubber',die(.886,.623,.026),.079,.097,.004,2,put(0,1.90,0))
    p.lens('screen%d'%screen_id,(0,1.915,.0975),.78,.47)
    p.slab('alu',die(.882,.024,.008),.085,.109,.003,1,put(0,2.213,0))
    for s in [-1,1]:
        for y in [1.65,2.16]:fastener(p,s*.412,y,.097,.008)
    for i in range(5):
        p.box('galv',(-.313+i*.066,1.631,.101),(.054,.020,.012),.002,1)
    print_face(p,TERMINAL,(.194,1.631,.0979),.215)
    p.lens('lamp_mint',(.36,1.632,.0975),.011,.011)

def test_strip(p):
    """Sealed hard case. The sliding witness sits above its scale."""
    x,y = .13,1.91
    p.slab('rubber',die(.370,.111,.015),.070,.077,.002,1,put(x,y,0))
    p.slab('galv',die(.361,.103,.014),.076,.087,.003,2,put(x,y,0))
    p.slab('graphite',die(.350,.090,.012),.086,.093,.002,1,put(x,y,0))
    for e in [-1,1]:
        for f in [-1,1]:
            fastener(p,x+e*.157,y+f*.028,.093,.006)
    print_face(p,TEST,(x-.031,y+.006,.0935),.221)
    p.box('steel',(x-.033,y-.017,.094),(.123,.004,.002),0)
    p.slab('orange',[(-.007,.009),(0,-.006),(.007,.009)],.093,.097,0,xf=put(x+.039,y+.021,0))
    p.lathe('steel',[(.030,0),(.030,.005),(.028,.007),(.023,.007),(.021,.003)],20,put(x+.113,y+.006,.093,90))
    p.lathe('orange',[(.021,0),(.020,.012),(.017,.014),(0,.014)],20,put(x+.113,y+.006,.093,90))
    print_face(p,INSPECT,(x+.112,y-.029,.0935),.068)

def memo(p, rect, x, turn):
    """Clip a single print to the face with a rolled metal magnet."""
    y = 1.965
    w = .194
    h = w*rect[3]/rect[2]
    print_face(p,rect,(x,y,.0718),w,'papers',turn)
    if turn>0:x += .067
    p.lathe('steel',[(.019,0),(.019,.006),(.016,.009),(.010,.009),(.010,.007),(0,.007)],20,put(x,y+h*.45,.0715,90))
    p.cyl('orange',(x,y+h*.45,.078),(x,y+h*.45,.081),.009,n=14,edge=0)

def case_details(p,number,side):
    # The right leaf is always a full door. Keep the relief away from its
    # leading corner, sweep, grip and inspection plate.
    if (side>0 and number in (7,9,14)) or (side<0 and number==13):
        test_strip(p)
    elif side<0 and number in (12,14):
        p.slab('orange',die(.396,.109,.012),.070,.077,.003,2,put(.08,1.966,0))
        print_face(p,MED,(.08,1.966,.0776),.360)
    elif side<0 and number==5:
        memo(p,(316,576,300,330),.056,4)
    elif side>0 and number==8:
        memo(p,(8,576,300,340),-.082,-6)

def fit_bank(p,w,number,side,n):
    # The last 110 mm at either end belongs to the rib or doorway.
    wall=p.at
    half=w*.5-.110
    leaf=half-.006
    for k in range(2):
        hand=1-2*k
        centre=wall @ put(-hand*(half+.006)*.5,0,0)
        p.at=centre @ Matrix.Diagonal((hand,1,1,1))
        screen=k==0 and n%3==1
        door_blank(p,leaf,screen)
        p.at=centre
        if screen:console(p,leaf,(n//3+(side>0)*2)%8)
        nameplate(p,number,side,hand,leaf,screen)
        if hand<0:case_details(p,number,side)
    p.at=wall
    # Impact strip and handrail sit at different depths. The handrail
    # ends return towards the wall instead of running through a rib.
    p.slab('galv',die(2*half,.123,.018),.016,.055,.004,1,put(0,1.313,0))
    p.slab('rubber',die(2*half-.012,.095,.014),.054,.063,.003,1,put(0,1.313,0))
    p.slab('orange',die(2*half-.024,.068,.012),.062,.079,.004,2,put(0,1.315,0))
    p.box('alu',(0,1.182,.023),(2*half,.032,.012),.002,1)
    p.box('rubber',(0,1.181,.031),(2*half-.01,.016,.005),0)
    p.pipe('orange',[(-half+.063,1.02,.025),(-half+.063,1.02,.108),
                     (half-.063,1.02,.108),(half-.063,1.02,.025)],.0165,16,.051,5)
    for sign in [-1,1]:
        x=sign*(half-.063)
        p.slab('alu',die(.090,.141,.018),.016,.038,.003,1,put(x,1.036,0))
        p.lathe('graphite',[(.033,0),(.033,.006),(.024,.017),(.018,.018)],16,put(x,1.02,.038,90))
        fastener(p,x,1.086,.038)
        x=sign*(half-.367)
        p.cyl('graphite',(x-.16,1.02,.108),(x+.16,1.02,.108),.0184,n=14,edge=.001)
        for i in [-1,1]:
            c=x+i*.163
            p.cyl('alu',(c-.007,1.02,.108),(c+.007,1.02,.108),.0195,n=12,edge=.001)
    # Narrow service light recessed behind the kick strip.
    p.box('rubber',(0,.095,.024),(2*half,.15,.030),.006,1)
    p.box('alu',(0,.115,.041),(2*half,.008,.007),0)
    p.slab('graphite',die(.34,.060,.012),.038,.047,.003,1,put(0,.065,0))
    p.lens('lamp_work',(0,.065,.0477),.285,.012)
    if n%2==0:
        grille(p,half)
    else:
        utility(p,half)

def grille(p,half):
    p.slab('white',die(2*half,.75,.062),.016,.039,.004,2,put(0,.558,0))
    p.slab('dark',die(2*half-.066,.668,.044),.039,.041,0,xf=put(0,.558,0))
    for i in range(10):
        y=.277+i*.061
        p.run('white',[(-.026,0),(.021,0),(.023,.004),(.021,.009),(.015,.010),(-.026,.005)],
              (-half+.061,y,.059),(half-.061,y,.059),(0,.76,.65))
    # Removable filter cassette with two captured screws.
    p.slab('white',die(.113,.738,.022),.037,.088,.004,1,put(0,.56,0))
    for y in [.262,.86]:fastener(p,0,y,.088,.012)
    print_face(p,FILTER,(0,.564,.0888),.338,turn=90)
    for s in [-1,1]:
        x=s*(half-.067)
        p.slab('white',die(.105,.704,.028),.035,.085,.005,1,put(x,.558,0))
        for y in [.262,.86]:fastener(p,x,y,.085,.010)

def utility(p,half):
    for s in [-1,1]:
        x=s*(half+.006)*.5
        p.slab('galv',die(half-.006,.75,.037),.016,.038,.004,1,put(x,.56,0))
        p.slab('white',die(half-.034,.716,.042,.095),.038,.062,.006,2,put(x,.56,0))
        for i in [-1,1]:
            for yy in [.27,.85]:fastener(p,x+i*(half*.5-.094),yy,.062,.012)
        for i in range(3):
            p.slab('galv',die(half-.452,.024,.009),.061,.067,.002,1,put(x,.323+i*.047,0))
    x=-half*.5
    p.slab('graphite',die(.384,.205,.026),.062,.081,.004,1,put(x,.667,0))
    for i,cap in [(-1,'blue'),(1,'orange')]:
        px=x+i*.091
        p.lathe('steel',[(.056,0),(.056,.011),(.050,.016),(.042,.016),(.040,.006)],20,put(px,.684,.081,90))
        p.lathe(cap,[(.040,0),(.036,.022),(.031,.025),(0,.025)],16,put(px,.684,.081,90))
        p.box('graphite',(px,.684,.106),(.039,.009,.004),.001,1)
    print_face(p,POWER,(x,.594,.0818),.157)
    print_face(p,BAND,(-x,.693,.0628),.365)
