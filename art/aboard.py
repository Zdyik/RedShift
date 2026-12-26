"""The Kestrel's living deck: galley, mess, berths, captain's cabin, medbay, plotting room, armoury.

    python art/aboard.py              writes game/assets/aboard/crew_kit.glb

Furniture stands on y = 0 with its back against z = 0 and looks along +z. Loose things stand on y = 0.
"""
import math, os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from smith import *
fresh(); g = random.Random(1204)

# ------------------------------------------------------------------ galley
def galley():
    p = Prop('galley'); W = 4.5
    p.box('dark', (0, .045, .36), (W - .04, .09, .68), .004, 1)
    p.box('graphite', (0, .495, .37), (W, .81, .74), .004, 1)
    x = -W / 2 + .012
    for w, kind in ((.56, 'drawers'), (.56, 'door'), (.92, 'pair'), (.60, 'wash'), (.92, 'hob'), (.45, 'door'), (.45, 'door')):
        a, b = x + .004, x + w - .004
        if kind == 'drawers':
            for y0, y1 in ((.70, .89), (.42, .69), (.10, .41)):
                p.box('enamel', ((a + b) / 2, (y0 + y1) / 2, .75), (b - a, y1 - y0 - .004, .02), .003); p.pull(((a + b) / 2, y1 - .045, .76), .14)
        elif kind == 'pair':
            m = (a + b) / 2; p.door('enamel', a, m, .10, .89, .74, side=1); p.door('enamel', m, b, .10, .89, .74, side=-1)
        elif kind == 'wash':
            p.box('steel', ((a + b) / 2, .495, .75), (b - a, .786, .022), .004); p.slab('dark', rrect(.34, .30, .03), .758, .7625, .001, 1, put((a + b) / 2, .46)); p.slab('glass', rrect(.32, .28, .025), .761, .764, .001, 1, put((a + b) / 2, .46))
            p.pull(((a + b) / 2, .70, .761), .34, deep=.035)
            for k in range(4): p.cyl('dark' if k else 'orange', (a + .10 + k * .05, .83, .760), (a + .10 + k * .05, .83, .766), .011, n=12)
        elif kind == 'hob':
            p.box('steel', ((a + b) / 2, .80, .75), (b - a, .18, .022), .004); p.door('enamel', a, b, .10, .70, .74, side=1, vents=4)
            for k in range(4):
                c = ((a + b) / 2 - .255 + k * .17, .80, .761); p.cyl('steel', c, (c[0], c[1], c[2] + .004), .031, n=20); p.cyl('dark', (c[0], c[1], c[2] + .004), (c[0], c[1], c[2] + .026), .021, .018, n=16, edge=.003); p.box('enamel', (c[0], c[1] + .011, c[2] + .0262), (.0025, .013, .001), 0)
        else: p.door('enamel', a, b, .10, .89, .74, side=-1)
        x += w
    # worktop round the sink, folded down at the front and up at the wall
    sx, sw, sd = -.60, .50, .38; T, H, D = .930, .035, .80
    p.box('steel', ((-W / 2 + sx - sw / 2) / 2, T, D / 2), (sx - sw / 2 + W / 2, H, D), .006); p.box('steel', ((W / 2 + sx + sw / 2) / 2, T, D / 2), (W / 2 - sx - sw / 2, H, D), .006)
    p.box('steel', (sx, T, (.40 - sd / 2) / 2), (sw + .004, H, .40 - sd / 2), .004); p.box('steel', (sx, T, (D + .40 + sd / 2) / 2), (sw + .004, H, D - .40 - sd / 2), .004)
    p.box('steel', (0, 1.0, .012), (W, .11, .024), .008)
    for c, q in (((sx - sw / 2, .84, .40), (.006, .19, sd)), ((sx + sw / 2, .84, .40), (.006, .19, sd)), ((sx, .84, .40 - sd / 2), (sw, .19, .006)), ((sx, .84, .40 + sd / 2), (sw, .19, .006)), ((sx, .748, .40), (sw, .006, sd))): p.box('steel', c, q, .0015, 1)
    p.lathe('steel', [(0, .7515), (.012, .7515), (.014, .754), (.036, .754), (.038, .7515)], 20, put(sx, 0, .40)); p.lathe('dark', [(0, .7525), (.012, .7525)], 12, put(sx, 0, .40))
    p.cyl('steel', (sx, .945, .11), (sx, .975, .11), .026, .022); p.pipe('steel', [(sx, .97, .11), (sx, 1.24, .11), (sx, 1.24, .30), (sx, 1.13, .30)], .0125, 14, .085, 8); p.cyl('steel', (sx, 1.135, .30), (sx, 1.115, .30), .015)
    p.pipe('steel', [(sx + .03, .965, .11), (sx + .055, .985, .11), (sx + .055, 1.01, .19)], .006, 8, .02)
    # hob: black glass, four marked rings and rails that keep a pot where it is
    hx = 1.055 - .012; p.slab('glass_black', rrect(.80, .48, .02), .9465, .9525, .002, 1, put(0, 0, 0) @ Matrix.Translation((hx, .001, .42)) @ rot(-90) @ Matrix.Translation((0, 0, 0)))
    for dx, dz, r in ((-.20, -.10, .085), (.20, -.10, .070), (-.20, .11, .070), (.20, .11, .095)):
        p.lathe('ring_grey', [(r - .002, .9540), (r - .002, .9546), (r, .9546), (r, .9540)], 40, put(hx + dx, 0, .42 + dz))
    for dz in (-.21, .0, .21): p.pipe('steel', [(hx - .39, .95, .42 + dz), (hx - .39, .995, .42 + dz), (hx + .39, .995, .42 + dz), (hx + .39, .95, .42 + dz)], .0055, 8, .02)
    # fiddle rail
    for k in range(7): p.cyl('steel', (-2.2 + k * 4.4 / 6, .945, .775), (-2.2 + k * 4.4 / 6, .985, .775), .006, n=10)
    p.pipe('steel', [(-2.24, .986, .775), (2.24, .986, .775)], .008, 10)
    # wall behind it: panels, a rail of hooks, a socket strip
    for k in range(5): p.box('enamel', (-1.8 + k * .9, 1.42, .006), (.894, .72, .012), .003)
    p.pipe('steel', [(-2.1, 1.60, .012), (-2.1, 1.60, .06), (.3, 1.60, .06), (.3, 1.60, .012)], .007, 10, .02)
    for k in range(9): x = -1.98 + k * .27; p.pipe('steel', [(x, 1.608, .06), (x, 1.614, .068), (x, 1.575, .070), (x, 1.560, .082), (x, 1.574, .096)], .0026, 6, .01, 3)
    p.box('graphite', (1.35, 1.17, .024), (.62, .07, .024), .005)
    for k in range(4): p.lathe('dark', [(0, 0), (.019, 0), (.021, .003)], 16, put(1.13 + k * .15, 1.17, .0365, 90))
def overhead():
    p = Prop('overhead'); W = 4.5; p.box('graphite', (0, .40, .20), (W, .80, .40), .006)
    for k in range(6): a = -W / 2 + .006 + k * .748; p.door('enamel', a, a + .748, .035, .775, .40, side=1 if k % 2 else -1)
    p.box('dark', (0, -.012, .33), (W - .10, .026, .070), .004); p.lens('lamp_work', (0, 0, 0), W - .14, .048, put(0, -.0255, .33, 90))
def coffee():
    p = Prop('coffee'); p.box('dark', (0, .20, .13), (.30, .40, .26), .014, 3); p.box('steel', (0, .335, .275), (.292, .116, .05), .012, 3); p.box('dark', (0, .026, .285), (.28, .052, .17), .008)
    for k in range(9): p.box('steel', (-.112 + k * .028, .0535, .30), (.006, .004, .12), .001, 1)
    p.cyl('steel', (0, .277, .292), (0, .250, .292), .034, .031); p.pipe('dark', [(0, .262, .30), (0, .262, .33), (0, .256, .45)], .013, 12, .02)
    for q in (-1, 1): p.cyl('steel', (q * .012, .250, .292), (q * .012, .236, .292), .005, n=10)
    for k in range(3): p.cyl('enamel', (-.09 + k * .036, .345, .299), (-.09 + k * .036, .345, .304), .011, n=16)
    p.lens('lamp_amber', (.10, .345, .3012), .012, .012); p.slab('glass', rrect(.10, .26, .02), 0, .11, .004, 2, put(.152, .22, .13, 0, 90)); p.pipe('steel', [(-.13, .30, .28), (-.16, .285, .30), (-.165, .19, .315)], .005, 8, .02)
    p.box('steel', (0, .409, .13), (.27, .006, .22), .002)
    for q in (-1, 1): p.pipe('steel', [(q * .13, .41, .02), (q * .13, .445, .02), (q * .13, .445, .24), (q * .13, .41, .24)], .004, 8, .012)
def fridge():
    p = Prop('fridge'); p.box('graphite', (0, 1.05, .36), (.98, 2.1, .72), .01); p.box('dark', (0, .06, .70), (.94, .11, .06), .004)
    for k in range(6): p.box('steel', (0, .025 + k * .015, .732), (.86, .005, .006), .001, 1)
    for y0, y1 in ((.13, .80), (.81, 2.06)):
        p.box('steel', (0, (y0 + y1) / 2, .757), (.956, y1 - y0 - .006, .058), .012, 3); p.box('dark', (0, (y0 + y1) / 2, .726), (.93, y1 - y0 - .02, .012), .003, 1)
    for y0, y1 in ((.42, .74), (.88, 1.36)): p.pipe('steel', [(.40, y0, .783), (.40, y0, .835), (.40, y1, .835), (.40, y1, .783)], .011, 12, .025)
    p.lens('screen3', (-.18, 1.72, .7875), .30, .15); p.box('dark', (-.18, 1.72, .7862), (.32, .17, .0025), .001, 1)
# ------------------------------------------------------------------ mess
def table():
    p = Prop('mess_table'); p.slab('wood', rrect(3.96, 1.36, .15, 6), .765, .797, .004, 2, put(0, 0, 0) @ rot(-90) @ Matrix.Translation((0, 0, 0)))
    q = rrect(3.985, 1.385, .16, 6); p.pipe('alu', [(x, .797, z) for x, z in q] + [(q[0][0], .797, q[0][1])], .0135, 10, .02, 1)
    p.slab('rubber', rrect(3.2, .34, .04, 4), .7965, .7995, .001, 1, rot(-90)); p.box('graphite', (0, .735, 0), (3.3, .06, .22), .008)
    for x in (-1.25, 1.25):
        p.lathe('alu', [(0, 0), (.30, 0), (.305, .006), (.30, .016), (.13, .034), (.075, .07), (.062, .14), (.062, .62), (.09, .69), (.16, .71), (.16, .73)], 28, put(x))
        for k in range(8): a = k * math.pi / 4; p.bolt((x + math.cos(a) * .245, .018, math.sin(a) * .245), .008, None) if False else p.lathe('steel', [(.013, .019), (.013, .024), (.009, .024), (.009, .033), (0, .033)], 8, put(x + math.cos(a) * .245, 0, math.sin(a) * .245))
def bench():
    p = Prop('bench'); p.box('graphite', (0, .33, 0), (3.94, .05, .42), .008)
    for k in range(4): p.box('seat', (-1.485 + k * .99, .400, 0), (.975, .105, .485), .035, 4)
    for x in (-1.5, 0, 1.5): p.box('alu', (x, .165, 0), (.09, .31, .26), .010); p.box('alu', (x, .008, 0), (.20, .016, .36), .004)
    p.box('dark', (0, .295, .19), (3.7, .02, .02), .004)
def crockery():
    p = Prop('mug'); p.lathe('ceramic', [(0, .004), (.027, .004), (.030, 0), (.036, .004), (.040, .02), (.0405, .088), (.0385, .092), (.0365, .088), (.035, .022), (.026, .010), (0, .010)], 28)
    p.pipe('ceramic', [(.037, .072, 0), (.066, .072, 0), (.066, .028, 0), (.037, .026, 0)], .0052, 10, .02, 5)
    p = Prop('mug_full'); p.bm.from_mesh(_copy(PROPS[-2])); p.mats = ['ceramic']; p.lathe('coffee', [(0, .066), (.0362, .066)], 24)
    p = Prop('plate'); p.lathe('ceramic', [(0, .003), (.070, .003), (.074, 0), (.080, .004), (.118, .017), (.121, .020), (.118, .0215), (.080, .010), (.070, .008), (0, .008)], 40)
    p = Prop('bowl'); p.lathe('ceramic', [(0, .003), (.030, .003), (.033, 0), (.038, .004), (.066, .036), (.078, .066), (.0765, .069), (.074, .066), (.062, .039), (.035, .012), (0, .010)], 36)
    p = Prop('flask'); p.lathe('blue', [(0, 0), (.036, 0), (.039, .004), (.039, .19), (.034, .215), (.027, .225), (.027, .235)], 28); p.lathe('steel', [(.029, .232), (.031, .235), (.031, .285), (.028, .290), (0, .290)], 24); p.pipe('dark', [(.030, .262, 0), (.05, .262, 0), (.05, .29, 0), (0, .312, 0), (-.05, .29, 0), (-.05, .262, 0), (-.030, .262, 0)], .004, 8, .02)
    p = Prop('pot'); p.lathe('steel', [(0, .001), (.098, .001), (.104, .006), (.105, .13), (.109, .134), (.106, .136), (.101, .131), (.100, .012), (0, .008)], 40); p.lathe('steel', [(.108, .137), (.104, .140), (.06, .152), (.0, .157)], 36); p.lathe('dark', [(.008, .156), (.008, .168), (.017, .172), (.017, .181), (.012, .185), (0, .185)], 18)
    for q in (-1, 1): p.pipe('steel', [(q * .103, .112, -.03), (q * .137, .118, -.03), (q * .137, .118, .03), (q * .103, .112, .03)], .005, 8, .018)
    p = Prop('jar'); p.lathe('glass', [(0, 0), (.030, 0), (.034, .004), (.034, .085), (.028, .094)], 22); p.lathe('spice', [(0, .003), (.031, .003), (.031, .058), (0, .060)], 18); p.lathe('steel', [(.029, .092), (.031, .094), (.031, .108), (.029, .110), (0, .110)], 22)
    p = Prop('tablet'); p.box('dark', (0, .005, 0), (.27, .010, .19), .004, 3); p.lens('screen0', (0, 0, 0), .25, .165, put(0, .0106, 0, -90))
    p = Prop('cards'); [p.box('paper', (g.uniform(-.001, .001), .0015 + k * .0021, g.uniform(-.001, .001)), (.063, .0019, .088), .0004, 1, put(0, 0, 0, 0, g.uniform(-2, 2))) for k in range(8)]
    for x, z, a in ((.10, .02, 20), (.13, -.03, -34), (.17, .03, 8)): p.box('paper', (0, .0008, 0), (.063, .0008, .088), .0002, 1, put(x, 0, z, 0, a))
    p = Prop('box'); p.box('carton', (0, .06, 0), (.24, .12, .16), .003); p.box('linen', (0, .1205, 0), (.045, .0012, .162), .0003, 1)
def _copy(p):
    me = bpy.data.meshes.new('q'); p.bm.to_mesh(me); return me
def herbs():
    p = Prop('herb_tray'); p.box('enamel', (0, .07, .18), (1.1, .14, .34), .012, 3); p.box('soil', (0, .134, .18), (1.05, .02, .29), .004, 1)
    for q in (-1, 1): p.pipe('alu', [(q * .53, .10, .04), (q * .53, .56, .04), (q * .53, .56, .30)], .010, 10, .05)
    p.box('graphite', (0, .575, .21), (1.10, .030, .22), .008); p.lens('lamp_warm', (0, 0, 0), 1.02, .15, put(0, .559, .21, 90))
    for k in range(9):
        cx, cz, n = -.46 + k * .115, .18 + g.uniform(-.05, .05), g.randrange(11, 17); tall = g.uniform(.10, .21)
        for j in range(n):
            a, up, l, w = g.uniform(0, 6.28), g.uniform(.45, 1.), tall * g.uniform(.6, 1.), g.uniform(.016, .030); dx, dz = math.cos(a), math.sin(a)
            p.sheet('leaf' if k % 3 else 'leaf_pale', lambda u, v, dx=dx, dz=dz, up=up, l=l, w=w, cx=cx, cz=cz: (cx + dx * l * v * (1.1 - up * .6) - dz * (u - .5) * w * math.sin(math.pi * min(1, v * .93 + .05)), .14 + l * up * (v - .45 * v * v) + abs(u - .5) * w * .5, cz + dz * l * v * (1.1 - up * .6) + dx * (u - .5) * w * math.sin(math.pi * min(1, v * .93 + .05))), 2, 5)
def board():
    p = Prop('board'); p.box('cork', (0, 0, .010), (1.16, .76, .016), .002, 1)
    for a, b in (((-.59, .39), (.59, .39)), ((-.59, -.39), (.59, -.39)), ((-.59, -.39), (-.59, .39)), ((.59, -.39), (.59, .39))): p.box('alu', ((a[0] + b[0]) / 2, (a[1] + b[1]) / 2, .012), (abs(a[0] - b[0]) + .024, abs(a[1] - b[1]) + .024, .024), .004)
def safety():
    p = Prop('extinguisher'); p.lathe('red', [(0, .0), (.070, .0), (.076, .008), (.076, .40), (.066, .445), (.034, .468), (.024, .472), (.024, .49)], 32, put(0, 0, .11)); p.lathe('brass', [(.020, .488), (.022, .492), (.022, .515), (0, .517)], 16, put(0, 0, .11))
    p.pipe('dark', [(-.01, .512, .11), (.02, .535, .11), (.13, .560, .11)], .007, 8, .02); p.pipe('dark', [(-.01, .506, .11), (.03, .512, .11), (.12, .528, .11)], .006, 8, .02); p.pipe('rubber', [(-.02, .50, .11), (-.09, .505, .12), (-.10, .40, .13), (-.095, .14, .14)], .010, 10, .06, 6); p.cyl('dark', (-.095, .15, .14), (-.095, .04, .14), .013, .024)
    p.box('graphite', (0, .28, .012), (.12, .50, .012), .003)
    for y in (.12, .36): p.lathe('graphite', [(.0775, y), (.0805, y), (.0805, y + .03), (.0775, y + .03)], 32, put(0, 0, .11))
    p = Prop('intercom'); p.box('graphite', (0, 0, .018), (.24, .32, .036), .008, 3); p.slab('dark', rrect(.17, .10, .012), .034, .0375, .001, 1, put(0, .085)); p.lens('screen7', (0, .085, .0382), .155, .078)
    for j in range(5): p.slab('dark', rrect(.10, .006, .003), .0355, .0372, .0005, 1, put(-.03, -.01 - j * .014))
    for k in range(3): p.cyl('enamel' if k else 'orange', (-.07 + k * .035, -.115, .035), (-.07 + k * .035, -.115, .040), .011, n=16)
    p.box('dark', (.082, -.05, .052), (.040, .15, .036), .012, 3); p.pipe('dark', [(.082, -.12, .05), (.082, -.20, .05), (.02, -.23, .04), (-.02, -.158, .02)], .004, 8, .05, 6)
    p = Prop('towel_rail'); p.pipe('steel', [(-.24, 0, .004), (-.24, 0, .075), (.24, 0, .075), (.24, 0, .004)], .008, 10, .02)
    v, f = grid(.36, .74, 22, 46, .0, 0, .075)
    b = cloth([(x, .012, z) for x, y, z in v], f, [_rod((-.3, 0, .075), (.3, 0, .075), .010)], [], 95, 2., .25, seed=5, thick=.004, target=2400); p.take(b, 'towel')
def _rod(a, b, r):
    q = Prop('tmp'); q.cyl('x', a, b, r, n=16, edge=0); PROPS.pop(); return q.bm

# ------------------------------------------------------------------ berths
def bunks():
    p = Prop('bunk'); W, L = .95, 2.0                    # two berths one over the other; heads at the hull
    for x in (-W / 2 + .025, W / 2 - .025):
        for z in (.03, L - .03): p.box('alu', (x, 1.17, z), (.05, 2.34, .05), .008, 3); p.box('alu', (x, .006, z), (.11, .012, .11), .003)
    p.box('graphite', (-W / 2 + .012, 1.20, L / 2), (.018, 2.14, L - .11), .003, 1)                                    # closed side, felt inside
    p.box('felt', (-W / 2 + .026, 1.20, L / 2), (.012, 2.10, L - .14), .004, 1); p.box('felt', (0, 1.20, .022), (W - .11, 2.10, .016), .004, 1)
    for y, low in ((.44, True), (1.64, False)):
        p.box('graphite', (0, y - .035, L / 2), (W - .06, .05, L - .06), .006); p.box('enamel', (W / 2 - .012, y + .015, L / 2), (.022, .17, L - .11), .006, 3); p.box('enamel', (0, y + .015, L - .014), (W - .10, .17, .022), .006, 3)
        p.box('mattress', (0.004, y + .075, L / 2), (W - .085, .13, L - .10), .035, 4)
        p.box('graphite', (0, y + .50, .10), (W - .11, .016, .15), .004); p.pipe('steel', [(-W / 2 + .06, y + .505, .165), (-W / 2 + .06, y + .55, .165), (W / 2 - .06, y + .55, .165), (W / 2 - .06, y + .505, .165)], .005, 8, .015)      # shelf with a rail
        p.box('dark', (W / 2 - .16, y + .40, .055), (.13, .05, .05), .010, 3); p.lens('lamp_read', (0, 0, 0), .10, .030, put(W / 2 - .16, y + .398, .0805, 14))
        p.lathe('dark', [(0, 0), (.020, 0), (.022, .004)], 16, put(-.22, y + .36, .031, 90)); p.lathe('dark', [(0, 0), (.020, 0), (.022, .004)], 16, put(-.16, y + .36, .031, 90))
        if low: p.box('alu', (W / 2 - .02, y + .88, L / 2), (.026, .022, L - .10), .003, 1)                      # curtain track
    for z0, z1 in ((.12, .98), (1.02, 1.88)):
        p.box('enamel', (W / 2 - .012, .205, (z0 + z1) / 2), (.02, .28, z1 - z0), .004); p.pull((0, 0, 0), .16, 'steel', .026, put(W / 2 - .002, .27, (z0 + z1) / 2, 0, 90))
    p.box('graphite', (0, .205, L / 2), (W - .09, .30, L - .12), .004, 1)
    for x in (.12, .40): p.pipe('alu', [(x, .05, L + .055), (x, 2.02, L + .055), (x, 2.02, L - .02)], .014, 12, .04)
    for k in range(6): p.box('rubber', (.26, .34 + k * .30, L + .055), (.28, .024, .034), .007)
    p = Prop('pillow'); n = 20
    def cushion(w, d, h, crease):
        def f(u, v, up):
            a, b = u * 2 - 1, v * 2 - 1; e = max(0, 1 - abs(a) ** 3.2) ** .5 * max(0, 1 - abs(b) ** 3.2) ** .5
            q = noise.noise(Vector((a * 1.7, b * 1.7, 3.1))) * .20 + noise.noise(Vector((a * 4.5, b * 4.5, 7.7))) * .09 * (1 - e * .5)
            return (a * w / 2 * (1 - .05 * abs(b) ** 2), (h * (.5 + (.5 if up else -.34) * e * (1 + q)) - crease * math.exp(-((a - .15) ** 2 + b * b) * 5) * e * up), b * d / 2 * (1 - .06 * abs(a) ** 2))
        return f
    c = cushion(.62, .38, .13, .035); p.sheet('linen', lambda u, v: c(u, 1 - v, 1), n, 14); p.sheet('linen', lambda u, v: c(u, v, 0), n, 14)
    # made up with square corners, and slept in
    m = lambda: solid((.865, .13, 1.90), (0, .065, .95), .035)
    v, f = grid(1.06, 1.40, 36, 46, .20, .01, 1.22); p = Prop('blanket_made'); p.take(cloth(v, f, [m()], [], 80, 4., .55, seed=11, target=2600, keep=lambda c: c.y > .012), 'blanket')
    # thrown back toward the foot, in the folds it fell in
    v, f = grid(1.02, 1.30, 34, 46, .22, .05, 1.22); q = []
    for x, y, z in v:
        t = max(0, min(1, (1.30 - z) / .75)); y += .05 * math.sin(z * 26 + x * 2) * t + .09 * abs(math.sin((1.9 - z) * 19)) * max(0, min(1, (1.35 - z) / .4))
        q.append((x + .05 * math.sin(z * 9) * t, y, z if z > 1.25 else 1.25 - (1.25 - z) * .62))
    p = Prop('blanket_slept'); p.take(cloth(q, f, [m()], [46 * 35 + i for i in range(0, 35, 2)], 80, 2.4, .5, seed=23, target=3000, keep=lambda c: c.y > .008), 'blanket')      # the foot is tucked in
    p = Prop('blanket_folded'); [p.box('blanket', (g.uniform(-.004, .004), .022 + k * .034, 0), (.44 - k * .006, .036, .34), .016, 3) for k in range(3)]
    for name, w, pleats in (('curtain_open', .34, 7), ('curtain_drawn', 1.70, 13)):
        p = Prop(name)
        p.sheet('curtain', lambda u, v, w=w, k=pleats: (.020 * math.sin(u * k * 6.283) * (.55 + .6 * v) + .010 * noise.noise(Vector((u * 5, v * 3, 1.))), -.80 * v, w * u + .004 * math.sin(v * 9 + u * 20)), pleats * 10, 12, .0025)
def lockers():
    for name, ajar in (('locker', 0), ('locker_ajar', 38)):
        p = Prop(name); W = .575
        for c, q in (((0, .05, .28), (W, .10, .52)), ((0, 2.09, .29), (W, .02, .58))): p.box('graphite', c, q, .004)
        for x in (-1, 1): p.box('enamel', (x * (W / 2 - .008), 1.09, .29), (.016, 1.98, .58), .003, 1)
        p.box('graphite', (0, 1.09, .008), (W, 1.98, .016), .002, 1); p.box('graphite', (0, .105, .29), (W - .03, .012, .55), .002, 1); p.box('graphite', (0, 1.74, .27), (W - .03, .014, .50), .003, 1)
        keep = p.at; p.at = p.at @ put(-W / 2 + .004, 0, .580) @ rot(0, -ajar) @ put(W / 2 - .004, 0, 0)
        p.door('enamel', -W / 2 + .002, W / 2 - .002, .10, 2.07, 0, .022, .0012, 'steel', 1, 6)
        for k in range(6): p.slab('dark', rrect(.16, .008, .004), .018, .0226, .0004, 1, put(0, .24 + k * .021))
        p.box('alu', (0, 1.62, .0245), (.13, .045, .003), .001, 1); p.at = keep
        if ajar: p.pipe('steel', [(-W / 2 + .02, 1.66, .30), (W / 2 - .02, 1.66, .30)], .009, 10)
    # a jacket and overalls on hangers: a shell with a shoulder line, folds that deepen as they fall
    for name, mat, long_, trim in (('jacket', 'coat', .74, 'orange'), ('overalls', 'overall', 1.12, 'reflect')):
        p = Prop(name); p.pipe('steel', [(-.19, -.075, 0), (0, -.005, 0), (.19, -.075, 0)], .005, 8, .02); p.pipe('steel', [(0, -.005, 0), (0, .045, 0), (.028, .062, 0), (.030, .030, 0)], .003, 6, .02)
        def shell(u, v, s_=1., l=long_):
            a = u * 6.283; y = v * l; sh = min(1., v * 5.5); w = .225 * (.42 + .58 * sh ** .6) * (1 - .10 * v); d = (.050 + .035 * sh) * (1 + .25 * v)
            fold = (.010 * math.sin(a * 5 + v * 2.) + .008 * math.sin(a * 9 + 1.3)) * min(1, v * 1.8) + .012 * noise.noise(Vector((math.cos(a) * 1.4, v * 3.2, math.sin(a) * 1.4 + l)))
            return (math.sin(a) * (w + fold), -.015 - y - .055 * (abs(math.sin(a)) ** 1.6) * (1 - v), math.cos(a) * (d + fold))
        p.sheet(mat, lambda u, v: shell(1 - u, v), 56, 26)
        for q in (-1, 1):
            p.sheet(mat, lambda u, v, q=q: (q * (.205 + .055 * math.sin(v * 1.5) + math.sin(-q * u * 6.283) * (.052 - .012 * v) * (1 + .10 * math.sin(v * 16 + u * 6))), -.085 - v * .56, .012 + math.cos(u * 6.283) * (.044 - .010 * v) * (1 + .12 * math.sin(v * 13 + 2)) + .035 * v), 18, 18)
            p.lathe(trim, [(.041, 0), (.043, .004), (.043, .026), (.041, .030)], 16, put(q * .262, -.655, .047))
        p.pipe('dark' if name == 'jacket' else 'steel', [(0, -.07, .088), (0, -.40, .125), (0, -long_ - .005, .118)], .0035, 6, .1); p.lathe(mat, [(.074, -.045), (.082, -.030), (.078, .0), (.070, .006)], 24, put(0, 0, 0) @ Matrix.Diagonal((1, 1, .72, 1)))
def belongings():
    p = Prop('boots')
    for q, a in ((-1, 6), (1, -9)):
        keep = p.at; p.at = put(q * .075, 0, q * .012, 0, a)
        out = [(.0, -.115), (.034, -.10), (.040, -.03), (.046, .06), (.042, .12), (.018, .158), (0, .165)]; out = out + [(-x * (.86 if z > 0 else 1), z) for x, z in out[-2:0:-1]]
        p.slab('rubber', [(x * 1.08, -z * 1.04) for x, z in out], 0, .026, .004, 2, rot(-90))
        for (y0, s0, z0), (y1, s1, z1) in (((.026, 1., 0), (.075, .97, 0)), ): pass
        p.sheet('leather', lambda u, v: (lambda i, f: ((out[i][0] * (1 - f) + out[(i + 1) % len(out)][0] * f) * (1.02 - .10 * v), .026 + v * (.062 + .02 * (1 - (out[i][1] + .115) / .28)), (out[i][1] * (1 - f) + out[(i + 1) % len(out)][1] * f) * (1 - .12 * v)))(int(u * len(out)) % len(out), u * len(out) % 1), 36, 5)
        p.ball('leather', (0, .078, .075), (.041, .034, .072), 18); p.lathe('leather', [(.046, .07), (.045, .13), (.043, .20), (.047, .245), (.044, .250), (.040, .245), (.038, .14)], 22, put(0, 0, -.055) @ Matrix.Diagonal((1, 1, 1.15, 1)))
        for k in range(5): p.pipe('linen', [(-.030, .115 + k * .024, -.002 - k * .004), (0, .120 + k * .024, .004 - k * .004), (.030, .115 + k * .024, -.002 - k * .004)], .0022, 5, .01, 2)
        p.at = keep
    p = Prop('duffel'); p.lathe('coat', [(0, -.30), (.10, -.298), (.142, -.27), (.150, -.12), (.146, .02), (.152, .16), (.143, .27), (.10, .298), (0, .30)], 26, put(0, .142, 0, 0, 0, 90) @ Matrix.Diagonal((.94, 1, 1.04, 1)))
    for x in (-.13, .13): p.lathe('dark', [(.150, -.016), (.1545, -.014), (.1545, .014), (.150, .016)], 28, put(x, .142, 0, 0, 0, 90) @ Matrix.Diagonal((.94, 1, 1.04, 1)))
    for q in (-1, 1): p.pipe('dark', [(-.13, .25, q * .10), (-.11, .33, q * .05), (.11, .33, q * .05), (.13, .25, q * .10)], .008, 8, .05, 5)
    p = Prop('books'); x = 0
    for k in range(9):
        w, h, d = g.uniform(.014, .042), g.uniform(.17, .235), g.uniform(.12, .16); lean = 0 if k < 7 else -9; c = ('blue', 'red', 'linen', 'leather', 'green', 'coat', 'carton', 'orange', 'graphite')[k]; m = put(x + w / 2, 0, 0, 0, 0, lean)
        p.box('paper', (0, h / 2, -.002), (w - .005, h - .008, d - .006), .001, 1, m); [p.box(c, (q * (w / 2 - .0012), h / 2, 0), (.0024, h, d), .0008, 1, m) for q in (-1, 1)]; p.box(c, (0, h / 2, d / 2 - .001), (w, h, .0028), .0012, 2, m); x += w + (.002 if k < 6 else .016)
    p = Prop('headphones'); p.pipe('dark', [(-.078, .03, 0), (-.082, .12, 0), (-.03, .175, 0), (.03, .175, 0), (.082, .12, 0), (.078, .03, 0)], .0075, 10, .07, 6)
    for q in (-1, 1): p.cyl('graphite', (q * .096, .035, 0), (q * .078, .035, 0), .036, .038, 26, .006); p.lathe('leather', [(.022, 0), (.036, .004), (.040, .012), (.034, .020), (.022, .020)], 26, put(q * .078, .035, 0, 0, 0, q * 90))
    p = Prop('photo_frame'); p.box('wood', (0, .088, .005), (.150, .176, .012), .003, xf=put(0, 0, 0, -12)); p.box('dark', (0, .06, -.028), (.03, .12, .004), .001, 1, put(0, 0, 0, 14))
    p = Prop('stool'); p.lathe('alu', [(0, 0), (.15, 0), (.155, .006), (.15, .014), (.05, .03), (.034, .06), (.034, .30), (.026, .305), (.026, .40), (.06, .42), (.12, .428)], 26)
    p.lathe('seat', [(.0, .425), (.165, .425), (.180, .438), (.182, .462), (.168, .482), (.10, .490), (0, .488)], 34)
    [p.lathe('steel', [(.012, .0145), (.012, .020), (.008, .020), (.008, .028), (0, .028)], 8, put(math.cos(a) * .12, 0, math.sin(a) * .12)) for a in (0, 1.57, 3.14, 4.71)]
galley(); overhead(); coffee(); fridge(); table(); bench(); crockery(); herbs(); board(); safety(); bunks(); lockers(); belongings()
exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), 'aboard_rooms.py')).read())
ship(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets', 'aboard', 'crew_kit.glb'))
