shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_quartz.gdshaderinc"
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
		Mineral floor_=stone_face(p,vec2(2.85,1.42),mix(shade,paint,.17)*.51,.28);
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
	NORMAL=bump_dd(VERTEX,NORMAL,height,.8);
	ALBEDO=paint;
	ROUGHNESS=avenue?.267:.88;
	METALLIC=avenue?.19:0.;
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float fres=arch_fresnel(dot(NORMAL,VIEW));
	EMISSION=paint*lit*6.;
	if(avenue)EMISSION+=skylight(reflected,2.87)*(.039+.208*fres);
}
