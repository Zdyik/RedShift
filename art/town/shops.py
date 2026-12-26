"""The shops of the trade canyon as the station builds them. Each is what goes round and over a walk-in shop
(relay_blocks.gd): the ground floor keeps its own door and window, and everything here starts above them or outside
the walls. Pressure modules, vaults, lattices and glass, nine of them and no two put together alike."""
import sys
from mason import *
from fittings import *
from hull import *
def lit(b, h, kind=0, back=-.95):
    """What shows behind a port whose room is not modelled whole: a lamp left on, a shelf, a blind half down."""
    x0, x1, y0, y1 = h; W, H = x1 - x0, y1 - y0; g = random.Random(int(abs(x0) * 97 + y0 * 31)); wall = g.choice(['shell_warm', 'shell_warm', 'pearl_warm', 'plum', 'moss', 'rust']); b.ink('shell_dark' if kind == 1 else wall); b.reveal(x0, x1, y0, y1, -.10, back, 1.); b.grid(x0, x1, y0, y1, back, step=.5)
    if kind == 1: return
    lamp = 'warm' if kind == 0 else 'cool'; x = x0 + W * g.uniform(.25, .75)
    if g.random() < .5: b.ink(lamp, 5.); b.ball(x, y1 - H * .26, -.55, .085, 10); b.ink('brass'); b.rod((x, y1, -.55), (x, y1 - H * .24, -.55), .006, n=4, caps=False)
    else: b.ink(lamp, 5.); b.block(x0 + W * .15, x1 - W * .15, y1 - .035, y1 - .02, -.62, -.56, 0)
    b.ink('shell'); s = y0 + H * .40; b.block(x0 + .02, x1 - .02, s - .012, s + .012, back, back + .24, 0); k = x0 + .06
    while k < x1 - .12:
        t = g.uniform(.03, .08); v = g.uniform(.10, .26)
        if g.random() < .75: b.mix(g.choice(['#a8452f', '#d9d2c2', '#2f5f86', '#c9923a', '#4d6b4a', '#6d4a72', '#20262e']), .6); b.block(k, k + t, s + .012, s + .012 + v, back + .03, back + .20, .004, )
        k += t + g.uniform(.004, .05)
    if g.random() < .4: q = g.uniform(.25, .6); b.ink('cloth_cream' if g.random() < .6 else 'seat_sage'); b.curve(lambda u, v: (x0 + W * q * u, y0 + H * v, -.22 + .025 * math.sin(u * 24)), 14, 2, True)
    elif g.random() < .5: b.ink('shell'); n = int(H / .085); [b.box((x0 + x1) / 2, y1 - (i + .5) * .085, -.20, W, .006, .055, 0) for i in range(int(n * g.uniform(.2, .6)))]
def spine(b, at, y0, y1, seam, code, pipe='coolant', accent='orange', w=1.9):
    """The service spine up a flank: mains, a ladder and the number of the block, let into a raised frame."""
    x0, x1 = at - w / 2, at + w / 2; b.ink('graphite'); b.slab(rr(x0, x1, y0 + .1, y1 - .1, .22, 5, 1.4), .02, .10); b.ink('shell'); b.slab(rr(x0 - .10, x1 + .10, y0, y1, .32, 5, 1.4), .0, .22, [rr(x0, x1, y0 + .1, y1 - .1, .22, 5, 1.4)]); b.ink(seam, 3.2); b.slab(rr(x0 + .012, x1 - .012, y0 + .112, y1 - .112, .21, 5, 1.4), .20, .21, [rr(x0 + .03, x1 - .03, y0 + .13, y1 - .13, .19, 5, 1.4)])
    for i, (r, p) in enumerate(((.11, pipe), (.055, 'copper'), (.055, 'galv'))): q = x0 + .26 + i * .22; b.ink(p); b.pipe([(q, y0 + .25, .10), (q, y0 + .25, .24), (q, y1 - .25 - i * .1, .24), (q, y1 - .25 - i * .1, .10)], r, 10, .12)
    n = int((y1 - y0) / 1.5); b.ink('steel'); [b.block(x0 + .10, x0 + .84, y0 + .8 + i * 1.5, y0 + .86 + i * 1.5, .10, .30, .01) for i in range(n - 0)]; b.ink(accent); [b.rod((x1 - .58, y0 + .4 + i * .36, .24), (x1 - .18, y0 + .4 + i * .36, .24), .014, n=6) for i in range(int((y1 - y0 - .7) / .36))]; b.ink('steel'); [b.rod((x1 - .60 + q, y0 + .3, .24), (x1 - .60 + q, y1 - .3, .24), .018, n=7) for q in (0, .44)]
def number(b, text, x, y, high, ink='graphite'): b.letters(text, x, y, .002, high, 'barlow-condensed-700', ink, ink, .022, 'c', .02, fine=3)
def fill_ports(b, xs, y, w, h, ink_trim, g, seam='warm', r=None, round_=False, odds=(.62, .84), clear=()):
    out = []
    for x in xs:
        if any(abs(x - c) < 1.05 + w / 2 + .2 for c in clear): continue
        q = port(b, x, y, w, h, r, ink_trim, seam, round_=round_); t = g.random(); lit(b, q, 0 if t < odds[0] else (1 if t < odds[1] else 2)); out.append(q)
    return out
def ground(b, w, d, ink='pearl', trim='shell', accent='orange', code='C14', seed=0, seam='cyan', front='graphite'):
    """Side and back of the ground floor, the two frames at the front, and the collar everything above stands on."""
    g = random.Random(seed); H = 3.72; o = .05
    for s in (-1, 1):
        with b.at(s * (w / 2 + o), 0, 0, 0, 90 * s):
            a, c = (4.72, d) if s > 0 else (-d, -4.72); D = 1 if s > 0 else -1; m = (a + c) / 2; b.ink(ink); b.grid(a, c, .34, H, 0); b.ink('gunmetal'); b.block(a, c, 0, .34, -.02, .07, .02); b.ink(seam, 2.8); b.block(a + .05, c - .05, .36, .375, .0, .02, 0)
            radiator(b, m + D * 1.6, .62, 2.4, 1.9); hatch(b, m - D * .7, 1.25, .8, 1.25, ink, 'COOLANT', accent); stencil(b, f'DK2  {code}', m - D * 2.6, 2.75, .20, z=.003); stencil(b, 'LIFT POINT', m - D * 2.6, 2.55, .08, z=.003); [exchanger(b, m - D * 2.6 + q, 1.55, 0, 1.0, .21) for q in (0,)]; vent(b, m + D * 1.6, 3.05, 1.4, .42)
            for k, (r, p) in enumerate(((.075, 'coolant'), (.04, 'copper'), (.03, 'rubber'))): b.ink(p); b.pipe([(a + .1, 3.42 - k * .13, .13), (c - .35 - k * .12, 3.42 - k * .13, .13), (c - .35 - k * .12, .2, .13)] if s > 0 else [(c - .1, 3.42 - k * .13, .13), (a + .35 + k * .12, 3.42 - k * .13, .13), (a + .35 + k * .12, .2, .13)], r, 9, .16)
            b.ink('steel'); [b.box(a + .8 + i * 1.6, 3.28, .10, .05, .42, .20, .01) for i in range(int((c - a - 1.2) / 1.6))]; b.ink('soft', 4.); [b.block(a + 1. + i * 2.4, a + 2.2 + i * 2.4, 3.60, 3.63, .02, .07, 0) for i in range(int((c - a - 1) / 2.4))]
    with b.at(0, 0, -d - o, 0, 180):
        b.ink(ink); b.grid(-w / 2 - o, w / 2 + o, .34, H, 0); b.ink('gunmetal'); b.block(-w / 2, w / 2, 0, .34, -.02, .07, .02); x = -w * .24; b.ink(trim); b.slab(rr(x - 1.35, x + 1.35, .06, 2.95, .55), .0, .10, [rr(x - 1.12, x + 1.12, .16, 2.72, .45)]); b.ink('shell_dark'); b.slab(rr(x - 1.13, x + 1.13, .15, 2.73, .45), .0, .04); b.ink('gasket'); b.block(x - .006, x + .006, .2, 2.7, .04, .046, 0); [grab(b, x + q, 1.4, .7, True, accent) for q in (-.30, .30)]; b.ink('neon_yellow', 2.4); b.slab(rr(x - 1.22, x + 1.22, .10, 2.83, .50), .10, .106, [rr(x - 1.19, x + 1.19, .13, 2.80, .48)]); stencil(b, 'GOODS IN', x, 3.12, .16, z=.003)
        [exchanger(b, w * .10 + i * 1.45, 2.75, 0, 1.0, .22) for i in range(2)]; radiator(b, w * .24, .62, 3.0, 1.45); hatch(b, w * .02, 1.25, .7, 1.0, ink, 'POWER', accent); [grab(b, w * .45, .8 + i * .42, .36, False, accent) for i in range(7)]
    for s in (-1, 1): rib(b, s * (w / 2 + .13), 0, 3.62, .20, .22, trim, False, .50)
    P = [(p[0], p[1]) for p in rr(-w / 2 - .14, w / 2 + .14, -.16, d + .14, .5, 8, .8)]
    with b.at(0, 3.70, 0, -90): b.ink(front); b.slab(P, 0, .22)
    b.ink(seam, 3.); b.block(-w / 2 + .3, w / 2 - .3, 3.80, 3.815, .155, .165, 0)
def marquee(b, w, text, font, face, high=.62, ink='shell', lamp='warm', can='shell_dark', z=1.02, fit=None, out=2.0, lamps=None): wing(b, -w / 2 - .25, w / 2 + .25, 3.44, -.10, out, ink, lamp, .20, lamps=lamps); return stand_letters(b, text, 0, 3.66, z, high, font, face, fit or w - 1.6, can)
def top(b, w, d, y): roofdeck(b, w, d, 1.8, y)

def noodle():
    """Orbit Noodles: four warm modules with a galley window across the first and round ports above."""
    b = Mason('noodle'); w, d = 13., 14.; R = 2.0; H = 3.42; n = 4; y = 3.92; g = b.rng; ground(b, w, d, 'pearl_warm', 'copper', 'orange', 'N01', 3, 'amber'); marquee(b, w, 'ORBIT NOODLES', 'rubik-800', 'neon_white', .60, 'shell_warm', 'warm', 'rust'); [orb(b, -w / 2 + 1. + i * (w - 2) / 8, 2.92 - .10 * (i % 2), 1.35, .15, 'warm', 3.4) for i in range(9)]; T = y + n * H; core(b, w, d, 3.8, T, 4.6, 2.5)
    with b.round(w, d, R):
        L = b.around; a = w / 2 - R; q = a + math.pi / 2 * R; sp = [q + 1.35, -q - 1.35]; [spine(b, s, y + .30, T - .1, 'amber', 'N01', 'copper') for s in sp]; [number(b, 'N01', s * (q + 7.2), y + 2 * H + .5, 1.5, 'shell_dark') for s in (-1, 1)]
        for f in range(n):
            y0 = y + f * H; c = y0 + H / 2; hs = []
            if f == 0: hs.append(port(b, 0, c, 2 * a - .4, 1.75, .85, 'copper', 'amber', coat=.18))
            else: hs += [port(b, -a + .95 + i * (2 * a - 1.9) / 3, c, 1.62, 1.62, None, 'copper', 'amber', coat=.18, round_=True) for i in range(4)]
            hs += fill_ports(b, [a + 1.55 * R / 2 + .02, -(a + 1.55 * R / 2 + .02)], c, 1.30, 1.30, 'copper', g, 'amber', None, True, (.95, .99)); hs += fill_ports(b, [s * (q + 1.6 + i * 2.25) for i in range(4) for s in (-1, 1)] + [L / 2 - 2.4, L / 2 + 2.4 - L], c, 1.35, 1.35, 'shell_warm', g, 'amber', None, True, clear=sp + ([q + 7.2, -q - 7.2, q + 6., -q - 6.] if f == 2 else []))
            pod(b, y0, H, hs, ('rust', 'sand', 'pearl_warm', 'sand')[f]); band(b, y0, .50, .52, 'amber', 'copper')
            for x in (-q - .2, q + .2): grab(b, x, c, .7, True)
            stencil(b, f'N01-{f + 2}', a + .55, y0 + .62, .15, z=.003); vent(b, L / 2 if f % 2 else L / 2 - .01, c, 1.6, .8)
        band(b, T, .44, .52, 'amber', 'copper')
    for f in range(n): rooms(b, -a - .1, a + .1, y + f * H, H, ['grill', 'karaoke', 'books', 'salon'][f], 11 + f, 4.4)
    finsign(b, ['t_izakaya', 't_karaoke', 't_books', 't_hair'], w / 2 - 1.15, y + .85, .05, 1.8, .74, ink='shell_warm', seam='amber'); T += .24; roofdeck(b, w, d, R, T, seam='amber'); holo(b, 'h_noodle', -1.0, T + 1.35, -1.6, 7.0, 1.7, feet=1.1); sphere_tank(b, 3.6, -9.6, T, 1.0); sphere_tank(b, 1.0, -10.6, T, .8, 'foil_silver'); radwing(b, -3.0, -7.6, T, 4, 1.4, 2.2)
    for i in range(3):
        with b.at(-4.4 + i * 1.0, T, -11.2): b.ink('copper'); b.lathe([(.30, 0), (.30, 1.5 + i * .3), (.36, 1.55 + i * .3), (.36, 1.75 + i * .3), (.28, 1.75 + i * .3), (.26, 1.3)], 20); b.ink('gunmetal'); [b.lathe([(.305, .3 + q * .5), (.33, .32 + q * .5), (.33, .37 + q * .5), (.305, .39 + q * .5)], 20) for q in range(3)]
    return b
def bubble(b, x, y, r, trim='shell', seam='cyan'):
    """A blown dome of glass in a heavy ring: a chair fits in it."""
    b.ink(trim); b.slab(circ(x, y, r + .20, 44), 0, .07, [circ(x, y, r, 44)]); b.slab(circ(x, y, r + .11, 44), .07, .11, [circ(x, y, r, 44)]); b.ink('gasket'); b.skirt([circ(x, y, r, 44)], -.24, .11, True); b.ink(seam, 3.2); b.slab(circ(x, y, r + .012, 44), .085, .10, [circ(x, y, r - .012, 44)])
    n, m = 28, 8; P, N, U = [], [], []
    for j in range(m + 1):
        t = math.pi / 2 * j / m
        for i in range(n + 1): a = 2 * math.pi * i / n; k = (math.cos(a) * math.cos(t), math.sin(a) * math.cos(t), math.sin(t)); P.append((x + k[0] * r * .99, y + k[1] * r * .99, .02 + k[2] * r * .62)); N.append((k[0] * .62, k[1] * .62, k[2])); U.append((a, t))
    w_ = n + 1; I = [q for j in range(m) for i in range(n) for q in ((j * w_ + i, j * w_ + i + 1, (j + 1) * w_ + i + 1), (j * w_ + i, (j + 1) * w_ + i + 1, (j + 1) * w_ + i))]; b.add(P, N, I, U, GLASS, np.tile([*hx('#a9c4d0'), 0.], (len(P), 1)), np.tile([.05, .12, 0, .5], (len(P), 1))); bolts(b, [(x + math.cos(a) * (r + .155), y + math.sin(a) * (r + .155), .07) for a in np.arange(0, 6.2, 6.2832 / 16)], .012); return (x - r * .72, x + r * .72, y - r * .72, y + r * .72)
def wash():
    """Rinse Cycle: blown windows, and the rinse itself standing in two lit columns up the front."""
    b = Mason('wash'); w, d = 11., 14.; R = 2.2; H = 3.1; n = 4; y = 3.92; g = b.rng; ground(b, w, d, 'pearl_cool', 'shell', 'blue', 'R24', 5, 'cyan'); marquee(b, w, 'RINSE CYCLE', 'rubik-800', 'cyan', .58, 'shell', 'cool', 'shell_dark'); T = y + n * H; core(b, w, d, 3.8, T, 4.2, 2.7)
    with b.round(w, d, R):
        L = b.around; a = w / 2 - R; q = a + math.pi / 2 * R; sp = [q + 5.2, -q - 5.2]; [spine(b, s, y + .30, T - .1, 'cyan', 'R24', 'coolant', 'blue') for s in sp]
        for f in range(n):
            y0 = y + f * H; c = y0 + H / 2; hs = [bubble(b, x, c, 1.02, 'shell') for x in ((-2.25, 0, 2.25) if f % 2 == 0 else (-1.15, 1.15, 3.3))]; hs += fill_ports(b, [s * (q + 1.3 + i * 2.1) for i in range(5) for s in (-1, 1)] + [L / 2 - 1.8, L / 2 + 1.8 - L], c, .95, 1.55, 'shell', g, 'cyan', .46, clear=sp)
            pod(b, y0, H, hs, ('ink_blue', 'pearl_cool', 'pearl', 'pearl_cool')[f], .34); band(b, y0, .50, .50, 'cyan', 'blue'); stencil(b, f'R24-{f + 2}', -a - .5, y0 + .60, .15, z=.003); [exchanger(b, s * (q + 9.3), c, 0, .9, .2) for s in (-1, 1)]
        band(b, T, .44, .50, 'cyan', 'blue')
    for f in range(n): rooms(b, -a - .1, a + .5, y + f * H, H, ['home', 'office', 'home', 'salon'][f], 31 + f, 3.6)
    for s in (-1, 1):               # the columns
        with b.at(s * (w / 2 - .62), 3.9, .72):
            h = T - 3.6; b.ink('cyan', 1.5); b.rod((0, .3, 0), (0, h - .3, 0), .055, n=10); b.ink('neon_blue', 2.2); [b.pipe([(math.sin(k * .42 + e) * .20, .3 + (h - .6) * k / 90, math.cos(k * .42 + e) * .20) for k in range(91)], .022, 5, .001, 1) for e in (0, 2.094, 4.189)]; b.ink('neon_white', 1.6); [b.ball(math.sin(i * 2.4) * .16, .5 + (i * .618 % 1.) * (h - 1.), math.cos(i * 2.4) * .16 + .05, .035 + .03 * (i % 3), 8) for i in range(46)]; P, N, U = [], [], []
            for j in range(2):
                for i in range(25): t = 2 * math.pi * i / 24; P.append((math.sin(t) * .36, .2 + j * (h - .4), math.cos(t) * .36)); N.append((math.sin(t), 0, math.cos(t))); U.append((t * .36, j * h))
            b.add(P, N, [q_ for i in range(24) for q_ in ((i, i + 1, i + 26), (i, i + 26, i + 25))], U, GLASS, np.tile([*hx('#8fc6ee'), 0.], (50, 1)), np.tile([.05, .15, 0, .5], (50, 1))); b.ink('shell'); [b.lathe([(.37, k), (.42, k + .02), (.42, k + .20), (.37, k + .22)], 26) for k in np.arange(0.0, h, H)]; b.lathe([(.0, 0), (.44, 0), (.44, .24), (.37, .30)], 26); b.lathe([(.37, h - .30), (.44, h - .24), (.44, h), (.30, h + .14), (0, h + .16)], 26); b.ink('gunmetal'); [b.box(0, k + .11, -.48, .16, .14, .30, .02) for k in np.arange(0.0, h, H)]
    T += .24; roofdeck(b, w, d, R, T); holo(b, 'h_rinse', 0, T + 1.2, -1.5, 6.0, 1.7, feet=1.0); [sphere_tank(b, -2.6 + i * 2.5, -6.2, T, 1.05, 'shell' if i != 1 else 'foil_silver', 'blue') for i in range(3)]; radome(b, 2.6, -10.6, T, 1.2); radwing(b, -1.8, -10.6, T, 3, 1.3, 2.0, 90); spire(b, 4.0, -12.6, T, 5.); return b
def ring(b, r, w, t, ink, lamp=None, n=56):
    b.ink(ink); b.lathe([(r - t, -w / 2), (r, -w / 2), (r + t * .3, 0), (r, w / 2), (r - t, w / 2), (r - t, -w / 2)], n, smooth=30)
    if lamp: b.ink(lamp, 3.4); b.lathe([(r - t - .003, .02), (r - t - .003, -.02)], n)
def parts():
    """Gyro Repair: a ribbed vault with the works lit inside it, a gyro turning over the door, an arm on the ridge."""
    b = Mason('parts'); w, d = 15., 16.; g = b.rng; ground(b, w, d, 'graphite', 'shell', 'yellow', 'G77', 8, 'amber', 'graphite'); marquee(b, w, 'GYRO REPAIR', 'rubik-800', 'neon_yellow', .66, 'shell_dark', 'day', 'gunmetal'); y = 3.92; A, B = w / 2 - .15, 5.6; arc = lambda t, k=0.: (-(A + k) * math.cos(t), y + (B + k) * math.sin(t)); nz = 8
    # the skin between the ribs, plate by plate, then the ribs
    b.ink('pearl_cool')
    for i in range(nz):
        z1, z0 = -.25 - i * (d - .5) / nz - .16, -.25 - (i + 1) * (d - .5) / nz + .16; b.ink('pearl_cool' if i not in (2, 5) else 'pearl'); b.curve(lambda u, v: (*arc(math.pi * (1 - u)), z0 + (z1 - z0) * v), 40, 5) if i not in (3,) else None
        if i == 3:                 # a rooflight bay
            b.ink('soft', .9); b.curve(lambda u, v: (*arc(math.pi * (1 - u), -.12), z0 + (z1 - z0) * v), 40, 5); b.ink('gunmetal'); [b.pipe([(*arc(math.pi * (1 - (k + .5) / 14), -.03), z0), (*arc(math.pi * (1 - (k + .5) / 14), -.03), z1)], .035, 6) for k in range(14)]
    for i in range(nz + 1):
        z = -.25 - i * (d - .5) / nz; P = [arc(math.pi * (1 - k / 44), .16) for k in range(45)]; Q = [arc(math.pi * k / 44, -.20) for k in range(45)]; b.ink('shell' if i else 'shell'); b.slab(P[::-1] + Q[::-1], z - .12, z + .12); b.ink('amber', 2.4); [b.rod((*p, z + .0), (*q, z + .0), .010, n=4, caps=False) for p, q in zip([arc(math.pi * (1 - k / 44), .168) for k in range(45)], [arc(math.pi * (1 - k / 44), .168) for k in range(1, 45)])] if i in (0, nz) else None
        for k in range(1, 8): t = math.pi * k / 8; p = arc(t, .16); b.ink('gunmetal'); b.box(p[0], p[1], z, .16, .05, .30, .01, None)
    # the face: glass in a fan of mullions, the workshop behind it
    face = [arc(math.pi * (1 - k / 40), -.22) for k in range(41)]; z = -.42; glaze(b, [(p[0], p[1]) for p in face][::-1], z, '#a9bcc0', .16); b.ink('shell_dark'); O = (0, y)
    for k in range(1, 12): t = math.pi * k / 12; p = arc(t, -.2); q = (math.cos(math.pi - t) * -1.9 * -1, y + 1.5 * math.sin(t)); b.run([(-.035, -.05), (.035, -.05), (.035, .05), (-.035, .05)], (-1.9 * math.cos(t) * 1, y + 1.5 * math.sin(t), z + .02), (p[0], p[1], z + .02), (0, 0, 1))
    for k in (.42, .72): P = [(-(A * k) * math.cos(math.pi * i / 36), y + B * k * math.sin(math.pi * i / 36), z + .02) for i in range(37)]; b.pipe(P, .035, 6, .001, 1, False)
    room(b, -4.7, 4.7, y + .05, y + 3.9, z - .1, -6.4, 'shop', 4); b.ink('shell_dark'); b.slab([(p[0], p[1]) for p in face], -6.6, -6.45); b.ink('black'); b.block(-4.6, 4.6, y, y + 3.9, -d + 1.5, -6.7, 0); b.ink('shell_dark'); b.curve(lambda u, v: (*arc(math.pi * u, -.24), -d + .4 + (d - 1.0) * v), 30, 4)
    with b.at(3.9, 0, -2.0): pass
    with b.at(0, y, -d + .1, 0, 180): b.ink('graphite'); b.slab([(p[0], p[1] - y) for p in face], -.05, .05); vent(b, -2.4, 1.9, 2.2, 1.6); vent(b, 2.4, 1.9, 2.2, 1.6); [exchanger(b, q, .7, .05, 1.2, .26) for q in (-3.2, 0, 3.2)]
    # the gyro over the door
    with b.at(0, y + 3.25, .62):
        with b.at(0, 0, 0, 90, 0, 0): ring(b, 1.30, .20, .12, 'shell', 'amber')
        with b.at(0, 0, 0, 62, 24, 0): ring(b, 1.10, .15, .10, 'copper')
        with b.at(0, 0, 0, 38, -40, 10): ring(b, .92, .13, .08, 'foil')
        b.ink('gunmetal'); b.ball(0, 0, 0, .40, 24); b.ink('amber', 3.6)
        with b.at(0, 0, 0, 38, -40, 10): b.lathe([(.405, -.03), (.412, 0), (.405, .03)], 30); b.ink('steel'); b.rod((0, -1.0, 0), (0, 1.0, 0), .04, n=10)
        b.ink('gunmetal'); [b.rod((q * 1.34, 0, 0), (q * 1.34, 0, -1.0), .06, n=10) for q in (-1, 1)]
    T = y + B + .16; b.ink('graphite'); b.block(-1.2, 1.2, T - .22, T + .06, -d + 1., -1.4, .04); arm(b, 0, -2.2, T + .06, 'yellow'); radome(b, 0, -9.5, T + .06, .85); pad(b, 0, -12.8, T + .06, 1.15); holo(b, 'h_gyro', -4.9, y + 4.2, .55, 3.6, 1.6); finsign(b, ['t_net', 't_travel'], w / 2 - 1.1, y + 1.0, .0, 1.7, .70, ink='shell_dark', seam='amber'); return b
def seeds():
    """Seed Exchange: three planted terraces stepping back under a geodesic glasshouse."""
    b = Mason('seeds'); w, d = 12., 14.; H = 3.4; n = 3; y = 3.92; g = b.rng; ground(b, w, d, 'moss', 'shell', 'green', 'S08', 9, 'mint'); marquee(b, w, 'SEED EXCHANGE', 'rubik-800', 'neon_white', .56, 'shell', 'warm', 'moss'); T = y + n * H; core(b, w, d, 3.8, T, 6.9, 2.6)
    for f in range(n):
        step_ = f * 1.25; D = d - step_; R = 2.0; y0 = y + f * H; c = y0 + H / 2 + .05
        with b.at(0, 0, -step_):
            with b.round(w, D, R):
                L = b.around; a = w / 2 - R; q = a + math.pi / 2 * R; hs = [port(b, 0, c, 2 * a - .2, 1.95, .6, 'shell', 'warm', coat=.16)]; hs += fill_ports(b, [s * (q + 1.3 + i * 2.3) for i in range(4) for s in (-1, 1)], c, 1.3, 1.6, 'shell', g, 'mint', .5, clear=(q + 6.0, -q - 6.0)); [spine(b, s * (q + 6.0), y0 + .3, y0 + H - .1, 'mint', 'S08', 'green', 'orange') for s in (-1, 1)]; pod(b, y0, H, hs, ('moss', 'pearl', 'moss')[f]); band(b, y0, .50, .50, 'mint', 'green'); stencil(b, f'S08-{f + 2}', a + .5, y0 + .55, .14, z=.003); band(b, y0 + H, .40, .50, 'mint', 'green', False)
                # the trough round the lip of each terrace, planted thick enough to hang over it
                b.ink('shell'); b.curve(lambda u, v: (-L * .27 + L * .54 * u, y0 + H - .42 + .55 * math.sin(v * 1.5708), .02 + .44 * (1 - math.cos(v * 1.5708)) if v < 1 else .46), int(L * .54 / .35), 6, True); b.ink('soil'); b.floor(-L * .27, L * .27, .0, .42, y0 + H + .06, True)
                for _ in range(560): x = g.uniform(-L * .265, L * .265); foliage(b, g, x, y0 + H + .10 + abs(g.gauss(0, .26)) * (1.1 + .7 * math.sin(x * 1.7 + f)), .22, .20, g.uniform(.14, .30), g.choice(['leaf', 'leaf', 'leaf_dark']))
                for _ in range(260): x = g.uniform(-L * .265, L * .265); foliage(b, g, x, y0 + H + .05 - g.random() ** 1.5 * 1.1, .49, .06, .15, 'leaf')
                b.ink('mint', 2.2); b.block(-L * .26, L * .26, y0 + H - .30, y0 + H - .285, .36, .37, 0)
            rooms(b, -a - .1, a + .1, y0, H, ['cafe', 'books', 'cafe'][f], 30 + f, 4.4)
    T += .2
    with b.at(0, 0, -2.5): roofdeck(b, w, d - 2.5, 2., T, seam='mint')
    # the glasshouse: an icosphere cut at the floor, struts, nodes, panes
    r = 4.6; cz = -8.2; ph = (1 + 5 ** .5) / 2; V = [np.array(p, float) for p in [(-1, ph, 0), (1, ph, 0), (-1, -ph, 0), (1, -ph, 0), (0, -1, ph), (0, 1, ph), (0, -1, -ph), (0, 1, -ph), (ph, 0, -1), (ph, 0, 1), (-ph, 0, -1), (-ph, 0, 1)]]; F = [(0, 11, 5), (0, 5, 1), (0, 1, 7), (0, 7, 10), (0, 10, 11), (1, 5, 9), (5, 11, 4), (11, 10, 2), (10, 7, 6), (7, 1, 8), (3, 9, 4), (3, 4, 2), (3, 2, 6), (3, 6, 8), (3, 8, 9), (4, 9, 5), (2, 4, 11), (6, 2, 10), (8, 6, 7), (9, 8, 1)]; tri = [tuple(V[i] for i in f_) for f_ in F]
    for _ in range(2): tri = [t_ for p, q, s in tri for t_ in ((p, (p + q) / 2, (p + s) / 2), ((p + q) / 2, q, (q + s) / 2), ((p + s) / 2, (q + s) / 2, s), ((p + q) / 2, (q + s) / 2, (p + s) / 2))]
    at = lambda p: (p / np.linalg.norm(p)) * r * np.array([1, .86, 1.]); seen, node = set(), set()
    for t_ in tri:
        q = [at(p) for p in t_]
        if min(p[1] for p in q) < -.15: continue
        q = [np.array([p[0], max(p[1], 0) + T + .25, p[2] + cz]) for p in q]; nrm = np.cross(q[1] - q[0], q[2] - q[0]); mid = sum(q) / 3 - (0, T, cz); nrm = nrm if nrm @ mid > 0 else -nrm; nrm /= max(np.linalg.norm(nrm), 1e-9); I = [(0, 1, 2)] if np.cross(q[1] - q[0], q[2] - q[0]) @ mid > 0 else [(0, 2, 1)]; b.add(q, [nrm] * 3, I, [(0, 0), (1, 0), (0, 1)], GLASS, np.tile([*hx('#b9d6c4'), 0.], (3, 1)), np.tile([.05, .14, 0, g.random()], (3, 1)))
        for p, s in ((0, 1), (1, 2), (2, 0)):
            k = tuple(sorted((tuple(np.round(q[p], 2)), tuple(np.round(q[s], 2)))))
            if k not in seen: seen.add(k); b.ink('shell'); b.rod(q[p], q[s], .032, n=6, caps=False); node |= set(k)
    b.ink('gunmetal'); [b.ball(*p, .075, 8) for p in node]
    with b.at(0, T, cz): b.ink('graphite'); b.lathe([(r + .12, 0), (r + .12, .22), (r - .10, .28), (r - .10, 0)], 44); b.ink('pink', 2.6); [b.lathe([(q - .04, 2.35), (q + .04, 2.35)][::-1], 36) for q in (1.2, 2.5)]; b.ink('soft', 2.6); b.lathe([(1.82, 2.5), (1.9, 2.5)][::-1], 36)
    for q in (1.1, 2.6, 3.8):
        with b.at(0, T, cz): b.ink('shell'); b.lathe([(q - .36, .62), (q + .30, .62), (q + .32, .74), (q + .28, .74), (q + .26, .68), (q - .34, .68)], 36)
        for _ in range(int(190 * q)): t = g.uniform(0, 6.283); k = q + g.uniform(-.3, .26); foliage(b, g, math.cos(t) * k, T + .74 + g.random() * .55, cz + math.sin(t) * k, .06, g.uniform(.16, .30), g.choice(['leaf', 'leaf', 'leaf_dark']))
    holo(b, 'h_seed', 0, T + .95, -3.0, 4.6, 1.5, feet=.6); return b
def clinic():
    """Day Clinic: white modules, one long window to a floor, and a lift you can watch going up."""
    b = Mason('clinic'); w, d = 12.8, 14.; R = 2.4; H = 3.5; n = 4; y = 3.92; g = b.rng; ground(b, w, d, 'pearl', 'shell', 'teal', 'D12', 12, 'mint'); marquee(b, w, 'DAY CLINIC', 'rubik-800', 'mint', .60, 'shell', 'cool', 'shell_dark'); T = y + n * H; core(b, w, d, 3.8, T, 4.6, 2.9); tx = -w / 2 + 1.9
    with b.round(w, d, R):
        L = b.around; a = w / 2 - R; q = a + math.pi / 2 * R; sp = [q + 1.2, -q - 1.2]; [spine(b, s, y + .30, T - .1, 'mint', 'D12', 'coolant', 'teal') for s in sp]
        for f in range(n):
            y0 = y + f * H; c = y0 + H / 2; hs = [port(b, 1.35, c, 2 * a - 3.0, 1.55, .77, 'shell', 'cool', coat=.2)]; hs += [port(b, a + R * .82, c, 1.7, 1.55, .77, 'shell', 'cool', coat=.2)]; lit(b, hs[-1], 0); hs += fill_ports(b, [s * (q + 4.0 + i * 3.1) for i in range(2) for s in (-1, 1)], c, 2.3, 1.2, 'shell', g, 'cool', .6); pod(b, y0, H, hs, 'pearl' if f != 2 else 'pearl_cool', .42); band(b, y0, .46, .50, 'mint', 'teal'); stencil(b, f'D12-{f + 2}', a - .3, y0 + .56, .14, z=.003); hatch(b, L / 2 - .01, c, 1.0, 1.4, 'pearl', 'AIR', 'teal')
        band(b, T, .40, .50, 'mint', 'teal')
    for f in range(n): rooms(b, tx + 1.6, a + .3, y + f * H, H, ['clinic', 'office', 'clinic', 'gym'][f], 40 + f, 4.4)
    with b.at(tx, 0, .10):          # the lift
        r = 1.35; b.ink('shell'); b.lathe([(r + .16, y - .1), (r + .16, y + .34), (r + .02, y + .42)], 40); b.lathe([(r + .02, T + .1), (r + .16, T + .2), (r + .16, T + .6), (r - .3, T + .95), (0, T + 1.05)], 40, smooth=60); P, N, I, U = [], [], [], []
        for f in range(n * 2 + 1): q = y + .38 + f * (T - y - .3) / (n * 2); b.ink('shell'); b.lathe([(r + .015, q - .035), (r + .06, q - .02), (r + .06, q + .02), (r + .015, q + .035)], 40)
        for i in range(24):
            e0, e1 = 2 * math.pi * i / 24, 2 * math.pi * (i + 1) / 24; k = len(P); b.ink('steel'); b.rod((math.sin(e0) * r, y + .3, math.cos(e0) * r), (math.sin(e0) * r, T + .2, math.cos(e0) * r), .014, n=5, caps=False) if i % 2 == 0 else None
            for e, h in ((e0, y + .3), (e1, y + .3), (e1, T + .2), (e0, T + .2)): P.append((math.sin(e) * r, h, math.cos(e) * r)); N.append((math.sin(e), 0, math.cos(e))); U.append((e * r, h))
            I += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
        b.add(P, N, I, U, GLASS, np.tile([*hx('#b6d3cf'), 0.], (len(P), 1)), np.tile([.05, .18, 0, .4], (len(P), 1))); b.ink('mint', 1.7); [b.rod((q * .52, y, -.62), (q * .52, T, -.62), .035, n=8) for q in (-1, 1)]; b.ink('shell'); b.lathe([(0, y + 6.2), (.98, y + 6.2), (1.08, y + 6.35), (1.08, y + 6.6)], 30, smooth=50); b.lathe([(1.08, y + 8.35), (1.08, y + 8.6), (.9, y + 8.8), (0, y + 8.86)], 30, smooth=50); b.ink('cool', 5.); b.lathe([(0, y + 8.34), (.8, y + 8.34)][::-1], 24); b.ink('shell_dark'); [b.rod((math.sin(q) * 1.06, y + 6.5, math.cos(q) * 1.06), (math.sin(q) * 1.06, y + 8.4, math.cos(q) * 1.06), .02, n=6) for q in np.arange(0, 6.2, 1.0472)]
    finsign(b, ['t_dental', 't_yoga', 't_law'], w / 2 - 1.2, y + 1.2, .05, 1.75, .72, seam='mint'); T += .22; roofdeck(b, w, d, R, T, seam='mint'); holo(b, 'h_clinic', 1.4, T + 1.35, -1.6, 6.4, 1.6, feet=1.1); radome(b, 3.2, -6.2, T, 1.5); array(b, -2.8, -8., T, 1.3, -40, 20); array(b, .4, -9.6, T, 1.3, -40, 20); radwing(b, 2.8, -11.4, T, 3, 1.3, 2.); pad(b, -3.4, -11.6, T, 1.4); return b
def arcade():
    """Pixel Club: a dark shell with a picture bent round its corner and light run up its frames."""
    b = Mason('arcade'); w, d = 15., 16.; R = 2.8; y = 3.92; top_ = 21.6; g = b.rng; ground(b, w, d, 'graphite', 'shell_dark', 'violet', 'P05', 15, 'magenta'); marquee(b, w, 'PIXEL CLUB', 'audiowide-400', 'magenta', .72, 'shell_dark', 'pink', 'black', lamps=8); core(b, w, d, 3.8, top_ - .3, 6.4, 3.3)
    with b.round(w, d, R):
        L = b.around; a = w / 2 - R; q = a + math.pi / 2 * R; hs = [port(b, 0, y + 2.0, 2 * a + .6, 2.5, .5, 'shell_dark', 'magenta', coat=.12), port(b, a + R * .8 + .4, y + 2.0, 2.2, 2.5, .5, 'shell_dark', 'magenta', coat=.12), port(b, -(a + R * .8 + .4), y + 2.0, 2.2, 2.5, .5, 'shell_dark', 'magenta', coat=.12)]; [lit(b, h, 1) for h in hs[1:]]; b.ink('hexes_dark'); b.grid(-L / 2, L / 2, y + .35, top_ - .5, 0, hs); n = int(L / .34); b.curve(lambda u, v: (-L / 2 + L * u, top_ - .5 + .5 * math.sin(v * 1.5708), -.5 + .5 * math.cos(v * 1.5708)), n, 6); band(b, y + .12, .46, .45, 'magenta', 'violet')
        sw, sy = 15.4, y + 9.2; sx = 2.5; b.ink('shell_dark'); b.slab(rr(sx - sw / 2 - .22, sx + sw / 2 + .22, sy - 4.07, sy + 4.07, .5), .02, .22); b.art('grav_race', sx, sy, .225, sw, 7.7, 1.9); b.slab(rr(sx - sw / 2 - .22, sx + sw / 2 + .22, sy - 4.07, sy + 4.07, .5), .22, .27, [rr(sx - sw / 2 + .02, sx + sw / 2 - .02, sy - 3.83, sy + 3.83, .34)]); b.ink('cyan', 3.); b.slab(rr(sx - sw / 2 - .26, sx + sw / 2 + .26, sy - 4.11, sy + 4.11, .54), .10, .13, [rr(sx - sw / 2 - .20, sx + sw / 2 + .20, sy - 4.05, sy + 4.05, .48)])
        for k, x in enumerate([s * (q + 3.4 + i * 2.1) for i in range(4) for s in (-1, 1)]): b.ink('shell_dark'); b.block(x - .16, x + .16, y + .5, top_ - .6, 0, .42, .05); b.ink(['magenta', 'cyan', 'violet', 'mint'][(k // 2) % 4], 3.); b.block(x - .02, x + .02, y + .7, top_ - .8, .42, .432, 0)
        for x in (-a - R * 1.2, -a - R * .9, -a - R * .6): b.ink(['cyan', 'magenta', 'violet'][int(abs(x) * 7) % 3], 3.); b.block(x - .02, x + .02, y + 4.6, top_ - .8, .0, .02, 0)
        for s in (-1, 1): [exchanger(b, s * (q + 1.4), y + 1.6 + i * 1.2, 0, 1.1, .24, 'shell_dark', 'magenta') for i in range(3)]; vent(b, L / 2 - s * 2.4, y + 3., 2.6, 1.4); vent(b, L / 2 - s * 2.4, y + 6., 2.6, 1.4)
    rooms(b, -a - .3, a + .3, y + .45, 3.6, 'arcade', 3, 6.2); T = top_; b.letters('PLAY TILL DAWN', 1.2, y + 13.9, .05, .78, 'righteous-400', 'cyan', 'black', .10, fit=8.2)
    with b.at(0, 0, -.5): roofdeck(b, w - 1., d - 1., R - .5, T, seam='magenta')
    holo(b, 'h_pixel', 0, T + 1.3, -2.0, 8., 1.8, feet=1.); radwing(b, -3.6, -8., T, 4, 1.4, 2.4); array(b, 3.4, -7.4, T, 1.6, -40, -20); array(b, 3.8, -11., T, 1.6, -40, -20); pad(b, -3.6, -12.2, T, 1.5); spire(b, 0, -13.4, T, 6.5); return b
def stack():
    """Used Books: a honeycomb three floors high with a lit shelf in every cell."""
    b = Mason('stack'); w, d = 15.8, 14.; H = 3.75; n = 3; y = 3.92; T = y + n * H; g = b.rng; ground(b, w, d, 'sand', 'shell_warm', 'orange', 'B33', 18, 'amber'); marquee(b, w, 'USED BOOKS', 'rubik-800', 'neon_white', .62, 'shell_warm', 'warm', 'suede'); core(b, w, d, 3.8, T, 5.2, 2.4); R = 1.6
    with b.round(w, d, R):
        L = b.around; a = w / 2 - R; q = a + math.pi / 2 * R; r = 1.12; dx, dy = r * math.sqrt(3), r * 1.5; cells = []
        for j in range(8):
            for i in range(-5, 6):
                x, v = i * dx + (dx / 2 if j % 2 else 0), y + .95 + j * dy
                if abs(x) < a - .1 and v < T - .55: cells.append((x, v))
        hexa = lambda x, v, k: [(x + k * math.cos(math.radians(30 + 60 * i)), v + k * math.sin(math.radians(30 + 60 * i))) for i in range(6)]
        b.ink('pearl_warm'); b.slab([(-a - .9, y + .02), (a + .9, y + .02), (a + .9, T), (-a - .9, T)], -.10, .30, [hexa(x, v, r * .86) for x, v in cells])
        for x, v in cells:
            h = hexa(x, v, r * .86); b.ink('shell_warm'); b.skirt([h], -.10, .30, True, .9); b.ink('champagne'); b.slab(hexa(x, v, r * .90), .30, .34, [hexa(x, v, r * .80)]); glaze(b, h, -.04, '#c9b9a2', .14); b.ink('warm', 2.2); [b.rod((*p, .10), (*q_, .10), .010, n=4, caps=False) for p, q_ in zip(hexa(x, v, r * .845), hexa(x, v, r * .845)[1:] + hexa(x, v, r * .845)[:1])]
        hs = []
        for f in range(n): y0 = y + f * H; c = y0 + H / 2; hs += fill_ports(b, [s * (q + 1.6 + i * 2.3) for i in range(4) for s in (-1, 1)] + [L / 2 - 2.6, L / 2 + 2.6 - L, L / 2 - 5.2, L / 2 + 5.2 - L], c, 1.35, 2.0, 'shell_warm', g, 'warm', .66, clear=(q + 6.2, -q - 6.2))
        b.ink('sand'); b.grid(a + .9, L - a - .9, y, T, 0, [(x0 if x0 > 0 else x0 + L, x1 if x1 > 0 else x1 + L, y0, y1) for x0, x1, y0, y1 in hs]); [spine(b, s * (q + 6.2), y + .1, T - .1, 'amber', 'B33', 'copper') for s in (-1, 1)]; [stencil(b, f'B33-{f + 2}', q + .3, y + f * H + .6, .14, z=.003) for f in range(n)]
        for f in range(1, n): along(b, y + f * H, .10, .05, 'champagne')
        band(b, T + .22, .44, .45, 'amber', 'orange')
    for f in range(n): rooms(b, -a - .1, a + .1, y + f * H, H, 'books', 50 + f, 4.6, 'warm')
    finsign(b, ['t_vinyl', 't_books', 't_lang'], -w / 2 + .95, y + 4.4, .05, 1.8, .74, ink='shell_warm', seam='amber'); T += .46; roofdeck(b, w, d, R, T, seam='amber'); holo(b, 'h_books', 0, T + 1.35, -1.6, 7.2, 1.6, feet=1.1); radome(b, -4.6, -7.6, T, 1.25, 'shell_warm'); sphere_tank(b, 4.4, -8., T, 1.2, 'foil'); radwing(b, 0, -9.6, T, 4, 1.4, 2.2); pad(b, 4.6, -11.8, T, 1.3); return b
def velvet():
    """Velvet Tailor: a glass drum behind bronze ribbons that turn as they climb."""
    b = Mason('velvet'); w, d = 13.6, 16.; H = 3.65; n = 3; y = 3.92; T = y + n * H; R = 3.0; g = b.rng; ground(b, w, d, 'plum', 'champagne', 'pink', 'V20', 21, 'pink'); marquee(b, w, 'Velvet Tailor', 'pacifico-400', 'pink', .56, 'shell_dark', 'warm', 'black'); core(b, w, d, 3.8, T, 4.8, 3.4)
    with b.round(w, d, R):
        L = b.around; a = w / 2 - R; q = a + math.pi / 2 * R; e = q + 4.6; m = 30
        for f in range(n):
            y0 = y + f * H; b.ink('graphite'); b.grid(-e, e, y0 - .02, y0 + .52, 0.); b.ink('champagne'); b.block(-e, e, y0 + .50, y0 + .56, -.10, .10, .01); b.block(-e, e, y0 - .05, y0 + .02, -.10, .10, .01); b.ink('warm', 4.6); b.block(-e, e, y0 + .56, y0 + .58, .05, .08, 0)
            for i in range(m): x0, x1 = -e + 2 * e * i / m, -e + 2 * e * (i + 1) / m; b.pane(x0, x1, y0 + .56, y0 + H - .05, -.02, '#c9b9a2', .18); b.ink('bronze'); b.block(x0 - .02, x0 + .02, y0 + .56, y0 + H - .05, -.06, .02, 0)
        b.ink('champagne'); b.block(-e, e, T - .05, T + .10, -.2, .30, .02); k = 54
        for i in range(k + 1):
            x = -e + 2 * e * i / k
            def f(u, v, x=x): h = T - y; t = 1.15 * math.sin(v * 4.4 + x * .42) ; r_ = .24; return (x + (u - .5) * 2 * r_ * math.sin(t), y - .02 + h * v, .36 + (u - .5) * 2 * r_ * math.cos(t))
            b.ink('champagne' if i % 6 else 'copper'); b.curve(f, 1, 34, True)
        b.ink('plum'); hs = [h for c in range(n) for h in fill_ports(b, [L / 2 - 2.2, L / 2 + 2.2 - L, e + 2.2, -e - 2.2], y + (c + .5) * H, 1.5, 1.9, 'champagne', g, 'pink', .7)]; b.ink('plum'); b.grid(e, L - e, y, T, 0, [(x0 if x0 > 0 else x0 + L, x1 if x1 > 0 else x1 + L, p, r_) for x0, x1, p, r_ in hs]); band(b, T + .28, .40, .40, 'pink', 'champagne')
        for f in range(n): [drape_(b, x, y + f * H + .6, y + (f + 1) * H - .1, 'seat_rust' if f != 1 else 'suede') for x in np.arange(-e + .8, e, 2.9)]
    for f in range(n): rooms(b, -a - .6, a + .6, y + f * H + .12, H, ['shop', 'salon', 'bar'][f], 70 + f, 4.6)
    T += .5; roofdeck(b, w, d, R, T, seam='pink'); holo(b, 'h_velvet', 0, T + 1.3, -1.8, 7.0, 1.7, feet=1.); radome(b, 3., -7.4, T, 1.3, 'champagne'); sphere_tank(b, -3.2, -8.2, T, 1.05, 'foil'); radwing(b, 0, -12., T, 4, 1.4, 2.2); return b
def drape_(b, x, y0, y1, ink): b.ink(ink); b.curve(lambda u, v: (x + .62 * u, y0 + (y1 - y0) * v, -.34 + math.sin(u * 19) * .05), 16, 3, True)
def tower():
    """Prism Optics: a round glass tower in a lattice of white tubes, with a lens for a crown."""
    b = Mason('tower'); w, d = 13., 15.; R = 3.4; H = 3.4; n = 7; y = 3.92; T = y + n * H; g = b.rng; ground(b, w, d, 'ink_blue', 'shell', 'cyan', 'X92', 24, 'cyan'); marquee(b, w, 'PRISM OPTICS', 'rubik-800', 'cyan', .62, 'shell', 'day', 'ink_blue'); core(b, w, d, 3.8, T, 4.6, 3.8); kinds = ['shop', 'gym', 'karaoke', 'office', 'sushi', 'salon', 'bar']
    with b.round(w, d, R):
        L = b.around; a = w / 2 - R; m = 46; g2 = random.Random(5)
        for f in range(n):
            y0 = y + f * H; b.ink('ink_blue'); b.grid(-L / 2, L / 2, y0, y0 + .62, 0); b.ink('steel'); b.block(-L / 2, L / 2, y0 + .60, y0 + .66, -.08, .07, .01); b.ink('cyan', 2.); b.block(-L / 2, L / 2, y0 + .02, y0 + .034, .0, .02, 0)
            for i in range(m):
                x0, x1 = -L / 2 + L * i / m, -L / 2 + L * (i + 1) / m; b.pane(x0, x1, y0 + .66, y0 + H, -.02, '#9fb8c6', .34); b.ink('shell_dark'); b.block(x0 - .016, x0 + .016, y0 + .66, y0 + H, -.06, .02, 0); xm = (x0 + x1) / 2
                if abs(xm) > a + .1: t = g2.random(); b.ink('soft', 1.3) if t < .30 else (b.ink('cool', 1.0) if t < .42 else b.ink('shell_dark')); b.grid(x0, x1, y0 + .66, y0 + H, -.75)
        nx, ny = 12, 7; X = L / nx; Y = (T - y) / ny                 # the lattice
        for j in range(ny):
            for i in range(nx):
                x = -L / 2 + X * (i + (.5 if j % 2 else 0)); c = (x, y + Y * j); b.ink('shell')
                for s in (-1, 1): k = 8; b.pipe([(x + s * X / 2 * t / k, y + Y * (j + t / k), .34) for t in range(k + 1)], .085, 10, .001, 1, False)
                b.ink('gunmetal'); K = b.T; b.box(x, y + Y * j, .34, .30, .30, .24, .05); b.box(x, y + Y * j, .15, .12, .12, .30, .01); b.ink('cyan', 3.); b.box(x, y + Y * j, .462, .10, .10, .008, 0)
        b.ink('shell'); b.block(-L / 2, L / 2, T - .02, T + .30, -.3, .46, .08); b.ink('cyan', 3.); b.block(-L / 2, L / 2, T + .12, T + .14, .46, .47, 0)
    for f in range(n): rooms(b, -a - .2, a + .2, y + f * H + .30, H - .1, kinds[f], 120 + f, 4.4)
    finsign(b, ['t_travel', 't_game', 't_karaoke', 't_law', 't_sushi', 't_hair', 't_loan'], a + .3, y + 1.4, .45, 2.0, .82)
    for s, m_ in ((1, 'b_harbour'), (-1, 'b_atlas')):
        with b.at(s * w / 2, 0, -d / 2, 0, 90 * s): screen(b, m_, 0, T - 7.4, .50, 3.3, 9.9, 1.7, .4, 'shell')
    T += .3; roofdeck(b, w, d, R, T); r = 3.5; c = T + r + .8       # the lens
    with b.at(0, c, -2.4, 90): 
        b.ink('shell'); b.lathe([(r - .30, -.34), (r, -.40), (r + .22, -.22), (r + .22, .22), (r, .40), (r - .30, .34), (r - .36, 0), (r - .30, -.34)], 72, smooth=50); b.ink('cyan', 3.4); [b.lathe([(r + .225, q - .02), (r + .225, q + .02)], 72) for q in (-.1, .1)]; b.lathe([(r - .335, .20), (r - .315, .28)][::-1], 72)
    b.art('h_prism', 0, c, -2.38, 6.0, None, 1.7, surf=HOLO); b.ink('gunmetal'); [b.pipe([(q * 2.2, T, -2.4), (q * 2.2, T + 1.4, -2.4)], .11, 12) for q in (-1, 1)]; b.block(-2.6, 2.6, T, T + .3, -3.0, -1.8, .05); radwing(b, 0, -8., T, 4, 1.5, 2.4); array(b, -3., -11.4, T, 1.4, -40, 15); pad(b, 2.8, -11.4, T, 1.5); spire(b, 0, -13., T, 8.); return b
def inside(name, w, d, kind, trim='steel', wall='graphite', seam='cyan'):
    """The walk-in shop as it looks from across the street, before the real one is there: the same frame, door and
    window (relay_block_kit.gd), with the room behind them. relay_blocks.gd shows one or the other."""
    b = Mason(name); W = w / 2; b.ink(trim); b.block(-W, W, 3.13, 3.61, -.11, .11, .01); b.ink('shell_dark'); b.block(-W, W, 3.52, 3.76, -.10, .18, .008); b.ink('neon_white', 2.4); b.block(-W + .1, W - .1, 3.16, 3.20, .11, .14, 0)
    b.ink(wall); [b.block(s * W - (.57 if s > 0 else 0), s * W + (0 if s > 0 else .57), 0, 3.13, -.1, .1, .01) for s in (-1, 1)]; b.ink('shell_dark'); b.block(-.05, .22, 0, 3.13, -.11, .11, .008); [b.block(s * W - .12 - s * .09, s * W + .12 - s * .09, 0, 3.62, -.04, .28, .01) for s in (-1, 1)]
    for l, r, n in ((-W + .57, -2.165, 2), (.28, 2.36, 1), (2.42, W - .57, 2)): window(b, l, r, .06 if n > 1 else .30, 3.10, 0, 'shell_dark', n, bars=(2.35,) if n > 1 else (), coat=.2)
    b.ink('steel'); b.block(.22, 2.42, 0, .32, -.13, .14, .01); b.ink('iron'); b.block(-2.105, -.095, .02, 2.82, -.05, .04, .008); b.ink('shell_dark'); b.block(-.75, -.72, .1, 2.75, .04, .05, 0); b.block(-2.1, -.1, 2.84, 3.16, -.13, .14, .008); b.ink('warm', 3.); b.block(-1.7, -.98, 1.76, 1.79, .04, .055, 0); b.block(-.30, -.22, 1.3, 1.7, .04, .06, .004)
    for s in (-1, 1):
        with b.at(s * (W - .02), 0, 0, 0, 90 * s): a, c = (.0, 4.68) if s > 0 else (-4.68, 0.); window(b, a + (1.62 if s > 0 else 0), c - (0 if s > 0 else 1.62), .14, 3.44, 0, 'steel', 2, coat=.2); b.ink(wall); b.grid(a if s > 0 else c - 1.62, a + 1.62 if s > 0 else c, 0, 3.6)
    room(b, -W + .1, W - .1, .02, 3.55, -.12, -min(d - .3, 6.5), kind, len(name)); return b
FRONTS = {'noodle': (13., 14., 'grill', 'steel', 'rust'), 'wash': (11., 14., 'shop', 'steel', 'pearl_cool'), 'parts': (15., 16., 'shop', 'steel', 'graphite'), 'seeds': (12., 14., 'cafe', 'steel', 'moss'), 'clinic': (13., 14., 'clinic', 'bright', 'pearl'), 'arcade': (15., 16., 'arcade', 'gunmetal', 'graphite'), 'stack': (16., 14., 'books', 'steel', 'sand'), 'velvet': (14., 16., 'salon', 'bronze', 'plum'), 'tower': (13., 15., 'shop', 'steel', 'ink_blue')}
MAKE = {f.__name__: f for f in (noodle, wash, parts, seeds, clinic, arcade, stack, velvet, tower)}
for k_, v_ in FRONTS.items(): MAKE[k_ + '_in'] = lambda k=k_, v=v_: inside(k + '_in', *v)
if __name__ == '__main__':
    names = sys.argv[1:] or list(MAKE); spp = int(os.environ.get('SPP', 40))
    for n in names: MAKE[n]().save(spp)
    open(f'{WORK}/out/made.txt', 'w').write(' '.join(names))
