// Deep space sky: layered star field, milky-way band with dust lanes, nebula clouds, sun glare.
shader_type sky;
#include "res://shaders/common.gdshaderinc"

uniform vec3 neb_a : source_color = vec3(0.10, 0.18, 0.42);
uniform vec3 neb_b : source_color = vec3(0.45, 0.16, 0.30);
uniform float neb_amt = 0.6;
uniform vec3 band_dir = vec3(0.2, 0.35, 0.9);
uniform float band_amt = 0.7;
uniform float star_amt = 1.0;
uniform vec3 sun_col : source_color = vec3(1.0, 0.86, 0.7);
uniform float sun_size = 0.004;
uniform float sun_glow = 1.0;
uniform float exposure = 1.0;

vec3 stars(vec3 d, float scale, float density, float bright) {
	vec3 p = d * scale;
	vec3 c = floor(p); vec3 f = fract(p);
	vec3 acc = vec3(0.0);
	vec3 h = hash33(c);
	if (h.x < density) {
		vec3 sp = 0.2 + 0.6 * hash33(c + 11.0);
		float r = length(f - sp);
		// Conserve the point's energy as the projected pixel grows.
		float width=mix(.075,.173,smoothstep(120.,700.,scale));
		float s = (.073/width)*(.073/width)*exp(-2.7*r*r/(width*width))
			+.18*exp(-r*r*65.);
		float temp = h.y;
		vec3 tc = mix(vec3(1.0, 0.72, 0.5), vec3(0.7, 0.82, 1.0), temp);
		acc = tc * s * bright * (0.3 + 1.7 * pow(h.z, 6.0));
	}
	return acc;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 col = vec3(0.0015, 0.002, 0.004);
	// galactic band
	vec3 bn = normalize(band_dir);
	float b = 1.0 - abs(dot(d, bn));
	float bandmask = pow(b, 8.0);
	float dustl = fbm3(d * 6.0, 5);
	float lanes = smoothstep(0.45, 0.7, fbm3(d * 11.0 + 3.0, 5));
	vec3 bandc = mix(vec3(0.55, 0.5, 0.48), vec3(0.4, 0.45, 0.6), dustl) * bandmask * (0.6 + 0.8 * dustl) * (1.0 - 0.75 * lanes * bandmask);
	float filaments=fbm3(d*42.+dustl*3.,4);
	float dust=smoothstep(.37,.71,dustl*.48+filaments*.52);
	col += bandc*band_amt*(.083+.055*dust);
	col += vec3(.004,.005,.007)*bandmask*dust*dust*(1.-lanes);
	// nebula
	float n1 = fbm3(d * 2.2 + 1.7, 6);
	float n2 = fbm3(d * 3.7 + 9.1, 5);
	float nm = smoothstep(0.45, 0.85, n1);
	col += (neb_a * nm + neb_b * smoothstep(0.5, 0.85, n2) * nm) * neb_amt * 0.35;
	// stars
	vec3 st = stars(d, 160.0, 0.5, 1.6) + stars(d, 330.0, 0.45, 0.8) + stars(d, 700.0, 0.4 + bandmask * 0.5, 0.5);
	col += st * star_amt * (1.0 - 0.6 * lanes * bandmask);
	// sun
	vec3 sd = normalize(LIGHT0_DIRECTION);
	float cs = dot(d, sd);
	if (LIGHT0_ENABLED) {
		float disk = smoothstep(cos(sun_size * 1.15), cos(sun_size), cs);
		float glow = pow(max(cs, 0.0), 900.0) * 3.0 + pow(max(cs, 0.0), 60.0) * 0.25 + pow(max(cs, 0.0), 6.0) * 0.03;
		col += sun_col * (disk * 60.0 + glow * sun_glow);
	}
	COLOR = col * exposure;
}
