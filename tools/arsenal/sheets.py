"""Stencil sheets and the counter numerals. Run:  python sheets.py <picture folder> [weapon ...]
Each sheet holds both flanks of one weapon in its own millimetres: red = ink, green = panel gap, blue = livery."""
import sys, os, math
import numpy as np, skia, cv2
from scipy.ndimage import distance_transform_edt as edt
from fontTools.ttLib import TTFont

W, H = 2048, 512
OUT = sys.argv[1]
FONT = {}
def font(name):
    if name not in FONT:
        t = TTFont(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../game/assets/fonts", name + ".woff2")); t.flavor = None
        p = "/tmp/%s.ttf" % name; t.save(p); FONT[name] = skia.Typeface.MakeFromFile(p)
    return FONT[name]

class Sheet:
    def __init__(s, left, bottom, width):
        s.left, s.bottom, s.width, s.height = left, bottom, width, width * H / W
        s.k = W / width
        s.surf = {(c, q): skia.Surface(W, H) for c in "igb" for q in (1, -1)}
    def _p(s, x, y): return (x - s.left) * s.k, H - (y - s.bottom) * s.k
    def _each(s, side): return (1, -1) if side == 0 else (side,)
    def _path(s, pts, close):
        p = skia.Path(); p.addPoly([skia.Point(*s._p(*q)) for q in pts], close); return p
    def gap(s, pts, close=False, w=.0007, side=0):
        for q in s._each(side):
            s.surf["g", q].getCanvas().drawPath(s._path(pts, close), skia.Paint(AntiAlias=True, Color=0xFFFFFFFF, Style=skia.Paint.kStroke_Style, StrokeWidth=w * s.k, StrokeJoin=skia.Paint.kMiter_Join))
    def fill(s, pts, ch="b", side=0):
        for q in s._each(side): s.surf[ch, q].getCanvas().drawPath(s._path(pts, True), skia.Paint(AntiAlias=True, Color=0xFFFFFFFF))
    def line(s, pts, w=.0008, ch="i", side=0, close=False):
        for q in s._each(side):
            s.surf[ch, q].getCanvas().drawPath(s._path(pts, close), skia.Paint(AntiAlias=True, Color=0xFFFFFFFF, Style=skia.Paint.kStroke_Style, StrokeWidth=w * s.k))
    def dot(s, x, y, r, ch="g", side=0):
        for q in s._each(side): s.surf[ch, q].getCanvas().drawCircle(*s._p(x, y), r * s.k, skia.Paint(AntiAlias=True, Color=0xFFFFFFFF))
    def hazard(s, x0, y0, x1, y1, n, ch="b", side=0, lean=.6):
        p = (x1 - x0) / n; d = (y1 - y0) * lean
        for i in range(n):
            x = x0 + i * p
            s.fill([(x, y0), (x + p * .5, y0), (x + p * .5 + d, y1), (x + d, y1)], ch, side)
    def text(s, x, y, h, t, side=0, f="barlowc_600", ch="i", turn=0., space=0.):
        """x, y: centre of the word. It reads correctly on both flanks."""
        ft = skia.Font(font(f), h * s.k * 1.40); ft.setEdging(skia.Font.Edging.kAntiAlias)
        ws = [ft.measureText(c) + space * s.k for c in t]
        for q in s._each(side):
            c = s.surf[ch, q].getCanvas(); c.save(); px, py = s._p(x, y); c.translate(px, py)
            if q < 0: c.scale(-1, 1)
            c.rotate(-turn); at = -sum(ws) / 2
            for g, w in zip(t, ws): c.drawString(g, at, h * s.k * .5, ft, skia.Paint(AntiAlias=True, Color=0xFFFFFFFF)); at += w
            c.restore()
    def code(s, x, y, w, h, seed=3, side=0):
        r = np.random.default_rng(seed); at = x
        while at < x + w:
            b = r.choice([.0004, .0007, .0011]); s.fill([(at, y), (at + b, y), (at + b, y + h), (at, y + h)], "i", side); at += b + r.choice([.0005, .0008])
    def save(s, path):
        out = np.zeros((H * 2, W, 3), np.uint8)
        for j, q in enumerate((1, -1)):
            for i, c in enumerate("igb"):
                a = np.asarray(s.surf[c, q].makeImageSnapshot().toarray())[..., 0]
                out[H * j:H * (j + 1), :, 2 - i] = a
        cv2.imwrite(path, out)

SHEETS = {}
def sheet(*frame):
    def wrap(f): SHEETS[f.__name__] = (frame, f); return f
    return wrap

@sheet(-.30, .02, .90)
def rifle(s):
    s.gap([(-.098, .2375), (-.090, .2280), (-.012, .2280), (.000, .2375)])
    s.gap([(.100, .1800), (.108, .1980), (.120, .2090), (.120, .2375)])
    s.gap([(-.040, .1800), (-.030, .1960), (-.006, .2000)], w=.0006)
    s.gap([(.404, .1750), (.398, .2000), (.408, .2350)])
    s.fill([(.160, .1985), (.170, .1985), (.178, .2130), (.178, .2255), (.166, .2255)])
    s.fill([(.412, .1895), (.428, .1960), (.424, .2190), (.414, .2220)])
    s.text(-.058, .2160, .0092, "KITE", space=.0012)
    s.text(-.058, .2060, .0036, "HCR ARMORY   /   ION 5.8", f="barlowc_500", space=.0002)
    s.code(-.094, .1965, .026, .0046, 5)
    s.text(.150, .2310, .0032, "CAUTION   COILS LIVE", f="barlowc_500", space=.0002)
    s.line([(-.250, .2100), (-.236, .2100)], .0010); s.text(-.200, .2262, .0050, "05", space=.0006)
    s.hazard(.186, .2290, .204, .2350, 3)

def maker(s, x, y, name, sub, h=.0092, side=0):
    s.text(x, y, h, name, side, space=h * .13)
    s.text(x, y - h * 1.08, h * .40, sub, side, f="barlowc_500", space=h * .02)

@sheet(-.09, .02, .32)
def pistol(s):
    s.gap([(-.030, .2285), (-.024, .2215)], w=.0005); s.gap([(.094, .1918), (.098, .2070), (.098, .2285)], w=.0005); s.gap([(.008, .1950), (.014, .2070), (.010, .2200)], w=.0004)
    s.text(-.004, .2130, .0062, "VX-9", space=.0008); s.text(.052, .2125, .0026, "HCR ARMORY", side=-1, f="barlowc_500", space=.0002)
    s.fill([(.068, .2076), (.074, .2076), (.079, .2178), (.073, .2178)]); s.fill([(.077, .2076), (.080, .2076), (.085, .2178), (.082, .2178)])
    s.gap([(-.044, .1850), (.150, .1850)], w=.0004); s.text(.140, .1800, .0030, "05 / 0917", f="barlowc_500")
    s.text(-.0165, .1230, .0058, "K", turn=-16); s.hazard(.150, .1955, .176, .2005, 6)

@sheet(-.08, .03, .44)
def revolver(s):
    s.text(.196, .2080, .0100, "VESPER", space=.0030); s.text(.268, .2080, .0040, ".50", space=.0004)
    s.line([(.112, .2165), (.150, .2165), (.156, .2120)], .0005); s.line([(.240, .2120), (.246, .2165), (.286, .2165)], .0005)
    s.gap([(.104, .1960), (.262, .1960), (.296, .2020)], w=.0004); s.text(-.016, .1950, .0042, "No. 07", f="barlowc_500"); s.text(-.016, .1880, .0026, "HALCYON WORKS", f="barlowc_500")
    for i in range(5): s.line([(.268 + i * .0032, .2320 - i * .0006), (.272 + i * .0032, .2260)], .0005)

@sheet(-.24, 0., .58)
def smg(s):
    maker(s, -.044, .2120, "ROOK", "CQ / 38 RDS", .0100)
    s.gap([(-.012, .2365), (-.006, .2240), (.006, .2000), (.006, .1840)]); s.gap([(.086, .2365), (.092, .2200), (.092, .1940), (.082, .1840)]); s.gap([(.160, .2365), (.164, .1960), (.156, .1860)])
    for i in range(3): s.fill([(.118 + i * .0085, .2020), (.1225 + i * .0085, .2020), (.1225 + i * .0085, .2130), (.118 + i * .0085, .2130)])
    s.fill([(-.094, .2160), (-.086, .2160), (-.074, .2340), (-.080, .2340), (-.094, .2230)]); s.code(.020, .1880, .020, .0050, 8); s.text(.124, .1930, .0032, "HOLD CLEAR OF SHROUD", f="barlowc_500")

@sheet(-.30, .02, .82)
def burst(s):
    s.text(-.196, .1760, .0140, "IRIS", space=.0040); s.text(-.196, .1640, .0034, "TRISPECTRAL CARBINE   /   06", f="barlowc_500", space=.0003)
    s.gap([(-.254, .2180), (-.240, .1990), (-.240, .1560), (-.250, .1440)]); s.gap([(-.060, .2260), (-.040, .2130)]); s.gap([(.060, .2300), (.056, .2170), (.066, .2130)]); s.gap([(.262, .2280), (.254, .2060), (.262, .1830)])
    s.gap([(-.150, .1830), (-.076, .1830), (-.060, .1760)], w=.0005); s.fill([(-.030, .1880), (.040, .1900), (.050, .1950), (-.020, .1930)]); s.line([(-.036, .1980), (.060, .2000)], .0006)
    s.fill([(.246, .1860), (.254, .1864), (.254, .2220), (.246, .2230)]); s.text(.156, .2190, .0032, "PHASE A   /   B   /   C", f="barlowc_500"); s.text(.030, .2215, .0040, "SR-3", space=.0004); s.code(-.130, .1960, .022, .0050, 11)

@sheet(-.30, .0, .98)
def lmg(s):
    maker(s, -.046, .2160, "GALE", "ROTARY  /  1100 RPM  /  90", .0160)
    s.gap([(-.108, .2440), (-.100, .2200), (-.100, .1680)]); s.gap([(.036, .2440), (.044, .2280), (.044, .1760)]); s.gap([(-.010, .1680), (.000, .1820), (.040, .1880)])
    s.hazard(.056, .1860, .190, .1960, 10); s.text(.072, .2360, .0040, "KEEP CLEAR WHILE TURNING", f="barlowc_500"); s.code(-.092, .1740, .032, .0060, 21)
    s.fill([(-.140, .1880), (-.130, .1800), (-.120, .1800), (-.120, .2360), (-.140, .2320)]); s.text(.330, .2380, .0060, "03", space=.0006)

@sheet(-.34, .02, 1.02)
def shotgun(s):
    s.text(-.022, .1800, .0058, "BORE", space=.0018); s.text(.122, .1750, .0030, "8 PELLETS / THERMITE", f="barlowc_500")
    s.gap([(-.050, .2360), (-.044, .2240), (.024, .2240)], w=.0005); s.gap([(.130, .1680), (.124, .1900), (.124, .2360)], w=.0005)
    s.text(-.252, .2010, .0044, "FURNACE YARD", ch="g", space=.0006)
    for x in (-.292, -.214): s.line([(x, .2030), (x + .008, .2030)], .0007, "g")

@sheet(-.26, .02, .82)
def launcher(s):
    s.text(-.020, .2200, .0130, "M-6", space=.0016); s.text(-.016, .1820, .0036, "METEOR", f="barlowc_600", space=.0010); s.gap([(-.050, .2130), (.020, .2130)], w=.0005)
    s.text(.400, .2070, .0150, "METEOR", ch="i", space=.0040); s.text(.400, .1905, .0040, "PLASMA CHARGE   40 MM", f="barlowc_500")
    s.hazard(.446, .1840, .470, .2260, 1, "i"); s.text(.274, .1900, .0050, "HOT", space=.0008); s.line([(-.054, .2360), (-.040, .2360)], .0010)

@sheet(-.34, .02, 1.14)
def marksman(s):
    maker(s, -.044, .2120, "SABLE", "PRECISION  /  87", .0100); s.gap([(-.086, .2360), (-.080, .2140), (-.090, .1800)]); s.gap([(.100, .2340), (.108, .2000), (.100, .1680)]); s.gap([(.200, .2300), (.206, .1960), (.198, .1820)])
    s.line([(.116, .2060), (.190, .2060), (.200, .2160), (.300, .2160)], .0006); s.text(.250, .2050, .0040, "VEIL  /  04", f="barlowc_500", space=.0004); s.fill([(.292, .1920), (.304, .1960), (.312, .2040), (.300, .2220), (.292, .2220)])
    s.text(.706, .2050, .0066, "SABLE", ch="b", space=.0040); s.text(-.200, .1500, .0050, "S-04", space=.0010, turn=0); s.code(.120, .1720, .026, .0050, 33)

@sheet(-.31, .06, 1.26)
def rail(s):
    maker(s, -.010, .2320, "PERIHELION", "", .0068); s.text(.060, .1840, .0040, "CAPACITORS  0.62 S", f="barlowc_500"); s.gap([(-.092, .2380), (-.084, .2060), (-.092, .1760)]); s.gap([(.104, .2380), (.110, .2050), (.104, .1700)]); s.gap([(.204, .2380), (.210, .2050), (.204, .1800)])
    s.hazard(.214, .1880, .262, .1990, 5, "i"); s.text(.236, .2280, .0040, "HV", space=.0008)
    for x in (.350, .500, .660, .800): s.text(x, .2310, .0036, "PERIHELION RAIL", f="barlowc_500"); s.text(x, .1780, .0036, "DO NOT BRIDGE", f="barlowc_500")
    s.line([(-.250, .2200), (-.230, .2200)], .0012); s.text(-.190, .2220, .0058, "RG-1", space=.0010)

@sheet(-.25, .04, .80)
def arc(s):
    s.text(.074, .1810, .0062, "TEMPEST", space=.0030); s.text(.146, .1800, .0034, "STORM CELL  12", f="barlowc_500"); s.text(-.072, .2288, .0030, "ARC", f="barlowc_600", space=.0006); s.gap([(-.020, .1870), (.190, .1810)], w=.0004)
    s.text(-.072, .2110, .0070, "T", ch="i"); s.hazard(.176, .1740, .200, .1800, 4)

@sheet(-.29, .06, .90)
def beam(s):
    maker(s, -.040, .2160, "HELION", "CONTINUOUS BEAM  /  100", .0100); s.gap([(-.084, .2360), (-.078, .2120), (-.086, .1800)]); s.gap([(.010, .2360), (.014, .2180), (.036, .1980), (.036, .1800)])
    s.text(.140, .1900, .0040, "VENT BEFORE SERVICE", f="barlowc_500"); s.hazard(.186, .1750, .216, .1810, 5); s.code(-.070, .1980, .024, .0050, 44); s.text(.076, .2210, .0060, "1", space=0); s.text(.134, .2210, .0060, "2"); s.text(.192, .2210, .0060, "3")

@sheet(-.24, 0., 1.46)
def eclipse(s):
    s.text(.800, .2060, .0150, "ECLIPSE", ch="i", space=.0100); s.text(.800, .0200, .0100, "PHIALS  5", ch="i", space=.0040); s.gap([(.560, .1800), (.640, .2300), (.780, .2560)], w=.0010); s.gap([(.560, .0460), (.640, -.0040)], w=.0010)

@sheet(-.50, -.14, 1.52)
def hammer(s):
    s.text(.840, .1850, .0120, "ANVIL", space=.0060); s.text(.840, .0480, .0070, "GRAVITY MAUL", f="barlowc_600", space=.0010); s.gap([(.770, .0330), (.780, .0600), (.900, .0600), (.910, .0330)], w=.0012); s.gap([(.752, .1900), (.776, .1700)], w=.0012); s.gap([(.928, .1900), (.904, .1700)], w=.0012)
    s.hazard(.790, .0060, .890, .0170, 8)

def digits(path):
    c = (64, 96); out = np.zeros((c[1], c[0] * 10), np.uint8); q = 8
    for n in range(10):
        sf = skia.Surface(c[0] * q, c[1] * q); cv = sf.getCanvas(); cv.clear(0xFF000000)
        ft = skia.Font(font("barlowc_600"), 104 * q); t = str(n)
        b = skia.Rect(); ft.measureText(t, skia.TextEncoding.kUTF8, b)
        cv.drawString(t, c[0] * q / 2 - b.centerX(), c[1] * q / 2 - b.centerY(), ft, skia.Paint(AntiAlias=True, Color=0xFFFFFFFF))
        a = np.asarray(sf.makeImageSnapshot().toarray())[..., 0] > 127
        d = (edt(a) - edt(~a)) / q
        d = cv2.resize(d.astype(np.float32), c, interpolation=cv2.INTER_AREA)
        out[:, n * c[0]:(n + 1) * c[0]] = np.clip(127.5 + d * 12, 0, 255)
    cv2.imwrite(path, out)

if __name__ == "__main__":
    out = OUT; os.makedirs(out, exist_ok=True)
    pick = sys.argv[2:]
    if not pick: digits(os.path.join(out, "digits.png"))
    for n, (fr, f) in SHEETS.items():
        if pick and n not in pick: continue
        s = Sheet(*fr); f(s); s.save(os.path.join(out, n + "_marks.png")); print(n, fr)
