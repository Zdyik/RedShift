// Under a bank of low maritime cloud the solar disc is hidden. Preserve
// the photographed structure of the cloud, not the colour of sunset.
#include "res://shaders/planet_weather.gdshaderinc"
#include "res://shaders/air_weather.gdshaderinc"
uniform sampler2D storm : filter_linear, repeat_enable;
uniform sampler2D overcast : filter_linear, repeat_enable;
uniform float coal_cloud = 0.;
const vec3 LUMA = vec3(.2126,.7152,.0722);
float brume_tuft(vec2 ij) {
	vec3 p=fract(ij.xyx*vec3(.1328,.1741,.1283));
	p+=dot(p,p.yzx+22.73);
	return fract((p.x+p.y)*p.z);
}
float brume_curl(vec2 p) {
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(brume_tuft(i),brume_tuft(i+vec2(1.,0.)),f.x),
		mix(brume_tuft(i+vec2(0.,1.)),brume_tuft(i+1.),f.x),f.y);
}
// A wind-sheared underside occludes the photographic cloud deck. Project
// in ground coordinates so it has no polar pinch or panorama seams.
float brume_ceiling(vec3 ray, float clock) {
	vec2 p=ray.xz*(2.77/max(.14,ray.y+.14))+vec2(.023,.009)*clock;
	mat2 warp=mat2(vec2(1.73,1.19),vec2(-1.19,1.73));
	float tuft=0.;
	float gain=.51;
	for(int i=0;i<5;i++){
		float v=brume_curl(p);
		tuft+=gain*v;
		p=warp*p+vec2(v*1.12,5.7);
		gain*=.54;
	}
	return smoothstep(.206,.811,tuft);
}
vec3 surface_sky(vec3 d, bool convolution) {
	float y = max(0.,d.y);
	float longitude = atan(d.x,-d.z)/TAU;
	float latitude = acos(clamp(y,0.,1.))/PI;
	// The high deck moves slowly. The scud below it runs faster across
	// the sun, opening and closing silver gaps over the same water ray.
	// Use the scene clock, not TIME (which would rebake sky IBL per frame).
	float clock = air_seconds(0.);
	vec4 front = planet_weather;
#ifndef WATER_OWN_ENV
	// A district can hold its irradiance map for minutes. Baking a live
	// flash there would leave every covered shop lit until the next bake.
	// Reflected water rays use this same function but are sampled live.
	if(convolution) {
		front = vec4(.24,.0,.88,.0);
		clock = 0.;
	}
#endif
	float cover = smoothstep(.5,.98,front.z);
	float shower = front.x;
	float bank_shift = .00171*clock+.013*shower;
	longitude -= .00047*clock;
	vec3 low = texture(storm,vec2(longitude+.714,latitude*.91+.013)).rgb;
	// A lower cloud deck: move the broken mid-sky down into the narrow
	// strip seen above the terraces. Keep the zenith free of a texture seam.
	float bank_uv = latitude*(.69+.31*(1.-smoothstep(.09,.33,latitude)));
	vec3 veil = texture(overcast,vec2(longitude+.43-bank_shift,bank_uv)).rgb;
	float base = max(.001,dot(low,LUMA));
	float silver = dot(veil,LUMA);
	float trans = smoothstep(.11,.79,base/(.96+base));
	float amount = smoothstep(.08,.96,silver);
	// Superimpose the lower stratum at a different angular scale. Opening
	// up mid-grey values retains the broken edges of the overcast.
	vec3 bank = texture(storm,vec2(longitude-.067,latitude*.985)).rgb;
	float shelf = smoothstep(.27,1.72,dot(bank,LUMA));
	float source = max(0.,dot(d,normalize(vec3(-.58,.56,-.68))));
	float open_sky = pow(source,13.);
	vec3 cloud = mix(vec3(.047,.071,.093),vec3(.269,.315,.352),trans);
	cloud *= (.42+amount*.85)*(.54+.72*shelf);
	cloud *= mix(.58,1.21,smoothstep(.12,.79,trans));
	cloud += vec3(.106,.105,.092)*open_sky*(.31+.79*amount)*(1.-.84*cover);
	// Sky below the horizon is used in the reflection convolution.
	vec3 layer = mix(vec3(.145,.173,.186),cloud*mix(.81,.56,smoothstep(.15,.61,y)),smoothstep(.025,.265,y));
	if(coal_cloud>0.){
		// A lower bank crosses the brighter upper sky. Both strata use
		// measured skylight, including in the cubemap and reflected rays.
		float lower=dot(texture(overcast,vec2(longitude+.09-bank_shift,latitude*.91)).rgb,LUMA);
		float fissure=smoothstep(.26,.79,trans*.62+shelf*.22+amount*.16);
		float rain=smoothstep(.12,.69,lower)*.63+.37*amount;
		float brume=1.-smoothstep(.015,.31,y);
		float edge=pow(max(.0,dot(d,normalize(vec3(-.43,.38,-.79)))),8.);
		float open=fissure*rain;
		vec3 lead=vec3(.020,.032,.037)+vec3(.053,.064,.060)*rain;
		lead+=vec3(.128,.143,.127)*open*(.49+1.16*edge);
		lead+=vec3(.154,.147,.105)*edge*pow(rain,4.)*(.4+.6*fissure);
		// Cool broken light behind the city roofs, including reflection
		// rays. The lower deck partially occludes the bright upper sky.
		float breaklight=pow(max(.0,dot(d,normalize(vec3(.13,.52,-.86)))),9.);
		float scud=smoothstep(.13,.71,trans*.46+rain*.29+.25*shelf);
		lead+=vec3(.109,.156,.197)*breaklight*(.11+.89*scud)*(.82-.45*shower);
		lead=mix(lead,vec3(.104,.132,.131),brume*.78);
		// The wet iron and the visible sky need the same bright edge. A
		// thin, backlit upper deck shows between moving patches of scud.
		// Keep a broad lobe for rough stone and a smaller, much brighter
		// opening for metal highlights. Both are occluded by the front.
		float seam=smoothstep(.15,.90,.32*trans+.26*shelf+.42*rain);
		float passage=mix(.55,brume_ceiling(d,clock),smoothstep(.035,.26,y));
		float aperture=(.23+1.28*seam)*(.36+.64*scud)*(1.-.49*shower)*(.13+.67*passage);
		float soft=pow(source,5.);
		float slit=pow(source,53.)*smoothstep(.18,.76,.45*rain+.55*trans);
		lead+=vec3(.54,.58,.54)*aperture*(.38*soft+.39*open_sky+.81*slit);
		// Diffuse light reaches the opposite side of the street through
		// a thinner layer over the horizon. Preserve the dark high shelf.
		float rim=smoothstep(.0,.22,y)*(1.-smoothstep(.19,.81,y));
		lead+=vec3(.147,.157,.155)*(.31+.69*rain)*(.58*rim+.36*brume+.24);
		lead=mix(lead,vec3(dot(lead,LUMA)),.32)*(.51+.88*passage);
		layer=mix(layer,lead,coal_cloud*.93);
	}
	// The thickest shelf closes the highlights first. Leave the horizon
	// lighter than the zenith. A flash illuminates the broken underside,
	// with broad spill rather than a uniform screen-space exposure jump.
	float head = smoothstep(.0,.44,y);
	float mass = cover*(.41+.30*head+.29*(1.-shelf));
	layer *= vec3(1.)-mass*vec3(.26,.214,.154)-shower*(.079+.155*head);
	float sheet = front.w*(.13+.44*head)*(.39+.67*amount+.62*trans);
	layer += vec3(.72,.824,1.)*sheet*(.61+.53*open_sky);
	if (convolution) {
		layer = mix(layer,vec3(.021,.024,.027),smoothstep(-.08,.31,-d.y));
	}
	return layer;
}
