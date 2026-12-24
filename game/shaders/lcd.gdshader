// Display panel: emits a live SubViewport UI through an RGB sub-pixel mask behind glossy glass.
shader_type spatial;
render_mode cull_back, unshaded;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float energy = 1.6;
uniform vec2 px = vec2(512.0, 320.0);
void fragment() {
	vec3 c = texture(tex, UV).rgb;
	vec2 g = fract(UV * px);
	vec3 mask = vec3(step(g.x, 0.333), step(0.333, g.x) * step(g.x, 0.666), step(0.666, g.x));
	mask = mix(vec3(1.0), mask * 2.2, 0.35) * (0.8 + 0.2 * step(0.12, g.y));
	float vig = smoothstep(0.0, 0.04, UV.x) * smoothstep(1.0, 0.96, UV.x) * smoothstep(0.0, 0.05, UV.y) * smoothstep(1.0, 0.95, UV.y);
	// self-lit panel: cabin lights must never wash it out. A faint view-angle sheen stands in for the glass.
	float sheen = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * 0.06;
	ALBEDO = c * mask * energy * vig + vec3(0.002) + vec3(0.5, 0.6, 0.7) * sheen;
}
