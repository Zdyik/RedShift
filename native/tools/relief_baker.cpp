// REDSHIFT relief baker.
//
// Sculpts twenty height fields and bakes them into the two atlases the surface shaders read:
//   relief_normal.png   RG  tangent-space normal, OpenGL convention (+Y toward the top of the picture)
//   relief_mask.png     R   height (1 = the face of the object, 0 = DEPTH below it)
//                       G   ambient occlusion traced over the height field
//                       B   roughness offset (.5 = none)
//                       A   convex edges, where paint wears through first
// Tiles sit in a grid five across and four down. The first eight are fittings: what is pressed into or cut
// out of one panel, one metre at nominal scale. Their middle column is constant along x, so the shader can
// stretch a panel sideways without stretching its fittings. Joints and fasteners are not in them: those have
// a real size that must not grow with the panel, so relief.gdshaderinc draws them. The rest repeat and carry
// the grain of a material, except BOLTS, which is a sheet of four fastener heads.
//
// Build and run:  g++ -O3 -march=native -pthread relief_baker.cpp -o relief_baker && ./relief_baker <out dir>
#include <algorithm>
#include <cmath>
#include <cstdint>
#include <cstdio>
#include <functional>
#include <random>
#include <string>
#include <thread>
#include <vector>
#define STB_IMAGE_WRITE_IMPLEMENTATION
#include "stb_image_write.h"

namespace {
constexpr int N = 1024;             // finished tile
constexpr int SS = 2;               // sculpted at twice that
constexpr int M = N * SS;
constexpr float DEPTH = .05f;       // metres of relief per metre of tile

struct V2 { float x, y; };
float clampf(float v, float a, float b) { return v < a ? a : (v > b ? b : v); }
float mixf(float a, float b, float t) { return a + (b - a) * t; }
float smooth(float a, float b, float v) { float t = clampf((v - a) / (b - a), 0.f, 1.f); return t * t * (3.f - 2.f * t); }
float len(float x, float y) { return std::sqrt(x * x + y * y); }

// Signed distances in metres, negative inside.
float box(V2 p, V2 c, V2 h, float r) {
	float x = std::fabs(p.x - c.x) - h.x + r, y = std::fabs(p.y - c.y) - h.y + r;
	return len(std::max(x, 0.f), std::max(y, 0.f)) + std::min(std::max(x, y), 0.f) - r;
}
float disc(V2 p, V2 c, float r) { return len(p.x - c.x, p.y - c.y) - r; }
float capsule(V2 p, V2 a, V2 b, float r) {
	float dx = b.x - a.x, dy = b.y - a.y;
	float t = clampf(((p.x - a.x) * dx + (p.y - a.y) * dy) / std::max(1e-9f, dx * dx + dy * dy), 0.f, 1.f);
	return len(p.x - a.x - dx * t, p.y - a.y - dy * t) - r;
}
float hex(V2 p, V2 c, float r, float turn) {
	float s = std::sin(turn), k = std::cos(turn);
	float x = std::fabs((p.x - c.x) * k + (p.y - c.y) * s), y = std::fabs((p.y - c.y) * k - (p.x - c.x) * s);
	return std::max(x * .8660254f + y * .5f, y) - r;
}

using Field = std::vector<float>;

template <class F> void rows(int n, F f) {
	int cores = std::max(1u, std::thread::hardware_concurrency());
	std::vector<std::thread> pool;
	for (int c = 0; c < cores; c++) pool.emplace_back([=]() { for (int y = c; y < n; y += cores) f(y); });
	for (auto &t : pool) t.join();
}

struct Tile {
	Field h;                        // metres, 0 = the face
	Field gloss;                    // roughness offset
	bool repeats = false;
	bool proud = false;             // a repeating tile whose high points polish first
	float ao_reach = .05f;          // metres
	Tile() : h(size_t(M) * M, 0.f), gloss(size_t(M) * M, 0.f) {}
	void each(const std::function<void(V2, float &, float &)> &f) {
		rows(M, [&](int y) {
			for (int x = 0; x < M; x++) {
				size_t i = size_t(y) * M + x;
				f({(x + .5f) / M, (y + .5f) / M}, h[i], gloss[i]);
			}
		});
	}
};

// 1 inside, 0 outside, with a rolled edge of the given width centred on the outline.
float inside(float d, float edge) { return smooth(edge * .5f, -edge * .5f, d); }
// A machined chamfer: straight flank, tight radii top and bottom.
float chamfer(float d, float edge) {
	float t = clampf(.5f - d / edge, 0.f, 1.f);
	float r = .18f;
	if (t < r) return t * t / (2.f * r) / (1.f - r);
	if (t > 1.f - r) return 1.f - (1.f - t) * (1.f - t) / (2.f * r) / (1.f - r);
	return (t - r * .5f) / (1.f - r);
}

// ------------------------------------------------------------------ periodic noise
Field white(uint32_t seed) {
	Field f(size_t(M) * M);
	std::mt19937 g(seed);
	std::normal_distribution<float> d(0.f, 1.f);
	for (auto &v : f) v = d(g);
	return f;
}
void blur_axis(Field &f, float sigma, bool horizontal) {
	if (sigma < .3f) return;
	// Three box passes, wrapped. Fractional widths keep small sigmas honest.
	float w = std::sqrt(12.f * sigma * sigma / 3.f + 1.f);
	int half = int((w - 1.f) * .5f);
	float edge = (w - 1.f) * .5f - half;
	for (int pass = 0; pass < 3; pass++) {
		rows(M, [&](int line) {
			std::vector<float> a(M), b(M);
			for (int i = 0; i < M; i++) a[i] = horizontal ? f[size_t(line) * M + i] : f[size_t(i) * M + line];
			double sum = 0.;
			for (int k = -half; k <= half; k++) sum += a[(k + M) % M];
			for (int i = 0; i < M; i++) {
				float ends = a[(i - half - 1 + 2 * M) % M] + a[(i + half + 1) % M];
				b[i] = float((sum + edge * ends) / w);
				sum += a[(i + half + 1) % M] - a[(i - half + M) % M];
			}
			for (int i = 0; i < M; i++) (horizontal ? f[size_t(line) * M + i] : f[size_t(i) * M + line]) = b[i];
		});
	}
}
void normalise(Field &f) {
	double m = 0., v = 0.;
	for (float x : f) m += x;
	m /= f.size();
	for (float x : f) v += (x - m) * (x - m);
	float k = 1.f / float(std::sqrt(v / f.size()) + 1e-12);
	for (float &x : f) x = (x - float(m)) * k;
}
// Zero mean, unit deviation. Sigmas in finished pixels.
Field noise(uint32_t seed, float sx, float sy) {
	Field f = white(seed);
	blur_axis(f, sx * SS, true);
	blur_axis(f, sy * SS, false);
	normalise(f);
	return f;
}
Field band(uint32_t seed, float lo, float hi) {
	Field a = white(seed), b = a;
	blur_axis(a, lo * SS, true); blur_axis(a, lo * SS, false);
	blur_axis(b, hi * SS, true); blur_axis(b, hi * SS, false);
	for (size_t i = 0; i < a.size(); i++) a[i] -= b[i];
	normalise(a);
	return a;
}
// Distance to the nearest and second nearest of 'count' jittered points on a wrapped square.
struct Cells { std::vector<V2> p; int n; };
Cells cells(uint32_t seed, int n, float jitter) {
	Cells c; c.n = n;
	std::mt19937 g(seed);
	std::uniform_real_distribution<float> u(0.f, 1.f);
	for (int y = 0; y < n; y++) for (int x = 0; x < n; x++)
		c.p.push_back({(x + .5f + (u(g) - .5f) * jitter) / n, (y + .5f + (u(g) - .5f) * jitter) / n});
	return c;
}
void nearest(const Cells &c, V2 p, float &d1, float &d2, int &id) {
	d1 = d2 = 9.f; id = 0;
	int cx = int(p.x * c.n), cy = int(p.y * c.n);
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) {
		int gx = (cx + i + 2 * c.n) % c.n, gy = (cy + j + 2 * c.n) % c.n;
		V2 q = c.p[size_t(gy) * c.n + gx];
		float dx = std::fabs(q.x - p.x), dy = std::fabs(q.y - p.y);
		dx = std::min(dx, 1.f - dx); dy = std::min(dy, 1.f - dy);
		float d = len(dx, dy);
		if (d < d1) { d2 = d1; d1 = d; id = gy * c.n + gx; } else if (d < d2) d2 = d;
	}
}

// ------------------------------------------------------------------ hardware
// Countersunk cap screw, for the ones that belong to a fitting. 'turn' in turns.
void screw(Tile &t, V2 c, float r, float turn) {
	r *= .72f;
	t.each([=](V2 p, float &h, float &g) {
		float d = disc(p, c, r);
		if (d > r) return;
		float base = h;
		float well = chamfer(d - r * .22f, r * .30f);             // clearance ring
		float head = chamfer(d + r * .16f, r * .26f);             // the head stands in it, just under the face
		float dish = 1.f - clampf((d + r) / r, 0.f, 1.f);
		h = base - .0052f * well + (.0040f + .0006f * dish) * head;
		h -= .0048f * chamfer(hex(p, c, r * .40f, turn * 6.2832f), r * .14f);
		g -= .16f * head;
	});
}
void press(Tile &t, const std::function<float(V2)> &sd, float by, float edge) {
	t.each([=](V2 p, float &h, float &) { h += by * inside(sd(p), edge); });
}
void cut(Tile &t, const std::function<float(V2)> &sd, float by, float edge) {
	t.each([=](V2 p, float &h, float &) { h -= by * chamfer(sd(p), edge); });
}
// Sheet metal is never quite flat. Fades out before the seams so neighbours agree.
void oilcan(Tile &t, uint32_t seed, float amount) {
	Field f = noise(seed, 120.f, 90.f);
	rows(M, [&](int y) {
		for (int x = 0; x < M; x++) {
			float u = (x + .5f) / M, v = (y + .5f) / M;
			float e = std::min(std::min(u, 1.f - u), std::min(v, 1.f - v));
			// constant along x through the middle column
			float k = smooth(.03f, .16f, e) * smooth(.02f, .20f, std::fabs(u - .5f));
			t.h[size_t(y) * M + x] += f[size_t(y) * M + x] * amount * k;
		}
	});
}
void settle(Tile &t) {                 // highest point becomes the face
	float top = -1e9f;
	for (float v : t.h) top = std::max(top, v);
	for (float &v : t.h) v -= top;
}
// ------------------------------------------------------------------ fittings
Tile plate() {
	// A flat sheet, and like every flat sheet not quite flat.
	Tile t;
	oilcan(t, 11, .00085f);
	settle(t);
	return t;
}
Tile recess() {
	Tile t;
	cut(t, [](V2 p) { return box(p, {.5f, .5f}, {.385f, .385f}, .045f); }, .0125f, .026f);
	press(t, [](V2 p) { return box(p, {.5f, .5f}, {.318f, .318f}, .030f); }, .0052f, .013f);
	oilcan(t, 12, .0006f);
	settle(t);
	return t;
}
Tile louvre() {
	Tile t;
	auto well = [](V2 p) { return box(p, {.5f, .5f}, {.375f, .372f}, .030f); };
	press(t, [](V2 p) { return box(p, {.5f, .5f}, {.410f, .407f}, .044f); }, .0040f, .010f);
	t.each([=](V2 p, float &h, float &g) {
		float in = chamfer(well(p), .012f);
		if (in <= 0.f) return;
		const float rows_ = 9.f;
		float y = (p.y - .128f) / .744f * rows_;
		float f = y - std::floor(y);
		// Each blade climbs outward and folds back over the slot below it.
		float blade = f < .72f ? mixf(-.0215f, -.0030f, std::pow(f / .72f, 1.25f)) : mixf(-.0030f, -.0330f, smooth(.72f, .84f, f));
		if (f > .84f) blade = mixf(-.0330f, -.0215f, smooth(.86f, 1.f, f));
		float end = smooth(0.f, .016f, std::min(p.x - .137f, .863f - p.x));
		h = mixf(h, mixf(-.012f, blade, end), in);
		g += .10f * in * smooth(-.014f, -.030f, h);
	});
	settle(t);
	return t;
}
Tile hatch() {
	Tile t;
	auto lid = [](V2 p) { return box(p, {.5f, .5f}, {.372f, .372f}, .070f); };
	press(t, [](V2 p) { return box(p, {.5f, .5f}, {.420f, .420f}, .105f); }, .0052f, .016f);      // coaming
	cut(t, [=](V2 p) { return std::fabs(lid(p)) - .0055f; }, .0190f, .0065f);                      // gap round the lid
	press(t, [](V2 p) { return box(p, {.5f, .5f}, {.300f, .300f}, .046f); }, -.0052f, .022f);     // pressed pan
	press(t, [](V2 p) { return box(p, {.5f, .5f}, {.236f, .236f}, .034f); }, .0046f, .024f);
	for (float y : {.285f, .715f}) {                                                              // hinges
		cut(t, [=](V2 p) { return box(p, {.127f, y}, {.026f, .062f}, .008f); }, .010f, .006f);
		t.each([=](V2 p, float &h, float &g) {
			float d = box(p, {.127f, y}, {.021f, .055f}, .004f);
			if (d > .004f) return;
			float barrel = std::sqrt(std::max(0.f, 1.f - std::pow((p.x - .127f) / .021f, 2.f)));
			float split = smooth(.0022f, .0034f, std::fabs(std::fabs(p.y - y) - .019f));
			h = std::max(h, mixf(h, -.0095f + .0165f * barrel * split, inside(d, .004f)));
			g -= .10f * inside(d, .004f);
		});
	}
	cut(t, [](V2 p) { return box(p, {.815f, .5f}, {.034f, .082f}, .018f); }, .0150f, .012f);        // latch pocket
	t.each([](V2 p, float &h, float &g) {
		float d = box(p, {.815f, .492f}, {.018f, .052f}, .012f);
		float k = chamfer(d, .006f);
		h = std::max(h, mixf(h, -.0022f - .010f * smooth(.52f, .545f, p.y), k));
		g -= .15f * k;
	});
	settle(t);
	return t;
}
Tile ribs() {
	Tile t;
	for (int i = 0; i < 6; i++) {
		float y = .155f + i * .138f;
		t.each([=](V2 p, float &h, float &) {
			float d = capsule(p, {.135f, y}, {.865f, y}, 0.f);
			float w = .044f;
			if (d < w) h += .0150f * .5f * (1.f + std::cos(3.14159265f * d / w));
		});
	}
	oilcan(t, 15, .0004f);
	settle(t);
	return t;
}
Tile grille() {
	Tile t;
	press(t, [](V2 p) { return box(p, {.5f, .5f}, {.405f, .405f}, .030f); }, .0045f, .010f);
	cut(t, [](V2 p) { return box(p, {.5f, .5f}, {.372f, .372f}, .020f); }, .0060f, .009f);
	t.each([](V2 p, float &h, float &g) {
		float best = 1.f;
		for (int i = 0; i < 12; i++) {
			float y = .166f + i * .0607f;
			best = std::min(best, capsule(p, {.172f, y}, {.428f, y}, .0165f));
			best = std::min(best, capsule(p, {.572f, y}, {.828f, y}, .0165f));
		}
		float k = chamfer(best, .008f);
		h -= .032f * k;
		g += .16f * k;
	});
	settle(t);
	return t;
}
Tile conduit() {
	Tile t;
	cut(t, [](V2 p) { return box(p, {.5f, .5f}, {.62f, .335f}, .0f); }, .0200f, .022f);             // tray runs right through
	const float at[4] = {.262f, .418f, .583f, .735f};
	const float r[4] = {.056f, .072f, .050f, .066f};
	for (int i = 0; i < 4; i++) t.each([=](V2 p, float &h, float &g) {
		float d = (p.y - at[i]) / r[i];
		if (std::fabs(d) >= 1.f) return;
		float pipe = -.0200f + .0225f * std::sqrt(1.f - d * d);
		if (i % 2 == 0) pipe -= .0011f * smooth(.55f, .95f, std::fabs(std::fmod(p.x * 26.f, 1.f) - .5f) * 2.f) * std::sqrt(1.f - d * d) * smooth(.06f, .14f, std::fabs(p.x - .5f));
		h = std::max(h, pipe);
		g -= .06f;
	});
	for (float x : {.205f, .795f}) {                                                                // saddles
		t.each([=](V2 p, float &h, float &) {
			float k = chamfer(std::fabs(p.x - x) - .024f, .006f) * chamfer(std::fabs(p.y - .5f) - .372f, .010f);
			float ride = -.0050f;
			for (int i = 0; i < 4; i++) {
				float d = (p.y - at[i]) / (r[i] + .010f);
				if (std::fabs(d) < 1.f) ride = std::max(ride, -.0170f + .0235f * std::sqrt(1.f - d * d));
			}
			h = mixf(h, std::max(h, ride), k);
		});
		screw(t, {x, .340f}, .0120f, x);
		screw(t, {x, .660f}, .0120f, x + .3f);
	}
	settle(t);
	return t;
}
Tile armour() {
	Tile t;
	// Three overlapping strakes with raked ends, a service strip between the lower two.
	auto strake = [&](float y0, float y1, float a, float rake, float lift) {
		t.each([=](V2 p, float &h, float &) {
			float m = (p.y - (y0 + y1) * .5f) * rake;
			float dx = std::fabs(p.x - .5f) - (.5f - a) - (p.x < .5f ? m : -m);
			float dy = std::fabs(p.y - (y0 + y1) * .5f) - (y1 - y0) * .5f;
			h += lift * chamfer(std::max(dx, dy), .013f);
		});
	};
	strake(.075f, .400f, .150f, .44f, .0095f);
	strake(.120f, .270f, .235f, .44f, .0060f);
	strake(.555f, .925f, .155f, -.44f, .0085f);
	strake(.650f, .830f, .250f, -.44f, -.0080f);
	t.each([](V2 p, float &h, float &g) {                                                           // the strip
		float d = box(p, {.5f, .478f}, {.405f, .030f}, .006f);
		h -= .0120f * chamfer(d, .008f);
		float f = std::fmod(p.x * 34.f, 1.f);
		float key = smooth(.14f, .22f, f) * smooth(.92f, .84f, f) * smooth(.05f, .11f, std::fabs(p.x - .5f));
		key *= chamfer(box(p, {.5f, .478f}, {.390f, .019f}, .003f), .005f);
		h += .0070f * key;
		g -= .08f * key;
	});
	settle(t);
	return t;
}

// ------------------------------------------------------------------ materials (these repeat)
void add(Tile &t, const Field &f, float k) { for (size_t i = 0; i < f.size(); i++) t.h[i] += f[i] * k; }
void rough(Tile &t, const Field &f, float k) { for (size_t i = 0; i < f.size(); i++) t.gloss[i] += f[i] * k; }

Tile brushed() {
	Tile t; t.repeats = true; t.ao_reach = .01f;
	Field a = noise(21, 90.f, .55f), b = noise(22, 30.f, .9f), c = noise(23, 200.f, 2.4f);
	add(t, a, .000075f); add(t, b, .000055f); add(t, c, .000085f);
	rough(t, a, .035f); rough(t, c, .045f);
	return t;
}
Tile blasted() {
	Tile t; t.repeats = true; t.ao_reach = .012f;
	Field a = band(31, .8f, 2.2f), b = band(32, 2.4f, 7.f), c = band(33, 18.f, 60.f);
	add(t, a, .00011f); add(t, b, .00034f); add(t, c, .00060f);
	Cells pits = cells(34, 46, 1.f);
	t.each([&](V2 p, float &h, float &g) {
		float d1, d2; int id; nearest(pits, p, d1, d2, id);
		float r = .0012f + .0044f * float((id * 7919) % 97) / 97.f;
		if ((id * 31) % 5 > 1) return;
		float k = smooth(r, r * .35f, d1);
		h -= .0016f * k; g += .10f * k;
	});
	rough(t, b, .05f); rough(t, c, .05f);
	return t;
}
Tile peel() {
	Tile t; t.repeats = true; t.ao_reach = .01f;
	Field a = band(41, 2.6f, 6.5f), b = band(42, 24.f, 90.f), c = band(43, .7f, 1.6f);
	add(t, a, .000165f); add(t, b, .00055f); add(t, c, .000016f);
	rough(t, b, .055f); rough(t, a, .015f);
	return t;
}
Tile grain() {
	Tile t; t.repeats = true; t.ao_reach = .008f;
	Cells c = cells(51, 150, .92f);
	Field low = band(52, 14.f, 50.f), hi = band(53, .7f, 1.8f);
	t.each([&](V2 p, float &h, float &g) {
		float d1, d2; int id; nearest(c, p, d1, d2, id);
		float edge = (d2 - d1) * 150.f;
		float pebble = smooth(0.f, .62f, edge);
		h += .00135f * pebble * (.75f + .25f * float((id * 7907) % 89) / 89.f);
		g += .10f * (1.f - pebble);
	});
	add(t, low, .00045f); add(t, hi, .00005f);
	rough(t, low, .05f);
	return t;
}
Tile weave() {
	Tile t; t.repeats = true; t.ao_reach = .010f;
	const float yarns = 104.f;
	Field fibre = noise(61, 9.f, .8f), cross = noise(62, .8f, 9.f), slub = noise(63, 46.f, 5.f), slub2 = noise(64, 5.f, 46.f);
	rows(M, [&](int y) {
		for (int x = 0; x < M; x++) {
			size_t i = size_t(y) * M + x;
			float u = (x + .5f) / M * yarns, v = (y + .5f) / M * yarns;
			int a = int(u), b = int(v);
			float fu = u - a - .5f, fv = v - b - .5f;
			float warp = std::sqrt(std::max(0.f, 1.f - 4.1f * fu * fu)) * (1.f + .13f * slub2[i]);
			float weft = std::sqrt(std::max(0.f, 1.f - 4.1f * fv * fv)) * (1.f + .13f * slub[i]);
			bool over = ((a + b) & 1) != 0;
			// Every yarn arches over one neighbour and dives under the next.
			float hw = warp * (.5f + .5f * (over ? 1.f : -1.f) * std::cos(3.14159265f * fv));
			float hf = weft * (.5f + .5f * (over ? -1.f : 1.f) * std::cos(3.14159265f * fu));
			bool top = hw > hf;
			t.h[i] = .0031f * std::max(hw, hf) + .00020f * (top ? cross[i] : fibre[i]);
			t.gloss[i] = .05f * (top ? cross[i] : fibre[i]) + .08f * (1.f - std::max(hw, hf));
		}
	});
	return t;
}
Tile tread() {
	Tile t; t.repeats = t.proud = true; t.ao_reach = .02f;
	const int n = 14;
	Field worn = band(71, 1.2f, 4.f), low = band(72, 40.f, 120.f);
	t.each([&](V2 p, float &h, float &g) {
		float best = 1.f;
		for (int s = 0; s < 2; s++) {
			// Two families of lozenges at right angles, each in the gaps of the other.
			float u = p.x * n + (s ? .5f : 0.f), v = p.y * n + (s ? .5f : 0.f);
			for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
				float cx = std::floor(u) + i + .5f, cy = std::floor(v) + j + .5f;
				float dx = (u - cx) / n, dy = (v - cy) / n;
				float q = .70710678f;
				float a = (dx + dy) * q, b = (dx - dy) * q;
				if (s) std::swap(a, b);
				float L = .0265f, W = .0066f;
				float k = clampf(std::fabs(a) / L, 0.f, 1.f);
				best = std::min(best, std::fabs(a) < L ? std::fabs(b) - W * std::sqrt(1.f - k * k) * 1.1f : .01f + std::fabs(a) - L);
			}
		}
		float k = smooth(.0030f, -.0042f, best);
		h += .0068f * k;
		g -= .13f * k;
	});
	add(t, worn, .00013f); add(t, low, .0008f);
	rough(t, low, .06f); rough(t, worn, .03f);
	return t;
}
Tile worn() {
	Tile t; t.repeats = true; t.ao_reach = .012f;
	Field a = band(81, 2.8f, 7.f), low = band(82, 34.f, 110.f), chips = band(83, 5.f, 15.f), edge = band(84, 1.2f, 3.f);
	add(t, a, .00011f); add(t, low, .0010f);
	std::mt19937 g(85);
	std::uniform_real_distribution<float> u(0.f, 1.f);
	struct Cut { V2 a, b; float r, d; };
	std::vector<Cut> cuts;
	for (int i = 0; i < 210; i++) {
		float ang = (u(g) < .6f ? (u(g) - .5f) * .7f : u(g) * 3.14159f), l = .02f + .26f * std::pow(u(g), 3.f);
		V2 c{u(g), u(g)};
		cuts.push_back({{c.x - std::cos(ang) * l, c.y - std::sin(ang) * l}, {c.x + std::cos(ang) * l, c.y + std::sin(ang) * l}, .0006f + .0011f * u(g) * u(g), .00035f + .0010f * u(g)});
	}
	Field scar(size_t(M) * M, 0.f);
	for (auto &c : cuts) {
		int x0 = int(std::floor((std::min(c.a.x, c.b.x) - .01f) * M)), x1 = int(std::ceil((std::max(c.a.x, c.b.x) + .01f) * M));
		int y0 = int(std::floor((std::min(c.a.y, c.b.y) - .01f) * M)), y1 = int(std::ceil((std::max(c.a.y, c.b.y) + .01f) * M));
		for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++) {
			V2 p{(x + .5f) / M, (y + .5f) / M};
			float d = capsule(p, c.a, c.b, 0.f);
			if (d > c.r * 2.6f) continue;
			float along = clampf(((p.x - c.a.x) * (c.b.x - c.a.x) + (p.y - c.a.y) * (c.b.y - c.a.y)) / (std::pow(c.b.x - c.a.x, 2.f) + std::pow(c.b.y - c.a.y, 2.f)), 0.f, 1.f);
			float fade = std::sin(3.14159f * along);
			float &s = scar[size_t((y + M) % M) * M + (x + M) % M];
			// a groove with the metal it pushed up on either side
			s = std::min(s, -c.d * fade * smooth(c.r, 0.f, d)) + .22f * c.d * fade * smooth(c.r * .9f, c.r * 1.3f, d) * smooth(c.r * 2.5f, c.r * 1.5f, d);
		}
	}
	t.each([&](V2 p, float &h, float &gl) {
		size_t i = size_t(p.y * M) * M + size_t(p.x * M);
		float chip = smooth(2.02f, 2.20f, chips[i] + .38f * low[i] + .20f * edge[i]);
		h += scar[i] - .00085f * chip;
		gl += clampf(-scar[i] * 260.f, 0.f, .18f) * -1.f - .10f * chip + .055f * low[i] + .02f * a[i];
	});
	return t;
}
Tile wood() {
	// Planed and oiled boards. The grain runs along x; the figure is in the roughness channel, where the
	// shaders also read it as tone.
	Tile t; t.repeats = true; t.ao_reach = .008f;
	Field warp = noise(91, 170.f, 26.f), warp2 = noise(92, 60.f, 10.f), fibre = noise(93, 60.f, .75f), fine = noise(94, 14.f, .6f), low = noise(95, 220.f, 60.f);
	Field pores(size_t(M) * M, 0.f);
	std::mt19937 g(96);
	std::uniform_real_distribution<float> u(0.f, 1.f);
	for (int i = 0; i < 5200; i++) {
		float x0 = u(g), y0 = u(g), l = .004f + .016f * u(g) * u(g), r = .00035f + .00035f * u(g), slant = (u(g) - .5f) * .03f;
		int nx = int(l * M), ny = int(std::ceil(r * 2.5f * M));
		for (int j = -ny; j <= ny; j++) for (int k = -nx; k <= nx; k++) {
			float ax = float(k) / nx, d = std::fabs(float(j) / M - slant * k / M) / r;
			float v = (1.f - ax * ax) * smooth(1.6f, .4f, d);
			float &q = pores[size_t((int(y0 * M) + j + M) % M) * M + (int(x0 * M) + k + 2 * M) % M];
			q = std::max(q, v);
		}
	}
	rows(M, [&](int y) {
		for (int x = 0; x < M; x++) {
			size_t i = size_t(y) * M + x;
			float v = (y + .5f) / M;
			float ring = v * 11.f + .85f * warp[i] + .16f * warp2[i];
			float f = ring - std::floor(ring);
			float late = smooth(.35f, .93f, f) * smooth(1.f, .95f, f);        // dense dark wood at the end of each year
			t.h[i] = .00042f * late + .00013f * fibre[i] + .00004f * fine[i] - .00075f * pores[i] * (1.f - .6f * late) + .0003f * low[i];
			t.gloss[i] = .20f * (late - .32f) + .035f * fibre[i] + .10f * pores[i] + .05f * low[i];
		}
	});
	return t;
}

// ------------------------------------------------------------------ fastener heads
// Two by two: hex socket countersunk, pan head with a six-lobed drive, solid rivet, slotted quarter-turn.
// A head fills two thirds of its cell. The sheet they sit in is the rest.
Tile bolts() {
	Tile t; t.repeats = true; t.ao_reach = .03f;
	t.each([](V2 p, float &h, float &g) {
		int kind = (p.x > .5f) + 2 * (p.y > .5f);
		float x = (std::fmod(p.x, .5f) * 2.f - .5f) * 3.f, y = (std::fmod(p.y, .5f) * 2.f - .5f) * 3.f;      // head has radius 1
		float d = len(x, y), a = std::atan2(y, x);
		const float U = .5f / 3.f;                       // tile metres per head radius
		float v = 0.f;                                   // height in head radii
		if (kind == 0) {
			v -= .16f * chamfer(d - 1.08f, .14f);
			v += .13f * chamfer(d - .98f, .10f);
			float hx = std::max(std::fabs(x) * .8660254f + std::fabs(y) * .5f, std::fabs(y)) - .46f;
			v -= .42f * chamfer(hx, .07f);
		} else if (kind == 1) {
			float dome = d < 1.f ? .30f * std::sqrt(std::max(0.f, 1.f - .82f * d * d)) : 0.f;
			v += dome * smooth(1.03f, .97f, d);
			float lobes = .43f + .085f * std::cos(a * 6.f);
			v -= .26f * chamfer(d - lobes, .07f);
		} else if (kind == 2) {
			v += .34f * std::sqrt(std::max(0.f, 1.f - d * d));
			v += .02f * smooth(1.2f, 1.0f, d);
		} else {
			v -= .10f * chamfer(std::fabs(d - 1.06f) - .05f, .05f);
			v += .03f * smooth(1.f, .8f, d);
			float slot = std::max(std::fabs(y) - .10f, std::fabs(x) - .66f);
			v -= .22f * chamfer(slot, .07f);
			v -= .05f * chamfer(std::fabs(len(x - .82f, y)) - .07f, .04f);
		}
		h = v * U;
		g = d < 1.f ? -.14f : 0.f;
	});
	return t;
}
// ------------------------------------------------------------------ what hands and cloths leave behind
// Nothing here has any relief. AO holds the smears, the edge channel dust specks, roughness the grease.
Tile smears() {
	Tile t; t.repeats = true; t.ao_reach = 0.f;
	Field low = band(171, 30.f, 110.f), mid = band(172, 8.f, 30.f), dry = band(173, .9f, 2.4f);
	std::mt19937 g(174);
	std::uniform_real_distribution<float> u(0.f, 1.f);
	Field grease(size_t(M) * M, 0.f);
	auto dab = [&](float cx, float cy, float ang, float rx, float ry, float pitch, float amount) {
		float c = std::cos(ang), s_ = std::sin(ang);
		int reach = int(std::max(rx, ry) * 1.2f * M);
		int ix = int(cx * M), iy = int(cy * M);
		for (int j = -reach; j <= reach; j++) for (int i = -reach; i <= reach; i++) {
			float x = float(i) / M, y = float(j) / M;
			float a = (x * c + y * s_) / rx, b = (y * c - x * s_) / ry;
			float d = a * a + b * b;
			if (d > 1.f) continue;
			// loops of a print: concentric arches, broken up
			float arch = std::sqrt((x * c + y * s_ + rx * .55f) * (x * c + y * s_ + rx * .55f) + 1.7f * (y * c - x * s_) * (y * c - x * s_));
			float ridge = pitch > 0.f ? .5f + .5f * std::sin(arch / pitch * 6.2832f) : 1.f;
			size_t k = size_t((iy + j + 2 * M) % M) * M + (ix + i + 2 * M) % M;
			float v = amount * smooth(1.f, .55f, d) * mixf(1.f, ridge, pitch > 0.f ? .85f : 0.f) * smooth(-1.3f, .4f, mid[k] + .5f * dry[k]);
			grease[k] = std::max(grease[k], v);
		}
	};
	for (int hand = 0; hand < 15; hand++) {
		float cx = u(g), cy = u(g), ang = (u(g) - .5f) * 1.4f - 1.5708f, k = .55f + .45f * u(g);
		for (int f = 0; f < 4; f++) {                        // four fingertips side by side, about 17 mm apart
			if (u(g) < .22f) continue;
			float off = (f - 1.5f) * .0185f, lift = -.008f * (f - 1.5f) * (f - 1.5f) * .6f;
			dab(cx + std::cos(ang + 1.5708f) * off + std::cos(ang) * lift, cy + std::sin(ang + 1.5708f) * off + std::sin(ang) * lift, ang + (f - 1.5f) * .09f, .0115f, .0078f, .00105f, k);
		}
		if (u(g) < .4f) dab(cx - std::cos(ang) * .052f, cy - std::sin(ang) * .052f, ang, .034f, .030f, 0.f, k * .45f);
	}
	// wide arcs of a cloth
	struct Wipe { float cx, cy, r, w, a; std::vector<float> line; };
	std::vector<Wipe> wipes;
	for (int i = 0; i < 7; i++) {
		Wipe w{u(g), u(g), .18f + .26f * u(g), .045f + .05f * u(g), .35f + .65f * u(g), std::vector<float>(420)};
		float v = .5f;
		for (float &l : w.line) { v = mixf(v, u(g), .45f); l = clampf((v - .5f) * 2.1f + .5f, 0.f, 1.f); }       // the weave of the cloth, never the same twice
		wipes.push_back(w);
	}
	rows(M, [&](int y) {
		for (int x = 0; x < M; x++) {
			size_t i = size_t(y) * M + x;
			float px = (x + .5f) / M, py = (y + .5f) / M, wipe = 0.f;
			for (auto &w : wipes) {
				float dx = std::fabs(px - w.cx), dy = std::fabs(py - w.cy);
				dx = std::min(dx, 1.f - dx); dy = std::min(dy, 1.f - dy);
				float d = (len(dx, dy) - w.r) / w.w;
				if (std::fabs(d) > 1.f) continue;
				float lines = w.line[size_t((d * .5f + .5f) * 419.f)];
				wipe = std::max(wipe, w.a * (1.f - d * d) * lines);
			}
			float film = clampf(.30f * smooth(-.6f, 1.8f, low[i] + .4f * mid[i]) + .34f * wipe, 0.f, 1.f);
			t.h[i] = -clampf(std::max(grease[i], film * .55f), 0.f, 1.f);             // moved to AO below
			t.gloss[i] = .30f * grease[i] + .16f * film - .04f;
		}
	});
	return t;
}
Tile rubber() {
	// Moulded rubber: fine texture from the tool, a little bloom, small nicks.
	Tile t; t.repeats = true; t.ao_reach = .008f;
	Field a = band(181, .8f, 2.4f), low = band(182, 26.f, 90.f), b = band(183, 3.f, 9.f);
	add(t, a, .00016f); add(t, b, .00016f); add(t, low, .0004f);
	std::mt19937 g(184);
	std::uniform_real_distribution<float> u(0.f, 1.f);
	std::vector<std::pair<V2, V2>> nick;
	for (int i = 0; i < 60; i++) { V2 c{.04f + .92f * u(g), .04f + .92f * u(g)}; float q = u(g) * 6.28f, l = .004f + .02f * u(g) * u(g); nick.push_back({{c.x - std::cos(q) * l, c.y - std::sin(q) * l}, {c.x + std::cos(q) * l, c.y + std::sin(q) * l}}); }
	t.each([&](V2 p, float &h, float &gl) {
		for (auto &n : nick) { float d = capsule(p, n.first, n.second, 0.f); if (d < .0024f) { h -= .0008f * smooth(.0024f, 0.f, d); gl += .05f; } }
	});
	rough(t, low, .07f); rough(t, b, .02f);
	return t;
}
Tile felt() {
	// Needle-punched acoustic felt: fibres lying every way, thicker and thinner patches.
	Tile t; t.repeats = true; t.ao_reach = .012f;
	std::mt19937 g(191);
	std::uniform_real_distribution<float> u(0.f, 1.f);
	Field f(size_t(M) * M, 0.f);
	for (int i = 0; i < 26000; i++) {
		float x = u(g), y = u(g), q = u(g) * 6.2832f, bend = (u(g) - .5f) * 9.f, up = .25f + .75f * u(g);
		int steps = int((.010f + .022f * u(g)) * M);
		for (int k = 0; k < steps; k++) {
			float along = float(k) / steps, v = up * std::sin(3.14159f * along);
			for (int w = -1; w <= 1; w++) {
				int ix = int(x * M) + int(std::lround(-std::sin(q) * w)), iy = int(y * M) + int(std::lround(std::cos(q) * w));
				float &s_ = f[size_t((iy + 4 * M) % M) * M + (ix + 4 * M) % M];
				s_ = std::max(s_, v * (w ? .72f : 1.f));
			}
			x += std::cos(q) / M; y += std::sin(q) / M; q += bend / M;
			x -= std::floor(x); y -= std::floor(y);
		}
	}
	Field low = band(192, 10.f, 40.f);
	add(t, f, .0019f); add(t, low, .00035f);
	rough(t, low, .04f);
	return t;
}

// ------------------------------------------------------------------ baking
struct Baked { std::vector<uint8_t> normal, mask; float slope; float lo; };

Baked bake(Tile &t) {
	Baked out;
	out.normal.resize(size_t(N) * N * 3);
	out.mask.resize(size_t(N) * N * 4);
	if (t.repeats && t.ao_reach > 0.f) settle(t);
	Field h(size_t(N) * N), dx(size_t(N) * N), dy(size_t(N) * N), gloss(size_t(N) * N);
	auto at = [&](int x, int y) {
		if (t.repeats) { x = (x + M) % M; y = (y + M) % M; }
		else { x = std::clamp(x, 0, M - 1); y = std::clamp(y, 0, M - 1); }
		return t.h[size_t(y) * M + x];
	};
	// Slopes at the sculpted resolution, then averaged. Averaging the height first would round every edge.
	rows(N, [&](int y) {
		for (int x = 0; x < N; x++) {
			float sx = 0.f, sy = 0.f, s = 0.f, g = 0.f;
			for (int j = 0; j < SS; j++) for (int i = 0; i < SS; i++) {
				int u = x * SS + i, v = y * SS + j;
				sx += (at(u + 1, v) - at(u - 1, v)) * (M * .5f);
				sy += (at(u, v + 1) - at(u, v - 1)) * (M * .5f);
				s += at(u, v);
				g += t.gloss[size_t(v) * M + u];
			}
			size_t i = size_t(y) * N + x;
			dx[i] = sx / (SS * SS); dy[i] = sy / (SS * SS); h[i] = s / (SS * SS); gloss[i] = g / (SS * SS);
		}
	});
	Field soft = h;
	double e = 0.;
	for (size_t i = 0; i < h.size(); i++) e += dx[i] * dx[i] + dy[i] * dy[i];
	out.slope = float(std::sqrt(e / h.size()));
	out.lo = *std::min_element(h.begin(), h.end());
	auto get = [&](int x, int y) {
		if (t.repeats) { x = (x + 4 * N) % N; y = (y + 4 * N) % N; }
		else { x = std::clamp(x, 0, N - 1); y = std::clamp(y, 0, N - 1); }
		return h[size_t(y) * N + x];
	};
	const int DIRS = 16, STEPS = 14;
	rows(N, [&](int y) {
		for (int x = 0; x < N; x++) {
			size_t i = size_t(y) * N + x;
			float here = h[i];
			float open = 0.f;
			for (int d = 0; d < DIRS && t.ao_reach > 0.f; d++) {
				float a = (d + .5f * ((x ^ y) & 1)) * 6.2831853f / DIRS;
				float best = 0.f;
				for (int s = 1; s <= STEPS; s++) {
					float r = t.ao_reach * std::pow(float(s) / STEPS, 1.7f);
					float rise = get(x + int(std::lround(std::cos(a) * r * N)), y + int(std::lround(std::sin(a) * r * N))) - here;
					float fall = 1.f - float(s) / (STEPS + 1);
					best = std::max(best, fall * rise / std::sqrt(rise * rise + r * r));
				}
				open += 1.f - best;
			}
			float ao = open / DIRS;
			// Convexity at two scales: where the surface stands above its own neighbourhood.
			float edge = 0.f;
			for (int r : {3, 7}) {
				float around = 0.f;
				for (int d = 0; d < 8; d++) around += get(x + int(std::lround(std::cos(d * .785398f) * r)), y + int(std::lround(std::sin(d * .785398f) * r)));
				edge += clampf((here - around / 8.f) * N / float(r) * 5.5f, 0.f, 1.f);
			}
			float nx = -dx[i], ny = dy[i];                    // picture rows run down, +Y runs up
			float k = 1.f / std::sqrt(nx * nx + ny * ny + 1.f);
			uint8_t *n = &out.normal[i * 3];
			n[0] = uint8_t(clampf(nx * k * .5f + .5f, 0.f, 1.f) * 255.f + .5f);
			n[1] = uint8_t(clampf(ny * k * .5f + .5f, 0.f, 1.f) * 255.f + .5f);
			n[2] = 0;
			uint8_t *m = &out.mask[i * 4];
			m[0] = t.repeats ? 255 : uint8_t(clampf(1.f + here / DEPTH, 0.f, 1.f) * 255.f + .5f);
			if (t.ao_reach == 0.f) { n[0] = n[1] = 128; ao = clampf(-here, 0.f, 1.f); edge = 0.f; }
			m[1] = uint8_t(clampf(ao, 0.f, 1.f) * 255.f + .5f);
			m[2] = uint8_t(clampf(.5f + gloss[i], 0.f, 1.f) * 255.f + .5f);
			m[3] = t.repeats && !t.proud ? 0 : uint8_t(clampf(edge * .5f, 0.f, 1.f) * 255.f + .5f);
		}
	});
	return out;
}
} // namespace

int main(int argc, char **argv) {
	std::string dir = argc > 1 ? argv[1] : ".";
	const std::vector<std::pair<const char *, std::function<Tile()>>> set = {
		{"plate", plate}, {"recess", recess}, {"louvre", louvre}, {"hatch", hatch},
		{"ribs", ribs}, {"grille", grille}, {"conduit", conduit}, {"armour", armour},
		{"brushed", brushed}, {"blasted", blasted}, {"peel", peel}, {"grain", grain},
		{"weave", weave}, {"tread", tread}, {"worn", worn}, {"wood", wood},
		{"bolts", bolts}, {"smears", smears}, {"rubber", rubber}, {"felt", felt}};
	constexpr int ACROSS = 5, DOWN = 4;
	std::vector<uint8_t> normal(size_t(N) * N * ACROSS * DOWN * 3), mask(size_t(N) * N * ACROSS * DOWN * 4);
	for (size_t k = 0; k < set.size(); k++) {
		Tile t = set[k].second();
		Baked b = bake(t);
		printf("%2zu %-8s  slope rms %.3f  depth %.1f mm\n", k, set[k].first, b.slope, -b.lo * 1000.f);
		size_t ox = (k % ACROSS) * N, oy = (k / ACROSS) * N;
		for (int y = 0; y < N; y++) {
			std::copy_n(&b.normal[size_t(y) * N * 3], N * 3, &normal[((oy + y) * N * ACROSS + ox) * 3]);
			std::copy_n(&b.mask[size_t(y) * N * 4], N * 4, &mask[((oy + y) * N * ACROSS + ox) * 4]);
		}
	}
	stbi_write_png_compression_level = 9;
	bool ok = stbi_write_png((dir + "/relief_normal.png").c_str(), N * ACROSS, N * DOWN, 3, normal.data(), N * ACROSS * 3) &&
			stbi_write_png((dir + "/relief_mask.png").c_str(), N * ACROSS, N * DOWN, 4, mask.data(), N * ACROSS * 4);
	return ok ? 0 : 1;
}
