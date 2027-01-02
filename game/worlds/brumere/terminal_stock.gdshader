shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "street_weather.gdshaderinc"
uniform sampler2D weather : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D brick_scan : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_r : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 p;
varying vec2 hem;
varying vec2 edges;
varying flat vec3 tangent;
varying flat float wall;
varying flat vec2 phase;

void vertex(){
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 local = VERTEX*scale;
	bool across = abs(NORMAL.x)>.5;
	wall = 1.-abs(NORMAL.y);
	p = wall<.5 ? local.xz : (across ? local.zy : local.xy);
	float width = across ? scale.z : scale.x;
	tangent = normalize(across ? MODELVIEW_MATRIX[2].xyz : MODELVIEW_MATRIX[0].xyz);
	edges = vec2(width*.5+p.x,width*.5-p.x);
	phase = hash22(vec2(width,scale.y)+NORMAL.xz*3.53);
	hem = scale.y*.5+vec2(local.y,-local.y);
}

void fragment(){
	// Five stretchers across and fourteen courses in the scan. Reuse that
	// exact bond for all three channels to avoid a second set of joints.
	float px = max(.0001,length(fwidth(p)));
	float fade = 1.-smoothstep(.011,.078,px);
	vec2 uv = vec2(p.x,-p.y)*.815+phase;
	vec3 masonry = texture(brick_scan,uv).rgb;
	float grain = texture(weather,p*.48+phase).r;
	float track = texture(weather,p*vec2(.82,.061)+phase.yx).r;
	float soak = vnoise2(p*vec2(1.15,.21)+phase*35.);
	float corner = min(edges.x,edges.y);
	float corner_drain = 1.-smoothstep(.06,.69+track*1.76,corner);
	float spray = 1.-smoothstep(.0,.87+soak*2.41,hem.x);
	float cornice = 1.-smoothstep(.02,.63+soak*3.72,hem.y);
	float leak = smoothstep(.18,.42,track+.16*soak)*cornice;
	float damp = clamp(.86*leak+.81*spray+.57*corner_drain,0.,1.)*wall;
	vec3 fired = COLOR.rgb*mix(vec3(.94),masonry*vec3(5.36,9.86,11.82),.81);
	vec3 tint = fired*clamp(.81+grain*1.82-track*.67-.42*cornice,.32,1.52);
	// Moist courses darken; salts collect along the retreating wet line.
	float salts = (1.-smoothstep(.03,.176,abs(damp-.32)))*smoothstep(.12,.29,grain);
	tint *= 1.-vec3(.57,.48,.51)*damp;
	float crust=smoothstep(.2,.52,grain+soak*.32)*cornice;
	float streak=texture(weather,p*vec2(.59,.034)+phase).r;
	float smoke=smoothstep(.08,.42,streak+.23*corner_drain+.28*crust);
	float film = rain_on_wall(mat3(INV_VIEW_MATRIX)*NORMAL)*(.52+.42*soak+.19*leak);
	ALBEDO = tint*vec3(.87,.93,.98)*(1.-.36*smoke-.15*film)+vec3(.062,.061,.052)*salts;
	AO = 1.-.29*cornice-.19*corner_drain-.15*spray;
	vec3 n = relief_normal(VERTEX,NORMAL,uv,texture(brick_n,uv).rg,fade*.89);
	float wear = 1.-smoothstep(.0,.013+.081*grain,corner);
	NORMAL = normalize(n+tangent*wear*wall*fade*sign(p.x)*.65);
	float rough = clamp(.37+.48*texture(brick_r,uv).r-.14*track-.28*damp,.29,.96);
	ROUGHNESS = filtered_roughness(mix(rough,.245,film),NORMAL);
}
