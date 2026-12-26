// Plain surfaces on the street that still sit in its air: piers, deck tops, the wall behind the shops.
// Cast slabs underfoot, screwed panels on the uprights.
shader_type spatial;
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
uniform vec3 paint : source_color = vec3(.19,.205,.235);
uniform float rough = .4;
uniform float metal = .3;
uniform float axis_y = 3760.;
varying vec3 p;
varying vec3 side;
varying vec3 ax;
varying vec3 ay;
varying vec3 az;
void vertex(){
	p=VERTEX;
	side=NORMAL;
	mat4 mv=VIEW_MATRIX*MODEL_MATRIX;
	ax=normalize(mv[0].xyz);
	ay=normalize(mv[1].xyz);
	az=normalize(mv[2].xyz);
}
void fragment(){
	vec2 off=vec2(p.x,axis_y-p.y);
	float thick=air_thick(length(VERTEX));
	vec2 chart;
	vec2 cx;
	vec2 cy;
	vec3 along;
	vec3 up;
	relief_project(p,side,mat3(ax,ay,az),NORMAL,VERTEX,chart,cx,cy,along,up);
	float px=max(length(cx),length(cy));
	Relief r=relief_flat();
	float tone=1.;
	if(relief_detail>.5 && px<.24){
		bool ground=side.y>.6;
		Module m=relief_plating(chart,ground?2.4:3.2,.3);
		float wide=min(m.size.x,m.size.y);
		float show=1.-smoothstep(.05,.10,px/wide);
		int layer=ground?PLATE:relief_dress(m.size,m.id,1.);
		vec2 run=vec2(dot(VIEW,along),dot(VIEW,up))/max(dot(VIEW,NORMAL),.18);
		if(show>0.) relief_add(r,relief_show(m,layer,cx,cy,run,px,relief_dither(FRAGCOORD.xy,TIME)),show*(ground?.8:1.));
		if(px<.014) relief_add(r,relief_grain(ground?BLASTED:PEEL,chart,false,.8,cx,cy),.5*(1.-smoothstep(.006,.014,px)));
		tone=mix(1.,.97+.06*m.id,show);
	}
	NORMAL=relief_tilt(NORMAL,along,up,r.slope);
	ALBEDO=paint*tone*mix(1.,r.ao,.6)*(1.-thick);
	ROUGHNESS=relief_rough(filtered_roughness(clamp(rough+r.rough,.05,1.),NORMAL),r);
	METALLIC=metal;
	AO=r.ao;
	AO_LIGHT_AFFECT=.5;
	EMISSION=air_tint(3810.-length(off),atan(off.x,off.y)*4000.)*thick;
}
