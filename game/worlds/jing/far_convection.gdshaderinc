// Far convection seen beyond the traversable cloud sea. Two separately
// authored profiles retain intricate, optically thin edges at the skyline.
// The blue backing supplies coverage; the original sky never enters the
// lighting. Project onto the far dome, with drift, depth and solar tint.
uniform sampler2D anvil : source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D castle : source_color,filter_linear_mipmap,repeat_disable;

vec3 far_convection(vec3 sky,vec3 dir,vec3 solar,int hour_id,bool blurred){
	if(dir.y<.008 || dir.y>.854)return sky;
	float t=air_seconds(0.);
	vec2 lateral=normalize(dir.xz);
	vec2 normal=vec2(-lateral.y,lateral.x);
	vec2 flow=jing_cloud_eye.xz-vec2(.895,.446)*t*8.3;
	float angle=atan(dir.x,-dir.z)+.27*sin(dot(flow,normal)/5250.);
	float elevation=asin(dir.y)+jing_cloud_eye.y/18600.;
	float shear=.014*sin(angle*4.8+t*.011)+.009*cos(angle*6.7-t*.009);
	elevation+=shear;
	vec2 curl=cloud_sample(vec3(lateral*1.41+vec2(.43,.67),elevation-t*.0012));
	float wind=.009*(curl.g-.5)+.026*(curl.r-.5);
	angle+=wind;
	elevation+=wind*.66;
	float x=fract((angle+.192)/TAU+.5)-.5;
	float kind=abs(x);
	// Split profiles only in their clear margins. The east and west
	// groups have different widths, slopes, depths and light directions.
	vec2 uv=vec2(x*2.67+.52,.979-1.27*elevation);
	bool west=x<0.;
	if(kind>.17){
		float u=fract(x+.5)-.5;
		uv=vec2(west?-(u+.33)*3.31+.5:(u-.33)*3.04+.5,
			west?.931-elevation*1.95:1.007-elevation*1.42);
	}
	if(min(uv.x,uv.y)<.0 || max(uv.x,uv.y)>1.)return sky;
	float level=blurred?2.4:.13;
	vec3 radiograph=kind<.17?textureLod(anvil,uv,level).rgb:textureLod(castle,uv,level).rgb;
	float cloud=smoothstep(.012,.104,radiograph.r+.18*radiograph.g-.043*radiograph.b);
	float edge=min(min(uv.x,1.-uv.x),min(uv.y,1.-uv.y));
	float outer=kind<.17?.17-kind:min(kind-.17,.5-kind);
	cloud*=smoothstep(.002,.044,edge)*smoothstep(.001,.028,outer);
	float diffuse=clamp((.44*radiograph.r+.39*radiograph.g+.17*radiograph.b-.06)*1.13,.0,1.);
	// Thin edges contain the original blue backing. Unmix it before
	// compositing over bright or sun-facing parts of the new dome.
	diffuse=mix(.67,diffuse,smoothstep(.03,.21,radiograph.r));
	float sun=clamp(dot(dir,solar),.0,1.);
	float forward=pow(sun,6.);
	vec3 lower=vec3(.132,.231,.397);
	vec3 upper=vec3(3.51,3.49,3.41);
	if(hour_id==1){
		lower=vec3(.163,.124,.196);
		upper=mix(vec3(1.032,.481,.32),vec3(3.48,1.29,.515),forward);
	}else if(hour_id==2){
		lower=vec3(.004,.009,.025);
		upper=vec3(.043,.077,.156)*(.83+2.08*forward);
	}else if(hour_id==3){
		lower=vec3(.193,.203,.281);
		upper=mix(vec3(1.45,.867,.761),vec3(3.03,1.371,.959),forward);
	}
	vec3 mass=mix(lower,upper,pow(diffuse,1.83));
	mass+=upper*pow(sun,31.)*(.047+.29*diffuse);
	float aerial=mix(.58,.964,smoothstep(.031,.35,dir.y));
	float shade=1.-.78*smoothstep(.33,.97,planet_weather.z);
	float alpha=cloud*shade*aerial;
	return mix(sky,mass,alpha);
}
