shader_type spatial;
render_mode unshaded;
#include "res://shaders/common.gdshaderinc"
// Shift the weather volume in its own longitude frame. A spherical grid,
// cyclone arms and night-side settlements remain locked to the same poles.
void fragment(){
	float lon = (UV.x+TIME*.006)*6.283185;
	float lat = (UV.y-.5)*3.141593;
	vec3 a = vec3(cos(lon)*cos(lat),sin(lat),sin(lon)*cos(lat));
	vec2 p = vec2(a.x+a.z*.75,a.y)*vec2(3.4,6.4);
	float warp = fbm2(p,5);
	float land = smoothstep(.46,.55,fbm2(p+warp,5)*.71+.3*warp);
	float billow = fbm2(p*2.35+vec2(TIME*.03,0.)+warp,5);
	vec3 sea = mix(vec3(.002,.017,.072),vec3(.02,.233,.332),warp);
	vec3 planet = mix(sea,vec3(.18,.67,.69)*(.38+billow),land);
	float sun = clamp(dot(a,normalize(vec3(-.8,.43,.32))),0.,1.);
	float grid = step(.974,fract(UV.y*24.))+.32*step(.978,fract(UV.x*46.));
	float city = step(.77,hash12(floor(p*89.)))*smoothstep(.21,.72,land);
	float limb = pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),2.5);
	vec3 lit = planet*(.49+.94*sun)+vec3(.72,1.,1.23)*smoothstep(.51,.78,billow)*(.4+sun);
	lit += city*vec3(1.68,.89,.21)*(.81-.67*sun);
	ALBEDO = lit+vec3(.072,.53,.73)*grid+vec3(.09,1.11,2.02)*limb;
}
