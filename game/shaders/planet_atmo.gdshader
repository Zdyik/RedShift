// Atmosphere shell drawn around a planet sphere: additive rim scattering, brightest at the lit limb.
shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, shadows_disabled;

uniform vec3 sun_dir = vec3(1.0, 0.2, 0.0);
uniform vec3 atmo_col : source_color = vec3(0.35, 0.6, 1.0);
uniform vec3 sunset_col : source_color = vec3(1.0, 0.5, 0.2);
uniform float strength = 1.0;
uniform float inner = 0.9615;  // planet radius / shell radius

varying vec3 WN;
varying vec3 WC;
void vertex() { WN = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); WC = MODEL_MATRIX[3].xyz; }

void fragment() {
	// back faces: view ray grazing. compute closest approach of the ray to centre
	vec3 ro = CAMERA_POSITION_WORLD;
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 rd = normalize(wp - ro);
	float R = length(wp - WC);
	vec3 oc = WC - ro;
	float tca = dot(oc, rd);
	float d = length(oc - rd * tca) / R;           // 0 centre .. 1 shell edge
	float h = clamp((d - inner) / (1.0 - inner), 0.0, 1.0);
	float glow = d < inner ? 0.12 * smoothstep(0.6, inner, d) : pow(1.0 - h, 2.2);
	vec3 n = normalize(oc - rd * tca) * -1.0;
	float lit = dot(n, normalize(sun_dir));
	float day = smoothstep(-0.35, 0.4, lit);
	vec3 c = mix(sunset_col, atmo_col, smoothstep(-0.1, 0.5, lit));
	ALBEDO = c * glow * day * strength * 1.6;
}
