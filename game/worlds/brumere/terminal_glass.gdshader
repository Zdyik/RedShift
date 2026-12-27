shader_type spatial;
#include "res://shaders/common.gdshaderinc"

uniform sampler2D scale_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 p;
void vertex(){
	vec3 pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	// The floating origin shifts in multiples of 512 metres.
	pos.xz = mod(MODEL_MATRIX[3].xz+256.,512.)-256.+pos.xz-MODEL_MATRIX[3].xz;
	vec3 n = MODEL_NORMAL_MATRIX * NORMAL;
	p = vec2(abs(n.x)>abs(n.z) ? pos.z : pos.x,pos.y);
}

void fragment(){
	// Irregular amber lights behind pressed, leaded panes.
	vec2 lite = p*vec2(3.,2.);
	vec2 f = fract(lite);
	vec2 edges = min(f,1.-f);
	float px = min(.31,max(.01,length(fwidth(lite))));
	float lead = smoothstep(.015,.046+px,min(edges.x,edges.y));
	float light = .31+.71*vnoise2(p*vec2(1.,.76))+.38*hash12(floor(lite));
	float warm = smoothstep(.0,.23,COLOR.r-COLOR.b);
	float dirt = texture(scale_map,p*vec2(.231,.067)).r;
	float scale = smoothstep(.18,.47,dirt+.12*vnoise2(p*vec2(6.3,.18)));
	float pane = hash12(floor(lite)*.179);
	float blind = smoothstep(.44,.57,vnoise2(p*vec2(1.8,.21)));
	vec3 c = COLOR.rgb*light*(.92-.36*scale+.14*pane);
	c *= 1.-.34*blind;
	float mullion = mix(.36,1.,lead);
	ALBEDO = c*.59*mullion;
	EMISSION = c*mullion*(.11+.65*warm);
	ROUGHNESS = .125+px*.29+scale*.24;
	METALLIC = .34;
	NORMAL = normalize(NORMAL+vec3((edges-.21)*.14,0.));
}
