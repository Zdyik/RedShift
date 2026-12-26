"""White line icons of every weapon for the HUD, drawn from the raw models.
Run after weapons.py:  python icons.py <raw folder> <picture folder>"""
import sys, os, json
import numpy as np, cv2
RAW, OUT = sys.argv[1], sys.argv[2]
ORDER = ["pistol", "rifle", "smg", "shotgun", "marksman", "burst", "revolver", "lmg", "arc", "launcher", "rail", "beam", "tachi", "dagger", "eclipse", "hammer", "glaive"]
W, H, S = 384, 160, 4                 # cell size, oversampling
COLS = 3
def cell(name):
    head = json.load(open(os.path.join(RAW, name + ".json"))); blob = open(os.path.join(RAW, name + ".bin"), "rb").read()
    P, C, K = [], [], []
    for p in head["parts"]:
        if p["name"] in ("shell", "loader"): continue
        V = np.frombuffer(blob, np.float32, p["verts"] * 18, p["at"]).reshape(-1, 18)
        I = np.frombuffer(blob, np.uint32, p["tris"] * 3, p["at"] + p["verts"] * 72).reshape(-1, 3)
        P.append(V[I][:, :, :3]); C.append(V[I][:, 0, 6:9].mean(1)); K.append(np.round(V[I][:, 0, 13] * 32))
    P = np.concatenate(P); C = np.concatenate(C); K = np.concatenate(K)
    lo, hi = P.reshape(-1, 3).min(0), P.reshape(-1, 3).max(0)
    k = min((W - 12) / (hi[0] - lo[0]), (H - 12) / (hi[1] - lo[1])) * S
    ox, oy = W * S / 2 - (lo[0] + hi[0]) / 2 * k, H * S / 2 + (lo[1] + hi[1]) / 2 * k
    x, y, z = P[:, :, 0] * k + ox, oy - P[:, :, 1] * k, P[:, :, 2].mean(1)
    # Seen from the right, so the weapon points the way it is read.
    idx = np.zeros((H * S, W * S), np.float32); dep = np.zeros_like(idx); ink = np.zeros_like(idx)
    order = np.argsort(z); poly = np.round(np.stack([x, y], 2) * 16).astype(np.int32)
    zn = (z - z.min()) / (np.ptp(z) + 1e-6)
    for i in order:
        cv2.fillConvexPoly(dep, poly[i], float(.1 + zn[i]), cv2.LINE_8, 4)
        cv2.fillConvexPoly(ink, poly[i], float(.2 + C[i]), cv2.LINE_8, 4)
        cv2.fillConvexPoly(idx, poly[i], 1., cv2.LINE_8, 4)
    dep = cv2.GaussianBlur(dep, (0, 0), 1.6); tone = cv2.GaussianBlur(ink, (0, 0), 1.6)
    e = np.maximum(np.abs(cv2.Sobel(dep, cv2.CV_32F, 1, 0)), np.abs(cv2.Sobel(dep, cv2.CV_32F, 0, 1))) * 5.
    e = np.maximum(e, np.maximum(np.abs(cv2.Sobel(tone, cv2.CV_32F, 1, 0)), np.abs(cv2.Sobel(tone, cv2.CV_32F, 0, 1))) * 1.3)
    inner = cv2.erode(idx, np.ones((9, 9), np.uint8))
    a = idx * (1. - .78 * np.clip(e - .18, 0, 1) * inner) * (.80 + .20 * np.clip(tone, 0, 1))
    return cv2.resize(a, (W, H), interpolation=cv2.INTER_AREA)
rows = -(-len(ORDER) // COLS)
sheet = np.zeros((H * rows, W * COLS), np.float32)
for i, n in enumerate(ORDER): r, c = divmod(i, COLS); sheet[r * H:r * H + H, c * W:c * W + W] = cell(n)
a = (np.clip(sheet, 0, 1) * 255).astype(np.uint8)
out = os.path.join(OUT, "icons.png")
cv2.imwrite(out, np.dstack([np.full_like(a, 255)] * 3 + [a]))
print(out, a.shape)
