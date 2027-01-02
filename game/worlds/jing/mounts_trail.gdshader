shader_type spatial;
render_mode world_vertex_coords, cull_disabled, blend_add, unshaded, depth_draw_never, shadows_disabled;

// NORMAL carries the local path tangent. Face the strip toward the camera,
// including during a steep dive or a side view of the sword.
void vertex() {
	vec3 side = cross(NORMAL,normalize(CAMERA_POSITION_WORLD-VERTEX));
	side = length(side) > .01 ? normalize(side) : INV_VIEW_MATRIX[0].xyz;
	VERTEX += side*(UV.y*2.-1.)*(.048-.019*UV.x);
}

void fragment() {
	float d = abs(UV.y*2.-1.);
	float pixel = max(fwidth(UV.y)*2.,.01);
	float width = max(.16,pixel*.54);
	float core = exp(-d*d/(width*width))*(.16/width);
	float veil = .086*exp(-4.*d*d);
	float falloff = 1.-smoothstep(.04,1.,UV.x);
	ALBEDO = COLOR.rgb;
	ALPHA = (core+.7*veil)*COLOR.a*falloff;
}
