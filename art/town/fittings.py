"""What buildings are fitted out with, each at its real size: windows, rooms, signs, air units, pipes, awnings."""
import math, random
from mason import *
UP, DOWN = -90, 90
def window(b, x0, x1, y0, y1, z=-.14, frame='iron', nx=1, bars=(), bar=.05, tint='#9fb8bd', coat=.35, sash=False, deep=.09):
    """Frame, mullions, transoms and glass in an opening. Transoms are heights above y0."""
    f = .055; b.ink(frame)
    for x in (x0 + f / 2, x1 - f / 2): b.box(x, (y0 + y1) / 2, z, f, y1 - y0, deep, .006)
    for y in (y0 + f / 2, y1 - f / 2): b.box((x0 + x1) / 2, y, z, x1 - x0 - f * 2, f, deep, .006)
    xs = [x0 + f + (x1 - x0 - 2 * f) * i / nx for i in range(nx + 1)]; ys = [y0 + f] + [y0 + q for q in bars] + [y1 - f]
    for x in xs[1:-1]: b.box(x, (y0 + y1) / 2, z, bar, y1 - y0 - 2 * f, deep * .9, .005)
    for y in ys[1:-1]: b.box((x0 + x1) / 2, y, z, x1 - x0 - 2 * f, bar * .8, deep * .8, .005)
    for i in range(nx):
        for l, h in zip(ys, ys[1:]):
            b.pane(xs[i], xs[i + 1], l, h, z + (.012 if sash and i % 2 else 0), tint, coat)
            if sash: b.ink(frame); b.block(xs[i] + bar / 2, xs[i] + bar / 2 + .03, l, h, z - .02, z + .02, .003)
def hole_window(b, x0, x1, y0, y1, wall=.22, sill='steel', **k):
    """A punched opening: reveals, a sill with a drip, then the window. The wall has to leave the hole."""
    b.reveal(x0, x1, y0, y1, 0, -wall); window(b, x0, x1, y0, y1, -wall + .06, **k)
    if sill: b.ink(sill); b.block(x0 - .04, x1 + .04, y0 - .035, y0 + .012, -wall + .08, .055, .006)
def fins(b, x0, x1, y0, y1, n, ink='champagne', out=.16, w=.05, z=.0):
    b.ink(ink)
    for i in range(n + 1): b.box(x0 + (x1 - x0) * i / n, (y0 + y1) / 2, z + out / 2, w, y1 - y0, out, .005)
def curtain(b, x0, x1, y0, y1, n, floors, frame='champagne', out=.10, band='slab_dark', band_h=.75, tint='#9fb8bd', coat=.35, transom=None):
    """Curtain wall: glass from slab to slab, a spandrel at each floor, caps on every mullion."""
    b.ink(frame)
    for i in range(n + 1): b.box(x0 + (x1 - x0) * i / n, (y0 + y1) / 2, out / 2 - .02, .06, y1 - y0, out + .04, .006)
    for y in floors:
        if y < y1 - .01: b.ink(band); b.grid(x0, x1, y, min(y1, y + band_h), 0.); b.ink(frame); b.block(x0, x1, y - .03, y + .03, -.05, out * .7, .005); b.block(x0, x1, y + band_h - .03, y + band_h + .03, -.05, out * .7, .005)
    for a, c in zip(floors, [*floors[1:], y1]):
        if a + band_h >= c - .05: continue
        t = a + band_h + (c - a - band_h) * transom if transom else None
        if t: b.ink(frame); b.block(x0, x1, t - .02, t + .02, -.03, out * .5, .004)
        for i in range(n):
            l, r = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
            for q, w in ([(a + band_h, t), (t, c)] if t else [(a + band_h, c)]): b.pane(l, r, q, w, -.01, tint, coat)
# ---------------------------------------------------------------- rooms seen through the glass
def pendant(b, x, y, z, drop=.7, shade='black', lamp='warm', r=.16, kind=0):
    """A light on a thread: a disc, a globe in a collar, or a ring."""
    b.ink('steel'); b.rod((x, y, z), (x, y - drop, z), .003, n=4, caps=False)
    with b.at(x, y - drop, z):
        if kind == 0: b.ink('shell_dark'); b.lathe([(r * 1.5, -.012), (r * 1.52, 0), (r * 1.3, .022), (.03, .035), (0, .035)], 24, smooth=60); b.ink(lamp); b.lathe([(0, -.013), (r * 1.42, -.013)][::-1], 24)
        elif kind == 1: b.ink(lamp); b.ball(0, -r, 0, r, 16); b.ink('brass'); b.lathe([(r * 1.22, -r - .008), (r * 1.27, -r), (r * 1.22, -r + .008), (r * 1.18, -r), (r * 1.22, -r - .008)], 26, smooth=80)
        else: b.ink('shell'); b.lathe([(r * 2.2, -.03), (r * 2.25, -.015), (r * 2.2, .0), (r * 2.05, -.0)], 30, smooth=60); b.ink(lamp); b.lathe([(r * 2.05, -.0), (r * 2.05, -.03), (r * 2.2, -.03)], 30)
def table(b, x, z, y=0., r=.34, top='shell', leg='shell', seats=2, seat='seat_blue', turn=0., cups=True):
    with b.at(x, y, z, 0, turn):
        b.ink(top); b.lathe([(0, .70), (r * .6, .702), (r, .718), (r, .732), (r - .015, .738), (0, .738)], 26, smooth=50); b.ink(leg); b.lathe([(r * .62, 0), (r * .60, .012), (r * .30, .05), (.045, .20), (.034, .42), (.05, .62), (r * .45, .70)], 22, smooth=70)
        for i in range(seats): chair(b, *[(r + .32) * f(2 * math.pi * i / seats) for f in (math.sin, math.cos)], turn=math.degrees(2 * math.pi * i / seats) + 180, seat=seat, leg=leg)
        if cups: b.ink('shell_dark'); b.lathe([(.024, .738), (.034, .80), (.030, .80), (.022, .75), (0, .75)], 12); b.ink('amber', 1.2); b.lathe([(0, .742), (.05, .742)][::-1], 14)
def chair(b, x, z, y=0., turn=0., seat='seat_blue', leg='shell', back=True):
    """One moulded shell on a flared foot, with a pad in it."""
    seat = {'seat': 'seat_rust', 'cloth_green': 'seat_sage', 'cloth_navy': 'seat_blue', 'teal': 'seat_sage', 'black': 'seat_blue', 'cloth_red': 'seat_rust', 'walnut': 'suede'}.get(seat, seat)
    with b.at(x, y, z, 0, turn):
        b.ink('shell'); b.lathe([(.20, 0), (.195, .010), (.09, .035), (.03, .12), (.026, .36), (.07, .40)], 16, smooth=70)
        def f(u, v, k=0.): a = (u - .5) * 2.5; q = v ** 1.2; r_ = .235 + .02 * q; return (math.sin(a) * r_ * (1 - .1 * k), .405 + q * (.40 if back else .10) * (.55 + .45 * math.cos(a)) + .02 * k, -math.cos(a) * r_ * (1 - .1 * k) + .02)
        b.curve(lambda u, v: f(1 - u, v), 12, 5); b.ink(seat); b.curve(lambda u, v: f(u, v * .92, 1.), 12, 5); b.lathe([(0, .405), (.22, .405), (.232, .43), (.215, .455), (.10, .462), (0, .462)], 18, smooth=70)
def stool(b, x, z, y=0., seat='seat'):
    with b.at(x, y, z): b.ink('shell'); b.lathe([(.19, 0), (.185, .012), (.08, .04), (.028, .14), (.026, .55), (.10, .645), (.165, .66)], 18, smooth=70); b.ink('seat_rust'); b.lathe([(0, .66), (.165, .66), (.178, .69), (.165, .725), (.10, .74), (0, .74)], 18, smooth=70)
def shelves(b, x0, x1, y0, y1, z, deep=.32, frame='shell', goods=True, rows=None):
    n = rows or max(1, round((y1 - y0) / .36)); b.ink(frame); b.grid(x0, x1, y0, y1, z + .01)
    for i in range(n + 1): b.block(x0, x1, y0 + (y1 - y0) * i / n - .012, y0 + (y1 - y0) * i / n + .012, z, z + deep, .003)
    m = max(1, round((x1 - x0) / .95))
    for i in range(m + 1): x = x0 + (x1 - x0) * i / m; b.block(x - .012, x + .012, y0, y1, z, z + deep, .003)
    if goods:
        for i in range(n): b.ink('goods'); b.grid(x0 + .02, x1 - .02, y0 + (y1 - y0) * i / n + .012, y0 + (y1 - y0) * i / n + min(.30, (y1 - y0) / n - .03), z + deep * .8, step=.4)
def plant(b, x, z, y=0., h=1.3, pot='white', leaves=60, seed=0):
    g = random.Random(seed + int(x * 100))
    with b.at(x, y, z):
        b.ink(pot); b.lathe([(0, 0), (.13, 0), (.17, .30), (.15, .30), (.14, .27), (0, .27)], 14); b.ink('leaf')
        for i in range(leaves): foliage(b, g, 0, .3 + (h - .3) * (.25 + .75 * g.random()), 0, .10 + .22 * g.random(), .16)
def foliage(b, g, x, y, z, spread, size, ink=None):
    """One leaf: a bent diamond, turned any way."""
    if ink: b.ink(ink)
    a, t = g.uniform(0, 6.283), g.uniform(-.3, 1.1); px, pz = x + math.cos(a) * spread, z + math.sin(a) * spread; d = (math.cos(a) * math.cos(t), math.sin(t), math.sin(a) * math.cos(t)); s = (-math.sin(a), 0, math.cos(a)); w = size * .28
    P = [(px, y, pz), (px + d[0] * size * .5 + s[0] * w, y + d[1] * size * .5 + .01, pz + d[2] * size * .5 + s[2] * w), (px + d[0] * size, y + d[1] * size - size * .18, pz + d[2] * size), (px + d[0] * size * .5 - s[0] * w, y + d[1] * size * .5 + .01, pz + d[2] * size * .5 - s[2] * w)]
    n = np.cross(np.subtract(P[1], P[0]), np.subtract(P[3], P[0])); n = n / max(np.linalg.norm(n), 1e-9); n = n if n[1] > 0 else -n; I = [(0, 1, 2), (0, 2, 3)]; keep = b.tone; b.tone = g.random(); b.add(P + P, [n] * 4 + [-n] * 4, I + [(4, 6, 5), (4, 7, 6)] if np.dot(np.cross(np.subtract(P[1], P[0]), np.subtract(P[2], P[0])), n) > 0 else [(0, 2, 1), (0, 3, 2), (4, 5, 6), (4, 6, 7)]); b.tone = keep
def slats(b, x0, x1, y, z0, z1, ink='oak', pitch=.16, h=.12, w=.045, along='x'):
    b.ink(ink)
    if along == 'x':
        for i in range(int((z1 - z0) / pitch)): b.box((x0 + x1) / 2, y, z0 + (i + .5) * pitch, x1 - x0, h, w, .004)
    else:
        for i in range(int((x1 - x0) / pitch)): b.box(x0 + (i + .5) * pitch, y, (z0 + z1) / 2, w, h, z1 - z0, .004)
def blind(b, x0, x1, y0, y1, z, ink='cream', pitch=.05):
    """Venetian blind, let down as far as y0."""
    b.ink(ink); n = int((y1 - y0) / pitch)
    for i in range(n): b.box((x0 + x1) / 2, y1 - (i + .5) * pitch, z, x1 - x0, .004, .042, 0, None)
    b.block(x0, x1, y0 - .02, y0 + .005, z - .02, z + .02, .003); b.block(x0, x1, y1 - .04, y1, z - .025, z + .025, .003)
def drape(b, x0, x1, y0, y1, z, ink='cloth_cream', folds=9, deep=.05):
    b.ink(ink); b.curve(lambda u, v: (x0 + (x1 - x0) * u, y0 + (y1 - y0) * v, z + math.sin(u * folds * 6.283) * deep * (1.1 - .4 * v)), folds * 6, 3, True)
def room(b, x0, x1, y0, y1, z0, z1, kind='cafe', seed=0, wall=None, lamp=None):
    """A furnished room from z0, just behind the glass, back to z1. It is really there, so it shifts as you pass."""
    g = random.Random(seed * 7 + 3); W, D, H = x1 - x0, z0 - z1, y1 - y0
    look = {'cafe': ('terrazzo', 'shell_warm', 'champagne', 'warm'), 'bar': ('terrazzo_dark', 'ink_blue', 'black', 'amber'), 'grill': ('terrazzo_dark', 'rust', 'copper', 'warm'), 'office': ('grey', 'shell', 'white', 'cool'), 'gym': ('rubber', 'graphite', 'yellow', 'cool'), 'books': ('terrazzo', 'shell_warm', 'champagne', 'soft'), 'salon': ('terrazzo', 'shell', 'white', 'day'), 'karaoke': ('darkgrey', 'plum', 'pink', 'pink'), 'clinic': ('terrazzo', 'shell', 'white', 'cool'), 'sushi': ('terrazzo_dark', 'shell_warm', 'champagne', 'soft'), 'shop': ('terrazzo', 'shell', 'white', 'day'), 'home': ('suede', 'shell_warm', 'white', 'soft'), 'arcade': ('darkgrey', 'black', 'black', 'violet')}[kind]
    fl, wa, ce, la = look; wa = wall or wa; la = lamp or la
    b.ink(fl); b.floor(x0, x1, z1, z0, y0 + .01, step=.5); b.ink(wa)
    with b.at(0, 0, z1): b.grid(x0, x1, y0, y1, 0, step=.45)
    with b.at(x0, 0, z0, 0, 90): b.grid(0, D, y0, y1, step=.45)
    with b.at(x1, 0, z0, 0, -90): b.grid(-D, 0, y0, y1, step=.45)
    b.ink('ceiling' if kind not in ('bar', 'karaoke', 'gym', 'arcade') else 'dark_soffit'); b.floor(x0, x1, z1, z0, y1 - .01, False, step=.5)
    with b.at(0, y0, 0):
        T = H
        if kind in ('cafe', 'grill', 'sushi'):
            slats(b, x0 + .05, x1 - .05, T - .10, z1 + .1, z0 - .15, ce, .17, .10, .045, 'x'); n = max(2, round(W / 1.7))
            for i in range(n):
                x = x0 + W * (i + .5) / n; pendant(b, x, T - .05, z0 - .75, .75 + .1 * (i % 2), 'black', la, .15, {'cafe': 0, 'grill': 1, 'sushi': 2}[kind])
                table(b, x + g.uniform(-.1, .1), z0 - .80, r=.33, turn=g.choice([0, 90, 70]), seats=2, seat=g.choice(['seat', 'cloth_green', 'walnut']))
            b.ink('shell'); b.block(x0 + .2, x1 - .2, 0, 1.03, z1 + .55, z1 + .95, .10); b.ink(la, 2.4); b.block(x0 + .3, x1 - .3, .08, .11, z1 + .95, z1 + .956, 0); b.ink('shell_dark'); b.block(x0 + .15, x1 - .15, 1.03, 1.08, z1 + .50, z1 + 1.02, .02); shelves(b, x0 + .3, x1 - .3, 1.25, min(2.45, T - .5), z1, .28, 'champagne')
            for i in range(max(2, round(W / 1.2))): pendant(b, x0 + W * (i + .5) / max(2, round(W / 1.2)), T - .05, z1 + 1.05, .85, 'brass', la, .11, 1)
        elif kind == 'bar':
            shelves(b, x0 + .3, x1 - .3, .95, 2.2, z1, .26, 'gunmetal'); b.ink('amber', 3.); b.block(x0 + .3, x1 - .3, 2.22, 2.25, z1 + .02, z1 + .07, 0); b.ink('shell_dark'); b.block(x0 + .3, x1 - .3, 0, 1.06, z1 + .8, z1 + 1.15, .10); b.ink('brass'); b.block(x0 + .25, x1 - .25, 1.06, 1.10, z1 + .72, z1 + 1.28, .015)
            for i in range(int(W / .7)): stool(b, x0 + .6 + i * .7, z1 + 1.55, seat='cloth_red')
            for i in range(int(W / 1.1)): pendant(b, x0 + .7 + i * 1.1, T, z1 + 1.0, .95, 'brass', la, .13, 1)
            for i in range(max(1, int(W / 2.2))): table(b, x0 + 1.1 + i * 2.2, z0 - .7, r=.3, seat='cloth_red'); pendant(b, x0 + 1.1 + i * 2.2, T, z0 - .7, 1.0, 'brass', la, .12, 1)
        elif kind in ('office', 'clinic', 'salon', 'shop', 'books'):
            n = max(1, round(W / 1.9))
            for i in range(n):
                for k in range(max(1, round(D / 1.6))): b.ink(la, 4.2 if kind != 'books' else 3.); b.floor(x0 + W * (i + .5) / n - .55, x0 + W * (i + .5) / n + .55, z0 - .5 - k * 1.6 - .16, z0 - .5 - k * 1.6 + .16, T - .02, False); b.ink('white'); [b.block(x0 + W * (i + .5) / n - .58, x0 + W * (i + .5) / n + .58, T - .04, T - .012, z0 - .5 - k * 1.6 + s * .17 - .012, z0 - .5 - k * 1.6 + s * .17 + .012, 0) for s in (-1, 1)]
            if kind == 'office':
                for i in range(n):
                    x = x0 + W * (i + .5) / n; b.ink('white'); b.block(x - .7, x + .7, .70, .735, z0 - 1.05, z0 - .35, .004); b.ink('grey'); [b.block(x + q - .015, x + q + .015, 0, .70, z0 - 1.0, z0 - .40, .003) for q in (-.66, .66)]; chair(b, x, z0 - 1.35, seat='cloth_navy'); b.ink('black'); b.box(x, 1.02, z0 - .55, .56, .34, .03, .006); b.box(x, .78, z0 - .55, .05, .16, .03, 0); b.ink('grey'); b.box(x + .5, .90, z0 - .8, .22, .32, .26, .004)
                shelves(b, x0 + .1, x1 - .1, .02, 2.0, z1, .34, 'grey')
            elif kind == 'salon':
                for i in range(n): x = x0 + W * (i + .5) / n; b.ink('bright', 0, rough=.05); b.box(x, 1.45, z1 + .04, .62, 1.1, .02, .004); b.ink('soft', 3.); b.block(x - .36, x - .33, .95, 1.95, z1 + .02, z1 + .05, 0); b.block(x + .33, x + .36, .95, 1.95, z1 + .02, z1 + .05, 0); b.ink('shell'); b.block(x - .4, x + .4, .78, .82, z1, z1 + .34, .015); chair(b, x, z1 + .85, seat='black', turn=180, leg='bright'); b.ink('black')
                plant(b, x0 + .4, z0 - .4, h=1.5); plant(b, x1 - .4, z0 - .4, h=1.3)
            elif kind == 'clinic':
                b.ink('teal'); b.block(x0 + W * .3, x1 - W * .15, 0, 1.05, z1 + .9, z1 + 1.35, .02); b.ink('white'); b.block(x0 + W * .3 - .05, x1 - W * .15 + .05, 1.05, 1.09, z1 + .82, z1 + 1.45, .006); [chair(b, x0 + .5 + i * .55, z0 - .55, seat='teal', leg='steel', turn=180) for i in range(int(W / .75))]; shelves(b, x0 + .2, x0 + W * .28, .1, 2.1, z1, .3, 'white'); plant(b, x1 - .35, z0 - .4)
            else:
                shelves(b, x0 + .08, x1 - .08, .05, min(2.4, T - .35), z1, .34, 'champagne' if kind == 'books' else 'shell')
                for i in range(n): x = x0 + W * (i + .5) / n; b.ink('champagne' if kind == 'books' else 'shell'); b.block(x - .55, x + .55, 0, .82, z0 - 1.2, z0 - .55, .008); shelves(b, x - .5, x + .5, .84, 1.42, z0 - .92, .20, 'champagne' if kind == 'books' else 'shell', rows=2)
        elif kind == 'gym':
            for i in range(max(2, round(W / 2.2))):
                x = x0 + W * (i + .5) / max(2, round(W / 2.2)); b.ink('black'); b.block(x - .32, x + .32, .10, .22, z0 - 2., z0 - .45, .03); b.ink('gunmetal'); [b.pipe([(x + q, .15, z0 - .55), (x + q, 1.25, z0 - .40), (x + q, 1.30, z0 - .85)], .025, 8, .1) for q in (-.34, .34)]; b.ink('black'); b.box(x, 1.30, z0 - .42, .60, .30, .06, .02); b.ink('cyan', 2.); b.box(x, 1.31, z0 - .455, .34, .16, .004, 0)
            b.ink('cool', 5.); [b.block(x0 + .3, x1 - .3, T - .30, T - .26, z0 - .6 - k * 1.3 - .03, z0 - .6 - k * 1.3 + .03, 0) for k in range(max(1, int(D / 1.3)))]; b.ink('yellow'); b.block(x0, x1, 1.0, 1.25, z1 + .005, z1 + .02, 0)
        elif kind == 'karaoke':
            n = max(1, round(W / 2.6))
            for i in range(n):
                l, r = x0 + W * i / n, x0 + W * (i + 1) / n; b.ink('black'); b.block(r - .04, r + .04, 0, T, z1, z0 - .3, 0); c = [('pink', 'cloth_navy'), ('cyan', 'cloth_red'), ('violet', 'seat'), ('neon_yellow', 'cloth_green')][(i + seed) % 4]; b.ink(c[0], 3.2); b.block(l + .15, r - .15, T - .10, T - .06, z1 + .10, z1 + .14, 0); b.block(l + .10, l + .14, .3, T - .1, z1 + .10, z1 + .14, 0); b.ink(c[1]); b.block(l + .2, r - .25, .12, .44, z1 + .1, z1 + .75, .05); b.block(l + .2, r - .25, .44, .95, z1 + .1, z1 + .30, .05); b.ink('glass' if False else 'black'); b.block(l + .6, r - .65, .38, .42, z1 + 1.05, z1 + 1.55, .006); b.art(['skyline_news', 'grav_race', 'halo_audio', 'colonies'][(i + seed) % 4], (l + r) / 2, 1.75, z1 + .06, 1.1, glow=1.5)
        elif kind == 'arcade':
            for k in range(max(1, int(D / 1.6))):
                for i in range(int(W / 1.0)):
                    x, z = x0 + .55 + i * 1.0, z0 - .9 - k * 1.6; b.ink('black'); b.block(x - .36, x + .36, 0, 1.0, z - .38, z + .30, .02); b.block(x - .36, x + .36, 1.0, 1.95, z - .38, z - .12, .02); b.art(['grav_race', 'colonies', 'halo_audio', 'nova_cola'][(i + k) % 4], x, 1.36, z - .115, .58, .44, 2.2, (.3, 0, 1, 1)); b.ink(['pink', 'cyan', 'neon_yellow', 'mint', 'violet'][(i * 2 + k) % 5], 3.); b.block(x - .34, x + .34, 1.78, 1.92, z - .12, z - .10, 0)
            b.ink('violet', 3.); [b.block(x0 + .1, x1 - .1, T - .06, T - .02, z0 - .5 - k * 1.2, z0 - .46 - k * 1.2, 0) for k in range(max(1, int(D / 1.2)))]
        else:
            pendant(b, (x0 + x1) / 2, T, (z0 + z1) / 2, .5, 'cream', la, .2, 1); b.ink('cloth_navy'); b.block(x0 + .15, x0 + min(W - .3, 1.9), .1, .42, z1 + .05, z1 + .85, .06); b.block(x0 + .15, x0 + min(W - .3, 1.9), .42, .85, z1 + .05, z1 + .25, .05); shelves(b, x1 - min(1.1, W * .4), x1 - .1, .1, 2.0, z1, .28, 'shell'); plant(b, x1 - .4, z0 - .45, h=1.4)
# ---------------------------------------------------------------- outside
def ac_unit(b, x, y, z=0., w=.84, h=.62, d=.30, pipe=True, feet=True):
    """A condenser on wall brackets: case with a pressed ring, fan behind a wire guard, a lagged pair of pipes."""
    with b.at(x, y, z + .10 + d / 2):
        b.ink('white', tone=b.rng.random()); b.box(0, h / 2, 0, w, h, d, .014); r = h * .40; cx = -w * .13
        with b.at(cx, h / 2, d / 2, 90):
            b.ink('black'); b.lathe([(0, .002), (r, .002)][::-1], 24); b.ink('darkgrey')
            for k in range(4):
                with b.at(0, 0, 0, 0, k * 90 + 20): b.box(r * .48, .010, 0, r * .80, .006, r * .42, .002, put(0, 0, 0, 16))
            b.ink('white'); b.lathe([(r + .022, .001), (r + .016, .022), (r, .022), (r - .006, .004)], 28); b.ink('grey')
            for q in (.2, .36, .52, .68, .84, .98): b.lathe([(r * q - .003, .018), (r * q, .021), (r * q + .003, .018)][::-1], 24, smooth=80)
            for k in range(6): a = math.pi * k / 3; b.rod((math.cos(a) * r * .2, .019, math.sin(a) * r * .2), (math.cos(a) * r, .019, math.sin(a) * r), .003, n=4, caps=False)
            b.lathe([(r * .2, .017), (r * .2, .023), (0, .024)], 12)
        b.ink('grille_white'); b.block(w * .36, w * .48, h * .12, h * .88, d / 2 - .002, d / 2 + .003, 0); b.ink('grey'); b.block(w * .5 - .003, w * .5 + .035, h * .12, h * .48, -.09, .08, .008)
        if feet:
            b.ink('galv')
            for q in (-w * .34, w * .34): b.block(q - .02, q + .02, -.04, 0, -d / 2 - .10, d / 2 + .03, .003); b.rod((q, -.04, d / 2), (q, -.34, -d / 2 - .09), .010, n=5, caps=False)
        if pipe: b.ink('cream'); b.pipe([(w * .5 + .03, h * .25, -.02), (w * .5 + .11, h * .25, -.02), (w * .5 + .11, h * .25, -d / 2 - .06), (w * .5 + .11, h * 1.35, -d / 2 - .06)], .024, 7, .05)
def drain(b, x, y0, y1, z=.07, r=.05, ink='galv', head=True):
    b.ink(ink); b.rod((x, y0, z), (x, y1, z), r, n=10, caps=False)
    for i in range(int((y1 - y0) / 1.5) + 1):
        y = y0 + .3 + i * 1.5
        if y < y1 - .1: b.rod((x, y - .02, z), (x, y + .02, z), r + .008, n=10, caps=False); b.block(x - .012, x + .012, y - .015, y + .015, -.0, z, 0)
    if head: b.block(x - .11, x + .11, y1, y1 + .20, z - .07, z + .09, .01)
def conduit(b, pts, r=.012, ink='galv', clips=True): b.ink(ink); b.pipe(pts, r, 6, .06, 3)
def meter(b, x, y, z=0.):
    b.ink('grey'); b.box(x, y, z + .07, .24, .34, .14, .012); b.ink('black'); b.box(x, y + .07, z + .142, .13, .10, .006, .002); b.ink('white'); b.box(x, y - .07, z + .142, .12, .05, .003, 0); conduit(b, [(x, y - .17, z + .05), (x, y - 1., z + .05)])
def cabinet(b, x, y, z, w=.7, h=1.1, d=.24, ink='grey', vents=True):
    b.ink(ink); b.block(x - w / 2, x + w / 2, y, y + h, z, z + d, .012); b.ink('black'); b.block(x - .002, x + .002, y + .04, y + h - .04, z + d - .002, z + d + .001, 0); b.ink('steel'); [b.box(x + q, y + h * .52, z + d + .012, .02, .10, .02, .004) for q in (-.05, .05)]
    if vents: b.ink('grille'); [b.block(x + q - w * .16, x + q + w * .16, y + h * .80, y + h * .90, z + d, z + d + .004, 0) for q in (-w * .25, w * .25)]
def wall_lamp(b, x, y, z=0., lamp='warm', ink='black', kind=0):
    b.ink(ink); b.box(x, y, z + .03, .11, .20, .06, .01)
    if kind == 0: b.block(x - .07, x + .07, y - .13, y + .13, z + .06, z + .16, .01); b.ink(lamp); b.box(x, y - .134, z + .11, .11, .008, .08, 0); b.box(x, y + .134, z + .11, .11, .008, .08, 0)
    elif kind == 1: b.pipe([(x, y, z + .05), (x, y + .12, z + .18), (x, y + .12, z + .42)], .014, 8, .08); shade(b, x, y + .10, z + .42, lamp)
    else: b.ink(lamp); b.ball(x, y, z + .16, .10, 14)
def shade(b, x, y, z, lamp='warm'):
    with b.at(x, y, z): b.lathe([(.17, -.16), (.165, -.155), (.06, -.03), (.035, .04), (0, .05)], 16); b.ink(lamp); b.ball(0, -.12, 0, .07, 10)
def downlight(b, x, y, z, lamp='warm', r=.062):
    with b.at(x, y, z): b.ink('steel'); b.lathe([(r * 1.35, 0), (r * 1.35, .012), (r * .97, .012)][::-1], 16); b.ink(lamp, 9.); b.lathe([(0, .006), (r, .006)][::-1], 12)
def spot(b, x, y, z, aim=60, lamp='flood', turn=0.):
    """A floodlight on an arm, tipped down at what it lights."""
    with b.at(x, y, z, 0, turn): b.ink('black'); b.pipe([(0, 0, 0), (0, .10, .25), (0, .10, .95)], .018, 6, .15); T = put(0, .10, .98, aim); keep = b.T; b.T = b.T @ T; b.box(0, 0, 0, .30, .20, .09, .012); [b.box(0, q, -.06, .24, .012, .05, 0) for q in (-.07, -.035, 0, .035, .07)]; b.ink(lamp); b.grid(-.13, .13, -.08, .08, .047); b.T = keep
def lightbox(b, name, x, y, z, w, h=None, deep=.18, glow=1.7, case='iron', feet=None, both=False):
    """A sign case standing off the wall at z: folded sheet, a rebate, a lit face, screws along the edge."""
    X, Y, W, H = sheet()[0]['cells'][name]; h = h or w * H / W; b.ink(case); e = .035
    b.block(x - w / 2 - e, x + w / 2 + e, y - h / 2 - e, y + h / 2 + e, z, z + deep, .012); b.art(name, x, y, z + deep + .002, w, h, glow)
    for q in (-1, 1): b.ink(case); b.block(x - w / 2 - e, x + w / 2 + e, y + q * (h / 2 + e * .5) - e * .5, y + q * (h / 2 + e * .5) + e * .5, z + deep - .005, z + deep + .014, .003); b.block(x + q * (w / 2 + e * .5) - e * .5, x + q * (w / 2 + e * .5) + e * .5, y - h / 2, y + h / 2, z + deep - .005, z + deep + .014, .003)
    if feet: b.ink('galv'); [b.block(x + q * w * .38 - .025, x + q * w * .38 + .025, y + s * h * .3 - .025, y + s * h * .3 + .025, feet, z, .003) for q in (-1, 1) for s in (-1, 1)]
def blade(b, names, x, y0, z, w=1.5, pitch=None, gap=.05, deep=.26, glow=1.75, case='iron', off=.30):
    """Tenants' signs stacked on a mast out from the wall, read from both ways along the street. Bottom up."""
    X, Y, W, H = sheet()[0]['cells'][names[0]]; h = pitch or w * H / W; n = len(names); top = y0 + n * (h + gap) + .10
    b.ink(case); b.block(x - deep / 2 - .02, x + deep / 2 + .02, y0 - .06, top, z + off, z + off + .06, .006); b.block(x - deep / 2 - .02, x + deep / 2 + .02, y0 - .06, top, z + off + w + .06, z + off + w + .12, .006); b.block(x - deep / 2 - .03, x + deep / 2 + .03, top, top + .05, z + off - .02, z + off + w + .14, .008); b.block(x - deep / 2 - .03, x + deep / 2 + .03, y0 - .11, y0 - .06, z + off - .02, z + off + w + .14, .008)
    for i, m in enumerate(names):
        y = y0 + i * (h + gap); b.ink(case); b.block(x - deep / 2, x + deep / 2, y, y + h, z + off + .06, z + off + w + .06, .010)
        for s in (-1, 1):
            with b.at(x + s * (deep / 2 + .003), y + h / 2, z + off + .06 + w / 2, 0, 90 * s): b.art(m, 0, 0, 0, w - .03, h - .02, glow)
    b.ink('galv')
    for k in range(max(2, round((top - y0) / 1.6))): y = y0 + .3 + (top - y0 - .6) * k / max(1, max(2, round((top - y0) / 1.6)) - 1); b.block(x - .03, x + .03, y - .04, y + .04, z, z + off, .004); b.block(x - .10, x + .10, y - .12, y + .12, z, z + .014, .003); bolts(b, [(x + q, y + s, z + .014) for q in (-.07, .07) for s in (-.09, .09)], .012)
    conduit(b, [(x + .16, y0 + .5, z + .03), (x + .16, y0 + .5, z + off * .7), (x + .05, y0 + .5, z + off)])
def billboard(b, name, x, y, z, w, glow=1.7, h=None, legs=0., lamps=False, deep=.30, led=False):
    """A roof or wall board: framed face, lattice behind it, a catwalk under it. 'legs' is how far down it stands."""
    X, Y, W, H = sheet()[0]['cells'][name]; h = h or w * H / W; b.art(name, x, y, z + .004, w, h, glow); e = .10; b.ink('iron')
    for q in (-1, 1): b.block(x - w / 2 - e, x + w / 2 + e, y + q * (h / 2 + e / 2) - e / 2, y + q * (h / 2 + e / 2) + e / 2, z - deep, z + .05, .01); b.block(x + q * (w / 2 + e / 2) - e / 2, x + q * (w / 2 + e / 2) + e / 2, y - h / 2 - e, y + h / 2 + e, z - deep, z + .05, .01)
    b.ink('seam')
    with b.at(x, 0, z - deep, 0, 180): b.grid(-w / 2, w / 2, y - h / 2, y + h / 2)
    n = max(2, round(w / 2.4)); b.ink('galv'); lo = y - h / 2 - e
    for i in range(n + 1):
        q = x - w / 2 + w * i / n; b.box(q, y - legs / 2, z - deep - .06, .09, h + legs, .09, .006)
        if legs:
            b.rod((q, y + h * .25, z - deep - .06), (q, lo - legs + .1, z - deep - 1.5), .035, n=6, caps=False); b.box(q, lo - legs + .05, z - deep - .75, .07, .07, 1.6, .005); b.rod((q, lo - legs * .4, z - deep - .06), (q, lo - legs + .1, z - deep - .8), .022, n=5, caps=False)
        if i < n and legs: b.rod((q, lo - legs + .1, z - deep - .06), (q + w / n, lo, z - deep - .06), .016, n=5, caps=False); b.rod((q, lo, z - deep - .06), (q + w / n, lo - legs + .1, z - deep - .06), .016, n=5, caps=False)
    b.ink('perf_dark'); b.block(x - w / 2, x + w / 2, lo - .06, lo - .03, z + .05, z + .62, 0); b.ink('galv'); [b.rod((x - w / 2, lo + q, z + .62), (x + w / 2, lo + q, z + .62), .014, n=5, caps=False) for q in (.45, .95)]
    for i in range(n + 1): q = x - w / 2 + w * i / n; b.rod((q, lo - .06, z + .62), (q, lo + .95, z + .62), .016, n=5, caps=False); b.rod((q, lo - .06, z + .60), (q, lo - .45, z - .02), .016, n=5, caps=False)
    if lamps: [spot(b, x - w / 2 + w * (i + .5) / n, y + h / 2 + e, z, 128) for i in range(n)]
def awning(b, x0, x1, y, z, out=1.2, drop=.45, ink='cloth_red', alt=None, valance=.22):
    n = max(3, round((x1 - x0) / .42)); w = (x1 - x0) / n
    for i in range(n):
        b.ink(alt if alt and i % 2 else ink); l = x0 + i * w; b.curve(lambda u, v: (l + w * u, y - drop * v - .02 * math.sin(math.pi * v) - .012 * math.sin(math.pi * u), z + out * v), 3, 4, True); b.curve(lambda u, v: (l + w * u, y - drop - v * (valance - .05 * (1 - math.sin(math.pi * u))), z + out + .015 * math.sin(v * 3)), 6, 2, True)
    b.ink('iron'); b.rod((x0, y - drop, z + out), (x1, y - drop, z + out), .016, n=6); [b.rod((q, y - drop, z + out), (q, y - drop - .35, z + .03), .014, n=6, caps=False) for q in (x0 + .05, x1 - .05)]; b.rod((x0, y, z + .02), (x1, y, z + .02), .025, n=8)
def canopy(b, x0, x1, y, z, out=1.1, ink='gunmetal', lamps='warm', soffit='oak', deep=.16, n=None):
    """A flat steel canopy with a boarded soffit and lamps let into it."""
    b.ink(ink); b.block(x0, x1, y, y + deep, z + out - .06, z + out, .006); [b.block(q - .03, q + .03, y, y + deep, z, z + out, .005) for q in (x0 + .03, x1 - .03)]; b.block(x0, x1, y + deep - .02, y + deep, z, z + out, 0); b.ink(soffit); b.floor(x0 + .06, x1 - .06, z, z + out - .06, y + .03, False, .4); n = n or max(2, round((x1 - x0) / 1.4))
    for i in range(n): downlight(b, x0 + (x1 - x0) * (i + .5) / n, y + .017, z + out * .55, lamps)
def railing(b, x0, x1, y, z, h=1.05, ink='iron', bars=.11, solid=None):
    b.ink(ink); b.block(x0, x1, y + h - .03, y + h + .012, z - .025, z + .025, .006); b.block(x0, x1, y + .08, y + .11, z - .012, z + .012, .003); n = max(1, round((x1 - x0) / 1.5)); [b.block(x0 + (x1 - x0) * i / n - .02, x0 + (x1 - x0) * i / n + .02, y, y + h, z - .02, z + .02, .004) for i in range(n + 1)]
    if solid: b.ink(solid); b.block(x0 + .03, x1 - .03, y + .12, y + h - .06, z - .004, z + .004, 0)
    elif bars: [b.rod((x0 + (i + .5) * bars, y + .11, z), (x0 + (i + .5) * bars, y + h - .03, z), .007, n=5, caps=False) for i in range(int((x1 - x0) / bars))]
def lantern(b, x, y, z, r=.17, ink='#d8351c', glow=2.4, rope=.2):
    b.ink('black'); b.rod((x, y + r * 1.25, z), (x, y + r * 1.25 + rope, z), .004, n=4, caps=False); b.mix(ink, .6, 0, CLOTH, glow)
    with b.at(x, y, z):
        pr = [(r * math.sin(math.pi * (.13 + .74 * i / 12)) * (1 if i % 2 else .955), -r * 1.22 * math.cos(math.pi * (.13 + .74 * i / 12))) for i in range(13)]; b.lathe(pr, 16, smooth=80); b.ink('black'); [b.lathe([(r * .40, s * r * 1.13 - .02), (r * .42, s * r * 1.13), (r * .40, s * r * 1.13 + .02), (0, s * r * 1.13 + .02)], 12) for s in (-1, 1)]
def tank(b, x, z, y, r=1.0, h=1.7, ink='cream'):
    with b.at(x, y, z):
        b.ink('galv'); [b.box(q * r * .62, .45, w * r * .62, .08, .9, .08, .005) for q in (-1, 1) for w in (-1, 1)]; b.block(-r * .8, r * .8, .86, .94, -r * .8, r * .8, .006); b.ink(ink); b.lathe([(0, .94), (r, .94), (r, 1.0)] + [q for i in range(5) for q in ((r + .02, 1.0 + h * i / 5 + .05), (r, 1.0 + h * i / 5 + .10), (r, 1.0 + h * (i + 1) / 5 - .02))] + [(r * .96, 1.02 + h), (r * .3, 1.02 + h + .22), (.22, 1.02 + h + .24), (.22, 1.10 + h + .24), (0, 1.10 + h + .24)], 26); b.ink('galv'); [b.rod((q, 0, r + .08), (q, 1.1 + h, r + .08), .014, n=5, caps=False) for q in (-.18, .18)]; [b.rod((-.18, .25 + i * .28, r + .08), (.18, .25 + i * .28, r + .08), .010, n=5, caps=False) for i in range(int((1. + h) / .28))]; b.pipe([(r * .5, .94, -r * .3), (r * .5, .3, -r * .3), (r * 1.5, .3, -r * .3), (r * 1.5, 0, -r * .3)], .04, 8)
def chiller(b, x, z, y, w=2.2, d=1.1, h=1.5, turn=0.):
    """A roof plant unit with its fans on top."""
    with b.at(x, y, z, 0, turn):
        b.ink('galv'); [b.block(-w / 2, w / 2, 0, .10, q - .05, q + .05, .004) for q in (-d * .35, d * .35)]; b.ink('white'); b.block(-w / 2, w / 2, .10, h, -d / 2, d / 2, .015); b.ink('grille'); [b.block(-w / 2 + .08 + i * w / 3, -w / 2 - .08 + (i + 1) * w / 3, .22, h - .18, d / 2 - .002, d / 2 + .006, 0) for i in range(3)]; [b.block(-w / 2 + .08 + i * w / 3, -w / 2 - .08 + (i + 1) * w / 3, .22, h - .18, -d / 2 - .006, -d / 2 + .002, 0) for i in range(3)]
        for q in (-w / 4, w / 4):
            with b.at(q, h, 0): r = min(d * .42, w * .21); b.ink('white'); b.lathe([(r + .04, 0), (r + .04, .10), (r, .10), (r, 0)], 22); b.ink('black'); b.lathe([(0, .01), (r, .01)][::-1], 18); b.ink('darkgrey'); [b.box(math.cos(a) * r * .5, .05, math.sin(a) * r * .5, r * .8, .008, r * .4, 0, None) for a in (0.3, 1.87, 3.44, 5.01)]; b.ink('grey'); [b.lathe([(r * k - .004, .10), (r * k, .104), (r * k + .004, .10)][::-1], 20, smooth=80) for k in (.3, .5, .7, .9)]
def duct(b, pts, w=.5, h=.4, ink='galv'):
    """Square ventilation trunk with a flange at every length."""
    pts = [np.array(p, float) for p in pts]; b.ink(ink)
    for p, q in zip(pts, pts[1:]):
        d = q - p; l = np.linalg.norm(d); u = d / l; up = (0, 1, 0) if abs(u[1]) < .9 else (0, 0, 1); b.run([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)], p - u * h * .5, q + u * h * .5, up)
        for i in range(int(l / 1.2) + 1): m = p + u * min(l, i * 1.2 + .1); e = .03; b.run([(-w / 2 - e, -h / 2 - e), (w / 2 + e, -h / 2 - e), (w / 2 + e, h / 2 + e), (-w / 2 - e, h / 2 + e)], m, m + u * .03, up)
def mast(b, x, z, y, h=4.):
    b.ink('galv'); b.rod((x, y, z), (x, y + h, z), .035, .02, 7); [b.rod((x, y + h * .6, z), (x + math.cos(a) * 1.2, y, z + math.sin(a) * 1.2), .005, n=4, caps=False) for a in (.5, 2.6, 4.7)]; [b.rod((x - .5 + k * .08, y + h * (.70 + k * .08), z), (x + .5 - k * .08, y + h * (.70 + k * .08), z), .008, n=5) for k in range(4)]; b.ink('neon_red', 6.); b.ball(x, y + h + .05, z, .05, 8)
def dish(b, x, y, z, r=.35, turn=20.):
    with b.at(x, y, z, 0, turn): b.ink('galv'); b.pipe([(0, 0, 0), (0, 0, .2), (0, .25, .3)], .02, 6); T = put(0, .28, .36, 62); keep = b.T; b.T = b.T @ T; b.ink('white'); p = [(r * q, r * .35 * q * q) for q in (0, .25, .5, .75, 1.)]; b.lathe(p, 20, smooth=80); b.lathe([(a, c + .008) for a, c in p][::-1], 20, smooth=80); b.ink('grey'); b.rod((r * .8, r * .25, 0), (0, r * .9, 0), .008, n=5); b.box(0, r * .9, 0, .06, .08, .06, .005); b.T = keep
def cable(b, p, q, sag=.4, r=.012, ink='rubber', n=14):
    p, q = np.array(p, float), np.array(q, float); b.ink(ink); b.pipe([p + (q - p) * i / n - np.array([0, sag * 4 * (i / n) * (1 - i / n), 0]) for i in range(n + 1)], r, 5, .01, 1, False)
def parapet(b, x0, x1, z0, z1, y, h=.9, ink='slab_dark', cap='steel', t=.22):
    """A wall round a roof with a metal coping, and the roof inside it."""
    b.ink('concrete_dark'); b.floor(x0, x1, z0, z1, y, step=1.2); b.ink(ink); b.block(x0, x1, y, y + h, z1 - t, z1, 0); b.block(x0, x1, y, y + h, z0, z0 + t, 0); b.block(x0, x0 + t, y, y + h, z0, z1, 0); b.block(x1 - t, x1, y, y + h, z0, z1, 0); b.ink(cap); e = .04; b.block(x0 - e, x1 + e, y + h, y + h + .05, z1 - t - e, z1 + e, .008); b.block(x0 - e, x1 + e, y + h, y + h + .05, z0 - e, z0 + t + e, .008); b.block(x0 - e, x0 + t + e, y + h, y + h + .05, z0, z1, .008); b.block(x1 - t - e, x1 + e, y + h, y + h + .05, z0, z1, .008)
def stair(b, x, y0, y1, z0, z1, w=1.0, ink='iron', tread='perf'):
    """An outside steel flight from (y0, z0) up to (y1, z1)."""
    n = max(3, round(abs(y1 - y0) / .19)); L = math.hypot(y1 - y0, z1 - z0); b.ink(ink)
    for s in (-1, 1): b.run([(-.02, -.12), (.02, -.12), (.02, .12), (-.02, .12)], (x + s * w / 2, y0, z0), (x + s * w / 2, y1, z1), (0, 1, 0)); b.pipe([(x + s * w / 2, y0 + 1., z0), (x + s * w / 2, y1 + 1., z1)], .018, 6); [b.rod((x + s * w / 2, y0 + (y1 - y0) * i / 6, z0 + (z1 - z0) * i / 6), (x + s * w / 2, y0 + (y1 - y0) * i / 6 + 1., z0 + (z1 - z0) * i / 6), .012, n=5, caps=False) for i in range(7)]
    for i in range(n): t = (i + .5) / n; b.ink(tread); b.box(x, y0 + (y1 - y0) * (i + 1) / n - .02, z0 + (z1 - z0) * t, w - .05, .03, abs(z1 - z0) / n + .03, 0); b.ink('yellow'); b.box(x, y0 + (y1 - y0) * (i + 1) / n - .003, z0 + (z1 - z0) * t - math.copysign(abs(z1 - z0) / n * .5, z1 - z0), w - .06, .008, .03, 0)
def bolts(b, pts, r=.018, ink='steel'):
    b.ink(ink)
    for x, y, z in pts:
        with b.at(x, y, z, 90): b.lathe([(r, 0), (r, r * .7), (r * .8, r * .9), (0, r * .9)], 6, smooth=10)
