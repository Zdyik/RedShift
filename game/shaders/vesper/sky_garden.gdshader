// Upper storey planter fascias. Two staggered sprays from the same atlas
// as street trees. Keep cutouts separate from the opaque tower draw.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"
#include "res://shaders/vesper/street_air.gdshaderinc"
uniform sampler2D herbarium : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D mulch : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying flat float narrow;
uniform sampler2D tufts : filter_linear_mipmap_anisotropic,repeat_disable;
varying vec2 metres;
varying flat float salt;
varying flat float rise;
varying flat float side;
varying flat vec3 eye_in_pass;

void vertex() {
	eye_in_pass=IN_SHADOW_PASS ? (VIEW_MATRIX*MAIN_CAM_INV_VIEW_MATRIX[3]).xyz : vec3(0.);
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	salt = hash13(mod(floor(MODEL_MATRIX[3].xyz*4.+.57),768.))*81.;
	side = 1.-abs(NORMAL.y);
	rise = size.y;
	narrow=step(min(size.x,size.z),2.);
	// The bed has a wet soil surface, never a lid over the branches.
	if(NORMAL.y>.5) VERTEX.y=.13/size.y-.5;
	vec3 p = (VERTEX+.5)*size;
	metres = side<.5 ? p.xz : vec2(abs(NORMAL.x)>.5?p.z:p.x,p.y);
	// Warp the foliage geometry, keeping the atlas fixed to it. Forward+
	// can now replay TIME on the previous frame for the velocity buffer.
	if(side>.5 && p.y>.13){
		vec2 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
		vec3 flow=air_wind(world,TIME-.18,3.);
		float ripple=sin(dot(street_phase(world),vec2(37.,21.))+salt-3.61*TIME);
		vec2 bend=flow.xy*(.065+.029*ripple);
		VERTEX.xz+=street_plane(MODEL_MATRIX,bend);
	}
}

vec4 spray(vec2 p){
	float chart=floor(hash12(vec2(floor(p.x),salt))*4.);
	vec2 local=vec2(fract(p.x),1.-clamp(p.y,0.,1.));
	return textureGrad(tufts,(vec2(chart,2.)+.02+.96*local)*.25,dFdx(p)*vec2(.18,-.18),dFdy(p)*vec2(.18,-.18));
}

void fragment(){
	float d=distance(VERTEX,eye_in_pass);
	if(side<.5 || metres.y<.13){
		vec2 soil=metres*.69+salt;
		vec3 compost=texture(mulch,soil).rgb;
		float root=1.-smoothstep(.17,.46,abs(fract(metres.x*2.46)-.5)+.14*vnoise2(soil*5.));
		float shade=.46+.29*vnoise2(soil*4.3)-.129*root;
		ALBEDO=compost*vec3(1.07,.98,.86)*shade;
		AO=shade;
		EMISSION=ALBEDO*vec3(.23,.24,.28);
		ROUGHNESS=.62-.2*planet_weather.y;
	}else{
		// Narrow planters have individual stems and leaves up close.
		if(narrow>.5 && d<26.) discard;
		vec2 p=metres/vec2(.88,rise);
		vec2 garden=metres*vec2(.81,-.81)+salt;
		float px=max(length(dFdx(garden)),length(dFdy(garden)));
		float species=mod(floor(salt*3.71),9.);
		vec3 leaves=patina_repeat(herbarium,species,garden,px);
		p.y*=1.+.49*vnoise2(vec2(p.x*.93,salt));
		p.x+=salt;
		vec4 a=spray(p);
		vec4 b=spray(vec2(p.x*1.17+.49,p.y*1.09));
		vec4 leaf=mix(b,a,smoothstep(.08,.5,a.a));
		float cover=max(a.a,b.a*.94);
		float fine=1.-smoothstep(49.,282.,d);
		float tips=.66+.34*smoothstep(.12,.86,p.y);
		if(cover<tips*mix(.13,.39,fine)) discard;
		vec3 tint=leaf.rgb/max(.001,leaf.a);
		float sun=clamp(tint.r+.36*tint.g,.04,1.);
		vec3 green=mix(vec3(.014,.047,.027),vec3(.117,.224,.056),sun);
		float lush=smoothstep(.12,.84,cover);
		green=mix(green,leaves*(.71+.61*sun),(.57+.31*lush)*(.61+.39*fine));
		ALBEDO=green*(.35+.65*cover)*(.57+.43*p.y);
		EMISSION=ALBEDO*mix(vec3(.23,.37,.59),vec3(.68,.51,.19),tint.b);
		AO=.41+.54*cover;
		ROUGHNESS=clamp(.74-.16*sun-.31*leaves.g-.13*planet_weather.y,.32,.71);
	}
}
