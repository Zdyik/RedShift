shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform float strength = 1.;

void vertex() {
	// Expand a centreline to a constant visual width under orthographic zoom.
	vec3 p = (MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec2 tangent = normalize((MODELVIEW_MATRIX*vec4(NORMAL,0.)).xy + .000001);
	p.xy += vec2(tangent.y,-tangent.x)*UV.y*.0026/PROJECTION_MATRIX[1][1];
	POSITION = PROJECTION_MATRIX*vec4(p,1.);
}
void fragment() {
	ALBEDO = vec3(.34,.42,.5);
	ALPHA = (1.-smoothstep(.03,1.,abs(UV.y))) * .23 * strength;
}
