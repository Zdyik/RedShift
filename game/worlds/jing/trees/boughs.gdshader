shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://worlds/jing/trees/branch_wind.gdshaderinc"
#include "res://worlds/jing/trees/branch_cut.gdshaderinc"
#include "res://shaders/grove_light.gdshaderinc"
#include "res://worlds/jing/trees/lamina.gdshaderinc"
uniform sampler2D tufts : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D leaflet : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D leaflet_a : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D maple : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D maple_a : filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 leaf_normal;
varying vec3 dye;
varying float interior;
void vertex(){
	crown_open=sky_visibility(VERTEX_ID,INSTANCE_CUSTOM);
	grove_anchor = MODEL_MATRIX[3].xyz;
	bool distant=INSTANCE_CUSTOM.w<-.5;
	float fade=1.;
	if(distant){
		float dist=length(MAIN_CAM_INV_VIEW_MATRIX[3].xz-MODEL_MATRIX[3].xz);
		float shift=INSTANCE_CUSTOM.x*60.-30.;
		fade=smoothstep(723.,865.,dist+shift)*(1.-smoothstep(2310.,2860.,dist+shift*1.6));
		// Fold smaller lateral sprays continuously before the index
		// change. A narrower viewing angle postpones this transition.
		float lens=max(1.,abs(PROJECTION_MATRIX[1][1])*.61);
		VERTEX+=CUSTOM0.xyz*smoothstep(1260.,1720.,dist/lens);
	}
	float hue=fract(sin(dot(MODEL_MATRIX[0].xz,vec2(97.3,61.1)))*1073.);
	vec2 scatter=fract(MODEL_MATRIX[0].xz*17.14);
	float tall=smoothstep(1.45,8.5,VERTEX.y);
	float radius=length(VERTEX.xz);
	float sunward=smoothstep(.31,2.27,radius);
	interior=clamp(.21+.39*sunward+.14*tall+.32*UV2.y,.28,1.);
	dye=pow(COLOR.rgb,vec3(2.2))*mix(vec3(.66,.79,.94),vec3(1.12,1.03,.74),hue);
	vec3 rest=VERTEX;
	VERTEX.xz+=(scatter-.5)*tall*1.36;
	if(distant) VERTEX*=fade;
	else branch_wind(VERTEX,NORMAL,rest,MODEL_MATRIX,transpose(MODEL_NORMAL_MATRIX),
			MAIN_CAM_INV_VIEW_MATRIX[3].xyz,TIME,0.,UV2.y,0.);
	leaf_normal=MODELVIEW_NORMAL_MATRIX*NORMAL;
	if(IN_SHADOW_PASS && UV2.x>2.5)
		VERTEX+=leaf_shadow_offset(PROJECTION_MATRIX,MODELVIEW_MATRIX,NORMAL);
}
void fragment(){
	vec3 col=dye;
	float shade=interior;
	vec3 n=normalize(leaf_normal);
	float scatter=0.;
	if(UV2.x>5.36){
		// Exposed twig between leaf bases.
		col=mix(vec3(.067,.036,.014),vec3(.135,.101,.036),UV.y);
	} else if(UV2.x>4.5){
		n=blade_normal(VERTEX,VIEW,n,.38);
		bool autumn=UV2.x>5.1;
		float mask=autumn?texture(maple_a,UV,-.26).r:texture(leaflet_a,UV,-.26).r;
		if(mask<.36) discard;
		vec3 plate=autumn?texture(maple,UV,-.34).rgb:texture(leaflet,UV,-.34).rgb;
		float thin=smoothstep(.03,.38,dot(plate,vec3(.29,.63,.08)));
		col=autumn?plate*vec3(.345,.237,.208)*(.75+dye.r*1.13)+dye*(.06+.19*thin):
			plate*mix(vec3(.215,.284,.175),vec3(.45,.45,.25),smoothstep(.05,.31,dye.g))+dye*(.05+.165*thin);
		scatter=(.27+.31*thin)*interior;
	} else if(UV2.x>2.5){
		vec3 bent=blade_normal(VERTEX,VIEW,n,.62);
		vec4 leaf=texture(tufts,UV);
		if(leaf.a<bough_cut(textureQueryLod(tufts,UV).x,UV)) discard;
		vec3 s=leaf.rgb/max(leaf.a,.001);
		float tips=clamp(.93*s.r+.29*s.g,.12,.96);
		float life=clamp(s.b+.11*UV2.y,.03,.94);
		col*=mix(vec3(.79,.98,1.17),vec3(1.36,1.04,.75),life);
		float mottling=clamp((tips-.51)*2.+.59,.23,1.34);
		col*=mottling*interior;
		col*=mix(vec3(.59,.74,.86),vec3(1.06,1.,.83),smoothstep(.13,.89,s.g));
		shade*=.65+.43*tips;
		scatter=(.12+.36*tips)*interior;
		// A stable tilt within the folded spray. Never add a camera-space
		// RGB-like offset to the normal as the player rotates.
		n=normalize(mix(bent,n*sign(dot(bent,n)),.24*tips));
	} else {
		col*=.49+.5*interior;
	}
	NORMAL=n;
	float gloss=.83;
	crown_moisture(crown_open,shade,col,gloss);
	ALBEDO=col;
	SPECULAR=.115;
	ROUGHNESS=gloss;
	BACKLIGHT=col*scatter*vec3(1.09,1.,.74);
	vec2 ambient_terms=vec2(canopy_ambient(shade,crown_open),.42);
	if (crown_open>=0. && grove_light) {
		vec3 local = mat3(INV_VIEW_MATRIX)*VERTEX + (INV_VIEW_MATRIX[3].xyz-grove_anchor);
		ambient_terms=grove_ambient(ambient_terms.x,ambient_terms.y,local,mat3(INV_VIEW_MATRIX)*n,length(VERTEX));
	}
	AO=ambient_terms.x;
	AO_LIGHT_AFFECT=ambient_terms.y;
}
