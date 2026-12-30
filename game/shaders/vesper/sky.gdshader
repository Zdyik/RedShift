shader_type sky;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D night : filter_linear_mipmap, repeat_enable;
void sky(){
	vec3 d = EYEDIR;
	float h = max(d.y,0.);
	vec3 sky_tone = mix(vec3(.133,.21,.247),vec3(.005,.011,.049),smoothstep(.0,.92,h));
	vec2 deck = d.xz/(h+.16);
	float front = fbm2(deck*vec2(1.4,2.71),4);
	float cloud = fbm2(deck*vec2(3.3,6.2)+front*2.7,6);
	float filaments = fbm2(deck*vec2(7.35,13.47)+cloud*1.34,4);
	vec3 moon = normalize(vec3(.086,.653,-1.));
	float arc = length(d-moon);
	vec3 glow = vec3(.31,.63,1.14);
	sky_tone += glow*.42*exp(-arc*5.);
	vec3 right = normalize(cross(moon,vec3(0.,1.,0.)));
	vec2 flat_uv = vec2(dot(d,right),dot(d,cross(right,moon)))/.182;
	vec2 plane = mat2(vec2(.95,-.312),vec2(.312,.95))*flat_uv;
	float ring = length(plane*vec2(.51,2.39));
	float bands = (.21+.16*sin(ring*149.)+.074*sin(ring*41.)) * smoothstep(.69,.71,ring)*(1.-smoothstep(.99,1.,ring));
	if(arc<.185){
		float r = length(plane);
		vec3 n = vec3(plane,sqrt(max(1.-r*r,.0)));
		float day = smoothstep(-.27,.49,dot(n,normalize(vec3(-.67,.63,.017))));
		float storms = fbm2(n.xy*vec2(4.,8.),4);
		float band = .5+.12*sin(plane.y*45.+storms*9.)+.28*storms;
		vec3 body = mix(vec3(.018,.034,.091),vec3(.52,.61,.87)*band,day);
		body += pow(1.-n.z,3.)*vec3(.29,.71,1.);
		sky_tone = mix(sky_tone,body,1.-smoothstep(.994,1.,r));
		if(plane.y>0.) bands*=smoothstep(.994,1.,r);
	}
	sky_tone += glow*bands*step(0.,dot(d,moon));
	float depth = smoothstep(.29,.71,front*.46+cloud*.42+filaments*.21);
	vec3 low = mix(vec3(.109,.106,.142),vec3(.012,.022,.046),depth);
	low += glow*exp(-arc*4.1)*(.32-.29*depth);
	COLOR = mix(sky_tone,low,.18+.79*depth);
	// Keep the planet and weather in the camera view. Only the prefiltered
	// reflection environment gets the panorama's window and luminaire detail.
	if(AT_CUBEMAP_PASS){
		vec3 city = textureLod(night,vec2(SKY_COORDS.x+.137,SKY_COORDS.y),1.).rgb;
		float peak = max(max(city.r,city.g),city.b);
		city *= vec3(.109,.137,.191)/(1.+.027*peak);
		float horizon = 1.-smoothstep(.25,.83,abs(d.y));
		COLOR = mix(COLOR*.77,city,.81*horizon);
	}
}
