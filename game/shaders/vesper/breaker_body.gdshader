shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/breakwater.gdshaderinc"

uniform vec2 wall_axis;
uniform vec2 wall_limits;
uniform int columns;
uniform bool at_wall;
uniform sampler2D foam_lattice : repeat_enable, filter_linear_mipmap;
uniform sampler2D foam_cells : repeat_enable, filter_linear_mipmap;
uniform vec3 moon_direction;
uniform vec3 moon_colour;

varying vec3 label;
varying vec4 skin; // emergence above sea, rim height, diameter, rupture
varying vec2 aeration;
varying vec3 round_n;

void vertex(){
	vec2 along=vec2(-wall_axis.y,wall_axis.x);
	vec2 anchor=MODEL_MATRIX[3].xz;
	vec2 origin=wall_axis*dot(anchor,wall_axis);
	int count=at_wall?2:6;
	float key=round(dot(anchor,along)/1.5)+float(INSTANCE_ID/count-columns/2);
	float centre=key*1.5;
	float s=centre+1.5*(UV.x-.5);
	float x=s*QUAY_K;
	vec2 eye=vec2(dot(CAMERA_POSITION_WORLD.xz,along),dot(CAMERA_POSITION_WORLD.xz-origin,wall_axis));
	float fade=smoothstep(wall_limits.x,wall_limits.x+.54,s)*(1.-smoothstep(wall_limits.y-.54,wall_limits.y,s));
	// UV.y wraps completely around a section. Its seams meet below
	// the moving sea, the end columns agree with the next strip.
	float angle=TAU*UV.y;
	float side=sin(angle);
	float u=.5-.5*cos(angle);
	vec2 coast=origin+along*s;
	vec3 point=vec3(coast.x,-5.,coast.y);
	skin=vec4(-1.,0.,0.,0.);
	label=vec3(0.);
	aeration=vec2(0.);
	round_n=vec3(.0,1.,.0);
	if(at_wall){
		float age=quay_age(quay_phase(s,TIME));
		float contact=TIME-age;
		float energy=quay_energy(s,contact);
		float jet=float(INSTANCE_ID%2);
		vec2 fan=quay_fan(s,contact);
		vec2 hit=quay_hit(energy,fan);
		float delay=.033+.078*jet-.017*fan.x;
		float duration=hit.x*(.79+.21*jet)-delay;
		float t=max(.0,age-delay);
		float flight=clamp(t/duration,.0,1.);
		float fold=smoothstep(.17,.79,flight);
		float drain=smoothstep(.67,1.09,t/duration);
		fade*=1.-smoothstep(.46*float(columns),.68*float(columns),abs(s-eye.x));
		fade*=1.-smoothstep(30.,57.,length(CAMERA_POSITION_WORLD.xz-anchor));
		if(t>0. && t<duration*1.09 && fade>0.){
			// The inner surge runs down the wall first. The outer crest
			// turns seaward, carrying both its foot and its free edge as
			// it falls. Bend the entire cross section around that edge.
			float reach=hit.y*mix(.29,1.,jet);
			float nose=mix(.075+.073*jet,reach,flight*(1.27-.27*flight));
			float base=mix(.178+.162*jet,.89*reach,drain);
			float advance=u*(.26+.74*u*u);
			float w=sin(428.*x+2.3*contact+6.1*u-4.4*t);
			float eddy=cos(693.*x-4.2*contact-7.*u+5.6*t);
			float rib=.59*w+.41*eddy;
			float cavitation=smoothstep(-.68,.59,.53*fan.y+.26*fan.x+.35*rib);
			float bend=(.44+1.32*jet)*fold*u*u;
			float width=(.136+.145*energy+.032*jet)*(.98+.11*fan.x+.14*rib);
			width*=mix(1.,.58+.29*cavitation,u)*(1.-.47*drain);
			float d=mix(base,nose,advance)+side*width*cos(bend);
			d+=u*(.026*rib-.116*jet*fold*(1.-u));
			d=max(.012,d);
			float slide=u*(.076*fan.y+.031*w-.16*jet*flight);
			vec2 site=coast+wall_axis*d+along*slide;
			float bed=swell(site,TIME).z+quay_level(s+slide,d,TIME);
			float launch=contact+delay;
			float start=swell(coast,launch).z+quay_level(s,.08,launch);
			// Follow a gravity arc between launch and the moving water.
			// Below the crest the feed thins and drains before touchdown.
			float head=max(.0,(start-bed)*(1.-flight)+4.905*t*max(.0,duration-t));
			float flow=fade*smoothstep(.0,.114,t)*(1.-drain);
			float lift=head*(.95+.084*fan.x+.055*fan.y+.136*rib*u);
			float arch=jet*fold*sin(PI*u)*u;
			float rise=lift*(u+.46*arch)+(.126*arch-side*width*sin(bend));
			float y=flow*rise-.117*(1.-u)-.032;
			point=vec3(site.x,bed+y-3.,site.y);
			float tilt=angle-bend;
			round_n=vec3(wall_axis.x*sin(tilt),-cos(tilt),wall_axis.y*sin(tilt));
			skin=vec4(y,u,2.*width*abs(side),smoothstep(.29,.96,flight));
			aeration=vec2(energy,cavitation);
			// Label the material along the rising sheet. Sampling world
			// height here would slide the foam down during the launch.
			label=vec3(s+slide,bed+y-3.7*t*(duration-t),d+.39*jet-.34*t);
		}
	}else{
		float phase=SEA_RIDGE.x*centre+SEA_RATE*TIME+SEA_OFFSET;
		float ridge=floor(phase/TAU)+float(INSTANCE_ID%6)+1.;
		float d=(TAU*ridge-SEA_RIDGE.x*s-SEA_RATE*TIME-SEA_OFFSET)/SEA_RIDGE.y;
		vec2 sd=breaking_site(vec2(s,d),TIME);
		float radius=length(vec3(sd-eye,CAMERA_POSITION_WORLD.y+3.));
		fade*=smoothstep(.54,1.53,radius)*(1.-smoothstep(.44*float(columns),.67*float(columns),radius));
		vec2 travel=-normalize(SEA_RIDGE);
		vec2 dir=along*travel.x+wall_axis*travel.y;
		if(fade>0. && sd.y>.62 && sd.y<15.8){
			float peak=swell(origin+along*sd.x+wall_axis*sd.y,TIME).z+quay_level(sd.x,sd.y,TIME);
			float weight=crest_strength(sd,peak,TIME)*fade;
			// Track the preceding part of the same packet, then lower
			// its leading edge as the peak overtakes the older whitewater.
			vec2 source=sd-FOAM_DRIFT*.29;
			float prior=wind_sea(source.x,source.y,TIME-.29).w;
			float roll=smoothstep(.031,.56,prior);
			float a=sin(86.*x-3.2*TIME);
			float b=cos(227.*x-4.6*TIME+.8*a);
			float finger=.52+.23*a+.16*b+.09*cos(437.*x+2.*TIME+.64*b);
			float scale=weight*(.136+.134*finger)*(.98+.24*roll);
			float ruffle=sin(523.*x-5.4*TIME+5.*u+.8*b);
			float notch=sin(837.*x+9.*u-4.2*TIME);
			float detail=.65*ruffle+.35*notch;
			float bend=(1.06+1.52*roll+.36*finger+.21*detail)*u;
			float width=scale*(.78-.41*u)*(.96+.21*detail+.09*b);
			float ahead=scale*((1.-cos(bend))*(.61+.27*roll)+.16*u-.31);
			ahead+=width*side*cos(bend)+scale*.19*detail;
			float rise=scale*(.82*sin(bend)+.14*u+.27*detail);
			rise-=width*side*sin(bend)+.118*(1.-u)+.024;
			vec2 site=sd+travel*ahead+vec2(-travel.y,travel.x)*(.105*scale*ruffle);
			vec2 p=origin+along*site.x+wall_axis*site.y;
			float bed=swell(p,TIME).z+quay_level(site.x,site.y,TIME);
			float y=mix(bed,peak,smoothstep(.0,.49,u)*weight*.84)+rise;
			// The crest curls down onto the front even if the water
			// immediately underneath has receded into the trough.
			y=mix(y,bed+.016,roll*smoothstep(.69,1.,u)*.81);
			point=vec3(p.x,y-3.,p.y);
			float tilt=angle-bend;
			round_n=vec3(dir.x*sin(tilt),-cos(tilt),dir.y*sin(tilt));
			skin=vec4(y-bed,u,2.*width*abs(side),roll);
			aeration=vec2(weight,finger);
			vec2 trail=site-FOAM_DRIFT*TIME;
			label=vec3(trail.x,y-.23*TIME,trail.y);
		}
	}
	VERTEX=point-MODEL_MATRIX[3].xyz;
}

void fragment(){
	if(skin.x<-.012) discard;
	vec3 face=cross(dFdx(VERTEX),dFdy(VERTEX));
	face*=inversesqrt(max(1e-24,dot(face,face)));
	vec3 n=mat3(INV_VIEW_MATRIX)*face;
	vec3 eye=mat3(INV_VIEW_MATRIX)*VIEW;
	n=faceforward(n,-eye,n);
	vec3 radial=faceforward(round_n,-eye,round_n);
	vec2 st=label.xy+label.z*vec2(.67,.29);
	vec2 cross_uv=label.zy+label.x*vec2(-.34,.51);
	float clump=texture(foam_lattice,st*vec2(.036,.017)).r;
	float eddy=texture(foam_lattice,cross_uv*vec2(.11,.067)+.006*clump).r;
	float grain=texture(foam_lattice,st*.52+.007*eddy).r;
	float cells=texture(foam_cells,cross_uv*1.28+.052*grain).r;
	float pores=texture(foam_cells,st*4.1+.088*eddy).r;
	float lace=1.-smoothstep(.016,.32,cells);
	float rims=1.-smoothstep(.018,.19,pores);
	float bubble=.35*clump+.27*eddy+.23*grain+.15*lace;
	float tear=.38*clump+.31*eddy+.19*grain+.12*lace;
	float rim=smoothstep(.17,.94,skin.y);
	float spent=skin.w;
	// Outside the dense centre the connected rim perforates. Spread
	// the separation across several cell sizes so fins never present a
	// hard triangular skyline. Retain the dark unbroken foot.
	float nucleus=smoothstep(.005,.18,skin.z);
	float fragility=.259+.421*rim+.147*spent-.127*nucleus+.136*(.5-aeration.y);
	// At an overturn the uppermost point is on the outside of the
	// curve, away from its free edge. Break both as the roll starts to fall.
	fragility+=at_wall?smoothstep(.16,.67,skin.x)*(.052+.074*spent)
		:-.064+smoothstep(.091,.35,skin.x)*(.083+.052*spent);
	float coverage=smoothstep(-.131,.21,tear-fragility);
	coverage*=smoothstep(.012,.29,length(VERTEX));
	if(coverage<.046) discard;
	n=normalize(.54*n+.46*radial+.32*vec3(eddy-.5,grain-.5,clump-.5));
	float angle=clamp(dot(eye,n),.0,1.);
	float path=skin.z/max(.29,angle);
	float volume=1.-exp(-4.7*path);
	float fill=smoothstep(.006,.29,skin.x);
	float air=clamp(.24*aeration.x+.42*rim+.23*spent+.19*fill,.0,1.);
	float white=smoothstep(.37,.79,bubble+.26*air-.199+.094*rims);
	float sky=.43+.57*smoothstep(-.69,.93,n.y);
	float lit=.58+.42*fill;
	float light=max(.0,dot(n,moon_direction));
	vec3 ray=reflect(-eye,n);
	float fresnel=.021+.979*pow(1.-angle,5.);
	vec3 water=mix(vec3(.024,.127,.153),vec3(.005,.041,.068),volume);
	// Moonlight crossing the trailing edge of a thinner roll scatters
	// through trapped air before that same edge turns into opaque froth.
	float trans=pow(max(.0,dot(-eye,moon_direction)),3.)*(1.-volume);
	water+=vec3(.009,.097,.104)*air*(.41+.53*sky+.94*trans);
	water+=vec3(.072,.145,.21)*fresnel;
	vec3 foam=vec3(.21,.34,.399)*sky*lit+moon_colour*(.09+.36*light);
	foam*=(.62+.38*air)*(.72+.32*grain+.27*lace+.16*rims);
	foam*=1.-.31*volume*(1.-sky);
	float glint=pow(max(.0,dot(ray,moon_direction)),73.);
	ALBEDO=mix(water,foam,white)+moon_colour*glint*(1.14-.87*white);
	// Draw after the sea. A solid aerated interior occludes its own
	// far side as well as later, individually sorted airborne spray.
	ALPHA=coverage*(.38+.42*volume+.18*white)*smoothstep(-.012,.089,skin.x);
}
