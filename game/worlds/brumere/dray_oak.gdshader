shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"

uniform sampler2D oak : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D dry : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scrape : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 bed;
void vertex() { bed = VERTEX; }

void fragment() {
	vec3 fibres = texture(oak,UV).rgb;
	float dry_fibre = texture(dry,UV).r;
	float cross_grain = texture(scrape,UV*vec2(1.37,3.82)).r;
	float top = smoothstep(.043,.079,abs(UV2.y));
	float rubbed = smoothstep(.09,.23,fibres.r+.36*cross_grain);
	vec3 oak_tone = fibres*vec3(.915,.701,.634);
	vec3 faded = vec3(.335,.177,.073)*(.6+fibres.r*2.);
	float chip = smoothstep(.55,.88,top*.61+rubbed*.46+cross_grain);
	vec3 board = mix(oak_tone,faded,chip);
	// Behind the forged stakes, moisture collects and rust travels down.
	float lengthwise = 1.-step(1.058,abs(bed.z));
	float post = min(abs(abs(bed.z)-.338),abs(abs(bed.z)-1.02));
	float stop = 1.-smoothstep(.031,.088,post);
	vec2 q = vec2(bed.z*4.71,bed.y*.52);
	float wet = texture(scrape,q).g;
	float rust = (1.-smoothstep(.036,.079+wet*.21,post))*smoothstep(.03,.2,wet+.39*cross_grain);
	board = mix(board,vec3(.121,.037,.01),lengthwise*rust*.68);
	board *= 1.-lengthwise*stop*.55;
	board *= .61+.43*smoothstep(.045,.31,bed.y);
	// Thin splits follow the grain from under bolt holes. Separate local
	// coordinates make their lengths specific to each sawn plank.
	float warp = .0032*sin(UV.x*93.)+.0038*cross_grain+.006*fibres.g;
	float split = abs(UV2.y+.023*sin(floor(UV.y*13.+.5)*46.1)+warp);
	float fw = max(.00025,fwidth(split)*.65);
	float fissure = (1.-smoothstep(.00058,.00087+fw,split))*(1.-smoothstep(.045,.185,post));
	board *= 1.-.82*fissure*lengthwise;
	ALBEDO = board;
	NORMAL = relief_normal(VERTEX,NORMAL,UV,texture(pores,UV).rg,1.36);
	ROUGHNESS = filtered_roughness(clamp(.146+dry_fibre*.59-.122*chip+.094*rust,.31,.87),NORMAL);
}
