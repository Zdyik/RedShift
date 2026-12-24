// Heat radiator panel: dark ceramic fins with a faint warm glow (box UVs are in metres).
shader_type spatial;
uniform vec3 glow : source_color = vec3(1.0, 0.38, 0.12);
uniform float energy = 0.6;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float fin = smoothstep(0.38, 0.5, abs(fract(lp.x * 0.25) - 0.5));
	float heat = clamp(0.5 - lp.y / 120.0, 0.0, 1.0);
	ALBEDO = mix(vec3(0.05, 0.05, 0.055), vec3(0.16, 0.15, 0.14), fin);
	ROUGHNESS = 0.55; METALLIC = 0.4;
	EMISSION = glow * energy * heat * (0.15 + 0.85 * (1.0 - fin));
}
