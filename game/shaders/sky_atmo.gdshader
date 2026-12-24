// Planet-surface sky: analytic scattering gradient, sun disk/halo, layered clouds, distant ringed
// planet, faint stars. Tuned per scene (station dusk, desert sunset, alien ruins, ending).
shader_type sky;
#include "res://shaders/common.gdshaderinc"

uniform vec3 zenith : source_color = vec3(0.12, 0.22, 0.42);
uniform vec3 horizon : source_color = vec3(0.85, 0.55, 0.35);
uniform vec3 ground_col : source_color = vec3(0.12, 0.09, 0.07);
uniform vec3 sun_col : source_color = vec3(1.0, 0.75, 0.45);
uniform float sun_size = 0.012;
uniform float halo = 1.0;
uniform float horizon_pow = 4.0;
uniform float cloud_amt = 0.5;
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.7, 0.45);
uniform vec3 cloud_dark : source_color = vec3(0.25, 0.22, 0.3);
uniform float cloud_scale = 1.0;
uniform float star_amt = 0.0;
uniform vec3 planet_dir = vec3(0.6, 0.35, -0.7);
uniform float planet_size = 0.0;     // angular radius (radians); 0 disables
uniform vec3 planet_col : source_color = vec3(0.7, 0.72, 0.8);
uniform float ring_amt = 0.0;
uniform vec3 ring_normal = vec3(0.25, 1.0, 0.15);
uniform float exposure = 1.0;
uniform float time_scale = 1.0;

void sky() {
	vec3 d = EYEDIR;
	vec3 sd = LIGHT0_ENABLED ? normalize(LIGHT0_DIRECTION) : vec3(0.0, 1.0, 0.0);
	float y = d.y;
	float hz = pow(1.0 - max(y, 0.0), horizon_pow);
	float cs = dot(d, sd);
	// sun-side warmth
	float side = pow(max(dot(normalize(vec3(d.x, 0.0, d.z) + 1e-4), normalize(vec3(sd.x, 0.0, sd.z) + 1e-4)), 0.0), 3.0);
	vec3 col = mix(zenith, horizon, hz * (0.55 + 0.45 * side));
	col += sun_col * pow(max(cs, 0.0), 8.0) * 0.35 * halo;
	col += sun_col * pow(max(cs, 0.0), 64.0) * 0.6 * halo;
	if (y < 0.0) col = mix(col, ground_col, smoothstep(0.0, -0.08, y));
	// stars
	if (star_amt > 0.0 && y > 0.0) {
		vec3 p = d * 300.0; vec3 c = floor(p); vec3 h = hash33(c);
		float s = step(0.92, h.x) * smoothstep(0.08, 0.0, length(fract(p) - 0.5));
		col += vec3(0.9, 0.93, 1.0) * s * star_amt * y * (0.4 + h.y);
	}
	// ringed planet
	if (planet_size > 0.0) {
		vec3 pd = normalize(planet_dir);
		float a = acos(clamp(dot(d, pd), -1.0, 1.0));
		vec3 rn = normalize(ring_normal);
		// ring: intersect ray with plane through planet centre (planet at distance 1)
		float denom = dot(d, rn);
		if (ring_amt > 0.0 && abs(denom) > 1e-4) {
			float t = dot(pd, rn) / denom;
			if (t > 0.0) {
				vec3 hit = d * t - pd;
				float r = length(hit) / tan(planet_size);
				float band = smoothstep(1.35, 1.45, r) * smoothstep(2.6, 2.4, r);
				float bands = 0.55 + 0.45 * sin(r * 40.0) * sin(r * 13.0 + 1.0);
				float behind = (t > 1.0 && a < planet_size) ? 0.0 : 1.0;
				col = mix(col, planet_col * 0.95 * (0.6 + 0.6 * bands), band * ring_amt * behind * 0.75);
			}
		}
		if (a < planet_size) {
			float rr = a / planet_size;
			vec3 n = normalize(d - pd * cos(a));
			float lit = clamp(dot(normalize(mix(pd * -1.0, n, 0.7)), sd) * 0.8 + 0.35, 0.05, 1.0);
			float bandsp = fbm2(vec2(dot(d, rn) * 40.0, 0.0) + vec2(0.0, fbm2(d.xz * 30.0, 3) * 0.5), 4);
			vec3 pc = planet_col * (0.7 + 0.4 * bandsp) * lit;
			float edge = smoothstep(1.0, 0.97, rr);
			col = mix(col, pc + horizon * 0.15, edge * 0.92);
		}
	}
	// clouds: two layers projected on a dome
	if (cloud_amt > 0.0 && y > 0.0) {
		vec2 cp = d.xz / (y + 0.12) * cloud_scale;
		float t = TIME * 0.004 * time_scale;
		float c1 = fbm2(cp * 1.3 + vec2(t, 0.0), 6);
		float c2 = fbm2(cp * vec2(0.6, 3.5) + vec2(t * 0.6, 4.0), 5);
		float cov = smoothstep(0.52, 0.78, c1) * 0.85 + smoothstep(0.55, 0.8, c2) * 0.5;
		cov *= cloud_amt * smoothstep(0.0, 0.12, y);
		float lightc = pow(max(cs, 0.0), 4.0);
		vec3 cc = mix(cloud_dark, cloud_lit, clamp(0.35 + 0.65 * lightc + 0.3 * hz, 0.0, 1.0));
		col = mix(col, cc, clamp(cov, 0.0, 0.95));
	}
	// sun disk on top
	if (LIGHT0_ENABLED) {
		float disk = smoothstep(cos(sun_size * 1.2), cos(sun_size), cs);
		col += sun_col * disk * 30.0;
		col += sun_col * pow(max(cs, 0.0), 2000.0) * 6.0;
	}
	COLOR = col * exposure;
}
