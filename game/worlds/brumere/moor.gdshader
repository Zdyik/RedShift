shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
uniform vec2 origin;
uniform sampler2D meadow : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sward : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sward_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shale : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 pos;
varying vec3 face;

void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	pos.xz += origin;
	face = NORMAL;
}

void fragment(){
	vec2 p = pos.xz;
	float h = pos.y;
	float patchiness = fbm2(p*.086,3);
	float gravel = texture(grit,p*.28).r;
	float stain = fbm2(p*.72,3);
	vec2 meadow_uv = p*.28+patchiness*.19;
	float grass = texture(meadow,meadow_uv).g;
	float grove = vnoise2(p*.013)*.64+patchiness*.36;
	vec3 heath = mix(vec3(.041,.086,.053),vec3(.285,.197,.072),grove);
	heath = mix(heath,vec3(.205,.095,.081),smoothstep(.64,.87,patchiness));
	heath *= .44+grass*2.73;
	float steep = 1.-smoothstep(.5,.86,normalize(face).y+patchiness*.18-.08);
	float ridge = vnoise2(vec2((p.x+p.y)*.08,h*.18+patchiness));
	vec3 rock = mix(vec3(.043,.053,.057),vec3(.28,.24,.185),ridge*.63+gravel*.35);
	heath = mix(heath,rock,steep);
	heath = mix(heath,vec3(.178,.131,.072)*(.54+patchiness),1.-smoothstep(.12,3.7,h+patchiness));
	heath = mix(heath,vec3(.61,.66,.69),smoothstep(430.,580.,h+patchiness*67.)*(1.-steep*.86));
	float shoulder = 1.-smoothstep(5.,8.5,UV.x+patchiness);
	heath = mix(heath,rock,shoulder);
	float far = smoothstep(18.,84.,-VERTEX.z);
	vec2 block = p*vec2(2.96,5.8)+(stain-.5)*.083;
	block.x += floor(block.y)*.5;
	vec2 near_edge = min(fract(block),1.-fract(block));
	float d = min(near_edge.x,near_edge.y*.51);
	float bevel = smoothstep(.008,.055,d);
	float wet = smoothstep(.49,.64,patchiness+.23*stain+.15*gravel-.1);
	vec3 stone = mix(vec3(.081,.082,.088),vec3(.183,.15,.12),hash12(floor(block)));
	stone *= mix(.31,1.,bevel);
	stone = mix(stone,vec3(.119,.108,.096),far)*(.43+gravel*2.8)*(.55+stain*.82);
	vec2 axis = abs(mod(p,80.)-40.);
	float lane = min(axis.x,axis.y);
	float gutter = 1.-smoothstep(.014,.055,abs(abs(lane-5.58)-.17));
	stone = mix(stone,vec3(.33,.209,.088),gutter*(1.-far));
	float damp = 1.-smoothstep(-.05,2.7,h-.52*stain);
	heath *= (1.-.35*damp)*(.78+.39*stain);
	float dirt = .31*grass+.37*gravel+.14*stain;
	float height = mix(dirt,(.68*bevel+.33*gravel+.21*patchiness+.21*stain)*(1.-.82*wet),UV.y)*(1.-far);
	vec3 n = bump_dd(VERTEX,NORMAL,height,.019);
	vec2 grain = texture(detail,p*.47).rg*2.-1.;
	float rough = .84;
	if (UV.y<.999 && far<1.) {
		float chips = max(steep,max(shoulder,damp));
		vec2 strata = mix(texture(sward,meadow_uv).rg,texture(shale,p*.28).rg,chips)*2.-1.;
		grain = mix(strata*1.78,grain,UV.y);
		rough = mix(.58+.29*texture(sward_r,meadow_uv).r-.35*damp,.84,far);
	}
	NORMAL = normalize(n+(VIEW_MATRIX*vec4(grain.x,0.,grain.y,0.)).xyz*(.24-.21*far)*(1.-.69*wet*UV.y));
	ROUGHNESS = mix(rough,mix(.67,.123,wet),UV.y);
	ALBEDO = mix(heath,stone*(1.-wet*.31),UV.y);
}
