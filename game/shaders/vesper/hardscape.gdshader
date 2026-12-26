shader_type spatial;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D coat : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rust : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D timber : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 coord;
varying flat vec2 half_span;
varying vec3 body;
varying vec3 pt;
varying flat vec3 u;
varying flat vec3 v;
void vertex(){
	vec3 span = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 p = VERTEX*span;
	if(abs(NORMAL.x)>.5){
		coord = p.zy; half_span = span.zy*.5;
		u = normalize(MODELVIEW_MATRIX[2].xyz);
		v = normalize(MODELVIEW_MATRIX[1].xyz);
	}else if(abs(NORMAL.y)>.5){
		coord = p.xz; half_span = span.xz*.5;
		u = normalize(MODELVIEW_MATRIX[0].xyz);
		v = normalize(MODELVIEW_MATRIX[2].xyz);
	}else{
		coord = p.xy; half_span = span.xy*.5;
		u = normalize(MODELVIEW_MATRIX[0].xyz);
		v = normalize(MODELVIEW_MATRIX[1].xyz);
	}
	body = COLOR.rgb;
	pt = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float px = max(length(fwidth(coord)),.0005);
	float close = 1.-smoothstep(.033,.18,px);
	vec2 uv = coord*.83;
	vec2 border = max(half_span-abs(coord),vec2(.0));
	float r = min(.024,min(half_span.x,half_span.y)*.27);
	vec2 bevel = sign(coord)*(1.-smoothstep(vec2(0.),vec2(r+px),border))*close;
	float edge = max(abs(bevel.x),abs(bevel.y));
	float grainy = texture(grain,uv).r;
	vec2 relief = texture(coat,uv).xy*2.-1.;
	vec3 stain = texture(rust,uv*.52).rgb;
	float dirt = clamp(smoothstep(.22,.03+.22,grainy)*.18+1.-smoothstep(.05,.76,pt.y),0.,1.);
	vec3 albedo = body*(.66+.55*grainy)+.009;
	float wood = smoothstep(1.99,2.63,body.r/(.012+body.g));
	if(wood>.01) albedo *= mix(vec3(1.),.41+texture(timber,coord*vec2(.24,1.35)).rgb*2.2,.87*wood);
	float solid = smoothstep(.9,2.7,min(half_span.x,half_span.y));
	vec2 joint = abs(fract(coord/1.8+.5)-.5)*1.8;
	float seam = (1.-smoothstep(.004,.012+px,min(joint.x,joint.y)))*solid*close;
	ALBEDO = mix(albedo,stain*.64+albedo*.46,dirt*.49)*(1.-.64*seam)+vec3(.081,.089,.096)*edge;
	ROUGHNESS = clamp(.21+.32*grainy+.11*dirt-.19*edge,.17,.76);
	METALLIC = .56-.4*wood-.24*dirt;
	EMISSION = body*.065+edge*vec3(.023,.028,.036);
	vec2 n = relief*.105+bevel*.62;
	NORMAL = normalize(NORMAL+u*n.x+v*n.y);
}
