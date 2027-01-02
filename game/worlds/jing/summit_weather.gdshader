shader_type spatial;
render_mode unshaded, cull_front, blend_mix, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/air_field.gdshaderinc"
#include "res://shaders/air_weather.gdshaderinc"

uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D vapour : filter_linear, repeat_enable;
uniform sampler3D billows : filter_linear, repeat_enable;
uniform int hour = 0;
uniform vec3 sun_dir;
uniform bool fine = true;

// x,y,z are radii in metres. w is the local effect: sea, collar, wisp, incense.
instance uniform vec4 size_kind;
instance uniform vec4 scatter_data;
varying vec3 local_exit;
varying flat vec3 eye;
varying flat vec2 current;
varying flat vec3 drift;
varying flat float seconds;
varying flat float swell;

void vertex(){
	local_exit=VERTEX;
	eye=CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz;
	seconds=air_seconds(TIME);
	float phase=scatter_data.z;
	vec3 gust=air_wind(MODEL_MATRIX[3].xz,seconds*.53-phase,0.);
	current=air_current(0.)+.26*gust.xy;
	// Don't multiply a changing direction by world age. The large bank
	// advances steadily while the small eddies can respond to fresh wind.
	vec2 travel=prevailing_wind(0.)*seconds+current*(1.48*sin(seconds*.35+phase)+2.72*cos(seconds*.19+phase));
	drift=vec3(travel.x,.43*sin(.23*seconds+phase),travel.y);
	swell=.64*sin(seconds*.043+phase)+.36*cos(.119*seconds-phase);
}

float field(vec3 p){
	vec3 i=floor(p);
	vec3 f=fract(p);
	f=f*f*(3.-2.*f);
	vec2 uv=i.xy+f.xy+vec2(37.,17.)*i.z;
	vec2 zw=textureLod(vapour,(uv+.5)/256.,0.).rg;
	return mix(zw.x,zw.y,f.z);
}

// A rounded mass, a smaller billow and its sunward occluder are sampled
// from the same 3D field as the upper islands. The domain follows local
// metres on the summit, never a screen coordinate or the rebase delta.
vec2 cloud_density(vec3 p,vec3 q,float freq,float drift_scale,float haze){
	vec3 pos=(p-drift*drift_scale)*vec3(1.,1.37,.93)*freq+scatter_data.z;
	float eddy=field(pos*3.62+vec3(2.73,0.,14.));
	pos+=vec3(.093,.138,.071)*(eddy-.5);
	vec2 cloud=textureLod(billows,pos,0.).rg;
	float rise=q.y+.29*q.x-.09*q.z+.66*(eddy-.49)-swell*.103;
	float level=1.-smoothstep(.25,.95,abs(rise));
	float fill=.87*cloud.x+.21*cloud.y+.18*eddy+.16*level-.762+haze;
	float edge=1.-smoothstep(.37,1.,dot(q,q));
	if(fill<=-.096||edge<=0.)return vec2(0.);
	float d=smoothstep(-.096,.139,fill)*edge*level;
	float shadow=textureLod(billows,pos+sun_dir*.079,0.).r;
	float light=clamp(.47+1.53*(cloud.x-shadow)+.33*rise+.11*level-1.03*fill,.05,1.);
	if(fine){
		float above=textureLod(billows,pos+sun_dir*.175,0.).r;
		float screen_height=abs(rise+sun_dir.y*.43);
		float obstruction=smoothstep(.34,.74,above-.23*screen_height);
		light*=1.-.43*obstruction*level;
	}
	return vec2(d,light);
}

// The plume is narrow at the bronze lip, winds around itself and separates
// into broad torn wisps. Use real metres so it rises through the handles
// from every angle and cannot be seen through the opaque metal.
vec2 incense(vec3 p){
	float h=p.y+size_kind.y;
	float age=h/(2.*size_kind.y);
	float turn=h*1.54-seconds*1.6;
	vec2 curl=vec2(sin(turn),cos(turn*.83+.73));
	vec2 offset=p.xz-current*h*(.04+.024*h)-curl*(.067+.124*h);
	vec3 adv=vec3(offset.x,h-seconds*1.2,offset.y);
	float base=field(adv*.81);
	float fray=field(adv.yzx*2.43+base*.57);
	offset+=vec2(base-.53,fray-.49)*(.54+.32*h);
	// Long smoke filaments leave different points along the heated rim.
	// Their eddies meet as the plume cools; a continuous core would read
	// as a steam vent instead of slowly smouldering incense.
	float spread=.138+.064*h;
	vec2 swirl=vec2(.57*cos(turn*.51),.35*sin(turn*.69));
	vec2 arm=offset-swirl;
	vec2 tail=offset+.7*swirl;
	float strand=exp(-dot(arm,arm)/(spread*spread));
	strand+=.67*exp(-dot(tail,tail)/(spread*spread*1.28));
	strand+=.09*exp(-dot(offset,offset)/(.49+.22*h));
	float d=(.29+.89*smoothstep(.26,.79,.56*base+.44*fray))*strand;
	d*=smoothstep(.0,.31,h)*(1.-smoothstep(.17,.96,age));
	return vec2(d,.65+.39*base+.19*fray);
}

void fragment(){
	vec3 ray=normalize(local_exit-eye);
	vec3 origin=eye/size_kind.xyz;
	vec3 slope=ray/size_kind.xyz;
	float a=dot(slope,slope);
	float b=dot(origin,slope);
	float discriminant=b*b-a*(dot(origin,origin)-1.);
	if(discriminant<=0.)discard;
	float start=max(.08,(-b-sqrt(discriminant))/a);
	float z=textureLod(depth_map,SCREEN_UV,.0).r;
	vec4 screen=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float stop=min((-b+sqrt(discriminant))/a,length(screen.xyz)/max(.00001,screen.w));
	if(stop<=start)discard;
	int mode=int(size_kind.w+.5);
	bool plume=mode==3;
	bool wisp=mode==2;
	float overcast=planet_weather.z;
	float damp=hour==3?.071:hour==0?-.022:hour==2?.023:0.;
	float haze=damp+.039*swell+.083*overcast;
	float freq=mode==0?.0034:mode==1?.0054:.017;
	float motion=mode==0?1.89:mode==1?1.23:.71;
	float extinction=scatter_data.w;
	int count=plume?(fine?34:21):wisp?(fine?10:6):mode==0?(fine?21:13):(fine?15:9);
	float step_len=(stop-start)/float(count);
	float alpha=0.;
	float energy=0.;
	float side_light=pow(max(.0,dot(ray,sun_dir)),5.);
	// Preserve legibility when the rider goes through the cloud. The
	// suppression affects only the first few metres along each ray.
	float near_cut=wisp?8.:42.;
	for(int i=0;i<34;i++){
		if(i>=count||alpha>.979)break;
		float dist=start+step_len*(float(i)+.5);
		vec3 p=eye+ray*dist;
		vec3 q=p/size_kind.xyz;
		vec2 sample_d;
		if(plume)sample_d=incense(p)*(1.-smoothstep(.49,1.,dot(q,q)));
		else sample_d=cloud_density(p,q,freq,motion,haze);
		float density=sample_d.x;
		if(!plume)density*=mix(.12,1.,smoothstep(.22*near_cut,near_cut,dist));
		float visible=(1.-alpha)*(1.-exp(-step_len*density*extinction));
		float rim=side_light*.40*(1.-density)*(1.-.75*overcast);
		energy+=visible*(sample_d.y*sample_d.y+rim);
		alpha+=visible;
	}
	vec3 shade=hour==0?vec3(.163,.231,.352):hour==1?vec3(.137,.118,.175):hour==2?vec3(.008,.017,.039):vec3(.223,.317,.386);
	vec3 sun=hour==0?vec3(1.39,1.19,1.03):hour==1?vec3(1.21,.68,.374):hour==2?vec3(.081,.142,.208):vec3(1.09,.787,.611);
	float light=energy/max(.001,alpha);
	vec3 radiance=shade*(.93+.13*side_light)+sun*light*(1.-overcast*.65);
	if(plume){
		float glow=hour==2?.74:hour==1?.39:.19;
		radiance+=vec3(.99,.421,.13)*glow*(1.-smoothstep(.05,.61,(local_exit.y/size_kind.y+1.)*.5));
	}
	float fade=1.-smoothstep(.68,1.,length(eye)/scatter_data.y);
	ALBEDO=radiance+vec3(.24,.31,.44)*planet_weather.w;
	ALPHA=alpha*scatter_data.x*fade;
}
