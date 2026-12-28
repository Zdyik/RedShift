shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D aggregate_h : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec4 ties[256];
uniform vec2 origin;
varying vec2 bed;
varying vec2 deck;
varying flat vec3 layout_info;
varying flat float upper;

void vertex(){
	bed = (MODEL_MATRIX*vec4(VERTEX,1.)).xz+origin;
	float span = length(MODEL_MATRIX[0].xyz);
	float panel = span-.14;
	float count = round(panel/.76);
	layout_info = vec3(panel/count,count,round(COLOR.a*255.));
	deck = vec2(VERTEX.x*span+panel*.5,VERTEX.z*8.52);
	upper = NORMAL.y;
}

// True distance to the rectangular timber footprint. The shared survey
// table includes individual offsets and sawn widths in metres.
float sleeper_gap() {
	float i = clamp(floor(deck.x/layout_info.x),0.,layout_info.y-1.);
	int address = int(layout_info.z+i+(deck.y>0.?149.:0.))%256;
	vec4 tie = ties[address];
	vec2 relative = deck-vec2((i+.5)*layout_info.x,sign(deck.y)*2.4)-tie.xy;
	vec2 d = abs(relative)-vec2(tie.z*.5,1.38);
	return length(max(d,vec2(.0)))+min(max(d.x,d.y),.0);
}

void fragment(){
	float range_m = length(VERTEX);
	float detail = 1.-smoothstep(10.,42.,range_m);
	vec2 uv = bed*.36;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	float lane = abs(abs(deck.y)-2.4);
	float oil = 1.-smoothstep(.135,.61,lane);
	float dust = texture(grit,bed*.48).r;
	float close = 1.-smoothstep(2.,8.,range_m);
	float stone_h = .59;
	if(close>.0){
		vec3 view = mat3(INV_VIEW_MATRIX)*VIEW;
		stone_h = textureGrad(aggregate_h,uv,dx,dy).r;
		// Small eye-dependent relief is clamped at grazing angles.
		uv += view.xz*(stone_h-.59)*.014*close*smoothstep(.07,.35,view.y)/max(view.y,.32);
	}
	vec3 gravel = textureGrad(aggregate,uv,dx,dy).rgb;
	vec2 arm = textureGrad(aggregate_arm,uv,dx,dy).rg;
	float mineral = vnoise2(bed*.83);
	float rail = (1.-smoothstep(.033,.25,abs(lane-.77)))*detail;
	float seam = .0;
	float wet = .0;
	if(detail>.0 && upper>.5){
		float gap = max(0.,sleeper_gap());
		float contact = .69*exp(-gap*66.)+.31*exp(-gap*14.);
		float pocket = clamp(.67+arm.g*.39-arm.r*.24-(stone_h-.59)*.6,.25,1.);
		seam = detail*contact*pocket;
		wet = detail*(1.-smoothstep(.0,.081+.1*dust,gap))*pocket;
	}
	// Occlusion limits diffuse sky irradiance. Staining and capillary
	// moisture have their own, wider effect on colour and specularity.
	float occlusion = max(.53*seam,.175*rail);
	vec3 tint = mix(vec3(1.01,1.09,1.16),vec3(1.36,1.11,.93),min(1.,mineral+.36*rail));
	ALBEDO = gravel*tint*(.93+.78*dust)*(1.-.19*oil-.21*wet-.086*rail);
	AO = mix(1.,arm.r,.64*detail)*(1.-occlusion);
	AO_LIGHT_AFFECT = .095;
	vec2 chips = textureGrad(aggregate_n,uv,dx,dy).rg;
	vec2 fine = texture(stone,bed*1.32).rg-.5;
	NORMAL = relief_normal(VERTEX,NORMAL,uv,chips+fine*.16,.22+detail*.96);
	ROUGHNESS = filtered_roughness(clamp(.23+.69*arm.g-.14*oil-.135*wet,.29,.93),NORMAL);
}
