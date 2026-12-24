shader_type spatial;
// One-way canopy glass. Outside faces (normals point out of the hull): dark tinted, mirror-like, with a strong
// fresnel rim, so the glass reads as a solid glazed surface from outside. Inside faces: almost clear with a faint
// blue tint, so you can see out.
render_mode blend_mix, cull_disabled, depth_draw_opaque, specular_schlick_ggx;

uniform vec3 tint_out : source_color = vec3(0.035, 0.06, 0.085);
uniform vec3 tint_in : source_color = vec3(0.55, 0.75, 0.95);
uniform float alpha_out = 0.9;
uniform float alpha_in = 0.07;

void fragment() {
	float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	if (FRONT_FACING) {
		ALBEDO = tint_out;
		METALLIC = 0.85;
		ROUGHNESS = 0.035;
		SPECULAR = 0.9;
		ALPHA = clamp(alpha_out + fr * 0.1, 0.0, 1.0);
		// a thin bright line where the glass meets the light, like a coated canopy
		EMISSION = vec3(0.08, 0.16, 0.22) * fr;
	} else {
		// from inside the glass must not catch sunlight (it read as a grey slab with frame shadows on it):
		// keep it unlit, just a faint tint and a touch of rim
		ALBEDO = vec3(0.0);
		METALLIC = 0.0;
		ROUGHNESS = 0.05;
		SPECULAR = 0.05;
		EMISSION = tint_in * 0.015;
		ALPHA = alpha_in * 0.6 + fr * 0.08;
	}
}
