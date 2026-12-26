// Interior surfaces without panel-line plating: soft-touch polymer, painted metal, brushed metal,
// quilted leather, carbon weave. Micro texture only: a cockpit gets wiped down after every flight.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
uniform int kind = 0;
uniform vec3 col : source_color = vec3(0.05, 0.052, 0.056);
uniform vec3 col2 : source_color = vec3(0.6, 0.6, 0.6);
uniform float rough = 0.6;
uniform float wear = 0.4;
uniform float dust = 0.3;
uniform float scale = 1.0;
varying vec3 P; varying vec3 local_n;
varying vec3 ax; varying vec3 ay; varying vec3 az;
varying vec2 on_face; varying vec2 half_;
void vertex() {
	P = VERTEX * scale; local_n=NORMAL;
	mat4 mv = VIEW_MATRIX * MODEL_MATRIX;
	ax = normalize(mv[0].xyz); ay = normalize(mv[1].xyz); az = normalize(mv[2].xyz);
	on_face = vec2(UV.x, -UV.y);
	half_ = UV2.y > 0.0 ? UV2 : vec2(0.0);
}
void fragment() {
	vec3 an = abs(local_n);
	vec3 o = P;
	vec2 uv = (an.y > 0.6) ? o.xz : ((an.x > an.z) ? o.zy : o.xy);
	float n1 = fbm3(P * 6.0, 4);
	float px = length(fwidth(P));
	float near_ = 1.-smoothstep(.005,.024,px);
	float n2 = mix(.5,fbm3(P*40.,3),near_);
	vec3 c = col; float r = rough; float m = 0.0; float H = 0.0;
	int stuff = kind == 1 ? PEEL : (kind == 2 ? BRUSHED : GRAIN);
	if (kind == 0) {          // soft-touch polymer
		c *= 0.98 + 0.04 * n1; r = rough + 0.06 * (n2 - 0.5); H = n2 * 0.4;
	} else if (kind == 1) {   // painted metal
		c *= 0.98 + 0.04 * n1; r = rough + 0.05 * (n2 - 0.5); H = n2 * 0.2;
	} else if (kind == 2) {   // brushed metal
		float br = mix(.5,fbm2(vec2(uv.x*400.,uv.y*4.),3),1.-smoothstep(.0008,.004,px));
		c = col2 * (0.85 + 0.2 * br); m = 1.0; r = 0.22 + 0.12 * br; H = br * 0.3;
	} else if (kind == 3) {   // quilted leather
		vec2 q = uv * 14.0; vec2 d = vec2(q.x + q.y, q.x - q.y) * 0.7071;
		vec2 f = abs(fract(d) - 0.5);
		float seam = smoothstep(0.06, 0.0, min(f.x, f.y));
		float puff = (0.5 - max(f.x, f.y)) * 2.0;
		c *= 0.85 + 0.25 * n2 - seam * 0.4; r = rough - 0.1 * puff + 0.1 * n2; H = puff * 0.7 - seam;
	} else {                  // carbon weave
		vec2 q = uv * 120.0; vec2 cc = floor(q);
		float w = mod(cc.x + cc.y, 2.0);
		float s = (w > 0.5) ? fract(q.x) : fract(q.y);
		c = col * (0.7 + 0.6 * sin(s * 3.14159)); r = 0.25; H = sin(s * 3.14159) * 0.3;
	}
	float up = smoothstep(0.4, 0.9, local_n.y);
	c = mix(c, vec3(0.32, 0.3, 0.28), up * dust * 0.04);
	ALBEDO = c; ROUGHNESS = clamp(r, 0.04, 1.0); METALLIC = m; SPECULAR = 0.5;
	NORMAL = bump_dd(VERTEX, NORMAL, H * 0.0006, 1.0);

	vec2 chart, cx, cy;
	vec3 along, high;
	vec3 geo = NORMAL;
	relief_project(P, local_n, mat3(ax, ay, az), geo, VERTEX, chart, cx, cy, along, high);
	float foot = max(length(cx), length(cy));
	Relief rl = relief_flat();
	if (relief_detail > 0.5) {
		// A flat panel big enough to be bolted on is.
		vec2 size = abs(half_);
		float narrow = min(size.x, size.y) * 2.0;
		if (kind == 1 && narrow > 0.09 && foot < narrow * 0.10) {
			vec2 fx = dFdx(on_face), fy = dFdy(on_face);
			vec3 t, b;
			relief_frame(VERTEX, geo, fx, fy, t, b);
			vec2 run = vec2(dot(VIEW, t), dot(VIEW, b)) / max(dot(VIEW, geo), 0.18);
			Relief f = relief_face(on_face, size, relief_hash(floor(size * 211.0)), 1.0, fx, fy, run, foot, relief_dither(FRAGCOORD.xy, TIME));
			float k = 1.0 - smoothstep(0.05, 0.10, foot / narrow);
			NORMAL = relief_tilt(NORMAL, t, b, f.slope * k);
			f.slope = vec2(0.0);
			relief_add(rl, f, k);
		}
		if (kind != 4 && foot < 0.006) relief_add(rl, relief_grain(stuff, chart, false, kind == 3 ? 0.30 : 0.36, cx, cy), relief_stuff_gain(stuff) * (kind == 3 ? 1.5 : 0.9) * (1.0 - smoothstep(0.002, 0.006, foot)));
	}
	NORMAL = relief_tilt(NORMAL, along, high, rl.slope);
	ALBEDO *= mix(1.0, rl.ao, 0.55);
	AO = rl.ao;
	AO_LIGHT_AFFECT = 0.5;
	float rgh = clamp(ROUGHNESS + rl.rough, 0.04, 1.0);

	ROUGHNESS = relief_rough(filtered_roughness(rgh, NORMAL), rl);
}
