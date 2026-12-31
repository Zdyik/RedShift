shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
#include "res://worlds/jing/river_displacement.gdshaderinc"

float river_node_height(vec2 offset,vec2 centre) {
	vec2 tilt, foam, shift;
	return river_displacement(centre+offset+origin,offset,tilt,foam,shift);
}

float dive_height(vec2 local_xz,vec3 eye,vec3 centre) {
	// Invert the plane's spacing, then use its b-c diagonal. Sampling
	// the underlying continuous wave here would leave slivers of air
	// between the near clip plane and each rendered triangle.
	vec2 xz = local_xz-centre.xz;
	vec2 d = abs(xz);
	vec2 i = min(d,vec2(8.))*8.+clamp(d-8.,vec2(0.),vec2(8.))*4.
		+log(1.+max(d-16.,vec2(0.))/.8)/.274573;
	i = floor(i*sign(xz));
	vec2 a = river_node(i), b = river_node(i+1.);
	vec2 uv = (xz-a)/(b-a);
	bool lower = uv.x+uv.y<1.;
	vec2 w = lower ? uv : 1.-uv.yx;
	float h = river_node_height(lower ? a : b,centre.xz)*(1.-w.x-w.y);
	h += river_node_height(vec2(b.x,a.y),centre.xz)*w.x;
	h += river_node_height(vec2(a.x,b.y),centre.xz)*w.y;
	return centre.y+h;
}

#include "res://shaders/dive_medium.gdshaderinc"
