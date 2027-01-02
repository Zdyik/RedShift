shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, shadows_disabled, depth_draw_never;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/rain_transport.gdshaderinc"
#include "res://shaders/rain_optics.gdshaderinc"
#include "res://worlds/jing/avenue_contact.gdshaderinc"

uniform vec2 snow_drift;
uniform vec3 scatter;

float roof(vec2 survey){
	return avenue_top(survey,textureLod(elevation,survey/24.,0.).r);
}

void vertex(){
	int index=INSTANCE_ID-spray_count;
	float id=float(index);
	vec3 seed=rain_seed(abs(index));
	vec3 eye=CAMERA_POSITION_WORLD+vec3(phase_origin.x,0.,phase_origin.y);
	vec3 p,velocity;
	float weight=1.;
	float size=.25+.75*seed.z;
	float kind=STREAK;
	float ticket=(id-1200.)/budget;
	if(index<0){
		vec2 point;
		vec4 hit=contact_event(INSTANCE_ID,eye.xz,point,weight);
		float level=roof(point);
		p=vec3(point.x,level,point.y);
		velocity=vec3(0.);
		weight*=float(level>=0. && level<eye.y);
		if(weight>.0001){
			float film;
			p.y=receiver_height(p-vec3(phase_origin.x,0.,phase_origin.y),CAMERA_POSITION_WORLD,mat3(VIEW_MATRIX),PROJECTION_MATRIX,film);
			vec2 wind=rain_flow(p,eye,TIME,7.6);
			rebound_path(INSTANCE_ID,hit,film,wind,p,weight,velocity,kind,size,seed);
		}
	}else if(id<1200.){
		// One incoming drop, one secondary ejectum and a brief fan of
		// much smaller beads share the same impact time as the water rings.
		vec2 cell=floor(eye.xz*RAIN_GRID)+vec2(mod(id,20.),floor(mod(id,400.)/20.))-10.;
		vec4 hit=rain_event(cell,TIME,true);
		float age=hit.z;
		size=hit.w;
		vec2 aim=(cell+hit.xy)/RAIN_GRID;
		float level=roof(aim);
		if(level>=0.)level=solid_top(vec3(aim.x-phase_origin.x,level,aim.y-phase_origin.y));
		p=vec3(aim.x,level+.008,aim.y);
		weight=rain_event_weight(hit)*float(level>=0.);
		seed=hash33(vec3(hit.xy,floor(id/400.)));
		vec2 wind=rain_flow(p,eye,TIME,6.3+3.4*size);
		if(age<0.){
			velocity=vec3(wind.x,-6.3-3.4*size,wind.y);
			p+=velocity*age;
			weight*=float(id<400.)*(1.-smoothstep(.22,.43,-age));
		}else if(id>=800.){
			kind=SPINDRIFT;
			velocity=vec3(wind.x*.23,.5,wind.y*.23);
			p+=velocity*age;
			p.y+=.041;
			weight*=smoothstep(.32,.86,planet_weather.x)*smoothstep(.0,.028,age)*(1.-smoothstep(.04,.205,age));
		}else{
			kind=BEAD;
			vec2 lateral=(seed.xy-.5)*1.54+.075*wind;
			velocity=vec3(lateral.x,.41+.54*size,lateral.y);
			p+=velocity*age;
			p.y-=4.905*age*age;
			velocity.y-=9.81*age;
			weight*=smoothstep(.0,.013,p.y-level)*(1.-smoothstep(.08,.198,age));
		}
		weight*=1.-smoothstep(4.,6.3,length(aim-eye.xz));
	}else if(planet_wind.z>.0){
		kind=FLAKE;
		float speed=.57+.86*size;
		vec3 span=vec3(24.,18.,24.);
		vec3 field=seed*span+vec3(snow_drift.x,-TIME*speed,snow_drift.y);
		field.xz+=vec2(.25,.32)*sin(vec2(TIME*.87,TIME*1.44)+seed.xy*TAU);
		velocity=vec3(planet_wind.x*.61,-speed,planet_wind.y*.61);
		p=mod(field-eye,span)+eye-span*.5;
		float snow=planet_wind.z;
		weight=smoothstep(.0,.04,snow*(1.5-.5*snow)-.96*(id-1200.)/min(7900.,budget));
		weight*=1.-smoothstep(7.5,11.55,length(p-eye));
		weight*=1.-smoothstep(7.,8.92,abs(p.y-eye.y));
	}else{
		airborne(seed,eye,ticket,p,velocity,size,kind,weight);
	}
	float dist=length(p-eye);
	vec2 d=abs(p.xz-eye.xz);
	float top=max(d.x,d.y)>11.?textureLod(outer_cover,p.xz/48.,0.).r:roof(p.xz);
	if(index>=1200 && dist<10. && p.y<top+3.)top=solid_top(vec3(p.x-phase_origin.x,top,p.z-phase_origin.y));
	// Anchor spray to the contact, not to the cell it crosses mid-flight.
	// A fade intended for airborne drops used to hide the first 3 cm.
	if(index>=0 && kind!=BEAD && kind!=SPINDRIFT)
		weight*=float(top>=0.)*smoothstep(.0,kind==SHOWER?.68:.032,p.y-top);
	weight*=kind==STREAK||kind==SHOWER||kind==FLAKE?smoothstep(.36,1.23,dist):smoothstep(.13,.44,dist);
	p.xz-=phase_origin;
	vec4 lit,mark;
	float depth;
	POSITION=rain_projection(p,CAMERA_POSITION_WORLD,velocity,kind,size,weight,scatter,seed,
			VERTEX.xy,mat3(VIEW_MATRIX),PROJECTION_MATRIX,VIEWPORT_SIZE.y,lit,mark,depth);
	radiance=lit;
	imprint=mark;
	rain_depth_m=depth;
	rain_incline=clamp((eye.y-p.y)/max(.001,dist),.0,1.);
}

void fragment(){
	vec4 sample_rain=rain_sample(UV,SCREEN_UV,INV_PROJECTION_MATRIX);
	ALBEDO=sample_rain.rgb;
	ALPHA=sample_rain.a;
}
