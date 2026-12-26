shader_type spatial;
#include "res://shaders/common.gdshaderinc"

varying vec2 p;
void vertex(){
	vec3 pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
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
	vec3 c = COLOR.rgb*light;
	float mullion = mix(.36,1.,lead);
	ALBEDO = c*.59*mullion;
	EMISSION = c*mullion*(.11+.65*warm);
	ROUGHNESS = .19+px*.39;
	METALLIC = .34;
	NORMAL = normalize(NORMAL+vec3((edges-.21)*.14,0.));
}
