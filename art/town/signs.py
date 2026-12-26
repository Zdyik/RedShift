"""Everything printed or lit in the trade canyon: billboards, tenants' light boxes, menus, station plates.
Drawn with cairo from open fonts (see SOURCES.md) and packed on one 4096 sheet with an index beside it."""
import cairocffi as C, math, json, random, sys, os
import numpy as np, cv2
SHEET, TALL = 4096, 6144
cells = {}
def cell(name, w, h):
    def d(f): cells[name] = (w, h, f); return f
    return d
def rgb(h): h = h.lstrip('#'); return tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
class P:
    def __init__(s, w, h, bg='#ffffff'):
        s.w, s.h = w, h; s.sf = C.ImageSurface(C.FORMAT_ARGB32, w, h); s.c = C.Context(s.sf); s.c.set_antialias(C.ANTIALIAS_BEST); s.fill(bg); s.c.rectangle(0, 0, w, h); s.c.fill()
    def fill(s, col, a=1.):
        r, g, b = rgb(col) if isinstance(col, str) else col; s.c.set_source_rgba(r, g, b, a)
    def grad(s, x0, y0, x1, y1, *stops):
        g = C.LinearGradient(x0, y0, x1, y1)
        for t, c in stops: g.add_color_stop_rgb(t, *rgb(c))
        s.c.set_source(g)
    def glow(s, x, y, r, col, a=1.):
        g = C.RadialGradient(x, y, 0, x, y, r); q = rgb(col); g.add_color_stop_rgba(0, *q, a); g.add_color_stop_rgba(1, *q, 0); s.c.set_source(g); s.c.rectangle(0, 0, s.w, s.h); s.c.fill()
    def rect(s, x, y, w, h, col, r=0, a=1., line=0):
        if col: s.fill(col, a)
        c = s.c
        if r:
            c.new_sub_path(); c.arc(x + w - r, y + r, r, -math.pi / 2, 0); c.arc(x + w - r, y + h - r, r, 0, math.pi / 2); c.arc(x + r, y + h - r, r, math.pi / 2, math.pi); c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi); c.close_path()
        else: c.rectangle(x, y, w, h)
        if line: c.set_line_width(line); c.stroke()
        else: c.fill()
    def disc(s, x, y, r, col, a=1., line=0, sy=1.):
        if col: s.fill(col, a)
        s.c.save(); s.c.translate(x, y); s.c.scale(1, sy); s.c.arc(0, 0, r, 0, 2 * math.pi); s.c.restore()
        if line: s.c.set_line_width(line); s.c.stroke()
        else: s.c.fill()
    def path(s, pts, col, close=True, line=0, a=1., curve=False, cap=True):
        if col: s.fill(col, a)
        s.c.move_to(*pts[0])
        if curve:
            for i in range(1, len(pts), 3): s.c.curve_to(*pts[i], *pts[i + 1], *pts[i + 2])
        else:
            for p in pts[1:]: s.c.line_to(*p)
        if close: s.c.close_path()
        if line: s.c.set_line_width(line); s.c.set_line_cap(C.LINE_CAP_ROUND if cap else C.LINE_CAP_BUTT); s.c.set_line_join(C.LINE_JOIN_ROUND); s.c.stroke()
        else: s.c.fill()
    def text(s, t, x, y, size, col, font='Barlow', bold=True, align='l', fit=0, track=0., a=1., turn=0, line=0):
        """Baseline at y. 'fit' is the widest it may run; it shrinks to that."""
        c = s.c; heavy = font.endswith(' Bold'); c.select_font_face(font.removesuffix(' Bold'), C.FONT_SLANT_NORMAL, C.FONT_WEIGHT_BOLD if heavy else C.FONT_WEIGHT_NORMAL)
        def width(z):
            c.set_font_size(z)
            return sum(c.text_extents(ch)[4] + track * z for ch in t) - track * z if track else c.text_extents(t)[4]
        w = width(size)
        if fit and w > fit: size *= fit / w; w = width(size)
        c.save(); c.translate(x, y); c.rotate(math.radians(turn)); x0 = {'l': 0, 'c': -w / 2, 'r': -w}[align]
        if col: s.fill(col, a)
        c.set_font_size(size); c.move_to(x0, 0)
        if track:
            q = x0
            for ch in t: c.move_to(q, 0); c.text_path(ch); q += c.text_extents(ch)[4] + track * size
        else: c.text_path(t)
        if line: c.set_line_width(line); c.set_line_join(C.LINE_JOIN_ROUND); c.stroke()
        else: c.fill()
        c.restore(); return size
    def done(s):
        s.sf.flush(); return np.frombuffer(s.sf.get_data(), np.uint8).reshape(s.h, s.sf.get_stride() // 4, 4)[:, :s.w, :3].copy()
A, B, D = 'Anton', 'Bebas Neue', 'Barlow Condensed'
# ------------------------------------------------------------------ billboards, two to one
@cell('nova_cola', 1024, 512)
def _(w, h):
    p = P(w, h); p.grad(0, 0, w, h, (0, '#e8481f'), (.55, '#d21f2b'), (1, '#8c0f2a')); p.c.paint()
    for i in range(9): p.path([(i * 150 - 260, h), (i * 150 - 190, h), (i * 150 + 130, 0), (i * 150 + 60, 0)], '#ffffff', a=.05)
    p.glow(790, 250, 330, '#ffc06a', .75)
    # the can
    p.c.save(); p.c.translate(800, 262); p.c.rotate(.14)
    p.grad(-105, 0, 105, 0, (0, '#7e0d1c'), (.18, '#e23a35'), (.34, '#ff9a83'), (.46, '#dd2a2e'), (.85, '#a3131f'), (1, '#5c0814')); p.rect(-104, -186, 208, 372, None, 26)
    p.grad(-90, 0, 90, 0, (0, '#8d9196'), (.3, '#f7f8fa'), (.6, '#a6abb0'), (1, '#5d6166')); p.rect(-90, -216, 180, 34, None, 12); p.rect(-90, 184, 180, 26, None, 10)
    p.path([(-104, 60), (-40, -10), (40, 110), (104, 20), (104, 80), (40, 170), (-40, 50), (-104, 120)], '#ffffff', close=False); p.text('NOVA', 0, -52, 84, '#ffffff', 'Righteous', align='c'); p.c.restore()
    g = random.Random(3)
    for _ in range(120): x, y, r = g.uniform(640, 960), g.uniform(40, 480), g.uniform(1.5, 5); p.disc(x, y, r, '#ffffff', .28); p.disc(x - r * .3, y - r * .3, r * .35, '#ffffff', .8)
    p.text('NOVA', 56, 236, 236, '#fff3e4', 'Righteous', fit=560); p.text('COLA', 60, 392, 172, '#ffd9b0', 'Righteous', fit=430); p.text('COLD SINCE THE FIRST ORBIT', 62, 452, 40, '#ffffff', D, track=.06)
    return p.done()
@cell('grav_race', 1024, 512)
def _(w, h):
    p = P(w, h, '#0b0a1e'); p.grad(0, 0, 0, h, (0, '#14103c'), (.62, '#5a1a78'), (.63, '#0b0a1e'), (1, '#05050d')); p.c.paint(); p.glow(680, 318, 420, '#ff4a86', .8)
    for i in range(-14, 15): p.path([(680 + i * 24, 322), (680 + i * 190, h)], '#ff79b8', False, 2.4, .55)
    for i in range(9): y = 322 + 190 * (i / 8) ** 2.2; p.path([(0, y), (w, y)], '#ff79b8', False, 1 + i * .35, .5)
    for i, (x, y, z, c) in enumerate([(610, 372, 1., '#ffe14d'), (820, 340, .6, '#4de1ff'), (500, 334, .45, '#ffffff')]):
        p.c.save(); p.c.translate(x, y); p.c.scale(z, z); p.path([(-150, 16), (-60, -34), (40, -44), (165, 8), (150, 26), (-130, 34)], c); p.path([(-30, -36), (30, -40), (86, -14), (-10, -10)], '#10142a'); p.path([(-150, 16), (-420, 10), (-420, 26), (-140, 32)], c, a=.35); p.c.restore()
    p.text('GRAV', 48, 158, 170, '#ffffff', A); p.text('RACE', 48, 306, 170, '#ffe14d', A); p.rect(420, 52, 290, 58, '#ff2f73', 8); p.text('FINALS  21:00', 565, 97, 48, '#ffffff', D, align='c'); p.text('HARBOUR RING  /  ALL EIGHT TEAMS  /  LIVE ON DECK 2', 48, 478, 34, '#ffffff', D, track=.05)
    return p.done()
@cell('colonies', 1024, 512)
def _(w, h):
    p = P(w, h); p.grad(0, 0, 0, h, (0, '#041326'), (.6, '#0f4a63'), (1, '#e6955a')); p.c.paint(); g = random.Random(9)
    for _ in range(160): p.disc(g.uniform(0, w), g.uniform(0, 300), g.uniform(.6, 1.9), '#ffffff', g.uniform(.3, .9))
    p.c.save(); p.c.translate(740, 210); p.c.rotate(-.32); p.fill('#f7dcae', .9); p.c.scale(1, .22); p.c.arc(0, 0, 268, math.pi, 2 * math.pi); p.c.set_line_width(46); p.c.stroke(); p.c.restore()
    p.grad(600, 60, 880, 360, (0, '#ffe7bd'), (.45, '#e69a62'), (1, '#5b2a3f')); p.disc(740, 210, 150, None)
    p.c.save(); p.c.translate(740, 210); p.c.rotate(-.32); p.fill('#f7dcae', .95); p.c.scale(1, .22); p.c.arc(0, 0, 268, 0, math.pi); p.c.set_line_width(46); p.c.stroke(); p.c.restore()
    p.path([(0, 430), (120, 380), (260, 410), (420, 350), (600, 420), (800, 372), (1024, 424), (1024, 512), (0, 512)], '#2a1626'); p.path([(0, 470), (200, 440), (460, 468), (760, 436), (1024, 470), (1024, 512), (0, 512)], '#140b18')
    p.text('THE OUTER', 54, 132, 96, '#ffffff', 'Oswald', track=.02); p.text('COLONIES', 54, 246, 124, '#ffffff', 'Oswald', track=.02); p.text('Eleven worlds. One ticket.', 58, 306, 34, '#ffe7bd', 'Playfair Display'); p.text('RELAY PASSAGES   PIER 9', 56, 486, 32, '#ffffff', D, track=.10)
    return p.done()
@cell('kessari_tea', 1024, 512)
def _(w, h):
    p = P(w, h); p.grad(0, 0, w, h, (0, '#0f3b2e'), (1, '#1f6b4a')); p.c.paint(); p.glow(760, 240, 380, '#a7e58a', .45)
    def leaf(x, y, z, r, c, v):
        p.c.save(); p.c.translate(x, y); p.c.rotate(r); p.c.scale(z, z); p.path([(0, 0), (60, -110), (190, -120), (300, 0), (190, 100), (70, 90), (0, 0)], c, curve=True); p.path([(0, 0), (280, -2)], v, False, 5)
        for i in range(1, 6): p.path([(i * 45, -1), (i * 45 + 34, -52 + i * 5)], v, False, 3); p.path([(i * 45, -1), (i * 45 + 34, 44 - i * 4)], v, False, 3)
        p.c.restore()
    leaf(640, 420, 1.35, -1.15, '#7fce5e', '#3b8a3f'); leaf(650, 420, 1.05, -.45, '#a7e27a', '#4e9c46'); leaf(640, 420, .95, -1.95, '#4fa64c', '#2a6d37')
    p.text('Kessari', 56, 214, 172, '#f3f7df', 'Pacifico'); p.text('FIRST FLUSH', 64, 318, 82, '#c9ef9c', 'Oswald', track=.06); p.text('GROWN ON DECK THREE, POURED ON DECK TWO', 64, 372, 34, '#f3f7df', D, track=.05); p.rect(64, 410, 236, 54, '#f3f7df', 27); p.text('OPEN ALL SHIFTS', 182, 448, 32, '#0f3b2e', D, align='c')
    return p.done()
@cell('blue_hour', 1024, 512)
def _(w, h):
    p = P(w, h); p.grad(0, 0, w, 0, (0, '#e9eef4'), (.5, '#b9cde2'), (1, '#4a6fa3')); p.c.paint(); p.glow(770, 260, 330, '#ffffff', .9)
    p.grad(660, 0, 880, 0, (0, '#1f3f78'), (.25, '#5f9be0'), (.5, '#a9d3ff'), (.75, '#3b6cb4'), (1, '#152c5c')); p.rect(666, 176, 208, 258, None, 22); p.rect(690, 252, 160, 152, '#1b3d78', 10, .55); p.grad(720, 0, 820, 0, (0, '#8f7a44'), (.35, '#ffeec0'), (1, '#7a6230')); p.rect(724, 96, 92, 72, None, 8); p.rect(738, 164, 64, 18, '#c9ad68'); p.text('No. 5', 770, 330, 40, '#ffffff', 'Playfair Display', align='c'); p.path([(690, 200), (712, 190), (712, 420), (690, 410)], '#ffffff', a=.35)
    p.text('Blue Hour', 56, 236, 150, '#10233f', 'Playfair Display', fit=560); p.text('THE LAST LIGHT OF ANY WORLD', 62, 300, 36, '#10233f', D, track=.14); p.text('PERFUMERY  /  LEVEL 1', 62, 452, 30, '#10233f', D, track=.10)
    return p.done()
@cell('optics', 1024, 512)
def _(w, h):
    p = P(w, h, '#f6c915'); p.rect(0, 0, w, h, '#f6c915')
    for x in (330, 700): p.disc(x, 210, 146, '#111111'); p.disc(x, 210, 112, '#fff7d6'); p.disc(x + 22, 200, 62, '#111111'); p.disc(x + 44, 178, 18, '#ffffff')
    p.path([(470, 190), (515, 160), (560, 190)], '#111111', False, 26); p.path([(190, 170), (60, 120)], '#111111', False, 26); p.path([(840, 170), (964, 120)], '#111111', False, 26)
    p.text('PRISM OPTICS', w / 2, 448, 98, '#111111', A, align='c', fit=880, track=.02); p.text('EYES TESTED WHILE YOU WAIT FOR THE TRAM', w / 2, 492, 32, '#111111', D, align='c', track=.05)
    return p.done()
@cell('halo_audio', 1024, 512)
def _(w, h):
    p = P(w, h); p.grad(0, 0, w, h, (0, '#ff7a3c'), (.6, '#f03f7a'), (1, '#7a2bd0')); p.c.paint(); p.disc(740, 256, 210, '#ffffff', .12); p.disc(740, 256, 160, '#ffffff', .12)
    p.fill('#17131f'); p.c.arc(740, 262, 150, math.pi * 1.04, math.pi * 1.96); p.c.set_line_width(34); p.c.stroke(); p.fill('#3a3247'); p.c.arc(740, 262, 143, math.pi * 1.1, math.pi * 1.9); p.c.set_line_width(8); p.c.stroke()
    for x in (592, 888): p.rect(x - 40, 226, 80, 158, '#17131f', 34); p.rect(x - 24, 250, 48, 110, '#4b415d', 22); p.disc(x, 306, 14, '#ffd1a6')
    p.text('HALO', 54, 262, 230, '#ffffff', 'Rubik Light', align='l', fit=460); p.text('Hear the quiet between stars.', 60, 330, 44, '#ffffff', 'Barlow', fit=440); p.text('NOW AT THE PIXEL CLUB', 60, 452, 34, '#ffffff', D, track=.08)
    return p.done()
@cell('ramen', 1024, 512)
def _(w, h):
    p = P(w, h, '#1b0d0a'); p.glow(720, 300, 430, '#ff7a2c', .55); p.disc(720, 330, 236, '#a92a1c'); p.disc(720, 330, 214, '#f2e3c6'); p.disc(720, 330, 196, '#c9742c'); p.glow(690, 290, 180, '#ffd27a', .35)
    g = random.Random(5)
    for i in range(26): r = 60 + i * 4.2; p.fill('#ffe2a0' if i % 2 else '#f3c878'); p.c.arc(680, 352, r, 1.2 + g.uniform(-.2, .2), 3.9 + g.uniform(-.2, .3)); p.c.set_line_width(5); p.c.stroke()
    for x, y in ((800, 262), (846, 330)): p.disc(x, y, 50, '#fffaf0'); p.disc(x, y, 27, '#ff9a1f'); p.disc(x - 8, y - 8, 8, '#ffd98a')
    for k in range(3): p.disc(640 + k * 40, 236 - k * 4, 44, '#b5603a'); p.disc(640 + k * 40, 236 - k * 4, 34, '#e8a487'); p.disc(640 + k * 40, 236 - k * 4, 15, '#b5603a')
    for _ in range(34): p.rect(g.uniform(690, 850), g.uniform(390, 460), 13, 6, '#5fb548', 2)
    p.path([(880, 40), (900, 48), (780, 380), (768, 376)], '#6b2c17'); p.path([(930, 56), (950, 66), (806, 392), (794, 386)], '#7c3720')
    p.text('ORBIT', 50, 190, 188, '#fff0d8', A, fit=430); p.text('NOODLES', 50, 356, 160, '#ff6a2c', A, fit=430); p.text('ONE BROTH. SIXTY YEARS ON THE HEAT.', 54, 414, 33, '#fff0d8', D, track=.03, fit=410); p.text('GROUND FLOOR', 54, 470, 40, '#ffb27a', D, track=.12)
    return p.done()
@cell('letters', 1024, 512)
def _(w, h):
    p = P(w, h, '#efe7d6'); p.rect(0, 0, w, 26, '#c5322b'); p.rect(0, h - 26, w, 26, '#1f4a7c')
    p.c.save(); p.c.translate(740, 262); p.c.rotate(-.12); p.rect(-216, -132, 432, 270, '#d9cdb4', 10); p.rect(-212, -138, 424, 268, '#fffaf0', 8); p.path([(-212, -134), (0, 38), (212, -134)], '#c9bb9c', False, 5)
    for i in range(14): p.rect(-206 + i * 30, 112, 16, 12, '#c5322b' if i % 2 else '#1f4a7c')
    p.disc(140, -80, 40, '#c5322b', 1, 5); p.text('RELAY', 140, -72, 24, '#c5322b', D, align='c'); p.c.restore()
    p.text('Write to', 54, 158, 98, '#1f2a36', 'Playfair Display'); p.text('the future.', 54, 262, 112, '#c5322b', 'Playfair Display'); p.text('COLONY POST', 56, 372, 74, '#1f4a7c', A, track=.03); p.text('HELD SAFELY UNTIL THEY LAND', 58, 420, 34, '#1f2a36', D, track=.05)
    return p.done()
@cell('skyline_news', 1024, 512)
def _(w, h):
    p = P(w, h); p.grad(0, 0, w, h, (0, '#0e2b5c'), (1, '#1479c9')); p.c.paint()
    for i in range(12): p.disc(820, 250, 60 + i * 36, '#ffffff', .10, 3)
    p.text('RELAY', 54, 178, 140, '#ffffff', 'Archivo Black', fit=560); p.text('NEWS 24', 54, 312, 140, '#8fe0ff', 'Archivo Black', fit=560); p.rect(0, 400, w, 112, '#ffffff'); p.rect(0, 400, 190, 112, '#e2343b'); p.text('LIVE', 95, 480, 70, '#ffffff', A, align='c'); p.text('Line 3 on time   /   Rinse cycle ends 21:40', 214, 474, 46, '#0e2b5c', 'Barlow Condensed SemiBold', fit=780)
    return p.done()
# ------------------------------------------------------------------ tall banners
def banner(name, bg, fg, ac, word, sub, font, draw=None):
    @cell(name, 384, 1152)
    def _(w, h):
        p = P(w, h); p.grad(0, 0, w * .4, h, (0, bg[0]), (1, bg[1])); p.c.paint()
        if draw: draw(p)
        p.c.save(); p.c.translate(w * .5, h * .5); p.c.rotate(math.pi / 2); p.text(word, 0, 92, 260, fg, font, align='c', fit=940); p.c.restore(); p.rect(28, 28, w - 56, 6, ac); p.rect(28, h - 34, w - 56, 6, ac); p.text(sub, w / 2, h - 58, 40, ac, D, align='c', fit=310, track=.05)
        return p.done()
banner('b_harbour', ('#0b57c4', '#0a3f98'), '#ffffff', '#ffffff', 'HARBOUR', 'DEPARTMENT STORE', 'Archivo Black')
banner('b_velvet', ('#c81465', '#5a0b52'), '#ffd3ea', '#ff9ccb', 'VELVET', 'TAILOR  /  BY HAND', 'Monoton')
banner('b_gym', ('#161616', '#2b2b2b'), '#c8ff2e', '#c8ff2e', 'GRAVITY GYM', 'ONE G. NO EXCUSES.', A)
banner('b_salt', ('#f4efe3', '#e4dcc8'), '#13384f', '#d9542b', 'Salt & Star', 'RAW BAR  /  3F', 'Playfair Display')
banner('b_tailor', ('#231d2f', '#3a2f4a'), '#f1d9a7', '#f1d9a7', 'ZERO-G TAILOR', 'CUT TO THE BODY', 'DM Serif Display')
banner('b_moon', ('#ffcf3f', '#ff9d2e'), '#3a1206', '#3a1206', 'NOODLE MOON', 'HAND PULLED', 'Bungee')
banner('b_atlas', ('#e9443a', '#c3202c'), '#ffffff', '#ffffff', 'ATLAS CAMERA', 'LENSES  BODIES  FILM', 'Oswald')
banner('b_pharm', ('#0d8f5b', '#0a6b48'), '#ffffff', '#d8ffe9', 'MED 24H', 'EVERY SHIFT', 'Archivo Black')
# ------------------------------------------------------------------ light boxes of tenants, five to two
def glyph(p, k, x, y, r, col):
    """Small line drawings that say what a door leads to."""
    L = r * .13; c = p.c
    if k == 0: p.disc(x, y, r * .8, col, 1, L); p.path([(x - r * .5, y + r * .1), (x, y - r * .4), (x + r * .5, y + r * .1)], col, False, L); p.disc(x, y + r * .30, r * .14, col)
    elif k == 1: [p.path([(x + r * (-.7 + i * .35), y + r * h), (x + r * (-.7 + i * .35), y - r * h)], col, False, L) for i, h in enumerate((.25, .6, .85, .5, .3))]
    elif k == 2: p.rect(x - r * .7, y - r * .22, r * 1.4, r * .44, col, r * .1); p.rect(x - r * .22, y - r * .7, r * .44, r * 1.4, col, r * .1)
    elif k == 3: p.disc(x, y, r * .78, col, 1, L); p.disc(x, y, r * .34, col); p.path([(x - r, y + r * .35), (x + r, y - r * .35)], col, False, L * .8)
    elif k == 4: p.path([(x, y - r * .8), (x + r * .72, y - r * .38), (x + r * .72, y + r * .42), (x, y + r * .84), (x - r * .72, y + r * .42), (x - r * .72, y - r * .38)], col, True, L); p.path([(x - r * .72, y - r * .38), (x, y), (x + r * .72, y - r * .38)], col, False, L * .8); p.path([(x, y), (x, y + r * .84)], col, False, L * .8)
    elif k == 5: p.path([(x - r * .8, y - r * .5), (x, y - r * .3), (x + r * .8, y - r * .5), (x + r * .8, y + r * .55), (x, y + r * .75), (x - r * .8, y + r * .55)], col, True, L); p.path([(x, y - r * .3), (x, y + r * .75)], col, False, L)
    elif k == 6: p.path([(x - r * .75, y + r * .1), (x + r * .75, y + r * .1)], col, False, L); c.arc(x, y + r * .1, r * .72, 0, math.pi); p.fill(col); c.set_line_width(L); c.stroke(); [p.path([(x + q * r, y - r * .1), (x + q * r + r * .1, y - r * .35), (x + q * r - r * .05, y - r * .6), (x + q * r + r * .08, y - r * .85)], col, False, L * .7) for q in (-.3, .05, .4)]
    elif k == 7: p.path([(x, y + r * .8), (x - r * .7, y), (x, y - r * .8), (x + r * .7, y)], col, True, L); p.disc(x, y, r * .22, col)
    elif k == 8: p.path([(x - r * .1, y + r * .85), (x, y - r * .2)], col, False, L); p.path([(x, y), (x + r * .2, y - r * .8), (x + r * .9, y - r * .7), (x + r * .7, y - r * .1), (x, y)], col, True, L); p.path([(x, y + r * .25), (x - r * .7, y + r * .1), (x - r * .8, y - r * .5), (x - r * .2, y - r * .4), (x, y + r * .25)], col, True, L)
def box_(name, col, k, word, sub, lvl):
    @cell(name, 480, 192)
    def _(w, h):
        p = P(w, h); p.grad(0, 0, w, h, (0, '#0b1019'), (1, '#131b27')); p.c.paint(); glyph(p, k, 78, 88, 52, col); p.text(word, 152, 100, 66, '#f2f6f8', 'Rubik Light Medium', fit=306); p.text(sub, 154, 146, 31, col, D, fit=250, track=.06); p.text(lvl, w - 22, 146, 31, '#f2f6f8', D, align='r', a=.7); p.rect(24, h - 20, w - 48, 3, col, 0, .8)
        return p.done()
for a in [('t_izakaya', '#ffb45c', 6, 'Low Tide', 'KITCHEN', 'L2'), ('t_karaoke', '#ff5aa5', 1, 'Comet', 'VOICE ROOMS', 'L3'), ('t_dental', '#7fe3ff', 2, 'Pearl', 'DENTAL', 'L4'), ('t_hair', '#e6e2ff', 7, 'Ness', 'HAIR AND SKIN', 'L5'), ('t_bar', '#6fb4ff', 3, 'Blue Note', 'LISTENING BAR', 'L1'), ('t_net', '#ffe14d', 4, 'Quiet Cells', 'WORK BY THE HOUR', 'L6'),
    ('t_books', '#ffcf9a', 5, 'Paper', 'READING ROOM', 'L4'), ('t_yoga', '#ff9a7a', 3, 'Slow Orbit', 'LOW-G STRETCH', 'L7'), ('t_game', '#66ffcf', 7, 'Starfall', 'DROP TANKS', 'L3'), ('t_sushi', '#ff8a6a', 6, 'Tide', 'VAT FISH COUNTER', 'L2'), ('t_law', '#e9d9b2', 4, 'Marsh & Pell', 'PASSAGE PAPERS', 'L5'), ('t_curry', '#ffb020', 6, 'Nova', 'CURRY', 'L2'),
    ('t_travel', '#5fe0d8', 0, 'Long Haul', 'BERTHS', 'L3'), ('t_loan', '#ffd400', 4, 'Credit Line', 'EXCHANGE', 'L6'), ('t_vinyl', '#ff7a4a', 1, 'Groove 33', 'RECORDINGS', 'L4'), ('t_lang', '#8fe07a', 1, 'Tongues', 'LANGUAGE LAB', 'L8')]: box_(*a)
# ------------------------------------------------------------------ projections: light on nothing, so black is clear
def holo(name, col, k, word, sub, font='Rubik Light', w=768, h=384):
    @cell(name, w, h)
    def _(w, h):
        p = P(w, h, '#000000'); c = h * .5; p.disc(c, h / 2, h * .40, col, .9, 3); p.disc(c, h / 2, h * .44, col, .35, 2)
        for i in range(48): a = i * math.pi / 24; r0, r1 = h * .455, h * (.475 if i % 4 else .49); p.path([(c + math.cos(a) * r0, h / 2 + math.sin(a) * r0), (c + math.cos(a) * r1, h / 2 + math.sin(a) * r1)], col, False, 2)
        glyph(p, k, c, h / 2, h * .27, col); x = h * 1.06; p.text(word, x, h * .52, h * .30, '#ffffff', font, fit=w - x - 24); p.path([(x, h * .60), (w - 30, h * .60)], col, False, 3); p.text(sub, x, h * .74, h * .10, col, D, track=.12, fit=w - x - 24); return p.done()
for a in [('h_noodle', '#ff9a4a', 6, 'Orbit', 'NOODLES'), ('h_rinse', '#59b8ff', 3, 'Rinse', 'CYCLE'), ('h_gyro', '#ffd23c', 3, 'Gyro', 'REPAIR'), ('h_seed', '#8ff07a', 8, 'Seed', 'EXCHANGE'), ('h_clinic', '#5fffc8', 2, 'Day', 'CLINIC'), ('h_pixel', '#ff4fae', 7, 'Pixel', 'CLUB'), ('h_books', '#ffc98a', 5, 'Used', 'BOOKS'), ('h_velvet', '#ff7ab8', 7, 'Velvet', 'TAILOR'), ('h_prism', '#7fe8ff', 4, 'Prism', 'OPTICS'), ('h_lift', '#7fe8ff', 0, 'Lift', 'TERRACE  DOCK HALL'), ('h_line3', '#59d0ff', 1, 'Line 3', 'KESSARI CROSS')]: holo(*a)
def hmenu(name, col, title, rows):
    @cell(name, 384, 640)
    def _(w, h):
        p = P(w, h, '#000000'); p.rect(10, 10, w - 20, h - 20, col, 18, .8, 3); p.text(title, w / 2, 86, 58, '#ffffff', 'Rubik Light', align='c', fit=320); p.path([(40, 112), (w - 40, 112)], col, False, 3)
        for i, (a, q) in enumerate(rows): y = 166 + i * 54; p.text(a, 36, y, 33, '#ffffff', D, fit=240); p.text(q, w - 36, y, 33, col, D, align='r')
        return p.done()
hmenu('hm_a', '#ff9a4a', 'Bowls', [('Clear broth', '9'), ('Black garlic', '11'), ('Miso, vat corn', '9'), ('Dry, chilli oil', '8'), ('Six dumplings', '6'), ('Egg', '1'), ('Plum soda', '3')]); hmenu('hm_b', '#5fffc8', 'Today', [('Balance check', '0'), ('Bone scan', '12'), ('Vaccines', '0'), ('Eyes', '6'), ('Pharmacy', 'open')]); hmenu('hm_c', '#7fe8ff', 'Services', [('Lens polish', '4'), ('Iris fit', '22'), ('Repairs', '9'), ('Trade-in', 'ask')])
@cell('h_arrows', 768, 192)
def _(w, h):
    p = P(w, h, '#000000')
    for i in range(6): x = 40 + i * 122; p.path([(x, 40), (x + 62, h / 2), (x, h - 40)], '#7fe8ff', False, 14, .35 + .13 * i)
    return p.done()
# ------------------------------------------------------------------ shop boards, four to one
def board(name, bg, fg, word, sub, font, ac=None, w=1024, h=256):
    @cell(name, w, h)
    def _(w, h):
        p = P(w, h, bg); p.text(word, 40, h * .66, h * .60, fg, font, fit=w - 80); p.rect(40, h * .76, w - 80, 4, ac or fg); p.text(sub, 40, h * .92, h * .13, ac or fg, D, track=.08, fit=w - 80)
        return p.done()
board('s_noodle', '#7a1710', '#fff0d8', 'ORBIT NOODLES', 'BROTH  DUMPLINGS  COLD BEER', A, '#ffb27a'); board('s_wash', '#f4f8fb', '#0d58b8', 'RINSE CYCLE', 'SELF SERVICE LAUNDRY  /  NEVER CLOSED', 'Archivo Black', '#0d58b8')
board('s_parts', '#f0b81e', '#161616', 'GYRO REPAIR', 'IF IT SPUN ONCE IT WILL SPIN AGAIN', A); board('s_seeds', '#23432c', '#e9f2c9', 'Seed Exchange', 'STARTS  SOIL  ADVICE', 'DM Serif Display', '#b9dc83')
board('s_clinic', '#ffffff', '#078a72', 'DAY CLINIC', 'BALANCE  BONES  VACCINES', 'Archivo Black'); board('s_arcade', '#0c0a1c', '#ff3f97', 'PIXEL CLUB', 'FIVE FLOORS OF CABINETS', 'Audiowide', '#5fe6ff'); board('s_stack', '#f2cf1c', '#151515', 'USED BOOKS', 'FOUR FLOORS  /  WE BUY LIBRARIES', 'Archivo Black'); board('s_kiln', '#13343c', '#aef1ff', 'PRISM OPTICS', 'LENSES GROUND WHILE YOU WAIT', 'Righteous', '#aef1ff')
# ------------------------------------------------------------------ the station
def plate(name, here, back, on, way):
    @cell(name, 1024, 384)
    def _(w, h):
        p = P(w, h, '#f7f8f8'); p.text(here, w / 2 + 30, 168, 132, '#14181c', 'Barlow Bold', align='c', fit=600); p.rect(44, 40, 132, 176, '#14181c', 20); p.rect(56, 92, 108, 112, '#ffffff', 10); p.text('L3', 110, 82, 42, '#ffffff', 'Barlow Bold', align='c'); p.text('07', 110, 180, 84, '#14181c', 'Barlow Bold', align='c')
        p.rect(0, 236, w, 62, '#1fa7c9'); p.rect(w / 2 - 46, 236, 92, 62, '#e8492f')
        p.text(back, 44, 352, 44, '#14181c', 'Barlow Bold'); p.text(on, w - 44, 352, 44, '#14181c', 'Barlow Bold', align='r'); x = w - 120; p.path([(x, 267), (x + 74, 267), (x + 50, 247), (x + 74, 267), (x + 50, 287)], '#ffffff', False, 9); p.text(way, 44, 280, 34, '#ffffff', D, track=.08)
        return p.done()
plate('p_cross', 'Kessari Cross', 'Garden Gate', 'Foundry', 'SPINWARD'); plate('p_garden', 'Garden Gate', 'Terrace', 'Kessari Cross', 'SPINWARD'); plate('p_foundry', 'Foundry', 'Kessari Cross', 'Harbour', 'SPINWARD')
@cell('line_map', 1024, 256)
def _(w, h):
    p = P(w, h, '#ffffff'); p.rect(60, 118, w - 120, 16, '#1fa7c9', 8)
    for i, n in enumerate(['Harbour', 'Terrace', 'Garden Gate', 'Kessari Cross', 'Foundry', 'Cloudworks', 'Night Dock']):
        x = 76 + i * 145; p.disc(x, 126, 17, '#14181c'); p.disc(x, 126, 10, '#ffffff' if i != 3 else '#e8492f'); p.text(n, x, 176 if i % 2 else 92, 25, '#14181c', D, align='c')
    p.text('LINE 3', 62, 44, 38, '#14181c', 'Barlow Bold'); p.text('Every two minutes. Stand behind the yellow line.', w - 60, 236, 25, '#14181c', D, align='r'); return p.done()
@cell('way_out', 1024, 192)
def _(w, h):
    p = P(w, h, '#13181d'); p.rect(24, 24, 144, 144, '#f5c518', 10); p.path([(62, 96), (130, 96), (104, 68), (130, 96), (104, 124)], '#13181d', False, 14); p.text('Way out', 200, 104, 78, '#ffffff', 'Barlow Bold'); p.text('Trade Canyon   Lift to Terrace   Dock Hall', 202, 154, 38, '#f5c518', D); p.rect(844, 36, 120, 120, '#1fa7c9', 60); p.text('3', 904, 128, 92, '#ffffff', 'Barlow Bold', align='c'); return p.done()
@cell('platform_a', 512, 192)
def _(w, h):
    p = P(w, h, '#13181d'); p.rect(20, 20, 152, 152, '#1fa7c9', 14); p.text('A', 96, 152, 150, '#ffffff', 'Barlow Bold', align='c'); p.text('Spinward', 196, 96, 66, '#ffffff', 'Barlow Bold', fit=290); p.text('Foundry  Harbour', 198, 146, 38, '#9fdcec', D, fit=290); return p.done()
@cell('platform_b', 512, 192)
def _(w, h):
    p = P(w, h, '#13181d'); p.rect(20, 20, 152, 152, '#e8492f', 14); p.text('B', 96, 152, 150, '#ffffff', 'Barlow Bold', align='c'); p.text('Antispin', 196, 96, 66, '#ffffff', 'Barlow Bold', fit=290); p.text('Garden Gate  Terrace', 198, 146, 38, '#ffc2b4', D, fit=290); return p.done()
# ------------------------------------------------------------------ paper: posters, menus, notices
def poster(name, bg, fg, ac, top, mid, low, font, deco=0):
    @cell(name, 256, 384)
    def _(w, h):
        p = P(w, h, bg)
        if deco == 0: p.disc(w / 2, 190, 86, ac); p.disc(w / 2 + 26, 172, 66, bg)
        elif deco == 1:
            for i in range(9): p.path([(20, 250 - i * 16), (w - 20, 220 - i * 22)], ac, False, 5)
        elif deco == 2: p.path([(30, 270), (128, 110), (226, 270)], ac); p.path([(90, 270), (150, 180), (210, 270)], fg, a=.5)
        else:
            for i in range(6): p.disc(w / 2, 190, 20 + i * 15, ac, 1, 5)
        p.text(top, w / 2, 66, 58, fg, font, align='c', fit=216); p.text(mid, w / 2, 326, 34, fg, D, align='c', fit=216); p.text(low, w / 2, 360, 22, fg, D, align='c', fit=216, track=.04); return p.done()
poster('poster_a', '#12233f', '#ffffff', '#ffcf6b', 'NIGHT TIDE', 'Open-air film', 'DECK 3 LAWN  /  FREE', A, 0); poster('poster_b', '#e8492f', '#fff4e6', '#7a140a', 'BRASS FEST', 'Nine bands, one lift shaft', 'SATURDAY 19:00', 'Bungee', 1); poster('poster_c', '#f3ead8', '#1c3b2e', '#7fb069', 'Seed swap', 'Bring one, take one', 'SEED EXCHANGE  /  SUNDAY', 'DM Serif Display', 2); poster('poster_d', '#0b0b12', '#ff5aa5', '#5fe6ff', 'ORBIT', 'Velvet residents', 'DOORS 22:00', 'Monoton', 3); poster('poster_e', '#ffd400', '#111111', '#ffffff', 'WANTED', 'Dock hands, all shifts', 'ASK AT BAY 3', 'Archivo Black', 1); poster('poster_f', '#dfeaf2', '#1f4a7c', '#e2343b', 'CHESS', 'Corner tables, 18:00', 'BEGINNERS WELCOME', 'Playfair Display', 0)
def menu(name, bg, fg, ac, title, rows, font='Kaushan Script'):
    @cell(name, 384, 512)
    def _(w, h):
        p = P(w, h, bg); p.rect(14, 14, w - 28, h - 28, ac, 0, 1., 4); p.text(title, w / 2, 84, 62, ac, font, align='c', fit=320)
        for i, (a, b) in enumerate(rows): y = 138 + i * 46; p.text(a, 34, y, 32, fg, D, fit=250); p.text(b, w - 34, y, 32, ac, D, align='r'); p.rect(34, y + 9, w - 68, 1.6, fg, 0, .35)
        return p.done()
menu('menu_a', '#241510', '#fff0d8', '#ffb45c', 'Bowls', [('Ghost broth, thin noodle', '9'), ('Black garlic', '11'), ('Miso and corn', '9'), ('Dry, chilli oil', '8'), ('Six dumplings', '6'), ('Egg', '1'), ('Beer, cold', '4'), ('Plum soda', '3')]); menu('menu_b', '#f7f3ea', '#27313a', '#c5322b', 'Today', [('Mackerel, salt', '12'), ('Eel on rice', '16'), ('Octopus skewers', '7'), ('Pickles', '3'), ('Clear soup', '3'), ('Rice', '2'), ('Tea', '0'), ('Melon ice', '4')], 'Playfair Display'); menu('menu_c', '#0d1b2a', '#d8f1ff', '#5fe6ff', 'AIR', [('Cedar', '4'), ('Mint', '4'), ('Sea level', '6'), ('First snow', '7'), ('Library', '5'), ('Rain on stone', '6'), ('Your home world', '14'), ('Silence', '9')], 'Righteous')
@cell('hazard', 512, 64)
def _(w, h):
    p = P(w, h, '#f0b81e')
    for i in range(-1, 12): p.path([(i * 52, h), (i * 52 + 26, h), (i * 52 + 66, 0), (i * 52 + 40, 0)], '#141414')
    return p.done()
def signal(name, col, go):
    @cell(name, 192, 192)
    def _(w, h):
        p = P(w, h, '#050707'); p.disc(96, 38, 17, col)
        if go: p.path([(96, 60), (96, 112)], col, False, 26); p.path([(94, 112), (66, 168)], col, False, 15); p.path([(98, 112), (118, 138), (126, 170)], col, False, 15); p.path([(96, 68), (62, 96), (58, 114)], col, False, 11); p.path([(98, 68), (122, 92), (140, 84)], col, False, 11)
        else: p.path([(96, 62), (96, 114)], col, False, 32); p.path([(87, 112), (87, 172)], col, False, 13); p.path([(105, 112), (105, 172)], col, False, 13); p.path([(74, 66), (70, 118)], col, False, 10); p.path([(118, 66), (122, 118)], col, False, 10)
        return p.done()
@cell('led_wait', 512, 128)
def _(w, h):
    p = P(w, h, '#0a0705'); p.text('LINE 3  FOUNDRY', 18, 56, 50, '#ffa52a', 'Barlow Condensed Bold', fit=476); p.text('2 MIN', 18, 112, 50, '#ffa52a', D); p.text('KEEP LEFT', 494, 112, 50, '#ff5a2a', D, align='r'); return p.done()
@cell('led_open', 384, 192)
def _(w, h):
    p = P(w, h, '#05070a'); p.text('OPEN', w / 2, 132, 128, '#ff4a3a', 'Righteous', align='c', fit=330); p.rect(16, 16, w - 32, h - 32, '#48b8ff', 26, 1., 9); return p.done()
@cell('white', 64, 64)
def _(w, h): return P(w, h, '#ffffff').done()

def pack(out):
    import rectpack
    pad = 8; q = rectpack.newPacker(rotation=False, sort_algo=rectpack.SORT_AREA); q.add_bin(SHEET, TALL)
    for n, (w, h, f) in cells.items(): q.add_rect(w + pad * 2, h + pad * 2, n)
    q.pack(); got = q.rect_list(); assert len(got) == len(cells), 'sheet is full'
    sheet = np.zeros((TALL, SHEET, 3), np.uint8); spots = {}
    for _, x, y, W, H, n in got:
        w, h, f = cells[n]; sheet[y:y + H, x:x + W] = cv2.copyMakeBorder(f(w, h), pad, pad, pad, pad, cv2.BORDER_REPLICATE); spots[n] = [x + pad, y + pad, w, h]
    print(len(got), 'cells')
    cv2.imwrite(out + '.png', sheet); cv2.imwrite(out + '.webp', sheet, [cv2.IMWRITE_WEBP_QUALITY, 92]); json.dump({"size": [SHEET, TALL], 'cells': spots}, open(out + '.json', 'w'))
if __name__ == '__main__': pack(sys.argv[1])
