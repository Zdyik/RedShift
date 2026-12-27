// Diagnostic overlay for the fixed photo cameras. Forward+, reverse Z.
// Resolve the closest opaque surface, before screen-space water and mist.
shader_type spatial;
render_mode unshaded, fog_disabled, depth_test_disabled, depth_draw_never, cull_disabled;
uniform sampler2D opaque_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float water_line = 0.0;
uniform float audit_range = 45.0;
void vertex() {
	POSITION = vec4(VERTEX.xy,1.,1.);
}
void fragment() {
	float depth = textureLod(opaque_depth,SCREEN_UV,0.).x;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1.,depth,1.);
	vec3 eye = view.xyz / view.w;
	float y = (INV_VIEW_MATRIX*vec4(eye,1.)).y;
	// The terrain water is a single horizontal plane. An opaque point
	// below it is occluded by the water when viewed from above.
	bool submerged = y < water_line && CAMERA_POSITION_WORLD.y > water_line;
	ALBEDO = submerged ? vec3(.72,0.,0.) : (length(eye)<audit_range ? vec3(0.,.72,0.) : vec3(0.,0.,.72));
	ALPHA = 1.;
}
