// Unit quad, +Z along the path. Its object-space bounds include the entire path.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;
#include "res://shaders/beam_profile.gdshaderinc"
instance uniform vec3 tint = vec3(1.);
instance uniform float gain = 1.;
varying vec2 line_uv;
varying flat float path;
void vertex() {
	vec3 axis = MODELVIEW_MATRIX[2].xyz;
	path = max(.0001,length(axis));
	vec3 center = MODELVIEW_MATRIX[3].xyz;
	vec3 across = cross(axis/path,center);
	if (dot(across,across)<1e-9) across=MODELVIEW_MATRIX[0].xyz;
	vec3 p = center + axis*VERTEX.x;
	float px = 2.*abs(p.z)/(PROJECTION_MATRIX[1][1]*VIEWPORT_SIZE.y);
	float width = max(1.63*px,min(length(MODELVIEW_MATRIX[0].xyz),length(p)*.046));
	line_uv=vec2(.5+VERTEX.x,VERTEX.y*2.);
	VERTEX = p+normalize(across)*width*line_uv.y;
	NORMAL = vec3(0.,0.,1.);
}
void fragment() {
	float u=line_uv.x;
	float edge=min(u,1.-u)*path;
	float axial=smoothstep(0.,min(path*.21,.048),edge);
	float phase=.82+.26*u;
	float px = max(.0001,fwidth(line_uv.y));
	ALBEDO=beam_scatter(tint*2.68,abs(line_uv.y),px,phase*gain*axial,.94,1.);
}
