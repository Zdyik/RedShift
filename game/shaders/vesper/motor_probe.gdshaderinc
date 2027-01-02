// Glass Market, six square views from the road without cars or people.
// Order and 94 degree aperture match tests/vesper_motor_probe.gd.
uniform sampler2D motor_market : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D motor_upper : source_color, filter_linear_mipmap, repeat_disable;
// A drop subtends less than one pixel long before a car leaves the
// foreground. Keep its integrated specular return as the cap itself fades.
float motor_dew(vec2 metres,float pixel,vec4 caps,float seconds){
	float wet=planet_weather.y*(1.-smoothstep(.004,.01,pixel));
	if(wet<.005)return .0;
	vec4 drops=pinned_rain(metres+.754,pixel*.73,seconds,.029,81.2);
	vec2 tilt=drops.xy-vec2(-.24,.31);
	float crescent=exp2(-dot(tilt,tilt)*4.5);
	float glints=drops.z*(.28+.97*crescent)+caps.z*(.24+.65*abs(caps.x));
	return wet*glints;
}
vec3 motor_face(sampler2D atlas,vec3 dir,float lod){
	vec3 a=abs(dir);
	vec2 face,uv;
	if(a.z>=a.x && a.z>=a.y){
		face=dir.z<.0?vec2(0.):vec2(2.,0.);
		uv=vec2(-sign(dir.z)*dir.x,-dir.y)/max(.001,a.z);
	}else if(a.x>=a.y){
		face=dir.x>.0?vec2(1.,0.):vec2(0.,1.);
		uv=vec2(sign(dir.x)*dir.z,-dir.y)/a.x;
	}else{
		face=dir.y>.0?vec2(1.,1.):vec2(2.,1.);
		uv=vec2(dir.x,-sign(dir.y)*dir.z)/a.y;
	}
	vec3 sample_color=textureLod(atlas,(face+.5+uv*.4662575)/vec2(3.,2.),lod).rgb;
	// Expand the rolloff of captured emissive windows, not the shadows.
	float peak=max(max(sample_color.r,sample_color.g),sample_color.b);
	return sample_color*(.86+peak*peak*(2.3+5.4*peak*peak));
}

vec3 market_lane(vec3 ray,vec3 point,float lod){
	// Parallax box at the kerbs. Blend two adjacent sections along the
	// traffic flow. Six full periods fit a 192 metre floating-origin cell.
	float lane=mod(point.z-47.,32.);
	float wall=(12.33-sign(ray.x)*clamp(point.x,-11.,11.))/max(abs(ray.x),.01);
	float floor_hit=point.y/max(-ray.y,.001);
	float hit=clamp(min(wall,floor_hit),.1,47.);
	vec3 dir=ray*hit+vec3(clamp(point.x,-11.,11.),point.y-1.37,.0);
	// Only the shopfronts should sweep quickly past the painted surfaces.
	float speed=mix(.15,.82,smoothstep(-.57,-.08,ray.y)*(1.-smoothstep(.36,.96,ray.y)));
	dir.z+=lane*speed;
	vec3 first=motor_face(motor_market,dir,lod);
	dir.z-=32.*speed;
	return mix(first,motor_face(motor_market,dir,lod),smoothstep(.0,32.,lane));
}

vec3 motor_env(vec3 ray,vec3 world,float deck,float rough,float pixel){
	vec2 q=mod(world.xz+96.,192.)-96.;
	float swap=smoothstep(-3.6,3.6,abs(q.x)-abs(q.y));
	float elevated=smoothstep(2.,14.,deck);
	float lod=clamp(.39+rough*5.23+log2(1.+pixel*85.),.65,4.72);
	vec3 pt=vec3(q.x,clamp(world.y-deck,.06,3.7),q.y);
	vec3 stack=vec3(.0);
	if(elevated>.0){
		// Upper carriageway. The underside of the next deck shades the
		// glass, with open sky visible across the outer lanes.
		vec3 span=ray*8.;
		span.y+=pt.y-1.37;
		span.z+=.83*sin(pt.z*.392699);
		vec3 bridge=motor_face(motor_upper,span,min(4.,lod));
		stack=1.54*bridge+.29*night_reflection(ray,world,rough);
		if(elevated>=1.)return stack;
	}
	vec3 ns=vec3(.0),ew=vec3(.0);
	if(swap<1.)ns=market_lane(ray,pt,lod);
	if(swap>.0)ew=market_lane(vec3(ray.z,ray.y,-ray.x),vec3(pt.z,pt.y,-pt.x),lod);
	vec3 street=mix(ns,ew,swap);
	return mix(street,stack,elevated);
}
