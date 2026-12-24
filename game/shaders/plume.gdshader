// Engine exhaust plume. Drawn on an open cone; brightness = soft radial profile (from the angle
// between surface and view, so the silhouette edge fades to nothing) x axial decay, with shock
// diamonds near the nozzle, turbulence flicker, and a colour shift from white-hot core to blue sheath.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec3 col : source_color = vec3(0.3, 0.6, 1.0);
uniform vec3 hot : source_color = vec3(0.85, 0.95, 1.0);
uniform float energy = 3.0;
uniform float throttle = 1.0;
uniform float decay = 3.0;
uniform float diamonds = 1.0;
uniform float core = 0.0;     // 1 for the inner hot core cone
void fragment() {
	vec3 n = normalize(NORMAL); vec3 v = normalize(-VERTEX);
	float facing = abs(dot(n, v));
	float t = UV.y;                                  // 0 at nozzle, 1 at tail
	float radial = pow(facing, mix(2.2, 4.0, core));
	float len = max(throttle, 0.05);
	float axial = exp(-t * decay / len) * smoothstep(0.0, 0.04, t + 0.02);
	float shock = 1.0 + diamonds * 0.45 * pow(max(cos(t * 46.0 / len), 0.0), 6.0) * exp(-t * 5.0 / len);
	float turb = 0.85 + 0.3 * fbm2(vec2(UV.x * 6.0, t * 8.0 - TIME * 14.0), 3);
	float flick = 0.94 + 0.06 * sin(TIME * 53.0 + UV.x * 3.0);
	vec3 c = mix(hot, col, clamp(t * 1.6 + (1.0 - radial) * 0.5 + (1.0 - core) * 0.35, 0.0, 1.0));
	// looking straight down the exhaust the additive layers stack up; real footage reads as a bright ring, not a wall
	vec3 ax = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float along = abs(dot(ax, v));
	float headon = mix(1.0, 0.16, smoothstep(0.55, 0.95, along));
	ALBEDO = headon * c * energy * radial * axial * shock * turb * flick * throttle;
}
