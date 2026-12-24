// Wind-blown hair ribbons: vertex sway increasing toward the tips, anisotropic-ish sheen.
shader_type spatial;
render_mode cull_disabled;
uniform vec3 col : source_color = vec3(0.86, 0.84, 0.8);
uniform float amp = 0.12;
uniform float seed = 0.0;
void vertex() {
	float k = UV.y * UV.y;
	float t = TIME * 1.7 + seed;
	VERTEX.x += (sin(t + UV.y * 4.0) * 0.6 + sin(t * 2.3 + UV.y * 9.0) * 0.25 + 0.9) * amp * k;
	VERTEX.z += sin(t * 1.3 + UV.y * 5.0) * amp * 0.5 * k;
}
void fragment() {
	float strands = 0.75 + 0.25 * sin(UV.x * 140.0 + seed * 10.0);
	ALBEDO = col * strands * mix(1.0, 0.75, UV.y);
	ROUGHNESS = 0.45;
	SPECULAR = 0.6;
	BACKLIGHT = vec3(0.9, 0.6, 0.35) * 0.6;
	ALPHA = 1.0 - smoothstep(0.85, 1.0, UV.y) * step(0.5, fract(UV.x * 23.0 + seed));
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
