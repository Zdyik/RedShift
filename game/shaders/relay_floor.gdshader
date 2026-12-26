// The street deck: dark polished ceramic in long hexagons, light lines let into it, and the shopfronts
// showing in the polish. Baked street boxes carry metres from the slab's middle in UV (x across the street,
// y along it); the slab is 200 m or so across, so |UV.x| is the distance from the middle of the street.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_quartz.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D asphalt_01_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_01_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D asphalt_01_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D lit_map : filter_linear, repeat_disable, hint_default_black;
uniform vec2 lit_from = vec2(432.,336.);   // metres: how far it reaches back along the street, and where it starts across it
uniform vec2 lit_size = vec2(864.,188.);
uniform float lit_top = 1.2;
uniform float lit_gain = 2.6;
uniform float axis_y = 3760.;
uniform vec3 energy : source_color = vec3(.10,.56,1.);
varying vec3 p;
varying vec3 nl;
void vertex(){ p=VERTEX; nl=NORMAL; }
float thin(float d, float w, float a){ return (1.-smoothstep(w,w+a,abs(d)))*min(1.,w*2./a+.08); }
#include "res://shaders/relay_pools.gdshaderinc"
#include "res://shaders/town_street.gdshaderinc"
void fragment(){
	float z=p.z-430.;
	float s=atan(p.x,axis_y-p.y)*3810.;
	vec2 px=max(vec2(fwidth(z),fwidth(s)),vec2(1e-3));
	float az=abs(z);
	float way=z>0.?1.:-1.;
	Street st=street_face(vec2(s,p.z),px,TIME);
	vec3 c=st.base;
	float joint=st.joint;
	float tone=st.tone;
	float road=st.road;
	// What the scrub leaves is a film on the way to the drains: it shines, it does not darken the plates.
	float water=street_water(vec2(s,p.z));
	water=clamp(water*mix(.34*smoothstep(47.4,49.,az),.30,road)+st.low*.45,0.,1.);
	c*=mix(1.,.82,water);
	vec2 ring=vec2(0.);
	float close=smoothstep(.030,.008,max(px.x,px.y));
	if(close>0.) for(int i=0;i<2;i++){
		vec2 cc=vec2(s,z)/.17*(i==0?1.:.73)+float(i)*4.3;
		vec2 ci=floor(cc);
		float beat=TIME*1.1+hash12(ci+7.);
		vec2 q=fract(cc)-.5-(hash22(ci+floor(beat))-.5)*.45;
		float r=length(q);
		float ph=fract(beat);
		float d=r-ph*.40;
		ring+=q/max(r,.01)*cos(d*60.)*exp(-d*d*520.)*(1.-ph)*(1.-ph)*step(.35,hash12(ci+3.));
	}
	// Light lines: hover lanes with pulses that run the way the lane does, and a steady line at the kerb.
	vec3 glow=st.glow;
	for(int k=1;k<3;k++){
		float at=k==1?46.:86.;
		float d=az-at;
		float run=fract(s/64.*way-TIME*.55);
		float pulse=k==2?.0:pow(run,6.)*smoothstep(1.,.96,run);
		vec3 tint=k==2?vec3(1.,.62,.30):energy;
		float base=k==2?.9:.45;
		glow+=mix(tint,vec3(1.),.3)*thin(d,.022,px.x)*(base*1.6+3.*pulse)+tint*exp(-abs(d)*3.2)*(.012+.16*pulse);
	}
	// The kerb drains. A slot each side, bars across it, and the last rinse on its way back to the cistern.
	float slot=1.-smoothstep(.30,.30+px.x,abs(az-47.6));
	float lipd=(1.-smoothstep(.06,.06+px.x,abs(abs(az-47.6)-.36)));
	float bars=mix(step(.42,fract(s/.16)),.55,smoothstep(.04,.14,px.y));
	float flow=vnoise2(vec2(s*.8-TIME*2.6*way,az*9.))*vnoise2(vec2(s*3.1-TIME*4.1*way,az*17.));
	float sheet=exp(-abs(az-47.6)*.55)*water;
	// The shopfronts in the polish: long soft streaks in shop colours, strongest near the wall.
	float shop=floor(s/12.47);
	float hs=hash12(vec2(shop,way));
	vec3 tint=hs<.4?vec3(1.,.55,.30):(hs<.7?vec3(.30,.70,1.):vec3(1.,.22,.52));
	float bay=smoothstep(.0,.25,fract(s/12.47))*smoothstep(1.,.75,fract(s/12.47));
	vec3 v=(INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz;
	float graze=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	// Distance to the nearest row of shops stays positive past the old rim.
	float row_distance=min(abs(100.-az),min(abs(z-180.),min(abs(z-240.),abs(z-302.))));
	float near=exp(-row_distance*.085);
	glow+=tint*bay*near*(.018+.34*graze)*mix(.27,1.1,water)*(.7+.3*vnoise2(vec2(s*.9,z*.12)))*(1.-.5*joint);
	c=mix(c,vec3(.010,.013,.016),slot*(1.-bars*.55));
	c=mix(c,vec3(.16,.17,.18),lipd*.8);
	glow+=vec3(.30,.75,1.)*slot*(1.-bars)*(.05+.55*smoothstep(.30,.62,flow));
	float plaza=smoothstep(87.,95.,az);
	// What the shops, signs and lamps throw on the ground, worked out beforehand (art/town/ground.py).
	vec2 lm=vec2((s+lit_from.x)/lit_size.x,(p.z-lit_from.y)/lit_size.y);
	vec3 thrown=texture(lit_map,lm).rgb; thrown=thrown*thrown*lit_top;
	vec2 rim=min(lm,1.-lm)*lit_size; float in_=smoothstep(0.,9.,min(rim.x,rim.y));
	glow=mix(glow-st.glow,(glow-st.glow)*.55,in_)+st.glow+c*thrown*in_*lit_gain*(1.-st.metal*.35);
	Mineral marble=stone_face(vec2(s,z),vec2(2.8,1.4),vec3(.071,.085,.104),.58);
	ALBEDO=mix(c,marble.base,plaza);
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float fres=arch_fresnel(dot(NORMAL,VIEW));
	glow+=skylight(reflected,2.56)*(.047+.211*fres)*plaza;
	float film=clamp(water+sheet*.5,0.,1.);
	float grit=vnoise2(vec2(s,z)*14.7);
	float warp=vnoise2(vec2(s,z)*3.1+vec2(TIME*.18,-TIME*.23));
	float relief=mix(grit*.0006,warp*.0022,film);
	relief=mix(relief,marble.relief,plaza*(1.-film));
	NORMAL=bump_dd(VERTEX,NORMAL,relief*close,1.);
	vec3 tx; vec3 tz; street_frame(VERTEX,NORMAL,vec2(s,p.z),tx,tz);
	vec2 lean=mix(st.slope*(1.-plaza),ring*.055*close,film*.85);
	NORMAL=normalize(NORMAL-(tx*lean.x+tz*lean.y));
	METALLIC=mix(st.metal,.0,film);
	ROUGHNESS=mix(st.rough+.10*(grit-.5)*close,.15+.05*warp,film);
	ROUGHNESS=mix(ROUGHNESS,marble.polish,plaza*(1.-film));
	SPECULAR=.5;
	float top=step(.5,abs(dot(normalize(nl),normalize(vec3(-p.x,axis_y-p.y,0.)))));
	EMISSION=glow*top;
	float thick=air_thick(length(VERTEX))*.8;
	EMISSION=mix(EMISSION,air_tint(length(VERTEX)*.075,s),thick);
	ALBEDO*=1.-thick;

	vec2 scan_uv=vec2(s,z)*.42;
	float response=clamp((1.-film)*(1.-plaza)*top*.22*(1.-st.mark),0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(asphalt_01_d,scan_uv).g-0.078;
	ALBEDO*=1.+response*clamp(variation*7.5,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(asphalt_01_n,scan_uv).rg,response*.85);
	float micro_r=texture(asphalt_01_r,scan_uv).r-0.77;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*2.6*micro_r,NORMAL);
}
