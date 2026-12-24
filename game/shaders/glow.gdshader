// Additive energy: engine plumes, laser bolts, muzzle flashes, holograms, shield shimmer, beacons.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"

uniform vec3 col : source_color = vec3(0.4, 0.7, 1.0);
uniform float energy = 3.0;
uniform int kind = 0;      // 0 plume (uv.y along), 1 bolt, 2 soft sphere/billboard, 3 scan cone, 4 holo shimmer
uniform float speed = 1.0;
uniform float fade = 1.0;

void fragment() {
	vec2 uv = UV;
	float a = 0.0;
	if (kind == 0) {
		float along = uv.y;
		float n = fbm2(vec2(uv.x * 6.0, along * 4.0 - TIME * 8.0 * speed), 3);
		a = (1.0 - along) * (0.6 + 0.6 * n);
		float core = smoothstep(0.5, 0.0, abs(uv.x - 0.5)) ;
		a *= core;
	} else if (kind == 1) {
		a = smoothstep(0.5, 0.0, abs(uv.x - 0.5)) * (0.5 + 0.5 * smoothstep(0.0, 0.3, uv.y));
	} else if (kind == 2) {
		vec3 n = normalize(NORMAL); vec3 v = normalize(-VERTEX);
		a = pow(max(dot(n, v), 0.0), 3.0);
	} else if (kind == 3) {
		float lines = smoothstep(0.1, 0.0, abs(fract(uv.y * 20.0 - TIME * 2.0 * speed) - 0.5) - 0.4);
		a = (0.25 + lines) * (1.0 - uv.y) * 0.5;
	} else if (kind == 5) {
		vec3 n = normalize(NORMAL); vec3 v = normalize(-VERTEX);
		float n2 = fbm2(vec2(UV.x * 8.0, UV.y * 3.0 - TIME * 6.0 * speed), 3);
		a = pow(1.0 - UV.y, 1.6) * pow(abs(dot(n, v)), 1.5) * (0.7 + 0.5 * n2);
	} else {
		vec3 n = normalize(NORMAL); vec3 v = normalize(-VERTEX);
		float f = pow(1.0 - abs(dot(n, v)), 2.0);
		float sc = 0.7 + 0.3 * sin(UV.y * 200.0 + TIME * 4.0);
		a = (f * 0.8 + 0.15) * sc * (0.85 + 0.15 * sin(TIME * 23.0));
	}
	ALBEDO = col * energy * a * fade;
}
