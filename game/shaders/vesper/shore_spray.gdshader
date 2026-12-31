shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/breakwater.gdshaderinc"

uniform vec2 wall_axis;
uniform vec2 wall_limits;
uniform int columns;
uniform int beads;
varying vec4 froth;

// The launch strip spans only the active seawall. Unlike a uniform
// distribution across the ocean it does not spend spray on calm water.
void vertex(){
	vec2 tangent=vec2(-wall_axis.y,wall_axis.x);
	vec2 anchor=MODEL_MATRIX[3].xz;
	int index=INSTANCE_ID/beads;
	float key=round(dot(anchor,tangent)/1.5)+float(index-columns/2);
	vec3 seed=hash33(vec3(mod(key,128.),float(INSTANCE_ID%beads),53.4));
	float s=1.5*key+1.5*(seed.x-.5);
	float phase=quay_phase(s,TIME);
	float age=quay_age(phase);
	float impact=TIME-age;
	float force=quay_energy(s,impact);
	float fade=1.-smoothstep(float(columns)*.46,float(columns)*.68,abs(s-dot(CAMERA_POSITION_WORLD.xz,tangent)));
	fade*=smoothstep(wall_limits.x,wall_limits.x+.54,s)*(1.-smoothstep(wall_limits.y-.54,wall_limits.y,s));
	fade*=1.-smoothstep(30.,57.,length(CAMERA_POSITION_WORLD.xz-anchor));
	vec2 coast=wall_axis*dot(anchor,wall_axis)+tangent*s;
	vec3 point=vec3(coast.x,-3.,coast.y);
	froth=vec4(0.);
	if(age>.061 && age<1.78 && fade>.001){
		float cycle=floor((phase+.72)/TAU)-7.*floor(s/192.);
		vec3 r=hash33(vec3(67.*seed.xy,cycle));
		bool bounce=hash13(seed)<.28;
		vec2 fan=quay_fan(s,impact);
		vec2 hit=quay_hit(force,fan);
		float delay=bounce?hit.x+.15*(r.z-.39):.068+.178*r.z-.017*fan.x;
		float t=max(0.,age-delay);
		float cluster=step(.39,seed.y);
		float outflow=bounce?.16+1.17*r.x:.21+1.78*r.x;
		vec2 wind=wall_axis*outflow+tangent*((seed.z-.5)*1.96-.26+.21*fan.y);
		float lift=bounce?.75+1.16*force*r.y:(1.78+2.91*force)*(.58+.58*r.y+.066*fan.x);
		vec3 velocity=vec3(wind.x,lift,wind.y);
		float start=bounce?hit.y+.39*(r.y-.5):.082+.26*delay;
		vec2 source=coast+wall_axis*start;
		point.xz=source;
		point.y+=swell(source,impact+delay).z+quay_level(s,start,impact+delay)-.028;
		point+=velocity*t;
		point.y-=4.905*t*t;
		velocity.y-=9.81*t;
		// The column closest to the masonry loses its outward momentum
		// immediately. Droplets cling and drain in vertical streaks while
		// the main fan rebounds into the harbour.
		bool drain=!bounce && r.x<.16;
		if(drain){
			float peel=smoothstep(.01,.15,t);
			point.xz=mix(point.xz,coast+wall_axis*(.015+.031*r.x)+tangent*.091*(seed.z-.5)*t,peel);
			velocity.xz*=1.-peel;
		}
		float alive=smoothstep(.0,.061,t)*(1.-smoothstep(.89,1.43,t));
		alive*=bounce?1.-smoothstep(.23,.43,t):smoothstep(.32,.87,force+.21*r.y);
		// Retire ballistic droplets when they meet the moving wave. Seen
		// from below they used to travel metres past the opaque surface.
		float d=max(dot(point.xz-anchor,wall_axis),0.);
		if(point.y< -4.47)alive=.0;
		else if(point.y< -1.24){
			float surface=-3.+swell(point.xz,TIME).z+quay_level(dot(point.xz,tangent),d,TIME);
			alive*=smoothstep(-.015,.105,point.y-surface);
		}
		alive*=smoothstep(.18,.56,force+r.x*.21);
		float size=mix(.004+.011*seed.z*seed.z,.064+.174*t,cluster);
		if(drain)size*=.56;
		vec2 speed=(mat3(VIEW_MATRIX)*velocity).xy;
		vec2 along=speed/max(length(speed),.0001);
		vec2 plane=VERTEX.x*vec2(along.y,-along.x)*size
			+VERTEX.y*along*(size+(drain?.027:.006)*length(speed)+cluster*(.035+.017*length(speed)));
		point+=mat3(INV_VIEW_MATRIX)*vec3(plane*step(.001,alive),0.);
		point.xz+=wall_axis*max(.009-dot(point.xz-anchor,wall_axis),0.);
		froth=vec4(fade*alive*(.74+.26*force),cluster,seed.y,force);
	}
	VERTEX=point-MODEL_MATRIX[3].xyz;
}

void fragment(){
	if(froth.x<.002) discard;
	vec2 offset=2.*UV-1.;
	float weight=1.;
	if(froth.y>.5){
		// Atomising beads spread with flight time. No luminous
		// camera-facing fog discs, even against a dark seawall.
		vec2 cell=UV*vec2(4.,5.);
		vec2 jitter=hash22(floor(cell)+73.*froth.z);
		float density=1.-smoothstep(.16,1.25,dot(offset,offset));
		weight=density*(.43+.53*jitter.x);
		vec2 r=fract(cell)-.16-.68*jitter;
		offset=r*vec2(8.,5.3)/(.39+.81*jitter.y);
	}
	float edge=1.-smoothstep(.11,1.,dot(offset,offset));
	float core=1.-smoothstep(.0,.46,length(offset-vec2(-.26,-.28)));
	ALBEDO=vec3(0.);
	EMISSION=vec3(.29,.51,.65)*(.45+1.34*core+.39*froth.z);
	ALPHA=froth.x*.81*edge*weight;
}
