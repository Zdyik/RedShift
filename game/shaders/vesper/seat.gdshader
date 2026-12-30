shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D grain : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain_n : hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain_r : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D metal_r : repeat_enable,filter_linear_mipmap;
uniform sampler2D metal_n : hint_normal,repeat_enable,filter_linear_mipmap;
varying vec3 p;
varying vec3 axis;
varying flat vec3 paint;
varying flat vec4 stock;
varying flat vec3 district;

void vertex(){
	p=VERTEX;
	axis=NORMAL;
	stock=CUSTOM0;
	district=INSTANCE_CUSTOM.rgb;
	paint=pow(COLOR.rgb,vec3(2.2));
}

void fragment(){
	float px=length(fwidth(p));
	float near_field=1.-smoothstep(.014,.086,px);
	vec3 a=abs(axis);
	bool top=a.y>max(a.z,a.x);
	vec2 face=top?p.xz:(a.x>a.z?p.zy:p.xy);
	vec3 albedo=paint;
	float rough=stock.x;
	float shade=0.;
	float metal=stock.y;
	vec3 light=vec3(0.);
	float frame=min(abs(abs(p.x)-2.86),abs(p.x));
	if(stock.a>.99){
		bool seat=p.y<.52;
		float board=seat?floor(abs(p.z)*5.):floor((p.y-.51)*5.53)+3.;
		vec2 coord=face*vec2(.557,.73)+board*vec2(.427,.326)+step(0.,p.x)*.421;
		float grain_mask=texture(grain_r,coord).r;
		float edge=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
		float bevel=(1.-smoothstep(.0,.015,edge))*near_field;
		vec3 wood=texture(grain,coord).rgb;
		float seal=1.-smoothstep(.012,.067,abs(p.x));
		float corner=1.-smoothstep(.092,.22,abs(p.z));
		shade=seat?(.29*corner+.31*seal):(.61*(1.-smoothstep(.092,.162,frame)));
		float wet=smoothstep(.28,.73,grain_mask)*max(axis.y,0.);
		albedo=wood*(2.04+.47*bevel)*paint+vec3(.014,.009,.003);
		albedo*=1.-.15*wet;
		rough=.19+.52*grain_mask-.16*wet-.063*bevel;
		// End grain and fixing holes retain water longer than the planed
		// centre. Every bolt is placed at the centre of its own timber.
		float fixing=min(abs(abs(p.x)-.069),abs(abs(p.x)-2.86));
		float cross_section=seat?abs(p.z)-.18-.2*board:p.y-.609-.181*(board-3.);
		float head=length(vec2(fixing,cross_section));
		float soaked=(1.-smoothstep(.015,.064+grain_mask*.036,head))*near_field;
		float ring=1.-smoothstep(.004,.023+px,abs(head-.026-.011*grain_mask));
		albedo*=1.-.54*soaked-.17*seal;
		albedo+=vec3(.094,.026,.003)*ring*grain_mask*near_field;
		rough=mix(rough,.58,soaked*.63);
		NORMAL=relief_normal(VERTEX,NORMAL,coord,texture(grain_n,coord).rg,.47*near_field);
		light=albedo*vec3(.13,.17,.21);
	}else if(stock.z>.01){
		light=district*stock.z*12.;
		albedo=district*.27;
	}else{
		vec2 coord=face*.68;
		float scars=texture(metal_r,coord).r;
		float base=1.-smoothstep(.014,.157,p.y);
		float under=1.-smoothstep(.31,.42,p.y);
		shade=base*.54+under*.21;
		float residue=smoothstep(.21,.62,texture(metal_r,coord*4.9).r);
		albedo*=.53+.93*scars;
		albedo=mix(albedo,albedo*vec3(.56,.37,.25),base*.49*residue);
		rough+=.36*(scars-.5);
		// Elongate each washer stain towards the exposed toe. The trail
		// on the tile begins where this cast zinc plate actually ends.
		vec2 d=vec2(frame-.129,abs(p.z)-.509);
		d.y=min(d.y,0.)+.34*max(d.y,0.);
		float iron=(1.-smoothstep(.019,.059,length(d)+.018*(residue-.48)))*base*near_field;
		albedo=mix(albedo,vec3(.115,.028,.006)*(.49+.77*scars),iron*.87);
		metal*=1.-iron*.72;
		rough=mix(rough,.69,iron);
		NORMAL=relief_normal(VERTEX,NORMAL,coord,texture(metal_n,coord).rg,.18*near_field);
		light=albedo*.16+district*.039*under*smoothstep(.23,.56,abs(p.z));
	}
	shade=clamp(shade*near_field,0.,.82);
	ALBEDO=albedo*(1.-.26*shade);
	AO=1.-shade;
	AO_LIGHT_AFFECT=.57;
	EMISSION=light*(1.-shade);
	ROUGHNESS=filtered_roughness(clamp(rough,.19,.86),NORMAL);
	METALLIC=metal;
}
