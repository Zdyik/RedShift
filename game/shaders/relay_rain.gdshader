// Scrub rain: fine streaks on a few open cylinders that travel with the eye. Nothing falls inside the nearest
// one, so there is no rain under the roof you are standing under. UV.x is metres round, UV.y metres up.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_shelter.gdshaderinc"
uniform vec3 eye_polar;
varying vec3 deck_pos;
uniform float speed = 13.;
uniform float width = .012;
uniform float power = .16;
uniform float gap = .21;
varying float drift;
void vertex(){
	// Project a common crosswind onto each part of the cylindrical sheet.
	drift=-.052*NORMAL.z+.016*NORMAL.x;
	// Transform the four moving shells back into the fixed ring frame.
	// Evaluate the trigonometry per vertex rather than per streak.
	vec2 v=vec2(VERTEX.x,eye_polar.y-VERTEX.y);
	float phi=eye_polar.x+atan(v.x,v.y);
	const float step_rad=.0261799388;
	float y=3809.8-length(v)*cos(phi-round(phi/step_rad)*step_rad);
	deck_pos=vec3(phi*3810.,y,eye_polar.z+VERTEX.z);
}
void fragment(){
	float across=UV.x+UV.y*drift;
	float x=across/gap;
	float id=floor(x);
	float h=hash11(id+gap*70.);
	float len=.21+.52*h*h;
	float y=(UV.y+TIME*speed*(.73+.36*h))/(len*5.)+h*37.;
	float run=fract(y);
	vec2 seed=hash22(vec2(id,floor(y)));
	float w=max(fwidth(across),1e-4);
	float d=abs(fract(x)-.5+(seed.x-.5)*.69)*gap;
	float line=(1.-smoothstep(max(0.,width-w*.5),width+w*.68,d))*min(1.,width*2./w);
	float body=smoothstep(.0,.032,run)*(1.-smoothstep(.043,.224,run));
	float drop=smoothstep(.33,.98,seed.y)*(.62+.64*h);
	vec3 tint=mix(vec3(.62,.81,1.),vec3(1.,.64,.79),smoothstep(.35,.81,vnoise2(vec2(UV.x*.05,TIME*.05))));
	float exposure=1.;
	float extent=market_extent(deck_pos.xz);
	if(extent>0. && deck_pos.y<13. && line*body*drop>0.){
		vec2 roof=market_roof(deck_pos.xz,0.);
		float height=20.*roof.r/max(.001,roof.g);
		exposure-=extent*smoothstep(.12,.86,roof.g)*(1.-smoothstep(height-.06,height+.17,deck_pos.y));
	}
	ALBEDO=tint*line*body*drop*power*1.24*smoothstep(-14.,-4.,UV.y)*(1.-smoothstep(10.,22.,UV.y))*exposure;
}
