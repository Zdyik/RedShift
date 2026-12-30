shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_quartz.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D concrete_floor_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_floor_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D concrete_floor_r : repeat_enable, filter_linear_mipmap;
uniform int region=0;
varying vec3 world;
varying float lit;
void vertex(){world=VERTEX;lit=CUSTOM0.z;}
void fragment(){
	vec2 p=world.xz;
	vec2 q=vec2(p.x,abs(p.y-430.));
	float detail=1.-smoothstep(.03,.28,length(fwidth(p)));
	float noise=fbm2(p*.41,3);
	float fleck=mix(.5,vnoise2(p*26.),detail);
	vec3 paint=pow(COLOR.rgb,vec3(2.2));
	float grain=.078*noise+.049*fleck;
	float height=grain*.09;
	bool avenue=q.y<5.1 || q.y>61.9;
	if(avenue){
		vec3 shade=region==0?vec3(.194,.277,.29):(region==1?vec3(.346,.238,.166):vec3(.305,.355,.428));
		Mineral floor_=stone_face(p,vec2(2.85,1.42),mix(shade,paint,.17)*.51,.55);
		paint=floor_.base;
		height=floor_.relief;
	}else{
		float coverage=fbm2(p*.126,3);
		vec3 turf=mix(vec3(.03,.08,.043),vec3(.15,.27,.17),noise);
		if(region==1)turf=mix(vec3(.195,.086,.043),vec3(.55,.301,.126),noise);
		if(region==2)turf=mix(vec3(.28,.41,.53),vec3(.71,.81,.92),noise);
		paint=mix(paint*.59,turf,smoothstep(.21,.51,coverage))*(.76+fleck*.32);
		float path=1.-smoothstep(2.1,2.53,abs(mod(q.x+14.5,29.)-14.5)+noise*.42);
		paint=mix(paint,vec3(.21,.178,.134)+(region==2?.16:0.),path*.61);
		height+=coverage*.061+fleck*.018;
	}
	// Mineral deposits along the canal lip, dry dust in the foundry,
	// compacted grains in the snow. Keep the bridge markings clean.
	float edge=abs(abs(q.y-(region==1?36.:31.))-6.04);
	float bank=1.-smoothstep(.04,.54+.36*noise,edge);
	float at_grade=1.-smoothstep(.06,.12,world.y-190.-float(region+1)*230.);
	float deposit=bank*at_grade*smoothstep(.06,.81,noise+.22*fleck);
	paint*=1.-deposit*(region==2?.14:.34);
	float cut=0.;
	if(avenue){
		vec2 tile=vec2(2.85,1.42);
		vec2 seam=(.5-abs(fract(p/tile)-.5))*tile;
		float width=max(.001,length(fwidth(p)));
		cut=(1.-smoothstep(.003,.012+.61*width,min(seam.x,seam.y)))*.032/(.032+width);
		height-=.0048*cut;
	}
	AO=clamp(1.-.49*cut-.4*deposit,.23,1.);
	AO_LIGHT_AFFECT=.48;
	NORMAL=bump_dd(VERTEX,NORMAL,height,.94);
	vec2 slab_uv=p*.36;
	float aggregate=texture(concrete_floor_d,slab_uv).g-.244;
	float sealed=texture(concrete_floor_r,slab_uv).r-.83;
	NORMAL=relief_normal(VERTEX,NORMAL,slab_uv,texture(concrete_floor_n,slab_uv).rg,avenue?1.13:(region==2?.29:.59));
	paint*=1.+clamp(aggregate*(avenue?1.48:.67),-.42,.39);
	ALBEDO=paint;
	ROUGHNESS=filtered_roughness(clamp(avenue?.543+sealed*1.12+.13*cut:.88-.21*deposit,.32,.96),NORMAL);
	METALLIC=0.;
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float fres=arch_fresnel(dot(NORMAL,VIEW));
	EMISSION=paint*lit*6.;
	if(avenue)EMISSION+=skylight(reflected,2.87)*(.012+.082*fres);
}
