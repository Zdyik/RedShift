shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/air_weather.gdshaderinc"
uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sheet : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D slate_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 chart;
varying vec2 hem;
varying vec2 rim;
varying flat float lot;
varying flat float kind;
void vertex(){
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 p = VERTEX*size;
	chart = local_chart(p,NORMAL);
	rim = local_chart(size*.5,NORMAL)-abs(chart);
	hem = size.y*.5+vec2(p.y,-p.y);
	lot = INSTANCE_CUSTOM.z;
	kind = INSTANCE_CUSTOM.w;
	if (kind>.5 && kind<1.5) rim = UV2-abs(UV);
}

void fragment(){
	vec2 q = chart+lot*3.72;
	float speck = texture(grime,q*1.07).g;
	float wet = texture(grime,q*vec2(1.11,.109)).r;
	float patch = texture(oxide,q*.51).r;
	float rain = .38+.46*passing_mist(.028);
	float lip = 1.-smoothstep(.004,.026,min(rim.x,rim.y));
	float rough = .6;
	if (kind<.5) {
		vec2 uv = chart*vec2(.824,-.824)+vec2(.4,.25);
		vec3 face = texture(brick,uv).rgb;
		float spray = 1.-smoothstep(.17,.85+2.21*wet,hem.x);
		float runoff = 1.-smoothstep(.01,.83+3.92*wet,hem.y);
		float soak = clamp(.36*rain+.53*spray+.42*runoff+.36*wet,0.,1.);
		float moss = spray*smoothstep(.205,.415,wet+.27*patch+.37*speck);
		vec3 fired = COLOR.rgb*face*vec3(4.74,9.45,11.39);
		fired *= clamp(.83+1.84*speck-.55*soak+.37*patch,.26,1.37);
		ALBEDO = mix(fired,vec3(.047,.055,.018),moss*.77);
		NORMAL = relief_normal(VERTEX,NORMAL,uv,texture(brick_n,uv).rg,1.1);
		rough = clamp(.72+.21*speck-.47*soak,.23,.89);
	} else if (kind<1.5) {
		vec2 uv = q*vec2(.56,.89);
		vec3 slate = texture(sheet,uv).rgb;
		float ridge = 1.-smoothstep(.004,.038,rim.y);
		float moss = smoothstep(.327,.58,wet+.27*speck+.17*patch);
		vec3 rock = COLOR.rgb*(.64+min(slate*1.58,vec3(1.08))+speck);
		ALBEDO = mix(rock,vec3(.094,.091,.038),.57*moss)*(.96-.38*ridge);
		NORMAL = relief_normal(VERTEX,NORMAL,uv,texture(slate_n,uv).rg,.81);
		rough = clamp(.51-.31*rain+.26*moss+.15*patch,.21,.78);
	} else {
		vec2 uv = q*vec2(.46,1.068);
		vec3 wood = texture(grain,uv).rgb;
		float scour = smoothstep(.176,.47,.54*patch+wet+speck*.49);
		float loss = smoothstep(.28,.73,patch+.63*lip+.22*scour);
		vec3 paint = COLOR.rgb*(.79+.85*wood+.83*speck-.49*wet);
		ALBEDO = mix(paint,vec3(.137,.115,.084)*(.49+wood),loss*.76);
		NORMAL = relief_normal(VERTEX,NORMAL,uv,texture(grain_n,uv).rg,.56+loss*.41);
		rough = .51-.19*rain+.17*loss;
	}
	ROUGHNESS = filtered_roughness(rough,NORMAL);
}
