shader_type spatial;
render_mode depth_draw_never, shadows_disabled, cull_back;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D residue : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 right;
varying vec3 up;
void vertex(){
	right = normalize(MODELVIEW_MATRIX[0].xyz);
	up = normalize(MODELVIEW_MATRIX[1].xyz);
}

void fragment(){
	vec2 p = UV*vec2(2.18,1.35);
	float dist = -VERTEX.z;
	float near = 1.-smoothstep(12.,25.,dist);
	vec2 edge = min(UV,1.-UV);
	float putty = 1.-smoothstep(.002,.009,min(edge.x,edge.y));
	float grime = texture(residue,p*vec2(.83,.091)).g;
	float streak = texture(residue,p*vec2(3.32,.46)).r;
	float sludge = smoothstep(.27,.44,streak+grime*.44);
	float dust = (1.-smoothstep(.0,.09,min(edge.x,edge.y)))*(.56+.44*sludge);
	float bow = sin(p.x*14.+p.y*3.4)+sin(p.y*22.+p.x);
	NORMAL = normalize(NORMAL+right*(.003*bow+.014*(streak-.21))+up*.004*sin(p.y*13.-bow));
	float f = 1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 ray = reflect(-VIEW,NORMAL);
	vec2 skyward = vec2(dot(ray,right),dot(ray,up));
	// The reflected pavement / opposite window line moves with the eye.
	vec2 across = skyward/max(.2,dot(ray,NORMAL))*vec2(4.93,4.4)+p*vec2(.33,.24);
	vec2 rel = abs(fract(across)-.5);
	float lit = smoothstep(.18,.3,hash12(floor(across)+.31));
	float opening = (1.-smoothstep(.265,.315,rel.x))*(1.-smoothstep(.33,.37,rel.y));
	opening *= smoothstep(.0,.033,min(rel.x,abs(rel.y-.131)));
	vec3 city = mix(vec3(.032,.04,.048),vec3(.17,.226,.265),smoothstep(-.42,.53,skyward.y));
	city += vec3(.29,.184,.087)*lit*opening*smoothstep(-.16,.02,skyward.y);
	ALBEDO = mix(vec3(.065,.09,.096),vec3(.016,.013,.011),putty);
	ROUGHNESS = .083+.22*sludge+.36*dust;
	SPECULAR = .51;
	EMISSION = city*(.76+.3*dust)*(1.-putty);
	ALPHA = near*clamp(.081+.48*pow(f,3.)+.072*dust+.037*sludge+putty*.77,0.,.9);
}

// The mantle is a few centimetres behind the cover. Bound the response
// to its stand-in spotlight to avoid a white disc on the glass.
void light() {
	float power = min(.56,ATTENUATION);
	float cosine = max(0.,dot(NORMAL,LIGHT));
	float gloss = pow(max(.0,dot(reflect(-LIGHT,NORMAL),VIEW)),84.);
	DIFFUSE_LIGHT += ALBEDO*LIGHT_COLOR*power*cosine*.043;
	SPECULAR_LIGHT += LIGHT_COLOR*power*gloss*.078;
}
