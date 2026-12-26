"""How everything lit in the street lights the ground: one patch for each kind of thing, laid down wherever it stands.
The floor shader (relay_floor.gdshader) reads the result, a quarter of a metre to the pixel, as the square root of the light."""
import sys, json, math, ctypes, os, time
import numpy as np, cv2
from mason import WORK, GLOW
CELL, SPAN, Z0, DEEP, TOP = .25, 432., 336., 188., 1.2
GAIN = {'lamp': 6., 'stalls': 3., 'vending': 3.5, 'cart': 5., 'column': 4., 'seat': 1.}      # small lamps are drawn dimmer than they are
def load(name):
    raw = open(f'{WORK}/out/{name}.town', 'rb').read(); n = int(np.frombuffer(raw[:4], '<u4')[0]); head = json.loads(raw[4:4 + n]); at = 4 + n; tri, al, em = [], [], []
    for s in head['surfaces']:
        v, t = s['verts'], s['tris']; g = lambda d, k, c: np.frombuffer(raw, d, k * c, at).reshape(k, c); P = g('<f4', v, 3); at += v * 12 + v * 12 + v * 8; C = g('<f4', v, 4); at += v * 16 + v * 8; Y = g('u1', v, 4) / 255.; at += v * 4; I = g('<i4', t, 3)[:, ::-1]; at += t * 12
        if s['name'] == 'glass': continue
        c = np.power(np.clip(C[:, :3], 0, 1), 2.2); glow = Y[:, 2:3] * GLOW; k = 1.7 if s['name'] == 'art' else np.where(glow > 4.2, 8., 2.); tri.append(P[I].reshape(-1, 9)); al.append((np.where(glow > .04, .1, 1.) * c)[I].mean(1)); em.append((c * np.where(glow > .04, glow, 0) * k)[I].mean(1))
    return [np.ascontiguousarray(np.vstack(q), np.float32) for q in (tri, al, em)]
def patch(name, spp):
    tri, al, em = load(name); lo, hi = tri.reshape(-1, 3).min(0), tri.reshape(-1, 3).max(0); big = max(hi[0] - lo[0], hi[2] - lo[2], hi[1]); R = min(34., 5. + big * 1.5); c = ((lo[0] + hi[0]) / 2, (lo[2] + hi[2]) / 2); n = int(R / CELL); u = (np.arange(-n, n) + .5) * CELL; gx, gz = np.meshgrid(u + c[0], u + c[1]); m = gx.size
    q = np.ascontiguousarray(np.c_[gx.ravel(), np.full(m, .02), gz.ravel(), np.zeros(m), np.ones(m), np.zeros(m)], np.float32); out = np.zeros((m, 4), np.float32); env = np.zeros(6, np.float32); f = ctypes.c_void_p
    ctypes.CDLL(f'{WORK}/liblumen.so').lumen(tri.ctypes.data_as(f), al.ctypes.data_as(f), em.ctypes.data_as(f), len(tri), q.ctypes.data_as(f), m, spp, ctypes.c_float(4.), env.ctypes.data_as(f), out.ctypes.data_as(f))
    im = np.sqrt(np.maximum(out[:, :3], 0)).reshape(2 * n, 2 * n, 3).astype(np.float32); mid = cv2.medianBlur(im, 5); im = np.minimum(im, mid * 1.35 + .02); im = cv2.bilateralFilter(im, 9, .10, 2.0); im = im * im * GAIN.get(name, 1.); r = np.hypot(gx - c[0], gz - c[1]) / R; im *= np.clip((1 - r) / .25, 0, 1)[..., None]; dark = np.minimum(1., out[:, 3].reshape(2 * n, 2 * n)); return im.astype(np.float32), dark.astype(np.float32), c, n
def main(spots, out, spp=40):
    W, H = int(2 * SPAN / CELL), int(DEEP / CELL); M = np.zeros((H, W, 3), np.float32); A = np.ones((H, W), np.float32); made = {}
    for name, s, z, yaw, up in spots:
        if name in ('bollard', 'bins', 'box', 'post', 'aboard', 'planter', 'sleds', 'pylon') or up > 1.5 or abs(s) > SPAN + 40 or not Z0 - 40 < z < Z0 + DEEP + 40: continue
        if name not in made: t = time.time(); made[name] = patch(name, spp); print(name, '%.0f s' % (time.time() - t), 'peak', made[name][0].max().round(2), flush=True)
        im, dark, c, n = made[name]; a, b = math.cos(yaw), math.sin(yaw)           # x' = s + a x + b z, z' = z - b x + a z
        # patch pixel (i, j) is x = c0 + (i - n + .5) CELL, z = c1 + (j - n + .5) CELL
        x0, y0 = c[0] + (.5 - n) * CELL, c[1] + (.5 - n) * CELL; m = np.array([[a, b, (s + SPAN + a * x0 + b * y0) / CELL - .5], [-b, a, (z - Z0 - b * x0 + a * y0) / CELL - .5]]); M += cv2.warpAffine(im, m, (W, H), flags=cv2.INTER_LINEAR)
    M = cv2.GaussianBlur(np.clip(np.sqrt(M / TOP), 0, 1), (0, 0), 1.3); print('mean', M.mean(), 'over', (M > .99).mean()); cv2.imwrite(out, (M[:, :, ::-1] * 255 + .5).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 96])
if __name__ == '__main__': main(json.load(open(sys.argv[1])), sys.argv[2], int(os.environ.get('SPP', 40)))
