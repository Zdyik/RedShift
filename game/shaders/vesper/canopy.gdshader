shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint : source_color;
void fragment(){
	float spine = smoothstep(.46,.495,abs(UV.x-.5));
	float hem = smoothstep(.968,.978,UV.y);
	ALBEDO = mix(tint*.36,vec3(.025),spine);
	ROUGHNESS = .21;
	METALLIC = .36;
	EMISSION = tint*(hem*2.2+.22*spine);
}
