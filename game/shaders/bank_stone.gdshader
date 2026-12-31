shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/channel_surface.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform bool canal=false;
varying float waterline;
varying float contact;
uniform sampler2D stone_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D stone_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D vein : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D vein_h : repeat_enable, filter_linear_mipmap;
varying vec3 pebble;
varying vec3 axis;
varying flat vec3 tint;

void vertex(){
	pebble=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec2 turn=INSTANCE_CUSTOM.zw;
	vec2 course=INSTANCE_CUSTOM.xy+mat2(vec2(turn.x,-turn.y),vec2(turn.y,turn.x))*pebble.xz;
	// Keep the triplanar chart in the same (stone-local) basis as axis.
	// Only the wave query follows the rotation of the stone.
	pebble.xz+=INSTANCE_CUSTOM.xy;
	// Actual height on the curved, faceted deck. Dry stones above the
	// lip retain a stain but do not shine like a submerged face.
	float x=course.x;
	float width=canal?6.:2.4+.9*sin(x*.031+1.)+.5*sin(x*.083);
	float centre=canal?430.+31.*sign(course.y-430.):462.+14.*sin(.017*x)+5.*sin(.043*x);
	float shore=width-abs(course.y-centre);
	vec3 gravity;
	vec3 point=deck_position(x,course.y,canal?3990.:3760.,canal?.065:.16,gravity);
	float flow=canal?.49*sign(430.-course.y):.84;
	float ripple=swell(course-vec2(flow*TIME,0.),TIME).x;
	float wave=(canal?.69:1.16)*ripple+1.32*wake_height(point.xz);
	waterline=(canal?.025:.06)+wave*smoothstep(.0,canal?.25:.21,shore);
	contact=smoothstep(-.23,.045,shore);
	axis=NORMAL;
	tint=pow(COLOR.rgb,vec3(2.2));
}
void fragment(){
	// Blend the grain across the clipped faces. In local metres the stream
	// is 60 mm above the pebble pivot, even around the station's curve.
	vec3 p=pebble*.88;
	vec3 w=pow(abs(normalize(axis)),vec3(4.));
	w/=max(dot(w,vec3(1.)),.001);
	vec3 stone=texture(stone_d,p.zy).rgb*w.x+texture(stone_d,p.xz).rgb*w.y+texture(stone_d,p.xy).rgb*w.z;
	vec2 uv=local_chart(p,axis);
	float shade=dot(stone,vec3(.32,.51,.17));
	float level=pebble.y-waterline;
	float film=contact*(1.-smoothstep(.002,.039,level+.047*(shade-.15)));
	float tide=(.33+.67*contact)*(1.-smoothstep(.012,.135,level+.142*(shade-.24)));
	float damp=.66*film+.34*tide;
	vec3 mineral=mix(vec3(shade)*tint*6.1,stone,.74+.19*smoothstep(-.1,.83,axis.y));
	// Small quartz deposits, angular cleavage and yellow-green tide stains.
	vec3 bed=pebble*.47;
	bed.y+=.07*bed.x-.123*bed.z;
	vec3 seam=texture(vein,bed.zy).rgb*w.x+texture(vein,bed.xz).rgb*w.y+texture(vein,bed.xy).rgb*w.z;
	float relief=texture(vein_h,bed.zy).r*w.x+texture(vein_h,bed.xz).r*w.y+texture(vein_h,bed.xy).r*w.z;
	float fracture=1.-smoothstep(.16,.47,relief);
	float silica=smoothstep(.31,.71,seam.g)*smoothstep(.41,.72,relief);
	vec3 exposed=mineral*(.69+.79*seam+.25*relief);
	exposed=mix(exposed,vec3(.346,.327,.304),silica*.49)*(1.-fracture*.43);
	vec3 algae=vec3(.044,.067,.021)*(.36+2.41*shade);
	exposed=mix(exposed,algae,(tide-film*.79)*smoothstep(.1,.26,shade)*.57);
	ALBEDO=exposed*(1.-damp*.43);
	AO=mix(.48,1.,smoothstep(-.045,.16,level));
	AO_LIGHT_AFFECT=.41;
	NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(stone_n,uv).rg,.96-.51*film);
	NORMAL=bump_dd(VERTEX,NORMAL,relief-fracture*.32,.017*(1.-.45*film));
	ROUGHNESS=filtered_roughness(mix(texture(stone_r,uv).r,.175,damp),NORMAL);
	SPECULAR=.28+damp*.16;
}
