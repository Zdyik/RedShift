shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "condensation.gdshaderinc"

uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shop_floor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cloth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
instance uniform float carriage = 0.;
varying vec2 pane;
varying flat vec2 seed;
varying flat vec3 along;
varying flat vec3 up;

void vertex(){
	pane=VERTEX.zy+.5;
	along=normalize(MODELVIEW_MATRIX[2].xyz);
	up=normalize(MODELVIEW_MATRIX[1].xyz);
	seed=hash22(vec2(INSTANCE_CUSTOM.z*191.,carriage+.37));
}

void fragment(){
	vec2 px=fwidth(pane);
	float pixel=max(px.x,px.y);
	float resolved=1.-smoothstep(.043,.14,pixel);
	vec2 grain=pane+seed*9.33;
	float spots=texture(deposits,grain).r;
	float wash=texture(shop_floor,grain*vec2(.86,.113)).r;
	vec2 border=min(pane,1.-pane);
	float soot=1.-smoothstep(.01,.11+.073*spots,min(border.x,border.y));
	float fog=clamp(.08+.37*spots+.38*wash+.39*soot,.0,.82);
	vec4 bead=vec4(0.);
	if(pixel<.013){bead=pinned_water(grain,.041,pixel,.59+.21*spots,.95);}
	vec2 roll=(pane-.5)*.032+bead.xy*.31;
	NORMAL=normalize(NORMAL+along*(roll.x+.022*wash)+up*roll.y);

	// Recess the curtain, lamp and compartment bulkhead at different
	// depths. The view slides across the interior behind a fixed pane.
	vec2 slope=vec2(dot(VIEW,along),dot(VIEW,up))/max(.38,dot(VIEW,NORMAL));
	vec2 room=pane-slope*.43;
	vec2 curtain=pane-slope*.065;
	float fold=.55+.24*sin(curtain.x*81.+seed.y*11.+curtain.y*1.6)+.12*sin(curtain.x*168.);
	float weave=texture(cloth,curtain*vec2(1.42,.68)+seed).r;
	float drape=abs(curtain.x-.5+.12*(seed.y-.5))+.084*abs(curtain.y-.34);
	float fabric=smoothstep(.0,.051,drape-(.16+.36*seed.x+.012*fold));
	vec2 offset=room-vec2(.54,.81);
	float lamp=length(offset*vec2(1.1,1.43));
	float globe=1.-smoothstep(.053,.119+pixel*.81,lamp);
	float pool=1./(1.+16.*lamp*lamp);
	float seat=1.-smoothstep(.13,.24,room.y-.086*cos(room.x*5.4));
	float lining=.032+.097*smoothstep(.0,.83,room.y)+.48*pool;
	lining*=1.-.86*seat;
	float hanger=(1.-smoothstep(.006,.013+pixel,abs(offset.x)))*step(.052,offset.y);
	float shade=(1.-smoothstep(.011,.019+pixel,abs(offset.y-.052)))*(1.-smoothstep(.093,.125,abs(offset.x)));
	lining*=1.-.83*max(shade,hanger);
	globe*=1.-.97*max(shade,hanger);
	float blind=1.-smoothstep(.0,.021,1.-curtain.y-.44*pow(seed.y,3.));
	float inside=mix(lining+globe*1.37,(.061+.28*fold)*(.76+.66*weave),fabric);
	inside=mix(inside,.117+.092*weave,blind);
	float lit=smoothstep(.11,.3,seed.y)*(.72+.52*seed.x)+.068;
	vec3 glow=vec3(1.,.506,.185)*mix(.178,inside,resolved)*lit*1.81;
	float facing=clamp(dot(VIEW,NORMAL),0.,1.);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	vec3 sky=mix(vec3(.014,.018,.02),vec3(.097,.127,.148),smoothstep(-.17,.36,ray.y));
	vec3 layer=mix(glow,vec3(.179,.103,.039)*lit,fog*.55)*(1.-soot*.72);
	EMISSION=layer*(.43+.57*facing)+sky*(.19+.47*pow(1.-facing,3.))+.39*bead_glint(NORMAL,VIEW,mat3(INV_VIEW_MATRIX),bead);
	ALBEDO=mix(vec3(.032,.046,.05),vec3(.078,.072,.061),fog);
	ROUGHNESS=filtered_roughness(.113+.27*fog,NORMAL);
	SPECULAR=.46;
}
