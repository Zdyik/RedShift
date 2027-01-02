// World-locked impacts. The outer lattice visits every second cell on both
// axes. Inside a few metres fill the three missing parities as well.
// Never include the moving lens or instance index in a drop's trajectory.
const int CONTACT_CELLS=48*48+3*16*16;
uniform vec4 receiver_top[16];
uniform vec4 receiver_axis[16];
uniform int receiver_count;

// The local props move with streamed blocks or vehicles. Test the fixed
// impact point, never the position of an already airborne fragment.
float prop_top(vec3 base,out float film){
	float top=base.y;
	film=.0;
	for(int i=0;i<16;i++){
		if(i>=receiver_count)break;
		vec4 rect=receiver_top[i];
		if(rect.y<=top)continue;
		vec2 d=base.xz-rect.xz;
		vec4 a=receiver_axis[i];
		if(abs(dot(d,a.xy))>a.z || abs(dot(d,vec2(-a.y,a.x)))>a.w)continue;
		top=rect.y;
		film=rect.w*planet_weather.y;
	}
	return top;
}

float solid_top(vec3 base){
	float unused;
	return prop_top(base,unused);
}
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
uniform sampler2D rain_receiver : hint_normal_roughness_texture, filter_nearest, repeat_disable;
#endif

vec4 contact_event(int idx,vec2 eye,out vec2 point,out float weight){
	int tile=idx%CONTACT_CELLS;
	int band=idx/CONTACT_CELLS;
	bool inner=tile>=2304;
	int width=inner?16:48;
	int parity=inner?1+(tile-2304)/256:0;
	vec2 q=vec2(float(tile%width),float((tile/width)%width))-float(width/2);
	vec2 cell=2.*(floor((RAIN_BASIS*eye)*.5)+q)+vec2(float(parity%2),float(parity/2));
	vec4 e=fine_event(cell,TIME);
	// Follow the final portion of the same incoming drop in the gap
	// between successive bursts, without stealing a live rebound.
	if(band==0 && e.z>.173){
		e=fine_event(cell,TIME+.077);
		e.z-=.077;
		if(e.z>=.0)e.z=1.;
	}
	point=transpose(RAIN_BASIS)*(cell+e.xy)/34.;
	float dist=length(point-eye);
	weight=inner?1.-smoothstep(1.48,2.47,dist):1.-smoothstep(5.25,7.61,dist);
	weight*=fine_weight(e.w)*smoothstep(.26,.91,planet_weather.x);
	weight*=float(e.z<(band==0?.117:.202))*(.46+.54*e.w);
	return e;
}

// Refine the catchment with the nearest visible upward-facing receiver.
// First project a height hypothesis, then reproject at the measured height
// to reject hits on unrelated foreground silhouettes. Geometry occluded
// from the lens still uses the world roof mask, never a screen-space grid.
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
bool sample_support(vec3 relative,mat3 view,mat4 proj,out float y,out vec2 finish){
	vec3 p=view*relative;
	y=relative.y;
	finish=vec2(.0);
	if(p.z>=-.08)return false;
	vec4 clip=proj*vec4(p,1.);
	vec2 uv=.5+.5*clip.xy/clip.w;
	if(any(lessThan(uv,vec2(.001))) || any(greaterThan(uv,vec2(.999))))return false;
	float raw=textureLod(rain_depth,uv,0.).r;
	float distance_z=proj[3][2]/max(raw+proj[2][2],.000001);
	float scale=distance_z/(-p.z);
	if(scale<.36 || scale>1.72)return false;
	vec4 data=textureLod(rain_receiver,uv,0.);
	vec3 n=data.rgb*2.-1.;
	float up=dot(n,view[1]);
	if(up<.42)return false;
	y=relative.y*scale;
	float rough=min(data.w,1.-data.w)*(127./60.);
	finish=vec2(up,clamp(rough,0.,1.));
	return true;
}
#endif

float receiver_height(vec3 base,vec3 eye,mat3 view,mat4 proj,out float film){
	float solid=prop_top(base,film);
	if(solid>base.y)return solid;
	float wet=planet_weather.y;
	film=wet*(.09+.39*planet_runoff.x);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	vec3 ray=base-eye;
	if(ray.y>-.035 || length(ray)>8.5)return base.y;
	// A low seed for a step or seat, a higher seed for a bonnet or roof.
	// The height map remains authoritative above awnings and viaducts.
	float y,exact;
	vec2 surface;
	for(int i=0;i<3;i++){
		float lift=i==0?1.32:(i==1?.49:.0);
		if(ray.y+lift>=-.045)continue;
		if(!sample_support(ray+vec3(.0,lift,.0),view,proj,y,surface))continue;
		if(y<ray.y-.11 || y>ray.y+2.25 || y>-.025)continue;
		if(!sample_support(vec3(ray.x,y,ray.z),view,proj,exact,surface))continue;
		if(abs(y-exact)>.034 || exact<ray.y-.10)continue;
		// A rough, porous surface sheds a low spray. A smooth film
		// supports a longer-lived rim and a steeper central rebound.
		film=wet*(1.-smoothstep(.09,.57,surface.y))*smoothstep(.42,.86,surface.x);
		return eye.y+exact;
	}
#endif
	return base.y;
}

// A flaring lip, two independent ballistic splinters and the incident
// streak share the same clock. The release points spread from the lip.
void rebound_path(int idx,vec4 hit,float film,vec2 wind,inout vec3 wp,
		inout float weight,out vec3 speed,out float kind,out float size,out vec3 seed){
	int band=idx/CONTACT_CELLS;
	seed=hash33(vec3(hit.xy*73.,hit.w*89.+float(band)));
	float t=hit.z;
	float power=(.59+.41*hit.w)*(.69+.31*planet_weather.x);
	size=power;
	speed=vec3(.0);
	kind=SPRAY;
	if(t<0.){
		kind=STREAK;
		speed=vec3(wind.x,-4.8-4.1*power,wind.y);
		wp+=t*speed;
		weight*=.57*smoothstep(-.077,-.038,t)*(1.-smoothstep(-.012,.0,t));
		return;
	}
	if(band==0){
		// A short, ragged sheet ejects from the lip. Its foot stays on
		// the receiver; wind carries only the shed droplets away.
		float life=t/(.027+.037*power+.036*film);
		weight*=smoothstep(.0,.005,t)*(1.-smoothstep(.38,1.,life));
		weight*=.55+.57*smoothstep(.06,.74,hit.w);
		wp.xz+=wind*t*.018;
		size=(.038+.034*power)*(.68+.54*seed.x)*(.84+.16*film);
		seed.y=film;
		seed.z=life;
	}else{
		float flight=t-.005-.007*seed.y;
		float azimuth=TAU*seed.x;
		vec2 radial=vec2(cos(azimuth),sin(azimuth));
		float reach=(.43+.93*seed.z)*power*(1.16-.48*film);
		float lift=(.33+.73*seed.y+.43*film)*power;
		vec2 outward=radial*reach+wind*(.044+.064*seed.x);
		float rise=.008*power+flight*(lift-4.905*flight);
		wp.xz+=radial*.009+outward*flight;
		wp.y+=rise;
		speed=vec3(outward.x,lift-9.81*flight,outward.y);
		kind=BEAD;
		size=power*(.38+.57*seed.z);
		weight*=smoothstep(.04,.46,hit.w+.19*film-.16*float(band-1));
		weight*=smoothstep(.0,.008,flight)*smoothstep(.001,.013,rise)
				*(1.-smoothstep(.107,.199,t))*(band==1?1.:.79);
	}
}

// View a flaring sheet of water from the actual inclination of the eye.
// Projecting the two sides separately leaves a crescent at grazing angles,
// an irregular broken ring overhead. Values are in patch half-widths.
vec2 sheet_face(vec3 p,float life,float phase,float film,float filter_w){
	vec2 r=p.xz/max(.001,length(p.xz));
	// Continuous irregularities around the rim. No seam at the back.
	float fold=sin(dot(r,vec2(8.,-13.))+phase);
	float seam=cos(dot(r,vec2(21.,7.))-2.7*phase);
	float tear=sin(dot(r,vec2(-5.,4.))+phase*4.);
	float scallop=.43+.23*fold+.15*seam+.19*tear;
	float height=(.39+.52*film)*(.34+.66*sin(min(life*1.44,1.)*PI));
	float edge=height*(.17+.83*scallop);
	float d=p.y-edge;
	float cover=smoothstep(-filter_w,filter_w,p.y)*(1.-smoothstep(-filter_w,filter_w,d));
	cover*=smoothstep(.04+.53*life,.55+.42*life,scallop);
	float rim=1.-smoothstep(.0,.063+filter_w,abs(d));
	float glint=.29+.71*pow(.5+.5*sin(phase+11.*r.x+5.*r.y+seam),2.);
	return vec2(cover*(.54+.46*film),cover*rim*glint*min(1.,.09/filter_w));
}

vec2 contact_sheet(vec2 uv,vec3 stamp,float inclination){
	float phase=stamp.x*TAU;
	float film=stamp.y;
	float life=stamp.z;
	float w=clamp(fwidth(uv.x)*.57,.009,.21);
	float s=inclination;
	float c=sqrt(max(.0,1.-s*s));
	float radius=.125+(.28+.12*film)*sqrt(life);
	float flare=.44;
	// Local sight line (u, c*v+s*t, -s*v+c*t) intersects
	// x²+z²=(radius+flare*y)². Use the stable quadratic form at
	// the critical angle where the ray is parallel to the wall.
	float z=-s*uv.y;
	float y=c*uv.y;
	float r=radius+flare*y;
	float a=c*c-flare*flare*s*s;
	float b=z*c-flare*s*r;
	float h=uv.x*uv.x+z*z-r*r;
	float disc=b*b-a*h;
	if(disc<=.0)return vec2(.0);
	float q=-b-(b>=.0?1.:-1.)*sqrt(disc);
	vec2 roots=vec2(q/(abs(a)<.0001?.0001:a),h/(abs(q)<.0001?.0001:q));
	vec2 result=vec2(.0);
	for(int i=0;i<2;i++){
		float t=i==0?roots.x:roots.y;
		if(abs(t)>1.1)continue;
		vec3 p=vec3(uv.x,y+s*t,z+c*t);
		result+=sheet_face(p,life,phase,film,w);
	}
	return result*smoothstep(.0,w*.11,disc);
}
