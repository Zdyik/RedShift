// Shared procedural helpers: hashing, value/gradient noise, fbm, voronoi, ripples, bump.
float hash11(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float hash12(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * 0.1031); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.x + p3.y) * p3.z); }
vec2 hash22(vec2 p) { vec3 p3 = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); p3 += dot(p3, p3.yzx + 33.33); return fract((p3.xx + p3.yz) * p3.zy); }
float hash13(vec3 p3) { p3 = fract(p3 * 0.1031); p3 += dot(p3, p3.zyx + 31.32); return fract((p3.x + p3.y) * p3.z); }
vec3 hash33(vec3 p3) { p3 = fract(p3 * vec3(0.1031, 0.1030, 0.0973)); p3 += dot(p3, p3.yxz + 33.33); return fract((p3.xxy + p3.yxx) * p3.zyx); }

float vnoise2(vec2 p) {
	vec2 i = floor(p), f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1, 0)), u.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), u.x), u.y);
}
float vnoise3(vec3 p) {
	vec3 i = floor(p), f = fract(p); vec3 u = f * f * (3.0 - 2.0 * f);
	float a = hash13(i), b = hash13(i + vec3(1, 0, 0)), c = hash13(i + vec3(0, 1, 0)), d = hash13(i + vec3(1, 1, 0));
	float e = hash13(i + vec3(0, 0, 1)), g = hash13(i + vec3(1, 0, 1)), h = hash13(i + vec3(0, 1, 1)), k = hash13(i + vec3(1, 1, 1));
	return mix(mix(mix(a, b, u.x), mix(c, d, u.x), u.y), mix(mix(e, g, u.x), mix(h, k, u.x), u.y), u.z);
}
float fbm2(vec2 p, int oct) { float s = 0.0, a = 0.5, n = 0.0; for (int i = 0; i < oct; i++) { s += a * vnoise2(p); n += a; p = p * 2.03 + 17.1; a *= 0.5; } return s / n; }
float fbm3(vec3 p, int oct) { float s = 0.0, a = 0.5, n = 0.0; for (int i = 0; i < oct; i++) { s += a * vnoise3(p); n += a; p = p * 2.03 + 17.1; a *= 0.5; } return s / n; }

// voronoi: x = distance to nearest, y = distance to 2nd, z = cell id
vec3 voronoi2(vec2 p) {
	vec2 n = floor(p), f = fract(p);
	float d1 = 8.0, d2 = 8.0; float id = 0.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j)); vec2 o = hash22(n + g);
		vec2 r = g + o - f; float d = dot(r, r);
		if (d < d1) { d2 = d1; d1 = d; id = hash12(n + g); } else if (d < d2) { d2 = d; }
	}
	return vec3(sqrt(d1), sqrt(d2), id);
}

// triplanar blend weights
vec3 tri_w(vec3 n, float sharp) { vec3 w = pow(abs(n), vec3(sharp)); return w / (w.x + w.y + w.z); }

// rain ripple rings on a horizontal plane (returns xz gradient for normal perturbation)
vec2 ripples(vec2 p, float t, float density) {
	vec2 acc = vec2(0.0);
	for (int layer = 0; layer < 2; layer++) {
		vec2 q = p * density + float(layer) * 3.7;
		vec2 cell = floor(q);
		for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) {
			vec2 c = cell + vec2(float(i), float(j));
			vec2 o = hash22(c + float(layer) * 11.0);
			float ph = fract(t * (0.6 + 0.3 * o.x) + o.y);
			vec2 d = q - (c + o);
			float r = length(d);
			float ring = ph * 1.3;
			float w = sin((r - ring) * 34.0) * smoothstep(0.12, 0.0, abs(r - ring)) * (1.0 - ph) * (1.0 - ph);
			acc += normalize(d + 1e-4) * w;
		}
	}
	return acc;
}

// perturb a world-space normal from a world-space gradient
vec3 bump_world(vec3 n, vec3 grad, float strength) {
	vec3 g = grad - dot(grad, n) * n;
	return normalize(n - g * strength);
}

// Derivative bump mapping (Mikkelsen). vpos/n in view space, h = height field.
vec3 bump_dd(vec3 vpos, vec3 n, float h, float k) {
	vec3 dpdx = dFdx(vpos), dpdy = dFdy(vpos);
	float dhx = dFdx(h), dhy = dFdy(h);
	vec3 r1 = cross(dpdy, n), r2 = cross(n, dpdx);
	float det = dot(dpdx, r1);
	vec3 g = sign(det) * (dhx * r1 + dhy * r2);
	return normalize(abs(det) * n - g * k);
}
// Rectangular panel layout: x = distance to panel edge (cell units), y = panel id, zw = local uv in panel
vec4 panel2(vec2 p) {
	vec2 c = floor(p); vec2 f = fract(p);
	float h = hash12(c);
	vec2 sz = vec2(1.0);
	if (h < 0.4) { float s = step(0.5, f.x); f.x = fract(f.x * 2.0); sz.x = 0.5; c.x += s * 0.37; }
	else if (h < 0.7) { float s = step(0.5, f.y); f.y = fract(f.y * 2.0); sz.y = 0.5; c.y += s * 0.53; }
	else if (h < 0.82) { vec2 s = step(vec2(0.5), f); f = fract(f * 2.0); sz = vec2(0.5); c += s * vec2(0.29, 0.71); }
	vec2 e = min(f, 1.0 - f) * sz;
	return vec4(min(e.x, e.y), hash12(c + 7.3), f);
}
vec3 aces_like(vec3 x) { return x; }
