shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, shadows_disabled;
#include "estuary_level.gdshaderinc"

uniform float cells_per_metre = 12.;

float vertex_level(vec2 cell,vec2 eye,vec2 centre){
	vec2 p=(centre+cell/cells_per_metre)+origin;
	vec4 waves;
	vec2 contact_lift;
	float wake;
	float level=estuary_level(p,distance(p,eye+origin),waves,contact_lift,wake);
	return level+wake;
}

// The clipped waterline follows PlaneMesh triangles (diagonal x+z=1).
// Keep the cell address local until after interpolation weights have
// been found. The absolute bay coordinates would lose millimetres.
float dive_height(vec2 local_xz,vec3 eye,vec3 centre){
	vec2 grid=(local_xz-centre.xz)*cells_per_metre;
	vec2 cell=floor(grid);
	vec2 f=fract(grid);
	float dir=1.;
	if(f.x+f.y>1.){
		cell+=1.;
		f=1.-f;
		dir=-1.;
	}
	float a=vertex_level(cell,eye.xz,centre.xz);
	float b=vertex_level(cell+vec2(dir,0.),eye.xz,centre.xz);
	float c=vertex_level(cell+vec2(0.,dir),eye.xz,centre.xz);
	return centre.y+a+dot(f,vec2(b,c)-a);
}

#define BRUMERE_RECEIVER
#include "res://shaders/dive_medium.gdshaderinc"
