shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/air_field.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/grove_light.gdshaderinc"
#include "res://worlds/jing/trees/branch_cut.gdshaderinc"
#include "res://worlds/jing/trees/lamina.gdshaderinc"
uniform sampler2D leaf : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D leaf_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D coverage : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D compound : filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 face;
varying float ambient;
varying vec3 eye_ray;

void vertex(){
	crown_open=sky_visibility(VERTEX_ID,INSTANCE_CUSTOM);
	grove_anchor = MODEL_MATRIX[3].xyz;
	vec3 wpos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	ambient=.74+.16*smoothstep(1.4,6.1,length(VERTEX.xz))+.1*smoothstep(3.,12.,VERTEX.y);
	vec3 flow=air_wind(wpos.xz,TIME-.16*UV2.y,0.);
	float flutter=sin(TIME*5.81+dot(VERTEX,vec3(3.2,4.1,7.3)));
	float tip=UV2.y*(UV2.x>1.5?.071:.028);
	vec2 push=flow.xy*(tip*(1.+.61*flutter));
	float torsion=UV2.x>1.5?0.:UV2.y*UV2.x*flutter*(.22+.78*flow.z);
	VERTEX+=transpose(MODEL_NORMAL_MATRIX)*vec3(push.x,tip*.29*flutter*flow.z,push.y)+NORMAL*(torsion*.011);
	NORMAL=normalize(NORMAL-vec3(.127,.07,.091)*torsion);
	eye_ray=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz-MAIN_CAM_INV_VIEW_MATRIX[3].xyz;
	face=MODELVIEW_NORMAL_MATRIX*NORMAL;
	if(IN_SHADOW_PASS)
		VERTEX+=leaf_shadow_offset(PROJECTION_MATRIX,MODELVIEW_MATRIX,NORMAL);
}
void fragment(){
	// Match the leaf cut to the player, including the light's depth pass.
	float d=length(eye_ray);
	vec3 n=blade_normal(VERTEX,VIEW,normalize(face),UV2.x>1.5?.64:.38);
	float clearance=ambient*mix(.78,1.,smoothstep(.03,.7,UV2.y));
	vec3 pigment;
	float thin;
	float gloss;
	if(UV2.x>1.5){
		// Only the two distant tiers use the packed branch atlas.
		vec4 plate=texture(compound,UV);
		if(plate.a<bough_cut(textureQueryLod(compound,UV).x,UV)) discard;
		vec3 tones=plate.rgb/max(.01,plate.a);
		float lamina=clamp(tones.r*.94+tones.g*.28,.18,1.09);
		float tips=smoothstep(.28,.93,tones.g);
		pigment=vec3(.178,.248,.088)*mix(vec3(.62,.87,1.16),vec3(1.35,1.11,.8),tones.b);
		pigment*=clamp(lamina*1.89-.43,.39,1.49)*(.77+.36*tips);
		thin=.28+.33*tips;
		gloss=.68;
	}else{
		float a=texture(coverage,UV,-.32).r;
		if(a<mix(.46,.25,smoothstep(8.,35.,d)))discard;
		vec3 dye=texture(leaf,UV,-.29).rgb;
		vec2 footprint=fwidth(UV)*3.;
		float close_view=(1.-smoothstep(7.,26.,d))*(1.-smoothstep(.035,.18,max(footprint.x,footprint.y)));
		// Leaf Set 024 already carries real veins. Keep only the physical
		// midrib and use the scan for fine vascular relief and tiny holes.
		if(close_view>.001){
			vec3 blur=texture(leaf,UV,2.22).rgb;
			dye=max(dye*.57,dye+clamp(dye-blur,vec3(-.071),vec3(.098))*.93*close_view);
			n=relief_normal(VERTEX,n,UV,texture(leaf_n,UV,-.23).rg,close_view*.84);
		}
		float tissue=dot(dye,vec3(.27,.63,.10));
		float shoot=smoothstep(.02,.36,tissue);
		float tip=.86+.18*UV2.y;
		pigment=dye*vec3(.85,.96,.88)*tip;
		// With geometry on both sides of the crown, sky-scattered light
		// is strongest on the outer leaves and weak at the basal crease.
		thin=mix(.31,.71,shoot)*tip;
		gloss=filtered_roughness(.57-.16*shoot,n);
	}
	crown_moisture(crown_open,clearance,pigment,gloss);
	ALBEDO=pigment*COLOR.rgb;
	NORMAL=n;
	ROUGHNESS=gloss;
	SPECULAR=.235;
	vec2 ambient_terms=vec2(canopy_ambient(clearance,crown_open),.29);
	if (crown_open>=0. && grove_light) {
		vec3 local = mat3(INV_VIEW_MATRIX)*VERTEX + (INV_VIEW_MATRIX[3].xyz-grove_anchor);
		ambient_terms=grove_ambient(ambient_terms.x,ambient_terms.y,local,mat3(INV_VIEW_MATRIX)*n,length(VERTEX));
	}
	AO=ambient_terms.x;
	AO_LIGHT_AFFECT=ambient_terms.y;
	BACKLIGHT=ALBEDO*vec3(1.12,1.04,.75)*thin*clearance;
}
