"""Draws the Kestrel's readouts and the paper on her walls with the game's own fonts.

    python art/displays.py            (needs Pillow, fonttools and brotli)

game/assets/aboard/screens.webp   eight displays, two across and four down, 1024 x 512 each
game/assets/aboard/dock.webp      eight more for dock control, 8 to 15 in Mats.display
game/assets/aboard/papers.webp    notices, tags and labels; their places are in PAPERS below and in aboard.gd
"""
import io, math, os, random
from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFont, ImageFilter
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'game', 'assets')
OUT = os.path.join(ROOT, 'aboard')
_raw, _fonts = {}, {}
def font(name, size):
    if name not in _raw:
        t = TTFont(os.path.join(ROOT, 'fonts', name + '.woff2')); t.flavor = None
        b = io.BytesIO(); t.save(b); _raw[name] = b.getvalue()
    if (name, size) not in _fonts: _fonts[name, size] = ImageFont.truetype(io.BytesIO(_raw[name]), size)
    return _fonts[name, size]
HEAD, TEXT, MONO = 'barlowc_600', 'barlowc_500', 'mono_500'
BG, LINE, DIM, INK, ICE, MINT, AMBER, RED = (5, 11, 15), (22, 48, 58), (74, 112, 124), (196, 222, 228), (104, 206, 236), (112, 226, 172), (246, 178, 82), (238, 92, 74)

class Panel:
    def __init__(s, title, sub, state='NOMINAL', tint=MINT):
        s.im = Image.new('RGB', (1024, 512), BG); s.d = ImageDraw.Draw(s.im)
        for x in range(0, 1024, 32): s.d.line([(x, 62), (x, 480)], fill=(7, 16, 21))
        s.d.rectangle([0, 0, 1024, 54], fill=(9, 22, 29)); s.d.line([(0, 54), (1024, 54)], fill=LINE, width=2)
        s.t(26, 7, title, 36, HEAD, INK); s.t(1000, 14, state, 26, HEAD, tint, 'ra')
        s.t(28 + s.w(title, 36, HEAD) + 20, 16, sub, 23, TEXT, DIM)
        s.d.line([(0, 482), (1024, 482)], fill=LINE, width=1)
        s.t(26, 487, 'KESTREL 07', 17, MONO, DIM); s.t(1000, 487, 'SHIP DAY 1204', 17, MONO, DIM, 'ra')
    def t(s, x, y, text, size, f=TEXT, c=INK, a='la'): s.d.text((x, y), text, font=font(f, size), fill=c, anchor=a)
    def w(s, text, size, f): return s.d.textlength(text, font=font(f, size))
    def bar(s, x, y, w, k, c=ICE, h=10):
        s.d.rectangle([x, y, x + w, y + h], fill=(13, 29, 36)); s.d.rectangle([x, y, x + int(w * k), y + h], fill=c)
    def dot(s, x, y, c, r=6): s.d.ellipse([x - r, y - r, x + r, y + r], fill=c)
    def pipe(s, pts, c, w=7): s.d.line(pts, fill=c, width=w, joint='curve')
    def trend(s, box, seed, c, base=.5, amp=.16, n=110):
        x0, y0, x1, y1 = box; g = random.Random(seed); v = base; pts = []
        for i in range(n):
            v += (base - v) * .10 + (g.random() - .5) * amp * .5
            pts.append((x0 + (x1 - x0) * i / (n - 1), y1 - (y1 - y0) * min(.96, max(.04, v))))
        s.d.line(pts, fill=c, width=3, joint='curve')

def coolant():
    p = Panel('COOLANT', 'LOOP A / B', 'LOOP B  RESEAT V-3', AMBER)
    for k, (y, c, name, tin, tout, flow) in enumerate([(150, ICE, 'LOOP A', '291 K', '338 K', '100 %'), (340, AMBER, 'LOOP B', '294 K', '352 K', '83 %')]):
        p.pipe([(150, y - 46), (830, y - 46), (830, y + 46), (150, y + 46), (150, y - 46)], tuple(int(v * .62) for v in c))
        p.d.rectangle([84, y - 34, 216, y + 34], fill=BG, outline=INK, width=2); p.t(150, y, 'CORE', 28, HEAD, INK, 'mm')
        p.d.ellipse([398, y - 74, 454, y - 18], fill=BG, outline=INK, width=2); p.d.polygon([(416, y - 60), (416, y - 32), (442, y - 46)], fill=c)
        p.t(470, y - 86, 'PUMP %d' % (k + 1), 22, TEXT, DIM); p.t(546, y - 86, '2 960 rpm' if k == 0 else '2 410 rpm', 20, MONO, INK)
        p.d.rectangle([762, y - 26, 898, y + 26], fill=BG, outline=INK, width=2); p.t(830, y, 'RADIATOR', 24, HEAD, INK, 'mm')
        for j, x in enumerate((290, 620)):
            bad = k == 1 and j == 0
            q = RED if bad else MINT
            p.d.polygon([(x - 17, y + 32), (x - 17, y + 60), (x + 17, y + 32), (x + 17, y + 60)], fill=BG, outline=q); p.t(x, y + 66, 'V-%d' % (k * 2 + j + 1), 20, MONO, q, 'ma')
        p.t(26, y - 78, name, 26, HEAD, c)
        p.t(236, y - 78, tout, 22, MONO, INK); p.t(690, y - 78, tin, 22, MONO, INK)
        p.t(1000, y - 34, flow, 32, HEAD, c, 'ra'); p.t(1000, y + 4, 'FLOW', 19, TEXT, DIM, 'ra')
    p.t(26, 444, 'V-3 seat worn.  Hold by hand until the pressure settles.  Order seal kit K-114.', 24, TEXT, AMBER)
    return p.im
def reactor():
    p = Panel('REACTOR', 'HOT STANDBY', 'STANDBY', ICE)
    cx, cy = 240, 268
    for j in range(12):
        a = j * math.pi / 6
        for r0, r1, c in ((78, 128, MINT if j != 7 else AMBER), (136, 150, LINE)):
            q = [(cx + math.cos(a + s_) * r, cy + math.sin(a + s_) * r) for r, s_ in ((r0, -.2), (r1, -.22), (r1, .22), (r0, .2))]
            p.d.polygon(q, fill=tuple(int(v * .55) for v in c), outline=c)
    p.d.ellipse([cx - 60, cy - 60, cx + 60, cy + 60], outline=ICE, width=3); p.t(cx, cy - 8, '4 %', 44, HEAD, INK, 'mm'); p.t(cx, cy + 28, 'OUTPUT', 18, TEXT, DIM, 'mm')
    p.t(cx, 442, 'PETAL 8  +0.4 mm', 20, MONO, AMBER, 'ma')
    for j, (n, v, k, c) in enumerate([('CORE', '1 140 K', .31, ICE), ('FIELD', '6.20 T', .82, ICE), ('SHIELD', '99.1 %', .99, MINT), ('FUEL', '71 %', .71, ICE)]):
        y = 84 + j * 46
        p.t(470, y, n, 26, HEAD, DIM); p.t(1000, y, v, 26, MONO, INK, 'ra'); p.bar(580, y + 12, 250, k, c)
    p.d.rectangle([470, 286, 1000, 456], outline=LINE, width=2)
    for j in range(1, 4): p.d.line([(470, 286 + j * 42), (1000, 286 + j * 42)], fill=(12, 26, 33))
    p.trend((476, 292, 994, 450), 3, ICE, .42, .20); p.trend((476, 292, 994, 450), 5, AMBER, .66, .08)
    p.t(480, 290, 'CORE TEMPERATURE   24 h', 18, TEXT, DIM)
    return p.im
def power():
    p = Panel('POWER', 'MAIN BUS  /  SHORE SUPPLY')
    rows = [('PROPULSION', 'OFF', 0, DIM), ('LIFE SUPPORT', '3.1 kW', .44, MINT), ('GALLEY', '0.8 kW', .14, MINT), ('LIGHTING', '1.2 kW', .22, MINT), ('AVIONICS', '2.6 kW', .37, MINT), ('HOLD / CRANE', 'OFF', 0, DIM), ('MEDBAY', '0.2 kW', .05, MINT), ('GRAVITY', '5.4 kW', .77, AMBER)]
    for j, (n, v, k, c) in enumerate(rows):
        y = 76 + j * 49
        p.d.rectangle([26, y, 62, y + 34], outline=c, width=2); p.d.rectangle([33, y + (6 if k else 18), 55, y + (18 if k else 29)], fill=c)
        p.t(80, y + 1, n, 27, HEAD, INK if k else DIM); p.bar(300, y + 13, 230, k, c); p.t(690, y + 2, v, 24, MONO, INK if k else DIM, 'ra')
    p.d.rectangle([726, 80, 1000, 456], outline=LINE, width=2)
    p.t(744, 90, 'SHORE', 24, HEAD, DIM); p.t(982, 118, '13.3 kW', 46, HEAD, INK, 'ra'); p.t(744, 186, 'CELLS', 24, HEAD, DIM); p.t(982, 214, '96 %', 46, HEAD, MINT, 'ra')
    p.trend((736, 300, 990, 446), 11, MINT, .5, .3)
    return p.im
def galley():
    p = Panel('STORES', 'GALLEY  /  WATER', 'DOCKED  PAD 03', ICE)
    for j, (n, v, k, c) in enumerate([('WATER', '82 %', .82, ICE), ('DRY STORES', '64 days', .64, MINT), ('FROZEN', '31 days', .31, MINT), ('GREENS', '9 heads', .5, MINT), ('COFFEE', '11 days', .11, RED)]):
        y = 82 + j * 55
        p.t(26, y, n, 31, HEAD, INK); p.t(560, y + 3, v, 27, MONO, INK, 'ra'); p.bar(26, y + 40, 534, k, c, 6)
    p.d.rectangle([606, 80, 1000, 356], outline=LINE, width=2); p.t(624, 90, 'TODAY', 25, HEAD, DIM)
    for j, (a, b, c) in enumerate([('BERTHS', '4', INK), ('ABOARD', '1', INK), ('SHIP DAY', '1204', INK), ('ASHORE', 'yr +90', AMBER)]):
        p.t(624, 128 + j * 54, a, 27, TEXT, DIM); p.t(982, 124 + j * 54, b, 36, HEAD, c, 'ra')
    p.t(26, 380, 'Descale the coffee machine.', 31, TEXT, AMBER); p.t(26, 420, 'Reminder 2 191.   ORIN', 24, MONO, DIM)
    return p.im
def medical():
    p = Panel('MEDICAL', 'LAST SCAN  DAY 1203')
    p.d.rectangle([26, 80, 640, 268], outline=LINE, width=2); pts = []
    for i in range(300):
        x = i / 299 * 6; f = x % 1
        v = .5 + .06 * math.exp(-((f - .18) / .03) ** 2) - .10 * math.exp(-((f - .26) / .012) ** 2) + .42 * math.exp(-((f - .30) / .013) ** 2) - .16 * math.exp(-((f - .34) / .014) ** 2) + .10 * math.exp(-((f - .52) / .05) ** 2)
        pts.append((32 + 602 * i / 299, 262 - 176 * v))
    p.d.line(pts, fill=MINT, width=3, joint='curve'); p.t(36, 84, 'HEART', 20, TEXT, DIM); p.t(630, 84, '61', 42, HEAD, MINT, 'ra')
    p.d.rectangle([26, 284, 640, 456], outline=LINE, width=2); p.trend((32, 290, 634, 450), 21, ICE, .55, .22); p.t(36, 288, 'RESPIRATION', 20, TEXT, DIM); p.t(630, 288, '14', 42, HEAD, ICE, 'ra')
    for j, (a, b, c) in enumerate([('BONE DENSITY', 'fine', MINT), ('DOSE', '0.31 Sv', AMBER), ('BIOLOGICAL AGE', '38', INK), ('CALENDAR AGE', '112', INK), ('SLEEP', '5 h 10', AMBER)]):
        p.t(668, 82 + j * 76, a, 23, TEXT, DIM); p.t(1000, 104 + j * 76, b, 40, HEAD, c, 'ra')
    return p.im
def captain():
    p = Panel('CAPTAIN', 'PRIVATE', 'LOCKED IN 04:10', DIM)
    for j, (a, b, c) in enumerate([('LOG  1204', 'Hale says this run is important.', INK), ('LOG  1203', 'Scan. ORIN worries out loud now.', DIM), ('LOG  1198', 'Nothing. Good.', DIM), ('MAIL', 'Guild   Pension statement, year 74', DIM), ('MAIL', 'Relay   Slot confirmed, pad 03', DIM), ('MAIL', 'M.   (sent 61 years ago)', AMBER), ('ARMORY', 'Seal closed while docked', INK)]):
        y = 78 + j * 56
        if j == 0: p.d.rectangle([14, y - 6, 1010, y + 42], fill=(12, 32, 41))
        p.t(30, y, a, 26, MONO, ICE if j == 0 else DIM); p.t(238, y - 1, b, 29, TEXT, c)
    return p.im
def nav():
    p = Panel('NAVIGATION', 'RELAY APPROACH VOLUME', 'PLOT HELD', ICE); g = random.Random(8)
    for i in range(260): x, y = g.randrange(10, 1014), g.randrange(66, 474); p.d.point((x, y), fill=(60 + g.randrange(120),) * 3)
    for r in (80, 150, 220): p.d.ellipse([410 - r * 1.7, 268 - r * .8, 410 + r * 1.7, 268 + r * .8], outline=LINE, width=2)
    p.d.ellipse([398, 256, 422, 280], fill=AMBER)
    for a, r, n, c in ((.6, 80, 'HALCYON', ICE), (2.4, 150, 'RELAY', MINT), (4.6, 220, 'OSTRAVA', ICE), (5.5, 150, 'TETHER', DIM)):
        x, y = 410 + math.cos(a) * r * 1.7, 268 + math.sin(a) * r * .8; p.dot(x, y, c, 8); p.t(x + 14, y - 14, n, 21, HEAD, c)
    p.pipe([(222, 349), (300, 420), (560, 440), (760, 300), (712, 170)], AMBER, 3)
    for j, (a, b) in enumerate([('LEG 1', '4.2 ly'), ('SHIP', '19 d'), ('SHORE', '11 yr'), ('LEG 2', '9.8 ly'), ('SHIP', '33 d'), ('SHORE', '26 yr')]):
        p.t(820, 84 + j * 60, a, 23, TEXT, DIM); p.t(1000, 78 + j * 60, b, 34, HEAD, AMBER if a == 'SHORE' else INK, 'ra')
    return p.im
def hull():
    p = Panel('HULL', 'PRESSURE  /  DOORS')
    q = [(40, 270), (150, 214), (420, 186), (700, 186), (770, 150), (880, 150), (860, 270), (880, 390), (770, 390), (700, 354), (420, 354), (150, 326)]
    p.d.polygon(q, outline=DIM, width=3)
    for x0, x1, n, c in ((160, 262, 'BRIDGE', MINT), (270, 356, 'NAV', MINT), (364, 500, 'MESS', MINT), (508, 610, 'MED', MINT), (618, 760, 'HOLD', AMBER)):
        p.d.rectangle([x0, 208, x1, 332], outline=c, width=2); p.t((x0 + x1) // 2, 254, n, 23, HEAD, c, 'mm'); p.t((x0 + x1) // 2, 292, '101 kPa' if n != 'HOLD' else 'OPEN', 18, MONO, INK, 'mm')
    for j, (a, b, c) in enumerate([('RAMP', 'DOWN', AMBER), ('GEAR', 'LOCKED', MINT), ('CLAMPS', '4 / 4', MINT), ('AIR', '21 %', MINT)]): p.t(40 + j * 246, 424, a, 23, TEXT, DIM); p.t(130 + j * 246, 420, b, 28, HEAD, c)
    return p.im

# ------------------------------------------------------------------ dock control, on the desks and the wall of the gallery over Bay 3
class Dock(Panel):
    def __init__(s, *a):
        super().__init__(*a); s.d.rectangle([0, 484, 1024, 512], fill=BG); s.t(26, 487, 'DOCK CONTROL', 17, MONO, DIM); s.t(1000, 487, 'BAY 3', 17, MONO, DIM, 'ra')
def traffic():
    p = Dock('TRAFFIC', 'APPROACH  /  30 km', '4 INBOUND', ICE); cx, cy = 330, 270
    for r in (66, 132, 198): p.d.ellipse([cx - r, cy - r, cx + r, cy + r], outline=LINE, width=2); p.t(cx + 4, cy - r + 2, '%d' % (r // 66 * 10), 15, MONO, DIM)
    for a in range(0, 360, 30): c, q = math.cos(math.radians(a)), math.sin(math.radians(a)); p.d.line([(cx + c * 190, cy + q * 190), (cx + c * 198, cy + q * 198)], fill=DIM, width=2)
    p.d.line([(cx - 198, cy), (cx + 198, cy)], fill=(12, 28, 35)); p.d.line([(cx, cy - 198), (cx, cy + 198)], fill=(12, 28, 35))
    p.d.polygon([(cx, cy), (cx + 196, cy - 26), (cx + 196, cy + 26)], outline=DIM); p.d.rectangle([cx - 7, cy - 7, cx + 7, cy + 7], fill=INK)
    for x, y, n, h, c in ((150, -8, 'PIPIT 03', '2.1', MINT), (96, 60, 'TUG 5', '0.4', MINT), (-150, -96, 'OSTRAVA 12', '18', AMBER), (-150, 70, 'BARGE 41', '26', DIM), (40, -160, 'HERON 2', '22', ICE)):
        p.d.polygon([(cx + x, cy + y - 8), (cx + x + 8, cy + y + 7), (cx + x - 8, cy + y + 7)], outline=c, width=2); p.t(cx + x + 14, cy + y - 18, n, 18, HEAD, c); p.t(cx + x + 14, cy + y + 1, h, 15, MONO, DIM)
    p.t(600, 74, 'NEXT THROUGH THE TUNNEL', 21, HEAD, DIM)
    for j, (n, t, d, c) in enumerate([('PIPIT 03', '04:10', 'PAD 5', MINT), ('HERON 2', '21:40', 'PAD 1', ICE), ('OSTRAVA 12', '38:00', 'HOLD', AMBER), ('BARGE 41', '52:30', 'PAD 6', DIM)]):
        y = 110 + j * 58; p.d.line([(600, y + 50), (1000, y + 50)], fill=LINE); p.t(600, y + 8, n, 27, HEAD, c); p.t(840, y + 10, t, 23, MONO, INK, 'ra'); p.t(1000, y + 9, d, 25, HEAD, c, 'ra')
    p.t(600, 372, 'SPEED LIMIT', 21, TEXT, DIM); p.t(1000, 362, '12 m/s', 34, HEAD, INK, 'ra'); p.t(600, 424, 'CLOSEST PASS', 21, TEXT, DIM); p.t(1000, 414, '410 m', 34, HEAD, MINT, 'ra')
    return p.im
def pad3():
    p = Dock('PAD 03', 'KESTREL 07', 'RAMP DOWN', AMBER)
    q = [(60, 250), (190, 206), (420, 188), (600, 190), (640, 170), (700, 172), (690, 250), (700, 328), (640, 330), (600, 310), (420, 312), (190, 294)]; p.d.polygon(q, outline=INK, width=3); p.d.ellipse([500, 146, 620, 354], outline=DIM, width=2)
    for x, y, n, c in ((262, 336, 'C1', MINT), (262, 164, 'C2', MINT), (560, 372, 'C3', MINT), (560, 128, 'C4', MINT)): p.dot(x, y, c, 9); p.t(x + 16, y - 13, n + '  LOCKED', 19, MONO, c)
    p.d.rectangle([640, 226, 742, 274], fill=BG, outline=AMBER, width=3); p.t(691, 250, 'RAMP', 20, HEAD, AMBER, 'mm')
    for j, (n, v, k, c) in enumerate([('HULL SCAN', 'done', 1., MINT), ('COOLANT', '62 %', .62, ICE), ('PROPELLANT', '48 %', .48, ICE), ('CARGO', '2 of 6', .33, AMBER), ('SHORE', '13.3 kW', .7, MINT)]):
        y = 78 + j * 72; p.t(778, y, n, 22, HEAD, DIM); p.t(1000, y, v, 22, MONO, INK, 'ra'); p.bar(778, y + 34, 222, k, c, 8)
    p.t(60, 428, 'No flame inside the yellow ring while propellant is on.', 26, TEXT, AMBER); return p.im
def pads():
    p = Dock('PADS', 'SIX ON THE FLOOR', '3 IN USE')
    for j, (n, t, c, k) in enumerate([('HERON 2', 'due in 21 min', ICE, .1), ('LARK 9', 'loading', MINT, .7), ('KESTREL 07', 'service', AMBER, .5), ('EMPTY', 'swept', DIM, 0), ('PIPIT 03', 'on approach', MINT, .2), ('TERN 4', 'crew ashore', ICE, .9)]):
        x, y = 26 + (j % 3) * 330, 78 + (j // 3) * 200; p.d.rectangle([x, y, x + 312, y + 184], outline=LINE, width=2); p.d.rectangle([x, y, x + 8, y + 184], fill=c)
        p.t(x + 26, y + 10, '%d' % (j + 1), 62, HEAD, c); p.t(x + 96, y + 18, n, 29, HEAD, INK if c != DIM else DIM); p.t(x + 96, y + 52, t, 22, TEXT, DIM); p.bar(x + 26, y + 150, 262, k, c, 8); p.t(x + 26, y + 112, 'TURN-ROUND', 18, TEXT, DIM); p.t(x + 288, y + 110, '%d %%' % (k * 100), 20, MONO, INK, 'ra')
    return p.im
def tunnel():
    p = Dock('TUNNEL', 'DOORS  /  PRESSURE CURTAIN', 'OUTER OPEN', AMBER)
    for y in (150, 330): p.d.line([(40, y), (984, y)], fill=DIM, width=3)
    for x, n, o, c in ((150, 'OUTER', 1, AMBER), (430, 'MIDDLE', 0, MINT), (710, 'INNER', 0, MINT)):
        for q in (-1, 1): h = 34 if o else 88; p.d.rectangle([x - 14, 240 + (q * 90 if q < 0 else 90 - h), x + 14, 240 + (q * 90 + h if q < 0 else 90)], fill=tuple(int(v * .5) for v in c), outline=c)
        p.t(x, 110, n, 24, HEAD, c, 'ma'); p.t(x, 344, 'OPEN' if o else 'SHUT', 20, MONO, c, 'ma')
    for x, v in ((80, '0'), (290, '31'), (570, '70'), (850, '101')): p.t(x, 226, v, 34, HEAD, INK, 'ma'); p.t(x, 262, 'kPa', 17, TEXT, DIM, 'ma')
    p.d.polygon([(214, 292), (236, 284), (236, 300)], fill=ICE); p.d.line([(236, 292), (330, 292)], fill=ICE, width=3)
    for j, (a, b, c) in enumerate([('CURTAIN', '98 %', MINT), ('PUMPS', '4 / 4', MINT), ('CYCLE', '02:15', INK), ('GUIDE LIGHTS', 'ON', MINT)]): p.t(40 + j * 246, 400, a, 21, TEXT, DIM); p.t(40 + j * 246, 424, b, 32, HEAD, c)
    return p.im
def hall_air():
    p = Dock('HALL AIR', 'FANS  /  TEMPERATURE')
    for j, (n, rpm, c) in enumerate([('F1', 112, MINT), ('F2', 112, MINT), ('F3', 84, AMBER), ('F4', 112, MINT), ('F5', 110, MINT), ('F6', 112, MINT)]):
        x = 96 + j * 112; p.d.ellipse([x - 44, 92, x + 44, 180], outline=c, width=3); [p.d.line([(x + math.cos(a) * 12, 136 + math.sin(a) * 12), (x + math.cos(a + .5) * 38, 136 + math.sin(a + .5) * 38)], fill=c, width=5) for a in [k * math.pi / 3 + j for k in range(6)]]; p.t(x, 190, n, 21, HEAD, INK, 'ma'); p.t(x, 214, '%d' % rpm, 18, MONO, DIM, 'ma')
    p.d.rectangle([26, 258, 720, 462], outline=LINE, width=2); [p.d.line([(26, 258 + k * 51), (720, 258 + k * 51)], fill=(12, 26, 33)) for k in range(1, 4)]; p.trend((32, 264, 714, 456), 31, ICE, .5, .16); p.trend((32, 264, 714, 456), 37, AMBER, .7, .10); p.t(36, 262, 'DUST AND FUMES   12 h', 18, TEXT, DIM)
    for j, (a, b, c) in enumerate([('TEMPERATURE', '17 C', INK), ('PRESSURE', '101 kPa', MINT), ('OXYGEN', '20.8 %', MINT), ('HYDROGEN', '0 ppm', MINT), ('FAN 3', 'bearing', AMBER)]): p.t(1000, 74 + j * 78, a, 20, TEXT, DIM, 'ra'); p.t(1000, 96 + j * 78, b, 34, HEAD, c, 'ra')
    return p.im
def cranes():
    p = Dock('CRANES', 'GANTRY 3  /  BRIDGE CRANE', 'ARMS OUT', AMBER)
    p.d.line([(40, 104), (700, 104)], fill=INK, width=5); [p.d.line([(40 + k * 33, 104), (40 + k * 33 + 16, 128), (40 + k * 33 + 33, 104)], fill=DIM, width=2) for k in range(20)]
    p.d.rectangle([300, 92, 372, 134], fill=(40, 30, 14), outline=AMBER, width=2); p.d.line([(336, 134), (336, 300)], fill=INK, width=2); p.d.rectangle([296, 300, 376, 340], outline=AMBER, width=3); p.t(336, 320, '2.4 t', 20, MONO, INK, 'mm')
    p.d.line([(40, 440), (700, 440)], fill=DIM, width=3)
    for k, y in enumerate((200, 280, 360)): p.d.rectangle([600, y, 640, y + 26], fill=(34, 50, 56)); p.d.rectangle([600 - (150, 96, 40)[k], y + 6, 600, y + 20], fill=tuple(int(v * .7) for v in AMBER)); p.t(652, y, 'ARM %d' % (k + 1), 20, HEAD, INK)
    p.d.rectangle([610, 150, 630, 440], outline=DIM, width=2)
    for j, (a, b, c) in enumerate([('LOAD', '2.4 t', INK), ('HOOK HEIGHT', '31 m', INK), ('SWAY', '0.2 deg', MINT), ('OPERATOR', 'NIMA', ICE), ('EXCLUSION', 'CLEAR', MINT)]): p.t(1000, 74 + j * 78, a, 20, TEXT, DIM, 'ra'); p.t(1000, 96 + j * 78, b, 34, HEAD, c, 'ra')
    return p.im
def radio():
    p = Dock('RADIO', 'CHANNEL 3  /  LAST TEN MINUTES', 'LISTENING', MINT)
    for j, (t, w, m, c) in enumerate([('09:52', 'PIPIT 03', 'At the outer marker. Two aboard and a goat.', INK), ('09:51', 'CONTROL', 'Say again, Pipit?', ICE), ('09:51', 'PIPIT 03', 'A goat. It has papers.', INK), ('09:47', 'TUG 5', 'Pad 5 is swept. Lights are good.', DIM), ('09:44', 'HERON 2', 'Running six minutes late.', DIM), ('09:43', 'CONTROL', 'Understood. Pad 1 will wait.', DIM), ('09:42', 'GANTRY 3', 'Arms are out on the Kestrel.', DIM)]):
        y = 74 + j * 57
        if j == 0: p.d.rectangle([14, y - 6, 1010, y + 44], fill=(12, 32, 41))
        p.t(28, y + 4, t, 22, MONO, DIM); p.t(122, y, w, 27, HEAD, ICE if w == 'CONTROL' else (MINT if j == 0 else DIM)); p.t(290, y, m, 28, TEXT, c)
    return p.im
def shifts():
    p = Dock('SHIFT', 'WATCH B', '6 ON FLOOR', ICE)
    for j, (n, r, a, c) in enumerate([('IVO', 'Controller', 'desk 2', MINT), ('NIMA', 'Cranes', 'desk 4', MINT), ('SALT', 'Pads 1 to 3', 'floor', MINT), ('BRYNN', 'Pads 4 to 6', 'floor', MINT), ('OKORO', 'Propellant', 'pad 3', AMBER), ('LUZ', 'Relief', 'off until 14:00', DIM)]):
        y = 78 + j * 64; p.d.line([(26, y + 54), (690, y + 54)], fill=LINE); p.dot(42, y + 24, c, 8); p.t(66, y + 5, n, 30, HEAD, INK if c != DIM else DIM); p.t(230, y + 9, r, 26, TEXT, DIM); p.t(690, y + 10, a, 23, MONO, c, 'ra')
    p.d.rectangle([730, 80, 1000, 456], outline=LINE, width=2); p.t(750, 92, 'BY HAND', 24, HEAD, DIM)
    for j, m in enumerate(['Fan 3 bearing:', 'grease it Friday.', '', 'Whoever took the', 'blue mug, bring', 'it back.']): p.t(750, 138 + j * 42, m, 27, TEXT, AMBER if j < 2 else INK)
    return p.im

# ------------------------------------------------------------------ paper, tags and labels
PAPERS = {}
class Sheet:
    def __init__(s, size): s.im = Image.new('RGBA', (size, size), (0, 0, 0, 0)); s.x = s.y = 8; s.high = 0; s.size = size
    def put(s, name, im):
        w, h = im.size
        if s.x + w + 8 > s.size: s.x = 8; s.y += s.high + 8; s.high = 0
        assert s.y + h + 8 <= s.size, name
        s.im.paste(im, (s.x, s.y)); PAPERS[name] = (s.x, s.y, w, h); s.x += w + 8; s.high = max(s.high, h)
def paper(w, h, tone=(226, 221, 207), seed=1, worn=1.):
    g = random.Random(seed)
    n = Image.effect_noise((w // 6 + 2, h // 6 + 2), 60).resize((w, h), Image.BICUBIC).convert('L')
    base = Image.new('RGB', (w, h), tone)
    dark = Image.new('RGB', (w, h), tuple(int(v * .88) for v in tone))
    im = Image.composite(base, dark, n.point(lambda v: 150 + int(v * .4)))
    d = ImageDraw.Draw(im, 'RGBA')
    for _ in range(int(3 * worn)):
        x = g.randrange(w); d.line([(x, 0), (x + g.randrange(-20, 20), h)], fill=(0, 0, 0, 10), width=2)
    return im.convert('RGBA'), ImageDraw.Draw(im.convert('RGBA'))
def label(text, w, h, bg, fg, sub=None, size=None, edge=None):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle([0, 0, w - 1, h - 1], 7, fill=bg + (255,), outline=(edge or bg) + (255,), width=4)
    size = size or int(h * (.62 if not sub else .44))
    while d.textlength(text, font=font(HEAD, size)) > w - 22: size -= 1
    d.text((w / 2, h / 2 if not sub else h * .34), text, font=font(HEAD, size), fill=fg, anchor='mm')
    if sub: d.text((w / 2, h * .74), sub, font=font(TEXT, int(h * .23)), fill=fg, anchor='mm')
    return im
def tag(title, rows, tone=(236, 200, 70), w=210, h=360, hand=None):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.polygon([(34, 0), (w - 34, 0), (w - 1, 40), (w - 1, h - 1), (0, h - 1), (0, 40)], fill=tone + (255,))
    d.ellipse([w / 2 - 15, 16, w / 2 + 15, 46], fill=(120, 96, 60, 255)); d.ellipse([w / 2 - 8, 23, w / 2 + 8, 39], fill=(0, 0, 0, 0))
    d.text((w / 2, 72), title, font=font(HEAD, 34), fill=(24, 22, 20), anchor='mm'); d.line([(12, 96), (w - 12, 96)], fill=(24, 22, 20), width=3)
    for j, r in enumerate(rows): d.text((16, 106 + j * 30), r, font=font(TEXT, 24), fill=(40, 34, 28)); d.line([(12, 134 + j * 30), (w - 12, 134 + j * 30)], fill=(0, 0, 0, 60))
    if hand: scrawl(d, 16, h - 52, hand, 25)
    return im
def scrawl(d, x, y, text, size, c=(28, 44, 96)):
    g = random.Random(text)
    for ch in text:
        d.text((x, y + g.uniform(-2, 2)), ch, font=font('barlow_500', size), fill=c); x += d.textlength(ch, font=font('barlow_500', size)) * g.uniform(.9, 1.02)
def notice(title, lines, w=420, h=560, seed=1, band=None, hand=()):
    im, _ = paper(w, h, seed=seed); d = ImageDraw.Draw(im)
    if band: d.rectangle([0, 0, w, 58], fill=band)
    d.text((22, 10), title, font=font(HEAD, 36), fill=(240, 238, 230) if band else (30, 30, 32))
    y = 76
    for l in lines:
        if l == '-': d.line([(22, y + 8), (w - 22, y + 8)], fill=(120, 116, 108), width=2); y += 18; continue
        if isinstance(l, tuple): d.text((22, y), l[0], font=font(TEXT, 25), fill=(52, 50, 50)); d.text((w - 22, y), l[1], font=font(HEAD, 25), fill=(34, 34, 36), anchor='ra')
        else: d.text((22, y), l, font=font(TEXT, 25), fill=(52, 50, 50))
        y += 33
    for hx, hy, text, size in hand: scrawl(d, hx, hy, text, size)
    return im
def photo():
    # The one in the locker: a beach, a yellow sun, somebody laughing at whoever holds the camera.
    w, h = 300, 340; im = Image.new('RGB', (w, h), (232, 226, 212)); s = Image.new('RGB', (260, 250)); q = ImageDraw.Draw(s)
    for y in range(250):
        k = y / 250
        c = (int(236 - 40 * k), int(196 - 34 * k), int(132 + 30 * k)) if y < 126 else ((92 + int(40 * (k - .5)), 128, 124) if y < 160 else (int(206 - 40 * (k - .64)), int(176 - 40 * (k - .64)), 128))
        q.line([(0, y), (260, y)], fill=c)
    q.ellipse([176, 34, 218, 76], fill=(255, 240, 176)); g = random.Random(4)
    for _ in range(60): x, y = g.randrange(260), g.randrange(128, 160); q.line([(x, y), (x + g.randrange(6, 26), y)], fill=(224, 206, 160))
    q.ellipse([84, 78, 124, 124], fill=(74, 48, 38)); q.ellipse([92, 88, 118, 122], fill=(196, 146, 116)); q.polygon([(80, 86), (60, 104), (84, 112)], fill=(74, 48, 38))
    q.polygon([(76, 132), (134, 132), (148, 250), (60, 250)], fill=(196, 74, 58)); q.rectangle([98, 118, 112, 136], fill=(190, 140, 112)); q.arc([98, 100, 114, 114], 20, 160, fill=(120, 60, 52), width=2)
    s = s.filter(ImageFilter.GaussianBlur(1.1)); im.paste(s, (20, 20)); d = ImageDraw.Draw(im); scrawl(d, 60, 290, 'last spring', 30, (60, 58, 66)); return im.convert('RGBA')

def papers():
    s = Sheet(2048); D, W, Y, R, G, B = (28, 32, 36), (232, 230, 222), (238, 178, 44), (184, 44, 36), (42, 122, 84), (38, 82, 128)
    s.put('roster', notice('WATCH BILL', [('Day 1201', 'CAPT'), ('Day 1202', 'CAPT'), ('Day 1203', 'CAPT'), ('Day 1204', 'CAPT'), ('Day 1205', 'CAPT'), '-', 'Berths certified: 4', 'Aboard: 1', '-', 'Relief: on request.'], seed=2, band=B, hand=[(150, 430, 'and ORIN', 40)]))
    s.put('service', notice('SERVICE RECORD', [('COOLANT LOOP B', ''), '-', ('Day 1021  pump 2', 'JR'), ('Day 1088  V-3 seal', 'CAPT'), ('Day 1130  flush', 'CAPT'), ('Day 1187  V-3 seal', 'CAPT'), ('Day 1204', ''), '-', 'Next: petal 8, shim', 'Torque 42 Nm, dry'], seed=3, band=(60, 66, 70), hand=[(40, 440, 'V-3 AGAIN', 42)]))
    s.put('evac', None or _evac())
    s.put('stow', notice('STOW FOR SEA', ['1  Latch every locker', '2  Mugs on hooks', '3  Kettle dry', '4  Chairs on the rail', '5  Bunk boards up', '-', 'Loose gear at 3 g', 'weighs three times', 'what you think.'], seed=5, band=(150, 70, 30)))
    s.put('photo', photo())
    s.put('list', notice('SHORE LIST', ['coffee', 'seal kit K-114', 'descaler (really)', 'socks', 'something for M.'], 300, 330, seed=7, hand=[(150, 96, 'x2', 34)]))
    s.put('danger', tag('DO NOT RUN', ['Loop B open', 'V-3 out', 'Day 1204'], (224, 72, 50), hand='CAPT'))
    s.put('ready', tag('SERVICEABLE', ['Unit  EX-2', 'Weighed 6.1 kg', 'Due day 1300'], (90, 170, 112), hand='CAPT'))
    s.put('inspect', tag('INSPECTED', ['Sling  SWL 2 t', 'Day 1180', 'Next 1360'], hand='JR'))
    s.put('freight', notice('FREIGHT', [('From', 'HALCYON'), ('To', 'RELAY D0'), ('Mass', '412 kg'), '-', 'THIS WAY UP', 'KEEP DRY', '-', ('Seal', '0073-11')], 330, 330, seed=9, band=D))
    for n, w, h, bg, fg, sub in [('galley', 300, 70, D, W, None), ('water', 240, 70, B, W, None), ('waste', 240, 70, D, W, None), ('compost', 240, 70, G, W, None), ('hot', 260, 92, Y, D, 'SURFACE STAYS HOT'), ('first aid', 260, 92, G, W, 'EYE WASH BELOW'), ('fire', 260, 92, R, W, 'CO2   6 kg'),
        ('berth 1', 200, 70, D, W, None), ('berth 2', 200, 70, D, W, None), ('berth 3', 200, 70, D, W, None), ('berth 4', 200, 70, D, W, None), ('head', 220, 70, B, W, None), ('stowage', 260, 70, D, W, None), ('potable', 260, 92, B, W, 'FLUSHED DAY 1190'), ('no step', 220, 60, W, R, None),
        ('lift here', 220, 60, Y, D, None), ('keep clear', 300, 74, Y, D, None), ('48 v', 150, 74, Y, D, None), ('earth', 150, 74, G, W, None), ('oxygen', 260, 74, W, G, None), ('hydraulic', 300, 74, (150, 70, 30), W, None), ('tow limit', 300, 92, D, W, '4 000 kg   8 km/h'), ('chocks', 220, 60, Y, D, None), ('gpu 3', 200, 92, D, Y, '400 Hz  90 kVA'), ('pad 03', 240, 92, D, W, 'KESTREL'), ('tare', 330, 92, W, D, 'TARE 940 kg   MAX 6 000 kg'), ('torque', 260, 60, W, D, None), ('sample', 240, 70, W, D, None)]:
        text = {'berth 1': '1', 'berth 2': '2', 'berth 3': '3', 'berth 4': '4', 'hot': 'HOT', 'first aid': 'FIRST AID', 'fire': 'FIRE', '48 v': '48 V', 'gpu 3': 'GPU 3', 'pad 03': 'PAD 03', 'tare': 'HLCU 220 731', 'tow limit': 'TOW LIMIT', 'torque': '42 Nm  DRY', 'compost': 'GREENS'}.get(n, n.upper())
        s.put(n, label(text, w, h, bg, fg, sub))
    return s.im
def _evac():
    im, _ = paper(560, 400, (222, 226, 222), 4); d = ImageDraw.Draw(im); d.rectangle([0, 0, 560, 52], fill=(42, 122, 84)); d.text((20, 7), 'ESCAPE ROUTES', font=font(HEAD, 34), fill=(240, 240, 232))
    d.polygon([(24, 226), (90, 180), (470, 170), (536, 130), (536, 322), (470, 282), (90, 272)], outline=(50, 54, 56), width=4)
    for x in (150, 236, 322, 408): d.line([(x, 176), (x, 212)], fill=(50, 54, 56), width=4); d.line([(x, 240), (x, 278)], fill=(50, 54, 56), width=4)
    d.line([(60, 226), (490, 226)], fill=(42, 142, 90), width=6); d.polygon([(486, 214), (510, 226), (486, 238)], fill=(42, 142, 90)); d.ellipse([254, 246, 274, 266], fill=(200, 50, 40))
    d.text((24, 346), 'You are at the red mark.  Muster in the hold.', font=font(TEXT, 25), fill=(40, 44, 44)); return im

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    a = Image.new('RGB', (2048, 2048))
    for k, f in enumerate((coolant, reactor, power, galley, medical, captain, nav, hull)): a.paste(f(), ((k % 2) * 1024, (k // 2) * 512))
    a.save(os.path.join(OUT, 'screens.webp'), lossless=True, quality=80, method=5)
    a = Image.new('RGB', (2048, 2048))
    for k, f in enumerate((traffic, pad3, pads, tunnel, hall_air, cranes, radio, shifts)): a.paste(f(), ((k % 2) * 1024, (k // 2) * 512))
    a.save(os.path.join(OUT, 'dock.webp'), lossless=True, quality=80, method=5)
    papers().save(os.path.join(OUT, 'papers.webp'), quality=94, alpha_quality=100, method=5)
    print('const PAPERS := {' + ', '.join('"%s": [%d, %d, %d, %d]' % ((k,) + v) for k, v in PAPERS.items()) + '}')
