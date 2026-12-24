shader_type spatial;
#include "res://shaders/common.gdshaderinc"

// Brushed alloys, painted cases and paper all use the same per-vertex
// material data. The softbox reflection is only present in the turntable.
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
uniform bool studio = false;
varying vec3 paint;
varying vec3 finish;
varying vec3 pos;

void vertex(){
	paint=COLOR.rgb;
	finish=CUSTOM0.xyz;
	pos=VERTEX;
}
void fragment(){
	vec3 base=pow(max(paint,vec3(0.)),vec3(2.2));
	float metal=finish.y;
	float fine=1.-smoothstep(.001,.006,length(fwidth(pos)));
	vec2 remain=UV2-abs(UV);
	float radius=clamp(min(UV2.x,UV2.y)*.19,.00022,.0026);
	float chamfer=clamp(1.-min(remain.x,remain.y)/radius,0.,1.);
	float grain=vnoise2(UV*vec2(102.,1890.))-.5;
	float mark=vnoise2((UV+pos.xy)*vec2(32.,120.))-.5;
	float patina=grain*.14+mark*.07;
	float worn=chamfer*(.51+.4*mark);
	vec3 coating=mix(base,vec3(.49,.515,.55),worn*.45*metal);
	NORMAL=bump_dd(VERTEX,NORMAL,-radius*chamfer*chamfer*.42+fine*grain*.000035,1.);
	ALBEDO=coating*(1.+patina*fine);
	ROUGHNESS=clamp(finish.x+.04+(grain*.18+mark*.1)*fine-worn*.17,.12,.91);
	METALLIC=metal;
	SPECULAR=.43;
	EMISSION=base*finish.z*6.;

	vec2 scan_uv=UV*2.34;
	float response=clamp(finish.z<.01 ? .87 : 0.,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(metal_plate_02_d,scan_uv).g-0.064;
	ALBEDO*=1.+response*clamp(variation*3.6,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(metal_plate_02_n,scan_uv).rg,response*.21);
	float micro_r=texture(metal_plate_02_r,scan_uv).r-0.661;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*.42*micro_r,NORMAL);
	if(studio){
		vec3 r=reflect(-VIEW,NORMAL);
		float fres=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float soft=1.-smoothstep(.07,.29,abs(r.y-.52+r.x*.32));
		float strip=1.-smoothstep(.009,.14,abs(r.x+.55+r.y*.19));
		float low=1.-smoothstep(.03,.23,abs(r.y+.53));
		vec3 card=vec3(.88,.94,1.)*(.04+.93*soft+.72*strip)+vec3(.27,.32,.45)*low;
		ALBEDO*=vec3(.84,.85,.86);
		EMISSION+=card*(metal*coating+.035+fres*.29)*(1.-ROUGHNESS*.8);
		EMISSION+=vec3(.35,.63,.93)*fres*.13;
	}
}
