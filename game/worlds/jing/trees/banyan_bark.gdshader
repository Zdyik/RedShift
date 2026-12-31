shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D skin_n : hint_normal, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lenticels : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lenticels_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lichen : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lichen_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 local_p;
varying vec3 local_n;
uniform bool root_contact = true;
uniform sampler2D root_heights : repeat_disable, filter_linear;
uniform vec4 root_sites[4];

void vertex(){
	local_p=VERTEX;
	local_n=NORMAL;
}

void fragment(){
	float dist=length(VERTEX);
	float shade=clamp(UV2.x,0.,1.);
	float mass=smoothstep(.025,.165,UV2.y);
	vec3 n=normalize(NORMAL);
	vec3 outer=texture(skin,UV).rgb;
	// The exposed grey bark is smoother and lighter than the sheltered
	// folds. Thin new aerial roots retain their warmer copper epidermis.
	float grey=dot(outer,vec3(.256,.671,.073));
	vec3 pigment=mix(outer*vec3(1.36,1.14,.97),mix(outer,vec3(grey),.49)*vec3(1.69,1.7,1.56),mass);
	float moss=0.;
	float wet=shade*.34;
	float crevice=0.;
	if(UV2.y<=.033 && dist<7.){
		// Close aerial roots show alternating smooth and split bands
		// along their axis, with fine copper fibres below the epidermis.
		vec2 fibre_uv=vec2(UV.x,UV.y*2.4+.086*sin(UV.x*TAU));
		vec3 fibre=texture(lenticels,fibre_uv).rgb;
		vec3 raw=texture(skin,vec2(UV.x,UV.y*2.1)).rgb;
		float splinter=smoothstep(.045,.17,fibre.r)*smoothstep(.17,.42,raw.r);
		vec3 enamel=vec3(1.1,.93,.81)*raw*clamp(.36+7.6*fibre.g,.46,1.64);
		float detail=1.-smoothstep(3.,7.,dist);
		pigment=mix(pigment,enamel+vec3(.12,.042,.012)*splinter,detail*.87);
		n=relief_normal(VERTEX,n,fibre_uv,texture(lenticels_n,fibre_uv).rg,.72*detail);
		wet+=.24*detail;
	}
	if(UV2.y>.033){
		// A slower scan establishes broad scars while a different UV rate
		// picks out moss along the wet foot and the upper sides of branches.
		vec2 cloud=vec2(local_p.x*.57-local_p.z*.32,local_p.y*.48+local_p.z*.16);
		vec2 chart=UV*vec2(1.,.57)+cloud*.117;
		vec3 cracks=texture(lenticels,chart).rgb;
		vec2 rocks=UV*vec2(1.,.74)+cloud*.56;
		vec3 mat=texture(lichen,rocks).rgb;
		float moisture=.43*shade+.30*max(local_n.y,0.)+.085*local_n.x;
		float lobe=(mat.g-mat.b)*3.9+moisture+.49*mat.r;
		moss=smoothstep(.31,.61,lobe)*mass;
		float value=dot(cracks,vec3(.33,.55,.12));
		crevice=1.-smoothstep(.012,.069,value);
		pigment*=clamp(.275+value*10.1,.36,1.69);
		// Ochre and chalky crustose islands mark exposed ridges. Deep
		// emerald patches in the valleys have their own normal response.
		float chalk=smoothstep(.194,.34,value)*mass;
		pigment=mix(pigment,mat*vec3(.73,.97,.51)+vec3(.038,.065,.012),moss);
		pigment=mix(pigment,cracks*vec3(1.19,1.2,.95),chalk*.78);
		wet+=.27*crevice+moss*.26;
		if(dist<28.){
			vec2 aged=texture(lenticels_n,chart).rg;
			vec2 normal_map=mix(aged,texture(lichen_n,rocks).rg,moss*.76);
			float close=1.-smoothstep(13.,28.,dist);
			n=relief_normal(VERTEX,n,chart,normal_map,1.09*close);
			if(dist<10.){
				float near_fade=1.-smoothstep(4.,10.,dist);
				vec2 detail_chart=UV*vec2(2.,1.78)+cloud*.052;
				vec3 fine=texture(skin,detail_chart).rgb;
				vec3 avg=texture(skin,detail_chart,2.8).rgb;
				vec3 fibres=clamp((fine-avg)*1.58,vec3(-.21),vec3(.28));
				pigment*=1.+fibres*near_fade;
				vec2 xy=texture(skin_n,detail_chart).rg;
				n=relief_normal(VERTEX,n,detail_chart,xy,.77*near_fade);
			}
		}
	}
	ALBEDO=pigment*COLOR.rgb*(1.05-.21*shade);
	NORMAL=n;
	float cavity=.97-.17*shade-.08*crevice;
	float ground_shadow=0.;
	if(root_contact && dist<26. && local_p.y<2.){
		// Origin shifts are exact multiples of 512 m. Match the owner,
		// then sample the terrain relative to the transformed trunk base.
		vec3 offset=mat3(MODEL_MATRIX)*local_p;
		for(int i=0;i<4;i++){
			vec2 delta=mod(MODEL_MATRIX[3].xz-root_sites[i].xy+256.,512.)-256.;
			if(root_sites[i].w>.5 && dot(delta,delta)<.01 && dot(offset.xz,offset.xz)<15.2){
				vec2 cell=vec2(float(i%2),float(i/2));
				vec2 lookup=(cell*33.+16.5+offset.xz*4.)/66.;
				float clearance=offset.y-textureLod(root_heights,lookup,0.).r;
				float fade=(1.-smoothstep(16.,26.,dist))*(1.-smoothstep(3.39,3.89,length(offset.xz)));
				ground_shadow=fade*(1.-smoothstep(.0,.24,clearance));
			}
		}
	}
	AO=min(cavity,1.-.71*ground_shadow);
	AO_LIGHT_AFFECT=.27*(1.-cavity)/max(.001,1.-AO);
	ROUGHNESS=filtered_roughness(.68+.15*moss-.32*wet,n);
	SPECULAR=.28+.15*wet;
}
