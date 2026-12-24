// Heat shimmer around an exhaust: refracts what is behind it with flowing noise, strongest near the nozzle
// and at grazing angles. Drawn before the additive plume (render_priority) so it never erases the glow.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float strength = 0.012;
uniform float throttle = 1.0;
uniform float flow = 3.0;
uniform float hlen = 1.0;        // half the cylinder height

varying vec3 v_local;
void vertex() { v_local = VERTEX; }

float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	// v_local.y runs along the cylinder axis (-0.5 .. 0.5 of its height before scaling)
	float along = clamp(0.5 - v_local.y / (2.0 * hlen), 0.0, 1.0);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.5);
	float fade = (1.0 - along) * (1.0 - along) * clamp(throttle, 0.0, 1.5);
	vec2 q = vec2(atan(v_local.x, v_local.z) * 2.0, v_local.y * 6.0 + TIME * flow);
	vec2 off = vec2(n2(q * 3.0) - 0.5, n2(q * 3.0 + 17.0) - 0.5) * strength * fade * (0.4 + rim);
	ALBEDO = textureLod(screen_tex, SCREEN_UV + off, 0.0).rgb;
	ALPHA = clamp(fade * 4.0, 0.0, 1.0);
}
