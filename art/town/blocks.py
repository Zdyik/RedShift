"""The blocks people live in: one storey of frontage 15.2 m wide and 3.8 m high in six makes, its street floor, its
roof, and what the big plots add. Origin on the floor at the wall line, z toward the street. The live rooms, their
sliding window (x .22 to 2.42), the door (x -2.17 to -.04), the ladder (x -6.52) and the address plate (x 6.22)
belong to relay_blocks.gd, so those places stay clear; the solid parts sit where relay_housefronts.gd has its colliders."""
import sys
from mason import *
from hull import *
from street import sweep, oval, ring
from line import loft, smooth
H = 3.8
#       skin          bezel         accent     seam         service band
LOOK = [('graphite', 'shell_dark', 'rust', 'amber', 'copper'), ('pearl', 'shell', 'orange', 'cyan', 'coolant'), ('pearl_warm', 'champagne', 'bronze', 'warm', 'brass'), ('ink_blue', 'shell', 'steel', 'cyan', 'coolant'), ('pearl_cool', 'shell', 'graphite', 'neon_white', 'galv'), ('moss', 'shell_dark', 'copper', 'mint', 'copper')]
Z = .34                                  # the face of the shell
FAR = False                              # the same storey for a street away: its shell, its ports and the lit seams
def hole(b, k, P, deep=.32, seam=None, visor=False):
    """A port in the shell: a rolled bezel, a dark throat, a thread of light. P(q) is its outline grown by q."""
    skin, bez, acc, sm, _ = LOOK[k]; b.ink(bez)
    if FAR: b.slab(P(.10), Z, Z + .05, [P(.0)]); b.ink('gasket'); b.skirt([P(.0)], Z - deep, Z + .05, True); return
    b.slab(P(.115), Z, Z + .045, [P(.0)]); b.slab(P(.075), Z + .045, Z + .070, [P(.0)]); b.ink('gasket'); b.skirt([P(.0)], Z - deep, Z + .070, True); b.ink(seam or sm, 3.); b.slab(P(.004), Z - .035, Z - .022, [P(-.016)])
def shell(b, k, x0, x1, y0, y1, holes, roll=.11, thick=.14):
    b.ink(LOOK[k][0]); b.slab(rr(x0, x1, y0 + roll, y1 - roll, .001, 1, 4. if FAR else 1.2), Z - thick, Z, holes); n = max(2, round((x1 - x0) / (4. if FAR else 1.2))); m = 1 if FAR else 4; q = lambda t: (roll * math.sin(t * 1.5708), roll * (1 - math.cos(t * 1.5708)))
    b.curve(lambda u, v: (x0 + (x1 - x0) * u, y1 - roll + q(v)[0], Z - q(v)[1]), n, m); b.curve(lambda u, v: (x0 + (x1 - x0) * u, y0 + roll - q(1 - v)[0], Z - q(1 - v)[1]), n, m)
    if not FAR: b.floor(x0, x1, Z - thick - .1, Z - roll, y1, True, 1.2); b.floor(x0, x1, Z - thick - .1, Z - roll, y0, False, 1.2)
def service(b, k, y0, y1, x0=-7.6, x1=7.6):
    """The recess between two storeys: mains in clamps, a line of light under the lip."""
    acc, sm, pipe = LOOK[k][2:]; m = (y0 + y1) / 2; b.ink('gasket'); b.grid(x0, x1, y0 - .06, y1 + .06, .13, step=4. if FAR else 1.3); b.ink(pipe); b.rod((x0, m - .02, .255), (x1, m - .02, .255), .062, n=5 if FAR else 10, caps=False); b.ink(sm, 3.2); b.block(x0, x1, y1 - .022, y1 - .008, .200, .222, 0)
    if FAR: return
    b.ink('rubber'); b.rod((x0, m + .085, .215), (x1, m + .085, .215), .022, n=6, caps=False)
    for i in range(5): x = x0 + .7 + i * (x1 - x0 - 1.4) / 4; b.ink('steel'); b.block(x - .025, x + .025, m - .13, m + .13, .13, .335, .006); b.ink(acc); b.rod((x + .5, m - .02, .255), (x + .60, m - .02, .255), .066, n=10)
def openings(k, ground):
    R = lambda x0, x1, y0, y1, r: (lambda q: rr(x0 - q, x1 + q, y0 - q, y1 + q, r + q, 2 if FAR else 7, 9. if FAR else 1.2)); C = lambda x, y, r: (lambda q: circ(x, y, r + q, 12 if FAR else 30)); win = R(.14, 2.50, .02, 3.10, .16)
    if ground: return [R(-5.72, -2.42, .46, 2.86, .30), R(-2.24, .04, -.2, 2.90, .22), win, R(2.80, 5.30, .46, 2.86, .30)]
    y0, y1 = .52, 3.02
    return {0: [R(-5.70, -2.36, y0, y1, .42), R(-1.92, -.20, y0, y1, .42), win, R(2.84, 5.28, y0, y1, .42)], 1: [C(-4.93, 1.86, .80), C(-3.06, 1.86, .80), R(-1.92, -.20, y0, y1, .80), win, R(2.84, 5.28, .95, 2.85, .90)], 2: [R(-5.66, -4.14, .30, 3.14, .24), R(-3.86, -2.34, .30, 3.14, .24), R(-1.86, -.24, .30, 3.14, .24), win, R(2.86, 5.26, .30, 3.14, .24)],
            3: [R(-5.86, -2.20, .16, 3.22, .20), R(-2.00, -.10, .16, 3.22, .20), win, R(2.70, 5.40, .16, 3.22, .20)], 4: [R(-5.66 + i * 1.12, -4.76 + i * 1.12, .46, 3.10, .449) for i in range(3)] + [R(-1.60, -.50, .46, 3.10, .54), win] + [R(2.94 + i * 1.22, 3.90 + i * 1.22, .46, 3.10, .479) for i in range(2)], 5: [R(-5.70, -2.36, .62, 2.70, .62), R(-1.92, -.20, .62, 2.70, .62), win, R(2.84, 5.28, .62, 2.70, .62)]}[k]
def plate(b, k):
    """Where the address goes: a dark tablet let into the right-hand pier."""
    b.ink('shell_dark'); b.slab(rr(5.86, 6.60, 1.76, 2.44, .10), Z - .02, Z + .012); b.ink(LOOK[k][3], 2.6); b.slab(rr(5.848, 6.612, 1.748, 2.452, .112), Z - .02, Z + .006)
def back(b, y0=0., y1=H): b.ink('graphite'); [b.block(x - .07, x + .07, y0, y1, .02, Z - .13, 0) for x in (-7.52, 7.52)]
def bay(k, far=False):
    global FAR; FAR = far; b = Mason(f'bay{k}_{"f" if far else "m"}', ground=False); skin, bez, acc, sm, _ = LOOK[k]; hs = openings(k, False); fascia = 3.40; [hole(b, k, P) for P in hs]; back(b)
    if k == 2:                              # the shell between ribs that run the height of the building
        shell(b, k, -7.6, 7.6, .02, 3.78, [P(.0) for P in hs], .03)
        for x, w in ((-7.38, .40), (-5.92, .20), (-4.0, .13), (-2.10, .20), (-.02, .16), (2.66, .16), (5.52, .20), (7.38, .40)): b.ink(bez if w > .15 else acc); b.slab(rr(x - w / 2, x + w / 2, 0, H, .001, 1, .95), Z, Z + (.26 if w > .15 else .12)); b.ink(sm, 2.4); b.block(x - .010, x + .010, 0, H, Z + (.26 if w > .15 else .12), Z + (.268 if w > .15 else .128), 0) if w > .15 else None
        b.ink(acc); [b.block(x0, x1, 3.44, 3.60, Z, Z + .07, .02) for x0, x1 in ((-5.8, -2.24), (-1.98, -.12), (2.76, 5.40))]
    elif k == 3:
        shell(b, k, -7.6, 7.6, .05, fascia, [P(.0) for P in hs], .05); service(b, k, fascia, H + .05)
        for x in (-4.94, -4.02, -3.10, 3.60, 4.50): b.ink('shell'); b.slab(rr(x - .02, x + .02, .16, 3.22, .001, 1, 1.6), .10, Z + .24)
    else: shell(b, k, -7.6, 7.6, .06, fascia, [P(.0) for P in hs]); service(b, k, fascia, H + .06)
    if far: FAR = False; return b
    if k == 0:
        b.ink(acc); b.slab(rr(-7.6, 7.6, .20, .38, .001, 1, 1.2), Z, Z + .012, []); exchanger(b, 4.05, .30, Z, 1.5, .15, 'shell_dark', 'amber'); [b.slab(rr(x - .9, x + .9, 3.10, 3.22, .05), Z, Z + .20) for x in (-4.03, 4.06)]
    elif k == 1:
        for x in (-4.0, ): b.ink('shell'); b.slab(rr(x - .06, x + .06, .5, 3.1, .055), Z, Z + .05); b.ink(sm, 2.6); b.slab(rr(x - .012, x + .012, .7, 2.9, .011), Z + .05, Z + .054)
        b.ink('coolant'); b.rod((5.62, 0, Z + .11), (5.62, H, Z + .11), .055, n=10, caps=False); b.ink('copper'); b.rod((5.76, 0, Z + .09), (5.76, H, Z + .09), .028, n=8, caps=False); b.ink('steel'); [b.block(5.54, 5.81, y - .03, y + .03, Z, Z + .18, .008) for y in (.5, 2.9)]; grab(b, -5.86 + 2.80, .72, .7)
    elif k == 4: b.ink('shell'); b.slab(rr(-5.92, 5.52, .10, .22, .055, 4, 1.2), Z, Z + .10); vent(b, 6.23, .86, .9, .40, 'graphite')
    elif k == 5:                            # eyelids over the ports and struts across the piers
        for x0, x1 in ((-5.86, -2.20), (-2.06, -.06), (2.70, 5.42)): c, w = (x0 + x1) / 2, (x1 - x0) / 2; b.ink(bez); f = lambda u, v, c=c, w=w: (c + w * math.sin((u - .5) * 3.0) * 1.0, 2.38 + .52 * math.cos((u - .5) * 2.9) + .03 * v, Z + .02 + .40 * v * math.cos((u - .5) * 2.6)); b.curve(f, 14, 3, True); b.ink(sm, 2.6); b.pipe([f(u, .98) for u in np.linspace(.04, .96, 13)], .010, 5, .001, 1)
        b.ink(acc); [b.rod((x, .1, Z + .07), (x + d, 3.3, Z + .07), .035, n=8) for x, d in ((-7.28, .5), (7.28, -.5))]
    plate(b, k); b.ink(acc); b.slab(rr(-7.12, -5.94, .10, .16, .02), Z - .13, Z + .01); vent(b, 6.23, 1.16, .80, .5, 'gunmetal') if k in (0, 3) else None; hatch(b, 6.23, .98, .66, .86, skin, None) if k in (1, 5) else None; return b
def street_floor(k):
    b = Mason(f'bay{k}_g', ground=False); skin, bez, acc, sm, _ = LOOK[k]; hs = openings(k, True); [hole(b, k, P) for P in hs]; back(b); shell(b, k, -7.6, 7.6, .0, 3.42, [P(.0) for P in hs], .05); service(b, k, 3.42, H + .06); plate(b, k)
    b.ink('graphite'); [b.block(x0, x1, .0, .34, Z - .02, Z + .07, .02) for x0, x1 in ((-7.58, -2.42), (2.58, 7.58))]; b.ink(sm, 2.6); [b.block(x0, x1, .34, .352, Z + .02, Z + .06, 0) for x0, x1 in ((-5.9, -2.44), (2.6, 7.5))]
    reach = 1.45 if k < 2 else 1.87         # two canopies, clear of the sliding window
    for c, w in ((-2.782, 5.688), (3.984, 2.77)): wing(b, c - w / 2 - .06, c + w / 2 + .06, 3.16, Z, Z + reach + .06, 'shell' if k != 0 else 'rust', 'soft', .20, lamps=2 if w < 3 else 3, rise=.10); b.ink('steel'); [b.rod((c + s * w * .36, 3.74, .30), (c + s * w * .36, 3.30, Z + reach * .72), .014, n=6) for s in (-1, 1)]
    for x in (-5.91, -2.33, .09, 2.64, 5.47): b.ink('shell_dark'); b.block(x - .085, x + .085, .0, 2.956, Z, .51, .05); b.ink(acc); b.block(x - .05, x + .05, .02, .42, .50, .530, .02)
    for x in (-2.33, .09): b.ink('warm', 5.); b.slab_ = 0; T = b.T; b.T = T @ put(x, 2.28, .51); b.slab(rr(-.03, .03, -.24, .24, .029), 0, .022); b.T = T
    if k in (4, 5):
        for x in (-5.908, 2.71, 5.405): sweep(b, [(x, 0., .491, 1.15), (x, .3, .491, .9), (x, 2.1, .491, .78), (x, 2.9, .491, 1.2)], oval(.19, .17, 18), 'shell' if k == 4 else 'copper')
    if k in (0, 1, 5): b.ink('shell_dark'); b.block(6.576, 6.656, 3.49, 3.58, .30, 1.67, .03); [b.rod((6.616, 3.5, z), (6.616, 3.12, z), .016, n=6) for z in (.871, 1.461)]; T = b.T; b.T = T @ put(6.616, 2.871, 1.178, 0, 90); b.slab(rr(-.60, .60, -.265, .265, .10), -.054, .054); b.ink(sm, 3.); b.slab(rr(-.606, .606, -.271, .271, .106), -.006, .006); b.T = T
    vent(b, 6.23, .74, 1.0, .46, 'gunmetal'); return b
def tank(b, x, z, r, y0, y1, ink='foil'):
    """A cistern on four legs, domed at both ends and wrapped against the cold."""
    h = y1 - y0; e = r * .55; prof = [(r * math.sin(a), y0 + e - e * math.cos(a)) for a in np.linspace(0, math.pi / 2, 7)] + [(r * math.cos(a), y1 - e + e * math.sin(a)) for a in np.linspace(0, math.pi / 2, 7)]
    with b.at(x, 0, z):
        b.ink(ink); b.lathe(prof, 30, smooth=60); b.ink('shell'); [b.lathe([(r, y - .06), (r + .035, y - .03), (r + .035, y + .03), (r, y + .06)], 30) for y in (y0 + e, (y0 + y1) / 2, y1 - e)]; b.lathe([(.30, y1 - .06), (.30, y1 + .12), (.2, y1 + .18), (0, y1 + .18)], 18); b.ink('gunmetal'); q = r * .72
        for s in (-1, 1):
            for t in (-1, 1): b.rod((s * q, 0, t * q), (s * q, y0 + e, t * q), .08, n=10)
            b.rod((s * q, .25, -q), (s * q, y0 + .1, q), .04, n=8); b.rod((-q, .25, s * q), (q, y0 + .1, s * q), .04, n=8)
        b.ink('coolant'); b.pipe([(0, y0 + .02, 0), (0, .3, 0), (r * .9, .3, 0), (r * .9, .0, 0)], .07, 10, .2); b.ink('neon_red', 5.); b.ball(0, y1 + .24, 0, .06, 8)
def pod_box(b, x, y, z, w, h, d, k, lit=True, n=None):
    """A closed module on a roof: rolled edges, a row of ports, a band of light at its foot."""
    skin, bez, acc, sm, _ = LOOK[k]; R = min(.45, d * .3); y1 = y + h
    with b.at(x, 0, z + d / 2):
        with b.round(w, d, R):
            L = b.around; q = .22; m = max(8, int(L / .8)); b.ink(skin); b.grid(-L / 2, L / 2, y + .12, y1 - q, 0, step=.9); b.curve(lambda u, v: (-L / 2 + L * u, y1 - q + q * math.sin(v * 1.5708), -q + q * math.cos(v * 1.5708)), m, 4); b.ink('gasket'); b.grid(-L / 2, L / 2, y, y + .12, -.10, step=1.2); b.ink(sm, 2.8); b.block(-L / 2, L / 2, y + .085, y + .10, -.04, -.015, 0)
            if lit and h > 1.6:
                n = n or max(2, int((w - 2 * R) / 1.5))
                for i in range(n):
                    c = (i - (n - 1) / 2) * (w - 2 * R) / n; ww = min(.95, (w - 2 * R) / n * .66); P = lambda g, c=c: rr(c - ww / 2 - g, c + ww / 2 + g, y + h * .28 - g, y + h * .74 + g, ww * .45 + g); b.ink(bez); b.slab(P(.09), .0, .05, [P(0)]); b.ink('soft' if (i * 7 + int(h * 10) + k) % 4 else 'cool', 1.5); b.slab(P(.0), .004, .010)
        b.ink('graphite'); P = [(p, -q_) for p, q_ in rr(-w / 2 + .12, w / 2 - .12, .12, d - .12, max(.05, R - .1), 6, 2.)]
        with b.at(0, y1, 0, -90): b.slab([(p, -q_) for p, q_ in P], -.04, 0.)
def parapet(b, k):
    skin, bez, acc, sm, _ = LOOK[k]
    for x, w in ((.81, 13.55), (-7.31, .52)): b.ink(skin); b.block(x - w / 2, x + w / 2, 0, .56, -.347, -.02, .02); b.ink('shell' if k != 4 else 'shell_dark'); loft(b, x - w / 2 - .02, x + w / 2 + .02, [(-.40, .56), (.04, .56), (.09, .62), (.06, .70), (-.18, .735), (-.40, .70), (-.44, .63)], 1.2, .06); b.ink(sm, 3.); b.block(x - w / 2 + .1, x + w / 2 - .1, .535, .548, .0, .03, 0)
    b.ink('shell_dark'); b.block(-5.93, 7.14, -.12, .16, .04, .62, .06); b.ink(acc); b.block(-5.9, 7.1, .16, .20, .06, .70, .015); b.ink('graphite'); b.floor(-7.5, 7.5, -11.3, -.35, .035, True, 2.)
def roof(k):
    b = Mason(f'bay{k}_t', ground=False); parapet(b, k); skin, bez, acc, sm, _ = LOOK[k]
    if k in (0, 1): tank(b, 3.1 if k == 0 else -2.25, -2.53, 1.45, 2.45, 6.45, 'foil' if k == 0 else 'shell'); radwing(b, -2.6 if k == 0 else 3.4, -3.4, .04, 3, 1.2, 2.2, 90)
    elif k in (2, 4):
        n = 4 if k == 2 else 2
        for j in range(n): pod_box(b, .48, .04 + j * 2.64, -2.446, 9.1 - j * 1.91, 2.60, 2.859 - .31 * j, k)
        if k == 2: spire(b, .48, -2.44, 10.56, 5.9)
        else: radome(b, .48 - 1.6, -2.45, 5.28, .8); array(b, 2.4, -2.45, 5.28, 1.0)
    else:
        for j in range(2):
            h = 6.039 - j * 2.68 if k == 3 else 2.61 + j * 1.16; x = -2.02 + j * 4.76; pod_box(b, x, .04, -2.36, 4.71, h - .04, 2.92, k, False); radiator(b, x, .5, 3.6, h - 1.1, -.92, 'fin', .09); b.ink(sm, 3.); b.block(x - 1.8, x + 1.8, h - .34, h - .32, -.90, -.885, 0)
    return b
def shop(k):
    """A double shop bay of the big plots, 6.54 m wide."""
    b = Mason(f'shop{k}', ground=False); skin, bez, acc, sm, _ = LOOK[k]; front = 1.794 if k < 2 else 1.52
    for s in (-1, 1): x = s * 1.637; P = lambda q, x=x: rr(x - 1.30 - q, x + 1.30 + q, .46 - q, 2.86 + q, .30 + q, 6, 1.2); hole(b, k, P)
    shell(b, k, -3.27, 3.27, .0, 3.42, [(lambda x: rr(x - 1.30, x + 1.30, .46, 2.86, .30, 6, 1.2))(s * 1.637) for s in (-1, 1)], .05); b.ink('graphite'); b.block(-3.25, 3.25, 0, .32, Z - .02, .49, .02); b.ink(sm, 2.6); b.block(-3.2, 3.2, .32, .332, Z + .02, .47, 0); wing(b, -3.2, 3.2, 3.16, Z, front + .02, 'shell' if k else 'rust', 'soft', .22, lamps=4); service(b, k, 3.42, H, -3.27, 3.27)
    for x in (-3.24, 0., 3.24): b.ink('shell_dark'); b.block(x - .16, x + .16, 0, 3.4, Z, .655, .07); b.ink('warm', 5.); T = b.T; b.T = T @ put(x, 2.08, .655); b.slab(rr(-.035, .035, -.30, .30, .034), 0, .02); b.T = T
    return b
def crown(k):
    """What stands on the roof of a big plot."""
    b = Mason(f'crown{k}', ground=False); n = [1, 2, 4, 3, 2, 2][k]; rise = 3.62 if k != 2 else 3.91
    for j in range(n): pod_box(b, 0, rise * j, 0, 22 - j * 4.1, rise - .02, 12 - j * 2.42, k, n=int((22 - j * 4.1) / 2.2))
    h = n * rise
    if k in (0, 1, 5): keep = b.T; b.T = keep @ put(0, h, 0); [tank(b, s * 5.72, 0, 2.02, 2.5, 8.1, 'foil' if k == 0 else ('shell' if k == 1 else 'foil_silver')) for s in (-1, 1)]; b.T = keep
    elif k == 2:
        for j in range(-2, 3): y = 7.48 - abs(j) * 2.14; b.ink('bronze'); b.slab(rr(1.46 * j - .38, 1.46 * j + .38, h, h + y, .30, 6, 2.), -.55, .55); b.ink('warm', 3.); b.slab(rr(1.46 * j - .02, 1.46 * j + .02, h + .2, h + y - .3, .018, 2, 3.), .55, .56)
        spire(b, 0, 0, h + 7.4, 5.)
    else:
        for j in (-1, 1): pod_box(b, j * 3.8, h, 0, 5.72, 3.10, 3.2, k, False); radiator(b, j * 3.8, h + .4, 4.6, 2.3, 1.62, 'fin', .12)
    return b
def corner():
    """A metre of the rounded edge of a tall block, stretched to its height, with a thread of light each side."""
    b = Mason('corner', ground=False); r = .62; b.ink('shell_dark'); b.lathe([(r, 0), (r, 1.)], 20); b.ink('shell'); [b.lathe([(r + .03, 0), (r + .03, 1.)], 5, 62) for _ in ()]
    for a in range(4):
        with b.at(0, 0, 0, 0, a * 90 + 14): b.ink('pearl_cool'); b.lathe([(r + .035, 0), (r + .035, 1.)], 7, 58)
        with b.at(0, 0, 0, 0, a * 90): b.ink('neon_white', 2.4); b.lathe([(r + .012, 0), (r + .012, 1.)], 1, 4)
    return b
PLANS = [(24., 18.), (16.4, 18.), (24., 26.), (24., 22.), (16.4, 22.), (19.6, 22.), (19.6, 14.), (34., 34.), (32., 34.), (36., 38.), (40., 40.), (52., 50.), (64., 62.), (74., 72.), (80., 80.)]
def about(b, w, d, k=1.): return b.round(w + k * 2, d + k * 2 + .5, 1.6 + k)
def collar(w, d):
    """A service ring round a tower: a shell gallery that stands out over the storeys below, with its light under it."""
    b = Mason(f'collar_{w:g}x{d:g}', ground=False)
    with b.at(0, 0, .34 + .9):
        with about(b, w, d, .9):
            L = b.around; n = int(L / 1.4); pf = smooth([(-.9, -.10), (-.35, -.06), (.0, .32), (.06, .95), (.0, 1.55), (-.25, 1.82), (-.9, 1.90)], 2); b.ink('shell'); m = len(pf) - 1; b.curve(lambda u, v: (-L / 2 + L * u, pf[int(round(v * m))][1], pf[int(round(v * m))][0]), n, m); b.ink('gasket'); b.block(-L / 2, L / 2, .62, 1.22, .035, .07, 0); b.ink('soft', 2.); q = int(L / 2.6); [b.slab(rr(-L / 2 + (i + .5) * L / q - .9, -L / 2 + (i + .5) * L / q + .9, .72, 1.12, .19, 3, 3.), .07, .078) for i in range(q)]; b.ink('cyan', 3.6); b.block(-L / 2, L / 2, .02, .06, -.30, -.24, 0); b.ink('neon_white', 2.4); b.block(-L / 2, L / 2, 1.80, 1.83, -.25, -.20, 0)
    return b
def cap(w, d):
    """The top of a tower: a rolled rim that leans in, fins behind it, masts at two corners."""
    b = Mason(f'cap_{w:g}x{d:g}', ground=False)
    with b.at(0, 0, .34 + .35):
        with about(b, w, d, .35):
            L = b.around; n = int(L / 1.4); pf = smooth([(-.35, -.30), (.06, -.10), (.12, .7), (-.02, 1.7), (-.42, 2.3), (-.95, 2.42), (-1.1, 2.2)], 2); m = len(pf) - 1; b.ink('shell_dark'); b.curve(lambda u, v: (-L / 2 + L * u, pf[int(round(v * m))][1], pf[int(round(v * m))][0]), n, m); b.ink('shell'); q = int(L / 1.9); [b.block(-L / 2 + (i + .5) * L / q - .07, -L / 2 + (i + .5) * L / q + .07, -.1, 2.0, -.05, .30, .03) for i in range(q)]; b.ink('neon_white', 3.2); b.block(-L / 2, L / 2, 2.40, 2.44, -.80, -.72, 0); b.ink('cyan', 3.); b.block(-L / 2, L / 2, -.22, -.18, -.12, -.06, 0)
    for x, z, h in ((-w / 2 + 1.4, -1.6, 9.), (w / 2 - 1.6, -d + 1.8, 6.)): spire(b, x, z, 1.8, h)
    return b
def cope():
    """A metre of the lip between two storeys, stretched to the length of the wall."""
    b = Mason('cope', ground=False); b.ink('shell_dark'); prof = [(.27, -.40), (.44, -.36), (.58, -.24), (.62, -.12), (.58, -.02), (.27, -.01)]
    b.curve(lambda u, v: (u - .5, prof[int(round((1 - v) * 5))][1], prof[int(round((1 - v) * 5))][0]), 1, 5); b.ink('neon_white', 2.6); b.block(-.5, .5, -.405, -.39, .30, .33, 0); b.ink('coolant'); b.rod((-.5, -.52, .36), (.5, -.52, .36), .055, n=8, caps=False); return b
def gallery():
    """An outside stair from one storey to the next: a grated landing, a straight flight, glass and a rail."""
    b = Mason('gallery', ground=False); b.ink('graphite'); b.block(-2.4, 2.4, .02, .18, .45, 2.19, .03); b.ink('perf_dark'); b.floor(-2.34, 2.34, .50, 2.14, .184); b.ink('cyan', 3.); b.block(-2.36, 2.36, .09, .105, 2.19, 2.20, 0); b.ink('shell'); loft(b, -2.42, 2.42, [(2.12 + z, 1.24 + y) for z, y in oval(.045, .03, 10)], 1.2, .05); b.rod((-2.36, 1.24, .5), (-2.36, 1.24, 2.12), .03, n=8); b.rod((2.36, 1.24, .5), (2.36, 1.24, 2.12), .03, n=8)
    for i in range(4): b.pane(-2.36 + i * 1.18 + .02, -2.36 + (i + 1) * 1.18 - .02, .22, 1.20, 2.12, '#a8c0c4', .22)
    b.ink('steel'); [b.block(x - .02, x + .02, .18, 1.24, 2.09, 2.13, .005) for x in np.linspace(-2.36, 2.36, 5)]; a, c = np.array([1.5, .18, 0]), np.array([-1.5, 3.86, 0])
    for z in (.781, 1.618): b.ink('shell'); q = [(z - .035, -.15), (z + .035, -.15), (z + .035, .12), (z - .035, .12)]; b.run([(-.035, -.16), (.035, -.16), (.035, .12), (-.035, .12)], a + (0, 0, z), c + (0, 0, z)); b.pipe([tuple(a + (.1, 1.0, z)), tuple(c + (0, 1.0, z))], .022, 8)
    for j in range(17): p = a + (c - a) * (j + .7) / 17.4; b.ink('perf_dark'); b.block(p[0] - .13, p[0] + .13, p[1] - .03, p[1], .82, 1.58, .004); b.ink('amber', 1.8); b.block(p[0] + .125, p[0] + .133, p[1] - .02, p[1] - .012, .84, 1.56, 0)
    return b
MAKE = {**{f'bay{k}': (lambda k=k: [bay(k), bay(k, True), street_floor(k), roof(k)]) for k in range(6)}, **{f'big{k}': (lambda k=k: [shop(k), crown(k)]) for k in range(6)}, 'rest': lambda: [cope(), gallery(), corner()], 'tops': lambda: [g(*q) for q in PLANS for g in (collar, cap)]}
if __name__ == '__main__':
    names = sys.argv[1:] or list(MAKE); spp = int(os.environ.get('SPP', 32)); made = []
    for n in names:
        for b in MAKE[n](): b.save(spp, 3.); made.append(b.name)
    open(f'{WORK}/out/made.txt', 'w').write(' '.join(made))
