#pragma once
// Compute passes for LocalShadowEffect. All positions are in view space, metres.

namespace rs_glsl {

// Shared by every pass. 'proj' already carries Godot's reversed depth, the Y flip and the TAA jitter.
static const char *const COMMON = R"(#version 450
layout(local_size_x = 8, local_size_y = 8) in;
layout(set = 0, binding = 0, std140) uniform Frame {
	mat4 proj;
	mat4 inv_proj;
	vec4 full;        // width, height and their reciprocals
	vec4 cfg;         // strength, reach in metres, ambient floor, frame index
	ivec4 count;      // lights, rays per pixel, steps per ray, spare
	ivec4 pick;       // which pixel of each 2 x 2 block was traced (xy), spare
};
layout(set = 0, binding = 1) uniform sampler2D depth_tex;
layout(set = 0, binding = 2) uniform sampler2D normal_tex;
float view_z(float d) { return -proj[3][2] / max(d + proj[2][2], 1e-7); }
vec3 view_pos(vec2 uv, float d) {
	vec4 p = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return p.xyz / p.w;
}
// The plane the depth buffer really describes here. The normal buffer carries relief that is not in the shape.
vec3 view_plane(ivec2 px, vec3 p, vec3 bent) {
	ivec2 edge = ivec2(full.xy) - 1;
	vec3 side[4];
	const ivec2 way[4] = ivec2[4](ivec2(1, 0), ivec2(-1, 0), ivec2(0, 1), ivec2(0, -1));
	for (int i = 0; i < 4; i++) {
		ivec2 q = clamp(px + way[i], ivec2(0), edge);
		side[i] = view_pos((vec2(q) + 0.5) * full.zw, texelFetch(depth_tex, q, 0).r) - p;
	}
	vec3 x = abs(side[0].z) < abs(side[1].z) ? side[0] : -side[1];
	vec3 y = abs(side[2].z) < abs(side[3].z) ? side[2] : -side[3];
	vec3 n = cross(x, y);
	float l = dot(n, n);
	if (l < 1e-16) return bent;
	n *= inversesqrt(l);
	return dot(n, p) > 0.0 ? -n : n;       // toward the eye
}
// Panes with a lit room painted behind them write a roughness of .02 (relay_windows.gdshader and its
// neighbours). What comes out of those is their own light, so no lamp can cast a shadow on it.
bool own_light(ivec2 p) {
	float r = texelFetch(normal_tex, p, 0).w;       // the engine keeps 0..1 in the outer halves of the byte
	return min(r, 1.0 - r) < 0.0165;
}
vec3 view_normal(ivec2 p) {
	vec3 n = texelFetch(normal_tex, p, 0).xyz * 2.0 - 1.0;
	return n * inversesqrt(max(dot(n, n), 1e-6));
}
)";

// Pass 1, half resolution. For the few lights that matter most at a pixel, walk the depth buffer toward the lamp.
// Writes how much of the light that reaches the pixel survives (rgb) and how bright that light is (a).
static const char *const TRACE = R"(
struct Light {
	vec4 at;          // position, 1 / range
	vec4 colour;      // linear colour times energy, distance decay
	vec4 aim;         // spot axis, cosine of the cone (-2 for an omni)
	vec4 more;        // cone decay, bulb radius, fade in 0..1, 1 if a shadow map already covers it
};
layout(set = 0, binding = 3, std430) readonly buffer Lights { Light lights[]; };
layout(set = 0, binding = 4, rgba8) uniform restrict writeonly image2D result;

float noise(vec2 p) { return fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715)))); }

vec3 arriving(int i, vec3 p, vec3 n, out vec3 to, out float dist) {
	Light l = lights[i];
	to = l.at.xyz - p;
	dist = length(to);
	to /= max(dist, 1e-4);
	float x = dist * l.at.w;
	if (x >= 1.0) return vec3(0.0);
	x *= x;
	x = 1.0 - x * x;
	float fall = x * x * pow(max(dist, 1e-3), -l.colour.w);
	if (l.aim.w > -1.5) {
		float c = max(dot(-to, l.aim.xyz), l.aim.w);
		fall *= 1.0 - pow(max(1e-4, (1.0 - c) / (1.0 - l.aim.w)), l.more.x);
	}
	return l.colour.rgb * fall * clamp(dot(n, to), 0.0, 1.0);
}

// 'plane' is the real surface. Returns the share of the bulb that is hidden.
float blocked(vec3 p, vec3 plane, vec3 to, float dist, float bulb, vec2 dither) {
	float depth = -p.z;
	float facing = dot(plane, to);
	// Relief can catch light the shape itself is turned away from.
	if (facing < 0.02) return smoothstep(0.02, -0.20, facing);
	// Longer rays further away, where a pixel covers more ground. Never past the lamp.
	float reach = min(cfg.y * clamp(0.6 + depth * 0.06, 0.65, 3.0), dist * 0.92);
	// Aim at a point on the bulb, so the edge softens with distance from the caster.
	vec3 side = normalize(cross(to, abs(to.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 up = cross(side, to);
	float a = dither.y * 6.2831853;
	vec3 ray = normalize(to + (side * cos(a) + up * sin(a)) * sqrt(dither.x) * clamp(bulb / dist, 0.02, 0.14));
	if (dot(plane, ray) < 0.012) ray = normalize(ray + plane * (0.012 - dot(plane, ray)));
	float lift = (0.003 + depth * 0.0011) * (1.0 + 1.6 * (1.0 - facing));
	vec3 from = p + plane * lift;
	float steps = float(count.z);
	float before = 0.0;
	for (int i = 0; i < count.z; i++) {
		float f = (float(i) + 0.15 + 0.85 * dither.x) / steps;
		float t = reach * f * f * (0.45 + 0.55 * f);
		vec3 s = from + ray * t;
		vec4 q = proj * vec4(s, 1.0);
		if (q.w < 0.02) break;
		vec2 uv = q.xy / q.w * 0.5 + 0.5;
		if (any(lessThan(uv, vec2(0.0))) || any(greaterThanEqual(uv, vec2(1.0)))) break;
		float front = view_z(textureLod(depth_tex, uv, 0.0).r) - s.z;       // > 0: something stands in front of the ray
		float skin = 0.002 + depth * 0.0013 + t * 0.010;
		float body = 0.06 + (t - before) * abs(ray.z) + t * 0.5 + depth * 0.012;       // how deep we assume it is
		before = t;
		if (front > skin && front < body) {
			vec2 e = min(uv, 1.0 - uv);
			float edge = smoothstep(0.0, 0.05, min(e.x, e.y));
			float ends = 1.0 - smoothstep(0.62, 1.0, t / reach);
			float deep = 1.0 - smoothstep(0.7, 1.0, front / body);
			return edge * ends * deep;
		}
	}
	return 0.0;
}

void main() {
	ivec2 id = ivec2(gl_GlobalInvocationID.xy), sz = imageSize(result);
	if (any(greaterThanEqual(id, sz))) return;
	ivec2 px = min(id * 2 + pick.xy, ivec2(full.xy) - 1);
	float d = texelFetch(depth_tex, px, 0).r;
	if (d <= 1e-6 || own_light(px)) { imageStore(result, id, vec4(1.0, 1.0, 1.0, 0.0)); return; }
	vec3 p = view_pos((vec2(px) + 0.5) * full.zw, d);
	if (-p.z > 140.0) { imageStore(result, id, vec4(1.0, 1.0, 1.0, 0.0)); return; }
	vec3 n = view_normal(px);
	vec3 total = vec3(cfg.z);
	const int MAX_RAYS = 6;
	int rays = min(count.y, MAX_RAYS);
	int best[MAX_RAYS];
	float weight[MAX_RAYS];
	for (int k = 0; k < MAX_RAYS; k++) { best[k] = -1; weight[k] = 0.0; }
	vec3 to;
	float dist;
	for (int i = 0; i < count.x; i++) {
		vec3 e = arriving(i, p, n, to, dist);
		total += e;
		float w = dot(e, vec3(0.30, 0.55, 0.15)) * lights[i].more.z * (1.0 - lights[i].more.w);
		if (w <= weight[rays - 1]) continue;
		int k = rays - 1;
		while (k > 0 && weight[k - 1] < w) { weight[k] = weight[k - 1]; best[k] = best[k - 1]; k--; }
		weight[k] = w;
		best[k] = i;
	}
	float all = dot(total, vec3(0.30, 0.55, 0.15));
	vec3 lost = vec3(0.0);
	vec3 plane = view_plane(px, p, n);
	float turn = cfg.w * 5.588238;
	for (int k = 0; k < rays; k++) {
		if (best[k] < 0 || weight[k] < all * 0.035) break;          // too faint here to leave a visible shadow
		vec3 e = arriving(best[k], p, n, to, dist);
		vec2 dither = vec2(noise(vec2(id) + turn + float(k) * 17.0), noise(vec2(id.yx) + turn * 1.37 + float(k) * 31.0));
		lost += e * lights[best[k]].more.z * blocked(p, plane, to, dist, lights[best[k]].more.y, dither);
	}
	float far_ = 1.0 - smoothstep(90.0, 140.0, -p.z);
	vec3 kept = 1.0 - lost / total * cfg.x * far_;
	// Two lamps of different tint would each dye the other's shadow. On a pale floor that reads as a mark, so
	// a shadow here is mostly a matter of how dark, and only a little of what colour.
	kept = mix(kept, vec3(dot(kept, vec3(0.30, 0.55, 0.15))), 0.88);
	kept = pow(max(kept, vec3(0.0)), vec3(1.25));          // the bounce light missing here is dimmed too
	imageStore(result, id, vec4(kept, clamp(sqrt(all / 24.0), 0.0, 1.0)));
}
)";

// Pass 2, run once along x and once along y. Joins the dithered samples without crossing an edge.
static const char *const SMOOTH = R"(
layout(set = 0, binding = 3) uniform sampler2D source;
layout(set = 0, binding = 4, rgba8) uniform restrict writeonly image2D result;
layout(push_constant, std430) uniform Way { ivec2 step_; ivec2 pad; };
void main() {
	ivec2 id = ivec2(gl_GlobalInvocationID.xy), sz = imageSize(result);
	if (any(greaterThanEqual(id, sz))) return;
	ivec2 edge = ivec2(full.xy) - 1;
	ivec2 px = min(id * 2 + pick.xy, edge);
	float d = texelFetch(depth_tex, px, 0).r;
	vec4 mid = texelFetch(source, id, 0);
	if (d <= 1e-6) { imageStore(result, id, mid); return; }
	vec3 p = view_pos((vec2(px) + 0.5) * full.zw, d);
	vec3 n = view_normal(px);
	float soft = 1.0 / (0.012 + 0.006 * -p.z);
	vec4 sum = mid * 0.28;
	float all = 0.28;
	const float w[3] = float[3](0.22, 0.13, 0.06);
	for (int s = -3; s <= 3; s++) {
		if (s == 0) continue;
		ivec2 q = id + step_ * s;
		if (any(lessThan(q, ivec2(0))) || any(greaterThanEqual(q, sz))) continue;
		ivec2 qx = min(q * 2 + pick.xy, edge);
		vec3 r = view_pos((vec2(qx) + 0.5) * full.zw, texelFetch(depth_tex, qx, 0).r);
		// Distance off this pixel's own plane, so slopes blur along themselves.
		float k = w[abs(s) - 1] * exp(-abs(dot(r - p, n)) * soft) * pow(clamp(dot(n, view_normal(qx)), 0.0, 1.0), 4.0);
		vec4 c = texelFetch(source, q, 0);
		k *= step(0.002, c.a);                            // nothing was traced there
		sum += c * k;
		all += k;
	}
	imageStore(result, id, sum / all);
}
)";

// Pass 3, full resolution. Takes the lost share out of the reflected light and leaves lamps, screens and
// anything else brighter than a white surface could be under these lights as they were.
static const char *const APPLY = R"(
layout(set = 0, binding = 3) uniform sampler2D source;
layout(set = 0, binding = 4, rgba16f) uniform restrict image2D scene;
void main() {
	ivec2 px = ivec2(gl_GlobalInvocationID.xy), sz = ivec2(full.xy);
	if (any(greaterThanEqual(px, sz))) return;
	float d = texelFetch(depth_tex, px, 0).r;
	if (d <= 1e-6 || own_light(px)) return;
	float z = view_z(d);
	ivec2 low = textureSize(source, 0);
	vec2 at = (vec2(px) - vec2(pick.xy)) * 0.5;
	ivec2 base = ivec2(floor(at));
	vec2 f = at - vec2(base);
	vec4 sum = vec4(0.0);
	float all = 0.0;
	for (int j = 0; j < 2; j++) for (int i = 0; i < 2; i++) {
		ivec2 q = clamp(base + ivec2(i, j), ivec2(0), low - 1);
		float qz = view_z(texelFetch(depth_tex, min(q * 2 + pick.xy, sz - 1), 0).r);
		float k = (i == 0 ? 1.0 - f.x : f.x) * (j == 0 ? 1.0 - f.y : f.y) + 0.002;
		k *= 1.0 / (0.0004 + abs(qz - z) / max(-z, 0.1));
		sum += texelFetch(source, q, 0) * k;
		all += k;
	}
	sum /= all;
	if (count.w == 1) { imageStore(scene, px, vec4(sum.rgb * 0.5, 1.0)); return; }
	vec3 lost = 1.0 - sum.rgb;
	if (max(lost.r, max(lost.g, lost.b)) < 0.004) return;
	vec4 c = imageLoad(scene, px);
	float limit = sum.a * sum.a * 24.0 * 1.35;
	c.rgb -= min(c.rgb, vec3(limit)) * lost;
	imageStore(scene, px, c);
}
)";

} // namespace rs_glsl
