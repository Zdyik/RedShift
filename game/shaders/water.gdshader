// Still lake water: layered normal waves, depth tint, fresnel; relies on SSR for reflections.
shader_type spatial;
render_mode cull_back;
#include "res://shaders/common.gdshaderinc"

uniform vec3 deep : source_color = vec3(0.02, 0.05, 0.06);
uniform vec3 shallow : source_color = vec3(0.1, 0.16, 0.14);
uniform float wave = 1.0;

varying vec3 WP;
void vertex() { WP = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = WP.xz;
	float t = TIME;
	float h = fbm2(p * 0.4 + vec2(t * 0.05, t * 0.03), 4) * 0.6 + fbm2(p * 2.0 - vec2(t * 0.15, -t * 0.1), 3) * 0.4;
	vec3 V = normalize(-VERTEX);
	float fres = pow(1.0 - max(dot(normalize(NORMAL), V), 0.0), 5.0);
	ALBEDO = mix(deep, shallow, 0.3 + 0.3 * h);
	ROUGHNESS = 0.03;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	NORMAL = bump_dd(VERTEX, NORMAL, h * 0.04 * wave, 1.0);
}
