shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/air_field.gdshaderinc"
uniform sampler2D linen : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

uniform sampler2D weave : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sheet0 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet1 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet2 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet3 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet4 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D sheet5 : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying flat int design;

void vertex(){
	design = int(round(COLOR.a*32.));
	float t = UV.y;
	float x = UV.x;
	// Mesh width and drop vary by station. Convert wind to the sheet's
	// own axes before adding delayed pressure and the much lighter hem.
	vec3 flow=air_wind(MODEL_MATRIX[3].xz,TIME-.49*t,1.);
	vec3 local=transpose(MODEL_NORMAL_MATRIX)*vec3(flow.x,0.,flow.y);
	float seed=dot(mod(MODEL_MATRIX[3].xz,512.),vec2(81.,43.)*TAU/512.);
	float wave=TIME*2.27+seed-t*5.6+x*2.3;
	float phase=x*18.+t*1.8+t*sin(wave);
	float flutter=TIME*6.21+seed-t*10.62+x*5.4;
	float fall=t*t;
	float crest=.21+.79*flow.z;
	float fold=.082*sin(phase)+.019*sin(2.*phase+.6);
	VERTEX+=local*(t*(.318+.101*sin(wave)));
	VERTEX.z+=t*fold+crest*(.128*t*sin(wave)+.073*fall*sin(flutter));
	VERTEX.y+=fall*(.018*flow.z+abs(x-.5)*.108+.017*crest*cos(flutter));
	float dx=t*(.082*cos(phase)+.038*cos(2.*phase+.6))*(18.+2.3*t*cos(wave));
	dx+=crest*(.294*t*cos(wave)+.394*fall*cos(flutter));
	float dy=fold+crest*(.128*sin(wave)-.717*t*cos(wave)-.775*fall*cos(flutter));
	NORMAL=normalize(vec3(-dx,dy,1.));
}

vec3 silk(int page, vec2 p, vec2 dx, vec2 dy){
	if (page == 0) return textureGrad(sheet0,p,dx,dy).rgb;
	if (page == 1) return textureGrad(sheet1,p,dx,dy).rgb;
	if (page == 2) return textureGrad(sheet2,p,dx,dy).rgb;
	if (page == 3) return textureGrad(sheet3,p,dx,dy).rgb;
	if (page == 4) return textureGrad(sheet4,p,dx,dy).rgb;
	return textureGrad(sheet5,p,dx,dy).rgb;
}

void fragment(){
	// The civic collections are cut in thirds. The five flying creatures
	// occupy one last, wider sheet, ordered like the destinations.
	int page = min(design/3,5);
	float cols = page==5 ? 5. : 3.;
	float col = float(design-page*3);
	vec2 scale = vec2(1./cols,1.);
	vec2 guard = clamp(fwidth(UV)*.69,vec2(.024,.006),vec2(.10));
	vec2 uv = (clamp(UV,guard,1.-guard)+vec2(col,0.))*scale;
	vec3 yarn = silk(page,uv,dFdx(UV)*scale,dFdy(UV)*scale);
	vec2 warp = UV*vec2(1.78,3.1);
	float thread = texture(linen,warp).r;
	float gold = smoothstep(.05,.28,yarn.r-yarn.b)*smoothstep(.067,.28,yarn.g);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ALBEDO = yarn*clamp(.76+thread*.86,.75,1.22);
	ROUGHNESS = .89-.42*gold;
	METALLIC = gold*.46;
	NORMAL_MAP = texture(weave,warp).rgb;
	NORMAL_MAP_DEPTH = .24+.14*gold;
}
