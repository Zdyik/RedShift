// Scrub rain: fine streaks on a few open cylinders that travel with the eye. Nothing falls inside the nearest
// one, so there is no rain under the roof you are standing under. UV.x is metres round, UV.y metres up.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform float speed = 13.;
uniform float width = .012;
uniform float power = .16;
uniform float gap = .21;
void fragment(){
	float x=UV.x/gap;
	float id=floor(x);
	float h=hash11(id+gap*70.);
	float len=.32+.5*h;
	float y=UV.y/ (len*5.)+TIME*speed*(.85+.3*h)/(len*5.)+h*37.;
	float run=fract(y);
	float drop=step(hash12(vec2(id,floor(y))),.55);
	float w=max(fwidth(UV.x),1e-4);
	float d=abs(fract(x)-.5+(hash12(vec2(id,floor(y)+3.))-.5)*.7)*gap;
	float line=(1.-smoothstep(width,width+w,d))*min(1.,width*2./w);
	float body=smoothstep(.0,.05,run)*smoothstep(.2,.1,run);
	vec3 tint=mix(vec3(.55,.75,1.),vec3(1.,.45,.75),smoothstep(.35,.75,vnoise2(vec2(UV.x*.05,TIME*.05))));
	ALBEDO=tint*line*body*drop*power*.8*smoothstep(-14.,-4.,UV.y)*smoothstep(22.,10.,UV.y);
}
