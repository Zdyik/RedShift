#include "res://shaders/air_weather.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
uniform sampler2D cloud_bank : filter_linear_mipmap, repeat_enable;
uniform sampler2D dusk : filter_linear_mipmap, repeat_enable;
const vec3 LUMA = vec3(.2126,.7152,.0722);

// Tilt the cloud deck towards the west wind. A single longitude derivative
// at the equirectangular seam would otherwise erase a strip of detail.
vec2 cloud_uv(vec2 plane, float turn) {
	float r = length(plane);
	return vec2(atan(plane.x,-plane.y+.000001)/TAU+turn,atan(r)/PI);
}

vec3 overcast(vec3 d, float t, vec4 front, float haze, float blur){
	float cover=front.z;
	float rain=.72*front.x+.28*haze;
	float h = max(d.y,0.);
	vec2 plane = d.xz/max(.086,h);
	vec2 flow = plane + vec2(-.0073,.0032)*t;
	float irregular = blur>1. ? vnoise2(flow*1.62)-.5 : fbm2(flow*1.62,3)-.5;
	vec2 veil = plane*1.47 + vec2(.36,-.54);
	vec2 deck = plane*1.31 + vec2(-.73,.15);
	// The measured dusk radiance gives the broad light behind the cloud,
	// while the low broken stratus shears past at a different speed.
	vec2 twilight_uv = cloud_uv(veil,.58);
	float twilight = dot(textureLod(dusk,twilight_uv,.55+blur).rgb,LUMA);
	float aperture = smoothstep(.6,3.8,twilight);
	vec2 uv = cloud_uv(deck*(1.+.17*irregular),.927+t*.00045);
	float level = dot(textureLod(cloud_bank,uv,.32+blur).rgb,LUMA);
	float broad = dot(textureLod(cloud_bank,uv,4.45).rgb,LUMA);
	// Clip the solar core of the daylight plate before blue-hour relighting.
	float detail = clamp(min(level,1.03)-min(broad,1.03),-.19,.19);
	float density = smoothstep(.18,.78,level+.87*detail+.17*irregular);
	vec2 lower_uv = cloud_uv(veil+vec2(-.76,.59),.648+t*.00092);
	float lower = dot(textureLod(cloud_bank,lower_uv,.5+blur).rgb,LUMA);
	float wisps = min(1.,lower)-min(1.,dot(textureLod(cloud_bank,lower_uv,4.63).rgb,LUMA));
	float rag = smoothstep(.24,.73,lower+.32*irregular+.063*rain+.65*wisps+.44*(cover-.72));
	float source = pow(max(0.,dot(d,normalize(vec3(.15,.56,-1.)))),7.);
	vec3 clear = vec3(.003,.011,.029)+vec3(.008,.024,.056)*aperture;
	vec3 cloud = mix(vec3(.006,.011,.026),vec3(.037,.058,.108),density);
	cloud += vec3(.065,.097,.148)*source*(.14+density+.9*detail);
	cloud += vec3(.010,.016,.024)*aperture;
	float thickness = smoothstep(.09,.43,level+rain*.065+.05*irregular+.47*(cover-.72));
	vec3 layers = mix(clear,cloud,thickness);
	vec3 base = mix(vec3(.008,.012,.026),vec3(.021,.033,.058),rag);
	layers = mix(layers,base,(.19+.42*cover+.16*rain)*rag);
	layers *= clamp(1.+1.21*detail+1.09*wisps+.42*irregular,.49,1.54);
	// Warm city scatter is strongest below the cloud deck; keep the zenith cool.
	float glow = exp(-3.25*h);
	float east = .5+.5*d.x;
	vec3 scatter = mix(vec3(.024,.041,.079),vec3(.123,.047,.061),east);
	layers += glow*scatter*(.41+.72*rag+.37*density)*(.62+.51*cover);
	// A flash diffuses in the upper bank behind the low scud. The peak
	// follows the same direction as the shadowed light on the street.
	float sheet=max(.0,dot(d,vec3(-.355,.743,.567)));
	sheet*=sheet;
	float flash=front.w*(.067+.76*sheet*sheet*sheet)*(.42+.58*density)*(1.-.66*rag);
	layers+=vec3(.57,.72,1.)*flash;
	vec3 limit = mix(vec3(.043,.063,.116),vec3(.093,.063,.085),east);
	return mix(limit,layers,smoothstep(-.016,.31,d.y));
}
