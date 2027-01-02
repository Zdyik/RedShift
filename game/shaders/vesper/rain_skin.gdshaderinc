#include "res://shaders/planet_weather.gdshaderinc"

// Facades facing the wind collect more water than their leeward sides.
float driving_rain(vec3 outer_normal){
	return clamp(.68-.058*dot(outer_normal.xz,planet_wind.xy),.23,1.);
}

// Water on a solid face, in local metres (+Y uphill). XY holds the
// tangent-plane components of the unit cap normal, Z antialiased
// coverage and W the thin, cleared wake left by an earlier drop.
// General references: Lucas Bebber's RainEffect (trail / cleaning radius),
// Lexpartizan's Godot_rain_shader (material masks). Analytic caps allow
// us to share one moving meniscus between refraction and surface shading.
vec4 capillary_cap(vec2 offset,float radius,vec2 shape,float pixel,float weight){
	vec2 q=offset*shape;
	float r=length(q);
	float aa=max(.000042,.68*pixel);
	float covered=(1.-smoothstep(radius-aa,radius+aa,r))*weight*min(1.,radius/aa);
	vec2 micro=q*shape/max(.00018,radius);
	micro*=.87*inversesqrt(max(1.,dot(micro,micro)));
	return vec4(micro,covered,0.);
}

// The head coalesces with pinned drops. Where two convex caps meet,
// opposing normals cancel before the light or transmission is evaluated.
vec4 capillary_join(vec4 a,vec4 b){
	float w=a.z+b.z;
	vec2 tilt=(a.xy*a.z+b.xy*b.z)/max(.0001,w);
	return vec4(tilt,w-a.z*b.z,max(a.w,b.w));
}

vec4 pinned_rain(vec2 metres,float pixel,float seconds,float pitch,float salt){
	if(pixel>=pitch*.31 || planet_weather.x+planet_weather.y<.001)return vec4(0.);
	vec2 p=metres/pitch;
	vec2 tile=floor(p);
	vec3 key=hash33(vec3(tile,salt));
	// A minority stay attached while the pane dries. The others renew
	// only under the shower. Use stable tickets to thin the population.
	bool clings=key.y<.29;
	float cycle=clings?.63:seconds*(.099+.22*key.y)+key.x;
	vec3 rnd=hash33(vec3(tile+73.1,floor(cycle)+salt));
	float age=fract(cycle);
	float strength=smoothstep(.12,.56,key.z)*(1.-smoothstep(.083,.31,pixel/pitch));
	float feed=clings?planet_weather.y:sqrt(planet_weather.x);
	strength*=smoothstep(.0,.12,feed-.88*key.x);
	float release=1.-smoothstep(.93,1.,age);
	// A new hit spreads rapidly, recoils and swells slowly as spray settles.
	float landing=smoothstep(.0,.009,age)*(1.+.26*(1.-smoothstep(.01,.037,age)));
	float full=.049+.134*rnd.z*rnd.z;
	float size=full*(.73+.34*smoothstep(.02,.87,age))*landing;
	vec2 q=fract(p)-.5-(rnd.xy-.5)*(.918-2.36*full);
	vec2 shape=vec2(.93+.21*key.y,1.01-.16*key.x);
	return capillary_cap(q*pitch,size*pitch,shape,pixel,strength*release);
}

// Monotone stick-slip motion: the two sine velocities add to less
// than the mean speed. Head, wake and satellites follow one curved path.
vec4 runnel(vec2 p,float pixel,float seconds,float spacing,float salt){
	if(planet_weather.x<.001)return vec4(0.);
	vec2 cell=vec2(floor(p.x/spacing),salt);
	vec3 seed=hash33(vec3(cell,73.2));
	float phase=seconds*(.12+.31*seed.y)+seed.z*7.;
	float slide=phase+.036*sin(phase*TAU*3.)-.008*sin(phase*TAU*5.);
	float spacing_y=.326+.37*seed.z;
	float y=(fract(p.y/spacing_y+slide+.18)-.18)*spacing_y;
	float turn=seed.z*48.+p.y*28.;
	float x=(fract(p.x/spacing)-.5+.58*(seed.x-.5))*spacing;
	x+=.00235*sin(turn)+.00074*sin(2.52*turn+.16*salt);
	float w=(.003+.0039*seed.x)*(1.+.086*sin(turn*2.3));
	float fade=smoothstep(.075,.32,seed.y)*(1.-smoothstep(.0022,.009,pixel));
	fade*=smoothstep(.0,.12,sqrt(planet_weather.x)-.88*fract(seed.x+seed.z));
	float tail=max(.0,y);
	float wake=exp(-tail*14.)*smoothstep(-.007,.004,y);
	float clear=1.-smoothstep(w*.92,w*2.31+pixel,abs(x));
	float bead=sin(213.*p.y+3.2*sin(turn))*sin(81.*p.y+salt);
	float line=(.00061+w*.43*exp(-tail*22.))*(1.+.58*bead);
	float thinned=1.-smoothstep(.028,.18,tail);
	float split=smoothstep(.09,.66,bead);
	float neck=1.-smoothstep(.0,.017,tail);
	vec4 filament=capillary_cap(vec2(x,.32*line*cos(213.*p.y)),line,vec2(1.),pixel,
		fade*wake*mix(split,1.,max(thinned,neck)));
	vec2 ellipse=vec2(1.+.23*smoothstep(.0,w*2.,tail),mix(.87,.54,smoothstep(-w,w,y)));
	vec4 head=capillary_cap(vec2(x,y),w,ellipse,pixel,fade);
	vec4 body=capillary_join(head,filament);
	body.w=clear*wake*fade;
	return body;
}

vec4 beaded_rain(vec2 m,float pixel,float seconds,float downhill,float coverage){
	if(pixel>.009 || coverage<.001)return vec4(0.);
	vec4 run=vec4(0.);
	if(downhill>.001){
		run=runnel(m,pixel,seconds,.079,9.7);
		if(pixel<.0048){
			vec4 narrow=runnel(m*1.46+.17,pixel*1.46,seconds*.72,.162,52.);
			run=capillary_join(run,narrow);
		}
		run.zw*=downhill;
	}
	vec4 pins=pinned_rain(m,pixel,seconds,.021,3.6);
	if(pixel<.00275){
		// Decorrelate both populations with a rigid rotation in the face.
		mat2 rot=mat2(vec2(.8,.6),vec2(-.6,.8));
		vec4 fine=pinned_rain(rot*m,pixel,seconds,.0087,4.57);
		fine.xy=transpose(rot)*fine.xy;
		pins=capillary_join(pins,fine);
	}
	pins.z*=1.-.98*run.w;
	vec4 result=capillary_join(pins,run);
	result.zw*=coverage;
	return result;
}

// Reconstruct an orthonormal frame from a panel and its upward or
// across direction, including real curved flanks and nonuniform models.
vec3 wet_tilt(vec3 n,vec3 tangent,vec3 uphill,vec2 cap){
	vec3 t=tangent-n*dot(tangent,n);
	t*=inversesqrt(max(1.e-7,dot(t,t)));
	vec3 b=cross(n,t);
	b*=sign(dot(b,uphill));
	return t*cap.x+b*cap.y;
}
