"""Every weapon sound, synthesised. Run:  python sounds.py <output folder>"""
import sys, os, subprocess, zlib
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SR = 48000
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
ONLY = sys.argv[2:]
R = np.random.default_rng(1)
T = lambda d: np.arange(int(SR * d)) / SR
N = lambda d: R.standard_normal(int(SR * d))
def filt(x, lo=None, hi=None, o=2):
    if lo and hi: s = butter(o, [lo / (SR / 2), min(.98, hi / (SR / 2))], "band", output="sos")
    elif lo: s = butter(o, lo / (SR / 2), "high", output="sos")
    else: s = butter(o, min(.98, hi / (SR / 2)), "low", output="sos")
    return sosfilt(s, x)
def env(n, a, d, p=1.): t = np.arange(n) / SR; return np.minimum(1, t / max(a, 1e-5)) * np.exp(-(np.maximum(0, t - a) / d) ** p)
def sweep(d, f0, f1, tau): t = T(d); f = f1 + (f0 - f1) * np.exp(-t / tau); return np.sin(2 * np.pi * np.cumsum(f) / SR)
def modes(d, fs, ds, gs=None):
    t = T(d); gs = gs or [1 / (i + 1) ** .5 for i in range(len(fs))]
    return sum(g * np.sin(2 * np.pi * f * t + R.random() * 6.28) * np.exp(-t / q) for f, q, g in zip(fs, ds, gs))
def metal(d, base, spread=1., decay=.05, n=9):
    fs = [base * r * (1 + R.normal(0, .02 * spread)) for r in (1, 1.51, 2.09, 2.73, 3.36, 4.21, 5.43, 6.79, 8.3)[:n]]
    return modes(d, fs, [decay / (1 + .33 * i) for i in range(n)], [1, .8, .9, .6, .55, .4, .35, .2, .15][:n])
def mix(d, *layers):
    out = np.zeros(int(SR * d))
    for at, g, x in layers:
        i = int(at * SR); n = min(len(x), len(out) - i)
        if n > 0: out[i:i + n] += g * x[:n]
    return out
def drive(x, k): return np.tanh(x * k) / np.tanh(k)
def room(x, size=.5, bright=5000, wet=.25, d=None):
    """Early slaps and a decorrelated tail, returned as stereo."""
    d = d or size * 1.6; n = int(SR * d); out = []
    for ch in range(2):
        ir = np.zeros(n); t = np.arange(n) / SR
        for i in range(7): k = int(SR * size * (.012 + .021 * i * R.uniform(.7, 1.3))); ir[min(k, n - 1)] += (.72 ** i) * R.choice([-1, 1])
        ir += filt(R.standard_normal(n), 120, bright) * np.exp(-t / (size * .28)) * .16 * np.minimum(1, t / .012)
        q = fftconvolve(x, ir); out.append(np.pad(q, (0, len(x) + n - len(q))))
    dry = np.pad(x, (0, n)); return np.stack([dry * (1 - wet * .4) + wet * o for o in out], 1)
def save(name, x, peak=.89, fade=.02):
    if ONLY and not any(name.startswith(o) for o in ONLY): return
    if x.ndim == 1: x = np.stack([x, x], 1)
    x = x - x.mean(0); m = np.abs(x).max() + 1e-9; x = x / m * peak
    k = int(SR * fade)
    if k: x[-k:] *= np.linspace(1, 0, k)[:, None]
    thr = np.nonzero(np.abs(x).max(1) > 10 ** (-62 / 20))[0]; x = x[:min(len(x), thr[-1] + 800)] if fade else x
    raw = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, name + ".ogg")], input=raw, check=True)
def seed(n): global R; R = np.random.default_rng(zlib.crc32(n.encode()))

# ------------------------------------------------------------------ firearms
def shot(crack=1., bark=(700, 2600, .045), body=(210, 58, .030, .11), sub=.8, click=(1900, .018, .30), k=2.6, tail=.55, bright=4200, wet=.30, extra=None, d=.5, hiss=.12):
    """A discharge in layers: the snap, the bark of the barrel, the thump in the chest, then the action."""
    j = lambda q, s=.05: q * R.uniform(1 - s, 1 + s)
    L = [(0, 1.25 * crack, filt(N(.012), 2600) * env(int(SR * .012), .0002, .0022)),
         (.0004, 1.0, filt(N(d), j(bark[0]), j(bark[1])) * env(int(SR * d), .0006, bark[2])),
         (.0002, 1.5, sweep(d, j(body[0]), j(body[1]), body[2]) * env(int(SR * d), .0010, body[3])),
         (.0010, sub, sweep(d, 92, 41, .05) * env(int(SR * d), .004, .13)),
         (.0030, hiss, filt(N(d), 3800, 12000) * env(int(SR * d), .003, .085))]
    x = drive(mix(d, *L), k)
    if click: x += mix(d, (.026, click[2], metal(.09, j(click[0]), 1, click[1])), (.047, click[2] * .7, metal(.09, j(click[0] * .72), 1, click[1] * 1.2)))
    if extra is not None: x = x + mix(d, (0, 1, extra))
    return room(x, tail, bright, wet)
def fm(d, f0, f1, tau, ratio, depth, dec): t = T(d); f = f1 + (f0 - f1) * np.exp(-t / tau); ph = 2 * np.pi * np.cumsum(f) / SR; return np.sin(ph + depth * np.exp(-t / dec) * np.sin(ph * ratio)) * np.exp(-t / dec)
def crush(x, step, bits): y = np.repeat(x[::step], step)[:len(x)]; return np.round(y * bits) / bits

for i in range(3):
    s = str(i)
    seed("pistol" + s); save("pistol_" + s, shot(1.1, (900, 3400, .034), (260, 70, .018, .070), .55, (2300, .016, .34), 2.4, .40, 5200, .24, .10 * fm(.2, 2600, 500, .03, 1.5, 2, .05)), .80)
    seed("revolver" + s); save("revolver_" + s, shot(1.3, (420, 2300, .085), (180, 44, .040, .19), 1.2, (1300, .030, .16), 3.8, .95, 3600, .42, mix(.5, (0, .30, filt(N(.45), 160, 700) * env(int(SR * .45), .004, .14)), (.02, .10, filt(N(.4), 5000, 14000) * env(int(SR * .4), .02, .12))), d=.7), .95)
    seed("rifle" + s); save("rifle_" + s, shot(1.0, (650, 2900, .038), (230, 62, .020, .078), .75, (2050, .014, .34), 2.9, .46, 4600, .26, .22 * fm(.22, 4600 * R.uniform(.96, 1.04), 420, .028, 2.01, 3.2, .055)), .80)
    seed("smg" + s); a = [1, 1.26, 1.5][i]; save("smg_" + s, shot(1.0, (1100, 4200, .024), (300, 88, .013, .045), .35, (2700, .010, .32), 2.4, .28, 5600, .20, .26 * crush(np.sign(np.sin(2 * np.pi * 940 * a * T(.06))) * env(int(SR * .06), .0005, .020), 6, 5), d=.3), .74)
    seed("lmg" + s); save("lmg_" + s, shot(.9, (520, 2500, .034), (205, 60, .018, .070), .85, (1650, .012, .26), 3.2, .42, 3900, .22, .10 * filt(N(.16), 900, 5200) * env(int(SR * .16), .002, .05), d=.34), .76)
    seed("burst" + s); a = [1, 1.25, 1.5][i]; save("burst_" + s, shot(.9, (800, 3100, .030), (250, 72, .016, .062), .5, (2400, .012, .28), 2.4, .52, 5200, .28, .30 * (np.sin(2 * np.pi * 740 * a * T(.32)) + .5 * np.sin(2 * np.pi * 1480 * a * T(.32) + 1)) * env(int(SR * .32), .001, .085)), .78)
    seed("shotgun" + s); save("shotgun_" + s, shot(1.4, (260, 1900, .110), (165, 36, .050, .25), 1.6, None, 4.6, 1.05, 3000, .44, mix(.8, (0, .5, filt(N(.8), 60, 380) * env(int(SR * .8), .004, .20)), (.03, .16, (filt(N(.6), 1500, 7000) * (R.random(int(SR * .6)) > .9985).astype(float).repeat(1)) * 12 * env(int(SR * .6), .01, .22))), d=.85), .97)
    seed("launcher" + s); t = T(.5); save("launcher_" + s, room(drive(mix(.55, (0, 1.4, modes(.5, [118, 176, 262, 391], [.10, .07, .05, .03])), (0, .8, filt(N(.4), 180, 900) * env(int(SR * .4), .003, .060)), (0, 1.1, sweep(.5, 190, 52, .05) * env(int(SR * .5), .002, .14)), (.004, .25, filt(N(.5), 2200, 9000) * env(int(SR * .5), .01, .10)), (0, .5, filt(N(.01), 1800) * env(480, .0003, .002))), 2.4) + .16 * mix(.55, (.05, 1, metal(.2, 900, 1, .05))), .7, 3600, .32), .92)
    seed("marksman" + s); save("marksman_" + s, shot(1.4, (380, 2700, .070), (150, 38, .055, .24), 1.5, (1700, .020, .10), 3.6, 1.5, 3300, .55, mix(1.1, (0, .28, fm(.5, 1900, 90, .06, .5, 4, .16)), (.03, .13, sum(np.sin(2 * np.pi * f * T(1.0) + R.random() * 6) for f in (131, 196.6, 262.9, 311)) * env(int(SR * 1.0), .12, .30)), (.02, .10, filt(N(1.0), 300, 1600) * env(int(SR * 1.0), .10, .26))), d=1.1), .96)
    seed("rail" + s); save("rail_" + s, shot(1.8, (500, 5200, .060), (130, 30, .070, .34), 1.8, None, 4.8, 1.9, 4400, .55, mix(1.4, (0, .55, fm(.8, 7200, 140, .045, 1.41, 6, .20)), (.004, .30, metal(1.1, 410, 1, .34)), (.0, .22, (filt(N(.7), 3000, 12000) * (np.sin(2 * np.pi * 97 * T(.7)) > .2)) * env(int(SR * .7), .002, .20))), d=1.4), .98)
    seed("arc" + s); t = T(.42); z = np.sign(np.sin(2 * np.pi * (74 + 9 * i) * t + 2.5 * np.sin(2 * np.pi * 13 * t))) * filt(N(.42), 900, 6500); z *= (np.repeat(R.random(int(.42 * 90) + 1) > .22, SR // 90)[:len(z)]); save("arc_" + s, room(drive(mix(.5, (0, .9, z * env(len(z), .001, .12)), (0, .9, sweep(.4, 320, 62, .03) * env(int(SR * .4), .001, .10)), (0, .7, filt(N(.012), 2800) * env(576, .0002, .003)), (0, .35, fm(.4, 3300, 300, .05, 1.49, 5, .10))), 2.6), .75, 5600, .34), .84)
seed("beam"); t = T(2.); L = sum(g * np.sin(2 * np.pi * f * t + p) for f, g, p in ((110, 1., 0), (220.5, .6, 1), (331, .35, 2), (441.5, .30, .4), (884, .16, 1.4), (1766, .10, 2.2))); L = drive(L * (1 + .22 * np.sin(2 * np.pi * 27.5 * t)), 1.6) + .22 * filt(np.tile(N(1.), 2), 2400, 7000) * (1 + .5 * np.sin(2 * np.pi * 55 * t)); save("beam_loop", L, .62, 0)
seed("spin"); t = T(1.); L = sum(g * np.sin(2 * np.pi * f * t) for f, g in ((92, 1), (184, .7), (276, .45), (552, .25), (1104, .12))) + .35 * filt(np.tile(N(.5), 2), 600, 3000) * (1 + .7 * np.sin(2 * np.pi * 46 * t)); save("spin_loop", L, .5, 0)
seed("hum"); t = T(1.); save("charge_loop", drive(sum(g * np.sin(2 * np.pi * f * t) for f, g in ((60, 1), (121, .7), (180, .5), (361, .3), (722, .14))) * (1 + .4 * np.sin(2 * np.pi * 15 * t)), 1.8), .55, 0)
seed("rail_up"); d = .66; t = T(d); f = 160 * (2 ** (3.4 * (t / d) ** 1.4)); ph = 2 * np.pi * np.cumsum(f) / SR; x = (np.sin(ph) + .5 * np.sin(ph * 2.01) + .3 * np.sign(np.sin(ph * .5))) * (t / d) ** 1.2 + .3 * filt(N(d), 2000, 9000) * (t / d) ** 3; save("rail_up", room(drive(x, 1.6), .3, 6000, .2), .62, .01)
seed("wind_down"); d = .9; t = T(d); f = 90 + 700 * np.exp(-t / .3); x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .35) + .3 * filt(N(d), 1200, 5000) * np.exp(-t / .3); save("spin_down", x, .5)
seed("vent"); d = 1.1; x = filt(N(d), 1200, 8000) * env(int(SR * d), .03, .32) + .4 * mix(d, (0, 1, metal(.2, 700, 1, .05)), (.05, .8, metal(.2, 1100, 1, .04))); save("vent", room(x, .4, 6000, .2), .66)

# ------------------------------------------------------------------ actions
def click(d=.12, base=2100, dec=.014, thud=.6, body=190, n=.5): return mix(d, (0, 1, metal(d, base, 1, dec)), (0, n, filt(N(.02), 1800, 9000) * env(960, .0003, .004)), (0, thud, sweep(d, body * 1.6, body, .01) * env(int(SR * d), .001, .024)))
def slide(d, lo, hi, a=.3): return filt(N(d), lo, hi) * np.sin(np.pi * np.linspace(0, 1, int(SR * d))) ** .7 * a
seed("acts")
act = {
 "cloth": (slide(.20, 400, 2600, .7) + slide(.20, 2500, 7000, .15), .34), "mag_out": (mix(.32, (0, 1, click(.1, 1700, .012, .5)), (.030, .8, slide(.16, 700, 3600, .55)), (.15, .35, click(.1, 900, .02, .5))), .66),
 "mag_in": (mix(.34, (0, .5, slide(.07, 900, 4200, .6)), (.060, 1.3, click(.16, 1150, .020, 1.6, 150, .9)), (.082, .7, click(.1, 2500, .010, .2))), .92), "drum_in": (mix(.5, (0, .5, slide(.10, 500, 3000, .7)), (.090, 1.4, click(.25, 620, .040, 2.2, 105, 1.)), (.130, .8, click(.1, 1900, .012, .3))), .95),
 "rack_back": (mix(.22, (0, .7, click(.08, 1900, .010, .3)), (.012, .7, slide(.075, 900, 5200, .8)), (.075, 1., click(.12, 1350, .016, .9))), .84), "rack_home": (mix(.24, (0, .4, slide(.03, 1200, 6000, .8)), (.024, 1.3, click(.18, 1500, .024, 1.4, 170, .9)), (.036, .5, metal(.18, 2900, 1, .03))), .95),
 "slide_home": (mix(.22, (0, .3, slide(.02, 1500, 7000, .8)), (.016, 1.2, click(.16, 2050, .018, .9, 230, .9)), (.028, .4, metal(.16, 3500, 1, .025))), .86), "pump_back": (mix(.26, (0, .8, click(.08, 1300, .012, .5)), (.012, .9, slide(.10, 500, 3400, .9)), (.10, 1.1, click(.14, 900, .020, 1.4, 130))), .92),
 "pump_home": (mix(.28, (0, .8, slide(.08, 500, 3600, .9)), (.076, 1.3, click(.18, 1050, .024, 1.7, 125, 1.)), (.092, .5, click(.1, 2300, .010, .2))), .96), "bolt": (mix(.72, (.0, .8, click(.08, 1900, .010, .3)), (.10, .8, slide(.09, 900, 4800, .7)), (.175, 1., click(.12, 1250, .016, 1.)), (.33, .7, slide(.09, 900, 4800, .7)), (.415, 1.2, click(.16, 1500, .020, 1.2, 160)), (.52, .8, click(.1, 2300, .010, .4))), .84),
 "crane_out": (mix(.26, (0, 1., click(.1, 1500, .016, .6)), (.05, .5, click(.12, 850, .030, .8))), .74), "crane_in": (mix(.28, (0, .4, slide(.04, 900, 4000, .7)), (.035, 1.4, click(.2, 1250, .030, 1.4, 160, .9)), (.05, .4, metal(.2, 3100, 1, .05))), .94), "dump": (mix(.7, *[(R.uniform(0, .16), R.uniform(.4, 1.), metal(.3, R.uniform(2600, 4400), 1, .07, 6)) for _ in range(7)]), .60),
 "round_in": (mix(.24, (0, .5, slide(.06, 700, 3600, .7)), (.05, 1.1, click(.14, 980, .018, 1.3, 150))), .80), "shell_in": (mix(.20, (0, .4, slide(.05, 700, 3600, .7)), (.045, 1.1, click(.12, 1250, .014, 1.1, 170)), (.075, .5, click(.08, 2100, .010, .2))), .80), "cock": (mix(.18, (0, .8, click(.08, 2600, .010, .2)), (.040, 1.1, click(.1, 1900, .014, .5))), .70),
 "dry": (click(.10, 2900, .008, .25, 260), .60), "ratchet": (mix(.12, (0, 1, click(.07, 2300, .008, .3)), (.03, .7, click(.07, 2700, .008, .2))), .46), "boot": (room(mix(.5, (0, .7, fm(.4, 220, 880, .09, 2, 1.2, .16)), (.10, .6, fm(.3, 660, 1320, .06, 2, .8, .12)), (0, .3, click(.1, 2400, .01, .2))), .25, 7000, .2), .52),
 "draw_light": (mix(.34, (0, .8, slide(.16, 500, 3600, .7)), (.10, 1., click(.14, 1700, .016, .8))), .60), "draw_heavy": (mix(.45, (0, 1., slide(.22, 300, 2600, .8)), (.15, 1.2, click(.2, 800, .030, 1.6, 120))), .76)}
for k, (x, g) in act.items(): save(k, x if np.ndim(x) == 2 else room(x, .16, 6500, .14), g)

# ------------------------------------------------------------------ hits
for i in range(4):
    s = str(i); seed("hits" + s); f = R.uniform
    save("on_metal_" + s, room(mix(.6, (0, 1, metal(.5, f(1100, 2300), 2, .10)), (0, .8, filt(N(.02), 1500, 9000) * env(960, .0002, .004)), (0, .7, sweep(.1, 300, 120, .01) * env(4800, .0008, .02)), (.01, .18, fm(.3, f(3800, 5600), f(1700, 2500), .12, 1.01, .5, .10))), .35, 6000, .22), .62)
    save("on_stone_" + s, room(mix(.4, (0, 1.1, filt(N(.2), 500, 3800) * env(9600, .0004, .020)), (0, .9, sweep(.1, 240, 90, .012) * env(4800, .0008, .030)), *[(f(.02, .16), f(.05, .22), filt(N(.02), 2000, 7000) * env(960, .0004, .003)) for _ in range(9)]), .30, 5000, .20), .60)
    save("case_" + s, mix(.5, (0, 1, metal(.3, f(3300, 5200), 1, .050, 6)), (f(.07, .12), .5, metal(.25, f(3300, 5200), 1, .035, 6)), (f(.16, .22), .25, metal(.2, f(3600, 5200), 1, .025, 6))), .42)
    if i < 3:
        save("on_soft_" + s, mix(.25, (0, 1, filt(N(.2), 150, 1100) * env(9600, .001, .030)), (0, .4, slide(.12, 1200, 4000, .5))), .50)
        save("body_" + s, room(drive(mix(.22, (0, 1.3, sweep(.2, 330, 105, .012) * env(9600, .0006, .034)), (0, .9, filt(N(.12), 350, 2100) * env(5760, .0006, .016)), (0, .35, metal(.1, 2100, 1, .010))), 1.8), .12, 6000, .12), .78)
        save("ward_" + s, room(mix(.5, (0, .8, modes(.45, [f(1650, 1850), f(2480, 2700), f(3900, 4200), f(5600, 6100)], [.10, .08, .05, .03])), (0, .7, fm(.2, 2600, 700, .03, 1.5, 3, .04)), (0, .5, filt(N(.02), 2500) * env(960, .0002, .003))), .3, 7500, .24), .64)
seed("break"); save("ward_break", room(mix(1.1, (0, 1, filt(N(.4), 1500, 10000) * env(19200, .0004, .06)), (0, .9, sweep(.4, 500, 60, .05) * env(19200, .001, .10)), *[(R.uniform(0, .30), R.uniform(.15, .5), modes(.4, [R.uniform(2400, 6800), R.uniform(3200, 8800)], [.07, .04])) for _ in range(22)]), .6, 8000, .32), .86)
seed("crit"); save("crit", room(mix(.6, (0, 1., modes(.5, [2093, 4186, 6279, 3135], [.10, .06, .035, .07], [1, .5, .25, .45])), (0, .7, filt(N(.01), 3000) * env(480, .0002, .002)), (0, .8, sweep(.1, 420, 140, .01) * env(4800, .0006, .022))), .22, 9000, .18), .80)
seed("tick"); save("tick", mix(.08, (0, 1, modes(.08, [2637, 3951], [.012, .008])), (0, .6, filt(N(.004), 3000) * env(192, .0002, .001))), .50)
for i, m in enumerate((0, 3, 7, 10, 12)):
    seed("kill%d" % i); f = 587.33 * 2 ** (m / 12); t = T(1.1)
    x = mix(1.2, (0, .9, sweep(.3, 260, 70, .03) * env(14400, .001, .07)), (0, .6, filt(N(.02), 2000) * env(960, .0002, .004)), (.012, .7, modes(1., [f, f * 1.4983, f * 2, f * 3], [.30, .24, .20, .10], [1, .7, .55, .22])), (.075, .45, modes(1., [f * 2, f * 2.9966, f * 4], [.26, .18, .10], [1, .6, .3])), (.0, .16, filt(N(.8), 3000, 9000) * env(38400, .03, .16)))
    save("down_%d" % i, room(drive(x, 1.3), .5, 8500, .28), .84)
seed("boom")
for i in range(2): save("boom_%d" % i, room(drive(mix(2.0, (0, 1.6, sweep(1.2, 120, 27, .12) * env(int(SR * 1.2), .003, .38)), (0, 1.4, filt(N(1.4), 60, 900) * env(int(SR * 1.4), .002, .22)), (0, 1., filt(N(.5), 900, 6000) * env(24000, .001, .07)), (.05, .5, filt(N(1.8), 200, 2600) * env(int(SR * 1.8), .05, .45)), (.02, .3, filt(N(1.6), 2500, 9000) * (R.random(int(SR * 1.6)) > .996) * 9 * env(int(SR * 1.6), .02, .5))), 3.2), 1.6, 3200, .45), .98)
seed("zap")
for i in range(2): z = filt(N(.3), 1500, 8000) * (np.repeat(R.random(60) > .4, 240)[:14400]) * env(14400, .001, .08); save("zap_%d" % i, room(drive(mix(.35, (0, 1, z), (0, .5, fm(.3, 4200, 500, .04, 1.5, 4, .07))), 2.), .35, 7000, .25), .60)

# ------------------------------------------------------------------ blades
def whoosh(d, f0, f1, q=.55, air=.3):
    n = int(SR * d); u = np.linspace(0, 1, n); shape = np.exp(-((u - .55) / .20) ** 2); x = np.zeros(n); src = N(d); blk = 480
    st = None; out = np.zeros(n)
    for i in range(0, n, blk):
        f = f0 + (f1 - f0) * np.exp(-((u[i] - .55) / .22) ** 2); s = butter(2, [f * (1 - q * .5) / (SR / 2), min(.95, f * (1 + q) / (SR / 2))], "band", output="sos")
        if st is None: st = np.zeros((s.shape[0], 2))
        out[i:i + blk], st = sosfilt(s, src[i:i + blk], zi=st)
    return out * shape + air * filt(N(d), 5000, 14000) * shape ** 2 * .3
for i in range(3):
    s = str(i); seed("sw" + s); f = R.uniform
    save("sw_light_" + s, whoosh(f(.15, .18), 900, f(3200, 3900)), .50); save("sw_blade_" + s, room(whoosh(f(.26, .30), 420, f(2100, 2600), .5), .2, 7000, .15), .64)
    save("sw_heavy_" + s, room(whoosh(f(.44, .50), 130, f(760, 940), .7, .1) * 1.0, .3, 3500, .2), .84)
    save("cut_" + s, room(drive(mix(.45, (0, 1., filt(N(.12), 1800, 8500) * env(5760, .0008, .022)), (.004, 1.1, sweep(.2, 300, 85, .018) * env(9600, .001, .045)), (0, .5, metal(.4, f(2700, 3500), 1, .11, 6)), (.012, .6, filt(N(.16), 300, 1500) * env(7680, .002, .035))), 1.9), .28, 6500, .20), .86)
    save("slam_" + s, room(drive(mix(1.3, (0, 1.7, sweep(1., 105 - 12 * i, 28 - 2 * i, .09) * env(48000, .002, .20 + .08 * i)), (0, 1.1, filt(N(.8), 70, 1100) * env(38400, .001, .10 + .04 * i)), (0, .8, metal(.7, 260, 1, .14)), (0, .8, filt(N(.03), 1200) * env(1440, .0003, .007)), *[(f(.04, .5), f(.06, .25), filt(N(.03), 900, 5000) * env(1440, .0006, .006)) for _ in range(14 + 8 * i)]), 3.), .8 + .3 * i, 3200, .34), .97)
    save("charge_%d" % (i + 1), room(mix(.7, (0, .8, fm(.6, 180 * 1.5 ** i, 360 * 1.5 ** i, .05, 2, 2.4, .18)), (0, .7, click(.2, 900, .03, 1.2)), (0, .4, modes(.6, [520 * 1.5 ** i, 1040 * 1.5 ** i], [.2, .14]))), .4, 6000, .24), .70)
seed("blades")
save("clang_0", room(mix(1.2, (0, 1, metal(1.1, 1180, 1, .30)), (0, .8, filt(N(.02), 2000) * env(960, .0002, .004)), (0, .6, sweep(.1, 400, 160, .01) * env(4800, .001, .02))), .5, 7500, .28), .82); save("clang_1", room(mix(1.2, (0, 1, metal(1.1, 940, 1, .26)), (0, .8, filt(N(.02), 2000) * env(960, .0002, .004)), (0, .6, sweep(.1, 400, 160, .01) * env(4800, .001, .02))), .5, 7500, .28), .82)
save("parry", room(mix(1.7, (0, 1, metal(1.6, 1560, 1, .50)), (0, .7, modes(1.5, [3120, 4680, 7020], [.40, .25, .14])), (0, 1., filt(N(.012), 2500) * env(576, .0002, .003)), (0, .9, sweep(.2, 700, 90, .03) * env(9600, .001, .05)), (.0, .25, whoosh(.4, 900, 5000)[::-1])), .9, 9000, .36), .92)
save("draw_blade", room(mix(.8, (0, .9, filt(N(.34), 2600, 9000) * np.linspace(.2, 1, 16320) ** 1.5), (0, .35, fm(.36, 2300, 3700, .3, 1.01, .4, .5)), (.33, 1., metal(.45, 2750, 1, .16, 6))), .35, 8500, .22), .66)
save("morph_axe", room(drive(mix(1.0, (0, 1., click(.12, 1500, .016, .8)), (.10, .9, slide(.16, 400, 3200, .9)), (.25, 1.5, click(.3, 520, .06, 2.4, 92, 1.)), (.34, .7, slide(.12, 700, 4200, .8)), (.44, 1.2, click(.25, 880, .040, 1.6, 120)), (.47, .5, fm(.5, 140, 420, .12, 2, 2.5, .22)), (.50, .35, metal(.5, 1500, 1, .16))), 1.5), .4, 6000, .24), .93)
save("morph_sword", room(drive(mix(.9, (0, 1.2, click(.15, 900, .030, 1.4, 130)), (.08, .8, slide(.14, 500, 3600, .8)), (.21, 1.1, click(.2, 1500, .026, 1.)), (.27, .6, filt(N(.22), 2600, 9000) * np.linspace(1, .2, 10560)), (.30, .6, metal(.5, 2300, 1, .16, 6))), 1.4), .35, 7000, .22), .84)
save("phial", room(drive(mix(1.3, (0, 1.4, sweep(.8, 260, 38, .07) * env(38400, .002, .18)), (0, 1., filt(N(.6), 200, 3200) * env(28800, .001, .11)), (0, .6, fm(.8, 1900, 160, .08, 1.5, 6, .22)), (.02, .35, modes(1., [622, 933, 1245], [.3, .24, .16]))), 2.6), .8, 5200, .34), .94)
save("dash", room(whoosh(.34, 300, 3000, .8, .6) + .3 * mix(.34, (.04, 1, fm(.3, 900, 2400, .1, 1.5, 2, .1))), .3, 8000, .22), .66)
save("spirit", room(mix(1.2, (0, .7, whoosh(.5, 200, 1700, .6)), (.10, .5, modes(1., [440, 660, 880, 1320], [.35, .3, .24, .16])), (.10, .7, sweep(.5, 200, 60, .06) * env(24000, .002, .12)), (.1, .25, filt(N(.9), 2500, 8000) * env(43200, .05, .2))), .7, 7500, .3), .74)
save("jets", room(filt(N(.5), 180, 3600) * env(24000, .02, .16) + .5 * filt(N(.5), 3000, 9000) * env(24000, .01, .10), .3, 6000, .2), .70)
