shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"

uniform sampler2D scale_map : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pits : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D salt_map : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 stock;
varying vec3 direction;
varying flat vec3 span;
varying flat vec2 cut;
varying float height;

void vertex() {
	span = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	stock = VERTEX*span;
	direction = NORMAL;
	height = (MODEL_MATRIX*vec4(VERTEX,1.)).y;
	cut = fract(INSTANCE_CUSTOM.zz*vec2(27.73,13.87));
}

void fragment() {
	bool pile = span.y>15.;
	vec2 uv = pile ? vec2(.425*atan(stock.x,stock.z+.0001),height) : local_chart(stock,direction);
	vec2 map = uv*1.12+cut;
	vec3 flakes = texture(scale_map,map).rgb;
	float stain = texture(salt_map,uv*vec2(3.73,.61)+cut).r;
	float bleed = texture(salt_map,uv*vec2(7.74,1.25)+cut.yx).r;
	float corrosion = smoothstep(.028,.168,flakes.r-flakes.b);
	float tide = height-.712-.413*stain-.152*bleed;
	float wet = 1.-smoothstep(-.154,.073,tide);
	float salt = (1.-smoothstep(.021,.139,abs(tide)))*smoothstep(.057,.41,bleed+stain);
	float streak = smoothstep(.114,.455,stain+.23*bleed);
	float seam = min(abs(height-.43),abs(height-3.));
	float trapped = (1.-smoothstep(.11,.42,seam))*streak;
	vec3 scale = vec3(.193,.069,.026)*(.72+flakes.r);
	vec3 base = mix(COLOR.rgb,scale,clamp(.63*corrosion+.49*trapped+.12*streak,0.,.91));
	if(pile){
		float rib = abs(fract(uv.x*4.494)-.5);
		base *= .74+.35*flakes.r+.31*stain;
		base *= 1.-.44*(1.-smoothstep(.003,.028,rib));
	} else {
		float rim = min(span.x*.5-abs(stock.x),span.z*.5-abs(stock.z));
		float edge = abs(direction.x)>.72 ? span.z*.5-abs(stock.z) : span.x*.5-abs(stock.x);
		base = mix(base,vec3(.205,.152,.083),(.35+.56*bleed)*(1.-smoothstep(.001,.012,max(rim,edge))));
	}
	base = mix(base,vec3(.044,.073,.051)*(.58+streak),wet*.68);
	base = mix(base,vec3(.267,.246,.184),salt*.69);
	NORMAL = relief_normal(VERTEX,NORMAL,map,texture(pits,map).rg,.54+1.35*corrosion+.69*salt);
	ALBEDO = base;
	ROUGHNESS = filtered_roughness(clamp(.46+.31*corrosion+.13*streak-.28*wet+.22*salt,.18,.88),NORMAL);
	METALLIC = clamp(.39-.24*corrosion-.17*wet-.32*salt,.06,.47);
}
