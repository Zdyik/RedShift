shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;

// Coordinates in the wordmark's padded vector viewBox.
uniform float elapsed = 0.0;
uniform float light_offset = 0.0;
const vec2 BOX = vec2(592.0, 72.0);

void fragment() {
	vec2 p = UV * BOX - 4.0;
	float face = texture(TEXTURE, UV).a;
	float edge = texture(TEXTURE, UV - vec2(0.65, 2.35) / BOX).a;
	float rim = texture(TEXTURE, UV + vec2(0.0, 0.7) / BOX).a;
	float y = clamp((p.y + p.x * 0.009) / 64.0, 0.0, 1.0);
	vec3 pearl = mix(vec3(1.0, 0.98, 0.94), vec3(0.64, 0.72, 0.80), smoothstep(0.0, 0.52, y));
	pearl = mix(pearl, vec3(0.99, 0.99, 1.0), smoothstep(0.48, 0.61, y));
	pearl -= vec3(0.18, 0.14, 0.11) * smoothstep(0.75, 1.0, y);
	float beam = mod(elapsed, 8.5) * 163.0 - 123.0 + light_offset * 96.0;
	float shine = 1.0 - smoothstep(0.0, 73.0, abs(p.x + 0.32 * p.y - beam));
	pearl = mix(pearl, vec3(1.0), 0.88 * shine);
	vec3 side = mix(vec3(0.12, 0.19, 0.25), vec3(0.47, 0.56, 0.66), y);
	vec4 ink = vec4(side, 1.0) * edge;
	ink = mix(ink, vec4(0.89, 0.94, 1.0, 1.0), rim);
	ink = mix(ink, vec4(pearl, 1.0), face);

	float ignition = 1.0 - pow(1.0 - clamp(elapsed / 0.95, 0.0, 1.0), 3.0);
	vec2 d = vec2(abs(p.x - 84.0 - 21.0 * ignition) - 21.0 * ignition, abs(p.y - 31.0) - 2.75);
	float line = 1.0 - smoothstep(-0.65 * fwidth(p.x), 0.65 * fwidth(p.x), max(d.x, d.y));
	float bloom = exp(-length(max(d, vec2(0.0)) * vec2(0.075, 0.16)));
	ink.rgb += vec3(1.0, 0.21, 0.075) * bloom * (0.32 + 0.08 * sin(elapsed * 1.3)) * ignition;
	ink = mix(ink, vec4(1.0, 0.396, 0.29, 1.0), line * smoothstep(0.0, 0.1, ignition));
	COLOR = ink * smoothstep(0.0, 0.48, elapsed);
}
