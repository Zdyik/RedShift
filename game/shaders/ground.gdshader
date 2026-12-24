// Terrain: wind-rippled sand / dry earth / grass, rock by slope, pebbles, tracks. World-space.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"

uniform vec3 sand_a : source_color = vec3(0.62, 0.38, 0.22);
uniform vec3 sand_b : source_color = vec3(0.45, 0.26, 0.15);
uniform vec3 rock_col : source_color = vec3(0.34, 0.22, 0.15);
uniform vec3 grass_col : source_color = vec3(0.0, 0.0, 0.0);
uniform float grass = 0.0;
uniform float ripple = 1.0;
uniform float pebbles = 0.6;
uniform vec2 wind = vec2(0.8, 0.6);
uniform float wet = 0.0;

varying vec3 WP;
varying vec3 WN;
void vertex() { WP = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; WN = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }

void fragment() {
	vec2 p = WP.xz;
	float slope = 1.0 - WN.y;
	float n1 = fbm2(p * 0.05, 5);
	float n2 = fbm2(p * 0.7, 4);
	float n3 = fbm2(p * 6.0, 3);
	vec3 col = mix(sand_a, sand_b, smoothstep(0.3, 0.75, n1 * 0.7 + n2 * 0.4));
	col *= 0.85 + 0.3 * n3;
	// wind ripples
	vec2 wd = normalize(wind);
	float rp = dot(p, wd) * 3.2 + fbm2(p * 0.4, 3) * 6.0;
	float rip = sin(rp) * 0.5 + 0.5;
	float H = rip * ripple * 0.6 * (1.0 - smoothstep(0.1, 0.4, slope));
	// pebbles
	vec3 v = voronoi2(p * 3.0);
	float peb = smoothstep(0.22, 0.12, v.x) * step(1.0 - pebbles * 0.5, v.z) * step(0.4, n2);
	vec3 v2 = voronoi2(p * 0.8 + 5.0);
	float stone = smoothstep(0.3, 0.15, v2.x) * step(0.82, v2.z) * pebbles;
	col = mix(col, rock_col * (0.7 + 0.6 * v.z), peb);
	col = mix(col, rock_col * (0.6 + 0.5 * n3), stone);
	H += peb * 0.8 + stone * 1.2;
	// rock on slopes, strata
	float rk = smoothstep(0.25, 0.5, slope + (n2 - 0.5) * 0.3);
	float strata = sin(WP.y * 3.0 + n2 * 4.0) * 0.5 + 0.5;
	vec3 rc = rock_col * (0.7 + 0.4 * strata) * (0.8 + 0.4 * n3);
	col = mix(col, rc, rk);
	H += rk * strata * 0.8;
	// grass / moss
	if (grass > 0.0) {
		float gm = smoothstep(0.45, 0.65, fbm2(p * 0.12 + 3.0, 4) + n2 * 0.2) * (1.0 - rk) * grass;
		col = mix(col, grass_col * (0.7 + 0.6 * n3), gm);
		H += gm * n3 * 1.5;
	}
	float rgh = mix(0.92, 0.8, rk);
	if (wet > 0.0) { float w = wet * smoothstep(0.5, 0.7, n1); col *= 1.0 - 0.4 * w; rgh = mix(rgh, 0.25, w); }
	ALBEDO = col;
	ROUGHNESS = rgh;
	SPECULAR = 0.35;
	NORMAL = bump_dd(VERTEX, NORMAL, H * 0.02, 1.0);
}
