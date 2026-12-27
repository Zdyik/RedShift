shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/kestrel_sheet.gdshaderinc"
uniform bool heated=false;
varying vec3 stock_pos;
varying vec3 stock_axis;
varying vec2 coat;

void vertex(){
	stock_pos=VERTEX;
	stock_axis=NORMAL;
	coat=CUSTOM0.xy;
}

void fragment(){
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	float rough=coat.x;
	vec2 chart;
	if(heated){
		float sector=atan(stock_pos.y,stock_pos.x)*.63661977;
		chart=vec2(sector+.072,(stock_pos.z-48.1)/7.8);
	}else{
		chart=local_chart(stock_pos,stock_axis)*vec2(.287,.256)+vec2(.35,.13);
	}
	vec4 cut=sheet_cut(chart,heated);
	float relief=sheet_finish(cut,heated,heated?.88:.49,base,rough);
	if(heated){
		relief+=temper_drive(chart,cut,stock_pos.z,base,rough);
		// Small purge holes either side of the expansion joints.
		vec2 ports=vec2((abs(fract((chart.x-.072)*5.+.5)-.5)-.378)*.65,
			(fract(stock_pos.z*6.)-.5)/6.);
		float blur=length(fwidth(stock_pos));
		float hole=(1.-smoothstep(.013,.027+blur*.18,length(ports)))*(1.-smoothstep(.016,.055,blur));
		hole*=smoothstep(53.36,53.64,stock_pos.z)*(1.-smoothstep(55.07,55.37,stock_pos.z));
		base*=1.-hole*.93;
		relief-=.009*hole;
	}
	NORMAL=bump_dd(VERTEX,NORMAL,relief*.5,1.);
	ALBEDO=base;
	ROUGHNESS=filtered_roughness(clamp(rough,.23,.89),NORMAL);
	METALLIC=coat.y;
	float sky=smoothstep(-.28,.81,(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y);
	EMISSION=base*(vec3(.055,.075,.104)+sky*vec3(.22,.265,.33))*(.4+.75*coat.y)*(1.-cut.a*.63);
	if(heated)EMISSION+=base*(.14+.082*sky);
	AO=1.-.35*cut.a;
}
