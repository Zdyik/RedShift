shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D steel : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pits : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 casing;

void vertex() {
	casing = VERTEX;
}

void fragment() {
	// Cylindrical sheet coordinates, fixed to the fire door and bands.
	float angle = atan(casing.x,casing.z);
	float arc = angle*.387;
	vec2 p = vec2(arc,casing.y);
	vec2 chart = p*vec2(1.234,1.12);
	vec3 tarnish = texture(oxide,chart).rgb;
	float ash = texture(steel,p*2.23).g;
	float bleed = texture(steel,p*vec2(6.19,.74)).g;
	float grain = texture(rough,chart).r;
	float seam = min(abs(casing.y-1.88),abs(casing.y-2.16));
	float run = (casing.y>1.89 ? 2.16 : 1.88)-casing.y;
	// Each rolled joint has a different run length around each rivet.
	float rivet = angle*(8./PI);
	float drip = abs(fract(rivet+.077*(bleed-.1))-.5);
	float trail = (1.-smoothstep(.017,.052+.19*bleed,drip))*
		(1.-smoothstep(.043,.191+.137*sin(floor(rivet)*17.56),run));
	float salt = smoothstep(.064,.252,bleed+.16*tarnish.r)*(1.-smoothstep(.047,.164,seam));
	float ash_front = length(vec2(casing.x,casing.y-1.459))-.223;
	float blown = abs(arc+.038*sin(9.1*casing.y)-.06+.16*ash);
	float smoke = (1.-smoothstep(.021,.235,blown))*smoothstep(1.58,1.71,casing.y)*
		(1.-smoothstep(1.72,2.02,casing.y));
	float charred = (1.-smoothstep(.02,.136+ash*.21,ash_front))*smoothstep(0.,.21,casing.z);
	float soot = clamp(.97*charred+smoke*(.62+ash),0.,.94);
	float patina = clamp(salt+.57*trail+.32*smoothstep(.08,.24,tarnish.r-tarnish.b),0.,.93);
	vec3 metal = COLOR.rgb*(.49+1.48*tarnish.r+.64*ash+.41*bleed);
	metal = mix(metal,vec3(.028,.084,.065),patina);
	metal = mix(metal,vec3(.012,.008,.005)*(.48+bleed),soot);
	float occlusion = 1.-.41*(1.-smoothstep(.025,.073,seam));
	ALBEDO = metal*occlusion;
	METALLIC = clamp(.74-.42*patina-.63*soot,.064,.78);
	NORMAL = relief_normal(VERTEX,NORMAL,chart,texture(pits,chart).rg,.79+patina*.42);
	ROUGHNESS = filtered_roughness(clamp(.187+.337*grain+.35*soot+.23*patina,.21,.84),NORMAL);
}
