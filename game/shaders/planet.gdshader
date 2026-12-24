// Planet surface seen from orbit. Lit with a relief normal derived from the height field, so
// mountains, coastlines and basins shade with the sun; ocean sun-glint; cloud shadows cast from
// the cloud layer (same noise as clouds.gdshader); night-side city lights; terminator warmth.
shader_type spatial;
render_mode unshaded, cull_back;
#include "res://shaders/common.gdshaderinc"

uniform int kind = 0;   // 0 terran, 1 desert, 2 gas giant, 3 moon/rock
uniform vec3 sun_dir = vec3(1.0, 0.2, 0.0);
uniform vec3 ocean : source_color = vec3(0.02, 0.07, 0.16);
uniform vec3 land_a : source_color = vec3(0.22, 0.26, 0.16);
uniform vec3 land_b : source_color = vec3(0.5, 0.42, 0.3);
uniform vec3 cloud_col : source_color = vec3(0.95, 0.95, 0.97);
uniform float cloud_amt = 0.6;
uniform vec3 city_col : source_color = vec3(1.0, 0.65, 0.3);
uniform float city_amt = 1.0;
uniform float sea_level = 0.5;
uniform float seed = 0.0;
uniform vec3 atmo_col : source_color = vec3(0.35, 0.6, 1.0);
uniform float brightness = 1.0;
uniform float relief = 1.0;
uniform float detail = 1.0;

varying vec3 LP;
varying vec3 WN;
void vertex() { LP = normalize(VERTEX); WN = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }

float height(vec3 p) {
	float c = fbm3(p * 1.6, 6);
	float ridge = 1.0 - abs(fbm3(p * 5.0 + 4.0, 5) * 2.0 - 1.0);
	float d = fbm3(p * 22.0 * detail + 9.0, 4);
	return c + smoothstep(0.48, 0.7, c) * (ridge * ridge * 0.22 + d * 0.06);
}
float clouds(vec3 p) {
	vec3 q = p * 7.0 + vec3(TIME * 0.002, 0.0, 0.0); float w = fbm3(q * 0.35, 3);
	return smoothstep(0.55, 0.72, fbm3(q + fbm3(q * 2.3, 4) * 0.8, 7) * (0.75 + 0.5 * w)) * cloud_amt;
}

void fragment() {
	vec3 p = LP + seed;
	vec3 sd = normalize(sun_dir);
	vec3 N = normalize(WN);
	vec3 col; float spec = 0.0; float landm = 1.0; float h = 0.0;
	vec3 nrm = N;
	if (kind == 2) {
		float w = fbm3(p * vec3(3.0, 12.0, 3.0), 5);
		float b = sin(LP.y * 22.0 + w * 6.0) * 0.5 + 0.5;
		col = mix(land_a, land_b, b);
		landm = 0.0;
	} else {
		h = height(p);
		// relief normal from the height gradient on the sphere
		float e = 0.0015;
		vec3 t1 = normalize(cross(LP, vec3(0.0, 1.0, 0.0) + vec3(0.001, 0.0, 0.0)));
		vec3 t2 = cross(LP, t1);
		float hx = height(normalize(LP + t1 * e) + seed) - h;
		float hy = height(normalize(LP + t2 * e) + seed) - h;
		float above = max(h - sea_level, 0.0);
		vec3 gl = (t1 * hx + t2 * hy) / e;
		vec3 wt1 = normalize((MODEL_MATRIX * vec4(t1, 0.0)).xyz); vec3 wt2 = normalize((MODEL_MATRIX * vec4(t2, 0.0)).xyz);
		float k = 0.06 * relief * step(sea_level, h);
		nrm = normalize(N - (wt1 * hx + wt2 * hy) / e * k);
		landm = smoothstep(sea_level - 0.004, sea_level + 0.004, h);
		float h2 = fbm3(p * 6.0 + 3.0, 5);
		vec3 land = mix(land_a, land_b, smoothstep(0.35, 0.7, h2));
		land = mix(land, land * 0.55 + vec3(0.06, 0.05, 0.04), smoothstep(0.62, 0.75, h));      // highlands darker rock
		land = mix(land, vec3(0.92), smoothstep(0.74, 0.8, h) * 0.8);                            // snow caps
		float polar = smoothstep(0.82, 0.92, abs(LP.y) + 0.06 * h2);
		land = mix(land, vec3(0.9), polar);
		if (kind == 1) { land = mix(land_a, land_b, smoothstep(0.3, 0.75, h * 0.6 + h2 * 0.6)) * (0.75 + 0.5 * fbm3(p * 18.0, 4)); landm = 1.0; }
		if (kind == 3) { landm = 1.0; float cr = voronoi2(p.xy * 9.0 + p.z * 3.0).x; land = mix(land_a, land_b, h2) * (0.8 + 0.3 * smoothstep(0.1, 0.35, cr)); }
		vec3 sea = mix(ocean, ocean * 2.2 + vec3(0.0, 0.03, 0.03), smoothstep(sea_level - 0.06, sea_level, h));
		col = mix(sea, land, landm);
		spec = 1.0 - landm;
	}
	vec3 V = normalize(CAMERA_POSITION_WORLD - (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float ndl = dot(nrm, sd);
	float ndl0 = dot(N, sd);
	float lit = max(ndl, 0.0) * smoothstep(-0.05, 0.1, ndl0);
	// cloud shadow: sample the cloud field slightly toward the sun
	float cl = clouds(p);
	float cs = clouds(p + sd * 0.008);
	lit *= 1.0 - cs * 0.6;
	vec3 Hh = normalize(sd + V);
	float glint = pow(max(dot(N, Hh), 0.0), 250.0) * 3.0 + pow(max(dot(N, Hh), 0.0), 30.0) * 0.15;
	vec3 outc = col * lit * 1.5 + vec3(1.0, 0.88, 0.7) * glint * spec * (1.0 - cl) * smoothstep(0.0, 0.1, ndl0);
	// terminator warmth and night lights
	outc += vec3(1.0, 0.42, 0.15) * smoothstep(0.2, 0.0, abs(ndl0)) * 0.08 * col * 4.0;
	float night = 1.0 - smoothstep(-0.12, 0.04, ndl0);
	if (city_amt > 0.0 && kind == 0) {
		float c = smoothstep(0.62, 0.9, fbm3(p * 40.0, 3)) * smoothstep(0.5, 0.7, fbm3(p * 5.0 + 9.0, 3)) * landm * (1.0 - smoothstep(0.65, 0.75, h));
		outc += city_col * c * night * city_amt * 2.5 * (1.0 - cl * 0.7);
	}
	// atmospheric in-scatter toward the limb (blue haze over the surface)
	float fres = pow(1.0 - max(dot(N, V), 0.0), 5.0);
	outc = mix(outc, atmo_col * (0.35 + 0.65 * max(ndl0, 0.0)), clamp(fres * 0.6, 0.0, 0.55) * smoothstep(-0.25, 0.25, ndl0));
	ALBEDO = outc * brightness;
}
