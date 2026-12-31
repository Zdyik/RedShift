shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"

uniform sampler2D iron_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rust_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pits : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scoring : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D residue : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local_m;
varying vec3 part_normal;
varying float shaft_distance;

void vertex() {
	// A stream/rebase or a revolution of the shaft never slides the scans.
	local_m = VERTEX*length(MODEL_MATRIX[0].xyz);
	shaft_distance = length(VERTEX.xy);
	part_normal = NORMAL;
}

void fragment() {
	vec2 uv = local_chart(local_m,part_normal);
	vec2 scan = uv*.61+vec2(.238,.043);
	float polish = max(COLOR.a,.16);
	vec3 iron = texture(iron_map,scan).rgb;
	vec3 rust = texture(rust_map,uv*.92).rgb;
	float stains = texture(residue,uv*.53).r;
	float gouge = texture(scoring,uv*vec2(.81,1.74)).r;
	float pitting = smoothstep(.06,.37,rust.r-rust.b+stains*.22);
	float oxide = pow(1.-polish,1.6)*pitting;
	float hub = 1.-smoothstep(.09,.275,shaft_distance);
	float oil = hub*(.24+stains*.48)*(1.-.68*polish);
	float bands = length(local_m.xy)*1350.;
	float score = sin(bands)*(1.-smoothstep(.6,3.,fwidth(bands)))*abs(part_normal.z)*polish;
	vec3 metal = COLOR.rgb*(.77+min(iron*1.55,vec3(.83)));
	metal = mix(metal,rust*.53,oxide*.51);
	metal *= (1.-.78*oil-.24*stains+.058*score);
	metal *= mix(vec3(.76,.89,.96),vec3(1.18,1.17,1.14),polish);
	ALBEDO = mix(metal,vec3(.56,.49,.38),gouge*.29);
	METALLIC = clamp(.39+polish*.46-oxide*.39-oil*.24,.12,.91);
	float r = .55-.33*polish+.24*oxide-.21*oil+.06*score+.11*gouge;
	NORMAL = relief_normal(VERTEX,NORMAL,scan,texture(pits,scan).xy,.61-.47*polish);
	ROUGHNESS = filtered_roughness(clamp(r,.19,.84),NORMAL);
}
