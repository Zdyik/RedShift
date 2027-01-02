shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/rain_shelter.gdshaderinc"
#include "res://shaders/pavement_flow.gdshaderinc"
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
varying float top_y;

void vertex(){
	vec3 world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	bed = world.xz+origin;
	top_y = world.y;
	float span = length(MODEL_MATRIX[0].xyz);
	bool shoulder=span<1.5;
	float panel = shoulder ? 16. : span-.14;
	float count = round(panel/.76);
	layout_info = vec3(panel/count,count,round(COLOR.a*255.));
	deck = shoulder ? VERTEX.xz+vec2(8.,0.) : vec2(VERTEX.x*span+panel*.5,VERTEX.z*8.52);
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
	float runoff=vnoise2(bed*vec2(.25,1.63));
	float px=max(length(dx),length(dy))/.36;
	float exposure=rain_exposure(vec3(bed.x,top_y,bed.y),range_m);
	float pool=paving_water(.51*runoff+.49*mineral-.32*(stone_h-.59)-.157,px);
	pool*=max(upper,.0)*(1.-seam)*(1.-.6*rail)*exposure;
	wet=max(wet,planet_weather.y*exposure*max(upper,.0)*(.46+.41*runoff));
	ALBEDO = gravel*tint*(.99+.78*dust)*(1.-.19*oil-.21*wet-.086*rail-.34*pool);
	AO = mix(1.,arm.r,.64*detail)*(1.-occlusion);
	AO_LIGHT_AFFECT = .095;
	vec2 chips = textureGrad(aggregate_n,uv,dx,dy).rg;
	vec2 fine = texture(stone,bed*1.32).rg-.5;
	NORMAL = relief_normal(VERTEX,NORMAL,uv,chips+fine*.16,(.22+detail*.96)*(1.-.94*pool));
	if (pool>.001 && px<.089) {
		vec2 fall = vec2(0.,sign(deck.y));
		vec2 wave = runoff_slope(vec2(abs(deck.y),bed.x),fall,runoff,.0,px,pool);
		wave += .149*pool*shower_slope(bed,TIME,px,pool,runoff_velocity(fall,.0,pool));
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(wave.x,0.,wave.y));
	}
	ROUGHNESS = filtered_roughness(mix(clamp(.22+.63*arm.g-.14*oil-.135*wet,.29,.93),.106+rain_blur(px),pool),NORMAL);
}
