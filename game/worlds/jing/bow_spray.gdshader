shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/river_level.gdshaderinc"

uniform int source_kind = 0;
uniform sampler2D foam_film : repeat_enable,filter_linear_mipmap;
uniform vec4 sweep; // signed speed, sailing time, local current x and z
varying vec3 drop_normal;
varying vec4 film; // density, age, edge distance, bead
varying vec3 material_uv;
varying float diameter;

void vertex() {
	bool hull = source_kind==0;
	bool bead = UV.y<0.;
	bool stern = hull && UV.x>1.5;
	float side = 2.*mod(UV.x,2.)-1.;
	float station = floor(UV.x*.5);
	float id = abs(UV.y)-1.;
	// A pressure pulse and its satellites share a launch time and trajectory.
	// Resample only after every drop in this packet has fallen away.
	float group = bead ? floor(id/16.) : id;
	float clock = hull ? sweep.y : TIME;
	vec3 phase = hash33(vec3(group,UV.x+4.39,3.072));
	float period = (hull ? .87 : .64)*(.92+.35*phase.z);
	float cycle = clock/period+phase.y;
	vec3 packet = hash33(vec3(group,UV.x+1.13,floor(cycle)+3.39));
	vec3 seed = hash33(vec3(id+72.12,UV.x+8.74,floor(cycle)+16.53));
	float width = bead ? .72*(seed.z-.5) : .0;
	float span = hull ? (stern ? .072 : .104) : .098;
	float along = clamp(.024+.952*fract(phase.x+.38*packet.x)+span*width,.006,.997);
	float burst = fract(cycle)*period;
	float speed = abs(sweep.x-sweep.w);
	float surge = smoothstep(.71,12.,speed);
	float density = .6+.4*packet.x;
	float rise;
	vec2 drift;
	vec3 root;
	if (hull) {
		// Align the emitter with the actual 2.8-power cut of the hull.
		float front = sign(sweep.x);
		float z = stern ? -1.91-2.03*along : 3.92-2.45*along;
		float gz=abs(z)*.25;
		float chine=mix(.86,1.,.12/(.59+.39*gz*gz*gz));
		float radius = chine*(1.19-.96*pow(gz,2.8));
		root = vec3(side*(radius+.017),stern ? .016 : .041,front*z);
		float shoulder = .66+.34*sin(PI*along);
		rise = (stern ? 2.42 : 2.94)*(.53+.47*surge)*shoulder;
		float spread = stern ? mix(2.12,-.38,along) : 2.47;
		// In the boat's frame water rapidly falls astern. A trailing
		// current reduces the throw. Cross-flow deflects the lee side.
		drift.x = side*spread*(.54+.46*surge)+sweep.z*.62;
		drift.y = (sweep.w-sweep.x)*(stern ? .76 : .49);
		density *= smoothstep(1.,4.,abs(sweep.x));
	} else {
		float bank = station<2. ? -1. : 1.;
		float centre = bank*(mod(station,2.)<.5 ? 13.5 : 35.5);
		float feed = mod(station,2.)<.5 ? 1. : .68;
		vec2 n = normalize(vec2(-1.5,side*2.34));
		vec2 tangent = normalize(vec2(2.34,side*1.5));
		root = vec3(-8.84+2.34*along,.0,centre+side*1.5*along);
		root.xz += n*.046;
		vec2 tilt = vec2(0.), air;
		root.y = max(.006,pier_shape(root.xz,tilt,air)-.016);
		// Pressure turns into lift near the stagnation point, then
		// drains into the fast tangent jet at the outer shoulder.
		rise = feed*(2.15-.69*along);
		drift = feed*(n*(1.12-.69*along)+tangent*(.77+1.41*along));
		density *= feed;
	}
	rise *= .69+.62*packet.z;
	drift *= .79+.36*packet.y;
	if (bead) {
		rise *= .87+.49*seed.y;
		drift += (seed.xz-.5)*(hull ? 1.72 : .94);
	}
	// Follow a finite release, allow its tail to leave the wall, then
	// perforate the head. Each bead has a different free-flight age.
	float release = (hull ? (stern ? .096 : .111) : .221)*(.84+.46*phase.z);
	bool root_jet=!bead && phase.x<(hull?.58:.39);
	float age = burst-(bead ? seed.x : .5)*release;
	// A longitudinal ring is a different release time along the same
	// trajectory, including the attached foot at the hull's waterline.
	// Moving all the rings at a single age made detached round clots.
	float front_fraction=bead?.5:.5-.5*cos(PI*VERTEX.y);
	if(root_jet){
		float pulse=.76+.18*sin(19.*burst+TAU*phase.y)+.13*sin(39.*burst+packet.x);
		age=hull?(.009+.076*pulse*front_fraction):.078*(.83+.31*phase.z);
	}else if(hull && !bead){
		age+=(front_fraction-.5)*release*.21;
	}
	float flight = (rise+sqrt(rise*rise+19.62*root.y))/9.81;
	float t = clamp(age/flight,0.,1.);
	density *= smoothstep(.0,bead ? .023 : .009,age)*(1.-smoothstep(.78,1.,t));
	density *= 1.-smoothstep(period-.068,period,burst);
	if(root_jet)density*=smoothstep(.0,.046,burst)*(.83+.16*sin(21.*burst+phase.x*TAU));
	age = max(0.,min(age,flight));
	vec3 at = root+vec3(age*drift.x,age*(rise-4.905*age),age*drift.y);
	if(hull && root_jet){
		at.x+=side*.036*sin(9.*front_fraction+TAU*packet.x+burst*11.)*front_fraction;
		at.y+=.032*sin(6.*front_fraction+TAU*packet.z+burst*15.)*front_fraction;
		at.z-=.42*age*drift.y;
	}
	drop_normal = vec3(0.);
	vec3 ray = vec3(drift.x,rise-9.81*age,drift.y);
	vec3 axis = normalize(ray+vec3(.0,.0,.0001));
	material_uv=vec3(.0);
	if (bead) {
		float radius = (.0012+.0039*seed.z*seed.z)*min(1.,density*9.);
		diameter=2.*radius;
		float stretch = min(1.34,length(ray)*.135);
		at += radius*(VERTEX+axis*dot(VERTEX,axis)*stretch);
		drop_normal = mat3(MODELVIEW_MATRIX)*(VERTEX-axis*dot(VERTEX,axis)*stretch/(1.+stretch));
	} else {
		float u=VERTEX.y;
		float axial=-cos(PI*u);
		vec2 q=VERTEX.xz*sin(PI*u);
		// Advect an elliptical section along the ballistic centre line.
		// The high pressure foot persists, followed by a neck and a bulb.
		vec3 across=normalize(vec3(axis.z,.0,-axis.x)+vec3(.0001,.0,.0));
		vec3 outflow=cross(axis,across);
		float pinch=smoothstep(.051,.28,t)*exp(-84.*(u-.588)*(u-.588));
		float swell=.91+.19*sin(u*12.1+packet.z*TAU)+.22*exp(-89.*(u-.83)*(u-.83));
		float r=(hull?.041*(.39+.61*surge):.041)*(.61+.79*packet.x);
		r*=smoothstep(.0,.031,age)*(1.-smoothstep(.084,.49,t));
		r*=root_jet?1.07+.16*sin(burst*18.+phase.x*TAU):(hull?.39:.54);
		float stretch=root_jet?1.81:1.+min(1.63,length(ray)*.19)*(1.-smoothstep(.08,.36,t));
		if(hull){
			r*=1.42-.85*front_fraction;
			stretch=.47;
		}
		diameter=1.58*r;
		float bend=.19*sin(u*5.31+phase.x*TAU)+.14*sin(u*13.74+phase.z*TAU);
		q*=swell*(1.-.67*pinch);
		at+=r*(across*(1.17*q.x+bend)+outflow*(.92*q.y)+axis*(axial*stretch));
		if(root_jet)at.y-=hull?.044*(1.-front_fraction):.142;
		vec3 n=across*(q.x/1.17)+outflow*(q.y/.92)+axis*(axial/(hull?4.1:stretch));
		drop_normal=mat3(MODELVIEW_MATRIX)*n;
		density*=1.-smoothstep(.31,.65,t);
		material_uv=packet*29.+vec3(q*.12,u*(hull?.86:.61))+vec3(.0,.03,hull?-4.21:.14)*burst;
	}
	vec3 p = (MODEL_MATRIX*vec4(at,1.)).xyz;
	if (hull) {
		p.y = at.y+.67*level_at(p.xz,0.)+.19*(p.y-at.y);
	}
	VERTEX = (VIEW_MATRIX*vec4(p,1.)).xyz;
	MODELVIEW_MATRIX = mat4(1.);
	density *= smoothstep(.22,1.12,-VERTEX.z)*(1.-smoothstep(18.,54.,-VERTEX.z));
	film = vec4(density,t,VERTEX.y,bead ? 1. : 0.);
}

void fragment() {
	if (film.x<.002) discard;
	float opacity = film.x;
	float white = .81;
	vec3 normal=normalize(drop_normal);
	float dome=clamp(dot(normal,VIEW),.0,1.);
	float rim=(1.-dome)*(1.-dome);
	float body=1.-exp(-diameter*(.3+.7*dome)*22.);
	float glint=.0;
	if (film.w>.5) {
		// An unlit centre transmits the scene. Reflect the bright sky
		// on the upper hemisphere and soften the subpixel silhouette.
		float sky=dot(reflect(-VIEW,normal),VIEW_MATRIX[1].xyz);
		glint=smoothstep(.42,.98,sky);
		white=.14+.29*rim+.56*glint;
		opacity*=(.4+.35*glint+.25*rim)*smoothstep(.02,.51,dome);
	} else {
		vec2 uv=material_uv.xz+material_uv.y*vec2(.57,.36);
		float strand=vnoise2(uv*vec2(7.6,4.3));
		vec4 cells=texture(foam_film,uv+.037*strand);
		float lace=.42*strand+.24*cells.a+.13*cells.r+.19*cells.b+.13*(1.-cells.g);
		float broken=smoothstep(.04,.38,film.y);
		opacity*=mix(smoothstep(.31,.65,lace+.11*body),smoothstep(.43,.78,lace),broken);
		opacity*=.52+.48*smoothstep(.04,.72,dome);
		white=smoothstep(.32,.75,lace+.14*broken-.067*body);
		normal=normalize(normal+vec3(strand-.5,cells.r-.5,cells.a-.5)*(.31+.39*broken));
	}
	NORMAL = normal;
	float up=dot(normal,VIEW_MATRIX[1].xyz);
	ALBEDO=mix(vec3(.034,.133,.126),vec3(.62,.71,.69),white)*(.79+.21*up)*(1.-.19*body);
	EMISSION=vec3(.46,.56,.62)*glint*glint;
	BACKLIGHT=vec3(.11,.24,.25)*(.72+.54*rim-.23*film.w)*(1.-.42*body);
	ROUGHNESS = .106+.19*white-.054*film.w;
	SPECULAR = .32-.12*white+.19*film.w;
	ALPHA = opacity;
}
