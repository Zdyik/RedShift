// Holographic red-dot reticle: ring with ticks and a centre dot.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled, shadows_disabled;
uniform vec3 col : source_color = vec3(1.0, 0.12, 0.08);
uniform float energy = 4.0;
void fragment() {
	vec2 q = UV - 0.5; float r = length(q);
	float ring = smoothstep(0.03, 0.0, abs(r - 0.32));
	float ticks = (step(abs(q.x), 0.018) * step(0.18, abs(q.y)) + step(abs(q.y), 0.018) * step(0.18, abs(q.x))) * step(r, 0.42);
	float dot_ = smoothstep(0.06, 0.03, r);
	ALBEDO = col * energy * clamp(ring + ticks + dot_, 0.0, 1.0);
}
