shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D worn : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slope : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gloss : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 deck;
varying vec2 board;
varying vec2 margin;

void vertex(){
	// Eight separate boards on the scan. Each real board uses a single
	// strip and has its own longitudinal offset.
	float i = float(INSTANCE_ID);
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	board = VERTEX.xz*size;
	margin = size*.5;
	deck = vec2(VERTEX.z*.109+(mod(i*3.,8.)+.5)*.125,board.x*.395+fract(i*.618));
}
void fragment(){
	// Centre all wetness on the pier, independent of the floating origin.
	vec2 ground = board + mod(MODEL_MATRIX[3].xz,512.);
	float close = 1.-smoothstep(8.,25.,-VERTEX.z);
	float salt = vnoise2(ground*.63);
	float wet = smoothstep(.32,.68,.69*salt+.31*fbm2(ground*2.1,3));
	vec3 tint = texture(worn,deck).rgb;
	vec2 edge = margin-abs(board);
	float caulk = smoothstep(0.,.017,min(edge.x,edge.y));
	vec2 stud = edge-vec2(.082,.065);
	float pin = 1.-smoothstep(.011,.014+length(fwidth(stud)),length(stud));
	vec3 wood = (COLOR.rgb*.22+tint*1.51)*(.77+.47*salt);
	wood *= (.52+.48*caulk)*(1.-wet*.47);
	ALBEDO = mix(wood,vec3(.031,.028,.022),pin*close);
	METALLIC = .52*pin*close;
	float rough = texture(gloss,deck).r;
	ROUGHNESS = mix(rough*.83,.174,wet)+.06*pin;
	NORMAL = relief_normal(VERTEX,NORMAL,deck,texture(slope,deck).rg,(.21+.71*close)*(1.-wet*.68));
}
