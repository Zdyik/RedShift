// One scene-space rain volume. Close drops use a shutter footprint; beyond
// them a single billboard carries many much fainter, mip-filtered traces.
uniform vec2 rain_drift;
uniform vec2 rain_carrier;
uniform vec3 rain_eye_velocity;
uniform sampler2D rain_grains : filter_linear_mipmap, repeat_disable;
uniform sampler2D rain_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D rain_scene : hint_screen_texture, filter_linear, repeat_disable;
uniform vec4 rain_source[8];
uniform vec4 rain_light[8];
uniform vec4 rain_cone[8];
uniform int rain_count;
uniform float budget;
uniform int spray_count;
varying flat vec4 imprint;
varying flat vec4 radiance;
varying flat float rain_depth_m;
varying flat float rain_incline;
const float STREAK=0.;
const float BEAD=1.;
const float SHOWER=2.;
const float SPINDRIFT=3.;
const float FLAKE=4.;
const float SPRAY=5.;

#include "res://shaders/rain_contacts.gdshaderinc"

// Decorrelate successive instance IDs before dividing the volume into
// populations. Keep the full integer ID until the low bits are mixed.
vec3 rain_seed(int id){
	uvec3 x=uvec3(uint(id),371u,947u)*1664525u+1013904223u;
	x.x+=x.y*x.z; x.y+=x.z*x.x; x.z+=x.x*x.y;
	x^=x>>uvec3(16u);
	x.x+=x.y*x.z; x.y+=x.z*x.x; x.z+=x.x*x.y;
	return vec3(x>>uvec3(8u))*(1./16777216.);
}

// Drop velocities vary continuously. A coherent gust changes both the
// position and derivative; do not multiply a varying gust by scene uptime.
void airborne(vec3 seed,vec3 eye,float ticket,out vec3 p,out vec3 speed,
		out float size,out float kind,out float weight){
	bool fine=seed.x<.48;
	kind=fine?SHOWER:STREAK;
	// Remap the selection variate to cover a whole tile in each population.
	vec3 u=vec3(fine?seed.x/.48:(seed.x-.48)/.52,seed.yz);
	bool near_set=u.y<.53;
	vec3 tile=fine?vec3(48.,26.,48.):(near_set?vec3(12.,10.,12.):vec3(24.,18.,24.));
	if(!fine)u.y=near_set?u.y/.53:(u.y-.53)/.47;
	vec3 grain=hash33(vec3(seed.zx,76.));
	size=.16+.84*grain.x*grain.x;
	float fall=fine?5.1+2.9*grain.x:4.25+5.35*sqrt(size);
	vec3 field=u*tile+vec3(rain_drift.x,-TIME*fall,rain_drift.y);
	vec3 d=mod(field-eye,tile)-tile*.5;
	p=d+eye;
	float edge=length(d/tile);
	weight=1.-smoothstep(.36,.495,edge);
	weight*=smoothstep(0.,.048,shower_density()-.952*ticket);
	// The carrier is only a moving coordinate frame. Integrate the
	// difference from local velocity over one short flight, so actual
	// travel and the streak's shutter vector agree even in a wind shadow.
	// Hide the change of anchor between flights. No independent sway.
	float life=fract(TIME*1.16+grain.y);
	float age=(life-.5)/1.16;
	weight*=1.-smoothstep(.425,.5,abs(life-.5));
	vec3 pivot=p-age*vec3(rain_carrier.x,-fall,rain_carrier.y);
	vec2 local_flow=rain_flow(pivot,eye,TIME-age,fall);
	p.xz+=age*(local_flow-rain_carrier);
	speed=vec3(local_flow.x,-fall,local_flow.y);
	float dist=length(p-eye);
	if(fine){
		weight*=smoothstep(4.3,8.2,dist)*smoothstep(.08,.66,planet_weather.x);
	}else if(near_set){
		weight*=smoothstep(.24,.9,dist);
	}
	// Longer wind-swept lanes of denser and thinner rainfall. Survey XZ
	// is rebased by multiples of 192 m, an integer number of wave periods.
	vec2 q=(p.xz-rain_drift)*(.130899694);
	float patchiness=sin(dot(q,vec2(2.,-3.))+.19*TIME)*cos(q.y*2.+q.x+.36*TIME);
	weight*=.84+.31*patchiness;
}

// Only light drops inside a local light volume. The forward scattering
// lobe grows when looking into a lamp. Compress headlights before blending.
vec3 rain_illumination(vec3 p,vec3 view){
	vec3 energy=vec3(0.);
	for(int i=0;i<8;i++){
		if(i>=rain_count)break;
		vec3 to_light=rain_source[i].xyz-p;
		float d2=dot(to_light,to_light);
		float r2=rain_source[i].w*rain_source[i].w;
		if(d2>=r2)continue;
		vec3 l=to_light*inversesqrt(max(.001,d2));
		float atten=1.-d2/r2;
		atten=atten*atten/(1.+d2);
		if(rain_light[i].w>.5){
			float cut=rain_cone[i].w;
			atten*=smoothstep(cut,mix(cut,1.,.52),dot(-l,rain_cone[i].xyz));
		}
		float transmission=clamp(.5-.5*dot(l,view),0.,1.);
		energy+=rain_light[i].rgb*atten*(.39+2.1*pow(transmission,5.));
	}
	return energy/(1.+.44*max(energy.x,max(energy.y,energy.z)));
}

vec4 rain_projection(vec3 p,vec3 eye,vec3 velocity,float kind,float size,
		float weight,vec3 sky,vec3 seed,vec2 corner,mat3 view,mat4 projection,
		float height_px,out vec4 optical,out vec4 stamp,out float depth){
	vec3 delta=p-eye;
	float dist=max(.001,length(delta));
	vec3 center=view*delta;
	depth=-center.z;
	optical=vec4(0.);
	stamp=vec4(kind,seed.xy,0.);
	vec4 culled=vec4(0.,0.,0.,1.);
	if(weight<=.0001 || depth<.08 || abs(center.x)*projection[0][0]>depth+1.4 ||
			abs(center.y)*projection[1][1]>depth+1.4)return culled;
	// A finite shutter leaves a shorter trace when looking along the
	// flow. Bound the axial term on wide lenses, except when looking up
	// or down where the radial projection is the dominant component.
	vec3 travel=view*rain_eye_velocity;
	vec3 v=view*velocity;
	float axial=mix(1.55,9.5,smoothstep(.52,.96,abs(view[1].z)));
	vec2 motion=v.xy-travel.xy+(center.xy/depth)*(clamp(v.z,-axial,axial)-travel.z);
	float span=length(motion);
	vec2 along=span>.005?motion/span:vec2(0.,-1.);
	float pixel=2.*depth/(height_px*abs(projection[1][1]));
	float rate=planet_weather.x;
	float diameter;
	float extent;
	float alpha;
	float flash=planet_weather.w;
	vec3 source=sky+vec3(.42,.53,.69)*flash;
	if(kind==FLAKE){
		diameter=.009+.019*size+.0017*dist;
		extent=diameter+span*.0018;
		alpha=.96*(.38+.57*size);
		source*=1.48;
	}else{
		vec3 lamp=rain_illumination(p,-delta/dist);
		float peak=max(lamp.x,max(lamp.y,lamp.z));
		source+=lamp*(kind==SHOWER?.46:1.04);
		float lit=smoothstep(.018,.76,peak);
		if(kind==SHOWER){
			stamp.yz=hash22(seed.zx+vec2(13.4,3.1));
			// Angular coverage falls off for a packet seen along its fall.
			diameter=2.78+1.28*seed.y;
			extent=diameter*mix(.38,.89,smoothstep(.1,6.5,span));
			alpha=(.051+.119*rate)*(.69+.41*seed.z)*(.89+.38*lit);
			stamp.w=smoothstep(.42,1.,rate);
		}else if(kind==SPRAY){
			// Centre the patch on the point of contact. Rotate its
			// tangent frame with the lens, including at steep angles.
			vec3 back=-delta/dist;
			vec3 right=abs(back.y)>.9999?vec3(1.,0.,0.):normalize(vec3(back.z,.0,-back.x));
			vec3 up=cross(back,right);
			center+=view*(right*corner.x-up*corner.y)*(2.*size);
			alpha=(.72+.23*seed.x)*(1.+.21*lit);
			stamp.w=seed.z;
			optical=vec4(source,min(.94,weight*alpha));
			return projection*vec4(center,1.);
		}else if(kind==SPINDRIFT){
			along=vec2(0.,-1.);
			diameter=(.11+.24*seed.x)*(.57+.52*rate);
			extent=diameter*(.19+.17*seed.z);
			alpha=(.29+.23*seed.y)*(.82+.47*lit);
			stamp.w=rate;
		}else{
			float bead=float(kind==BEAD);
			float physical=mix(.00068,.00395,size)*(.73+.32*rate);
			// Rasterize a filtered footprint, not a centimetre-wide wire.
			// Spread energy over the circle of confusion close to the lens.
			float blur=1.-smoothstep(.32,bead>.5?1.32:3.3,dist);
			float psf=pixel*(1.85+6.6*blur*blur+.3*bead);
			diameter=sqrt(physical*physical+psf*psf);
			float shutter=mix(.0056,.0128,seed.z)*mix(.83,1.08,rate);
			if(kind==BEAD)shutter*=.32;
			float trace=min(span*shutter,pixel*height_px*.044);
			extent=diameter+trace;
			float coverage=physical/diameter;
			float head=mix(.86,1.31,seed.y);
			alpha=pow(coverage,.65)*head*(.53+.32*size+.32*bead);
			alpha*=1.-.52*blur;
			alpha*=1.+.61*lit;
			stamp.w=smoothstep(1.7,10.,extent/pixel)*(1.-blur);
		}
	}
	center.xy+=corner.x*vec2(along.y,-along.x)*diameter+corner.y*along*extent;
	optical=vec4(source,min(.86,weight*alpha));
	return projection*vec4(center,1.);
}

vec4 rain_sample(vec2 uv,vec2 screen,mat4 inverse_projection){
	vec2 q=uv*2.-1.;
	float kind=imprint.x;
	float shape;
	if(kind==SHOWER || kind==SPINDRIFT){
		vec2 tile=floor(imprint.yz*4.);
		vec2 coord=(uv+tile)*.25;
		vec2 grain=texture(rain_grains,coord).rg;
		vec2 radius=q*vec2(1.,.94);
		float feather=1.-smoothstep(.26,1.,dot(radius,radius));
		if(kind==SHOWER){
			// Fine unresolved droplets contribute a faint moving veil.
			shape=(grain.r*1.51+.013*imprint.w)*feather;
		}else{
			float mist=(.57+.43*cos(q.x*7.+imprint.y*29.))*smoothstep(.05,.77,uv.y);
			shape=(grain.g*1.61+.051*mist*imprint.w)*feather;
		}
		float z=textureLod(rain_depth,screen,0.).r;
		vec4 hit=inverse_projection*vec4(screen*2.-1.,z,1.);
		float behind=-hit.z/max(.000001,hit.w)-rain_depth_m;
		shape*=smoothstep(.0,kind==SHOWER?.71:.13,behind);
	}else if(kind==SPRAY || kind==BEAD){
		// The water borrows colour from the road and lamps. Keep both
		// the dark side and the narrow glint on bright reflections.
		vec2 mask;
		if(kind==SPRAY){
			mask=contact_sheet(q,imprint.yzw,rain_incline);
		}else{
			float ball=1.-smoothstep(.02,.9,dot(q,q));
			vec2 facet=q+vec2(.23,-.34);
			mask=vec2(ball,ball*exp(-6.*dot(facet,facet)));
		}
		if(mask.x+mask.y<.002)return vec4(.0);
		vec2 texel=1./vec2(textureSize(rain_scene,0));
		vec2 bend=vec2(q.x,-q.y)*clamp(3.8/rain_depth_m,1.,7.);
		vec3 road=textureLod(rain_scene,screen+texel*bend,.0).rgb;
		float silver=clamp(mask.y/max(.01,mask.x),.0,1.);
		vec3 liquid=road*(.43+.46*silver)+radiance.rgb*(.12+1.63*silver);
		return vec4(liquid,min(.88,radiance.a*(.91*mask.x+1.12*mask.y)));
	}else if(kind==FLAKE){
		shape=1.-smoothstep(.06,1.,length(q));
	}else{
		// Oscillation produces displaced glints within the exposure, with
		// different phase per drop. The thin ends fade on both sides.
		float phase=imprint.y*TAU;
		float contour=sin(q.y*(3.1+imprint.z*4.2)+phase);
		float lateral=q.x+.14*contour*imprint.w;
		float ridge=exp(-3.2*lateral*lateral);
		float profile=1.-smoothstep(.41,1.,abs(q.y));
		float glint=1.-smoothstep(.0,.24,abs(q.y-(imprint.z-.5)*1.3));
		float glimmer=.58+.28*contour*contour+.51*glint;
		shape=ridge*mix(1.-smoothstep(.0,1.,abs(q.y)),profile*glimmer,imprint.w);
	}
	return vec4(radiance.rgb,min(.9,shape*radiance.a));
}
