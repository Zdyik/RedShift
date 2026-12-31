shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_snow.gdshaderinc"
uniform sampler2D scuffs : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool vista=false;
varying vec3 sheet;
varying vec3 vertical;
void vertex(){
	sheet=VERTEX;
	vertical=NORMAL;
}

// Only a short section of each pressure seam traps air. Filter it by
// projected size and keep the fracture plane below the worn surface.
float fissure(vec2 p,float footprint,float width){
	vec3 fault=voronoi2(p);
	float edge=max(width,footprint);
	return (1.-smoothstep(.0,edge,fault.y-fault.x))*width/edge;
}
void fragment(){
	mat4 mv=VIEW_MATRIX*MODEL_MATRIX;
	vec3 n=normalize(vertical);
	vec3 eye=arch_ray(mv,VIEW);
	float facing=clamp(dot(eye,n),0.,1.);
	vec2 p=sheet.xz;
	float px=length(fwidth(p));
	float detail=1.-smoothstep(.022,.094,px);
	float bank=vista?8.5-abs(p.y-58.):6.-abs(abs(p.y-430.)-31.);
	// Refracted view ray in ice (IOR 1.31), intersecting two depths.
	vec2 ray=refract(-eye,n,.763).xz/sqrt(.418+.582*facing*facing);
	vec2 q=p+.114*ray;
	float mist=fbm2(q*vec2(.53,1.27),3);
	float drift=vnoise2(p*vec2(.61,1.62)+.32);
	float grain=texture(snow_colour,q*.37).g;
	float air=smoothstep(.34,.83,.71*mist+.32*grain);
	vec3 base=mix(vec3(.018,.062,.096),vec3(.153,.283,.339),air);
	vec2 crystal=texture(snow_normal,p*.54).rg-.5;
	float polish=texture(snow_rough,p*.54).r;
	float wear=texture(scuffs,p*vec2(.316,.747)+.29*drift).r;
	if(detail>.001){
		vec2 warp=vec2(mist-.5,grain-.5)*vec2(.39,.042);
		vec2 path=mat2(vec2(.42,.26),vec2(-.28,.64))*(q+warp);
		float crack=fissure(path,.72*px,.009)*smoothstep(.33,.69,drift);
		float branch=fissure((p+ray*.042+warp*.41)*1.45,1.8*px,.011);
		crack+=branch*.49*smoothstep(.56,.75,mist);
		base+=vec3(.32,.41,.44)*crack*detail*(.45+.63*grain);
	}
	float powder=1.-smoothstep(.09,.95,bank+.69*(drift-.5)+.4*(grain-.54));
	float frost=clamp(powder+.36*smoothstep(.62,.86,drift*.65+.4*grain),0.,1.);
	float rough=mix(.123+.13*polish+.22*wear,.62+.27*polish,frost);
	base=mix(base+.064*wear*detail,vec3(.41,.55,.66)*(.48+.76*grain),frost);
	base*=.67+.33*smoothstep(.0,.21,bank);
	vec2 tilt=crystal*(.127+.48*frost);
	vec3 perturbed=normalize(n+vec3(n.y*tilt.x,-n.x*tilt.x,tilt.y));
	vec3 sky=skylight(reflect(-eye,perturbed),.81+rough*5.);
	float reflection=(.028+.79*arch_fresnel(facing))*(1.-frost*.88);
	ALBEDO=base*(1.-reflection*.71);
	NORMAL=normalize(mat3(mv)*perturbed);
	ROUGHNESS=rough;
	SPECULAR=.24;
	EMISSION=sky*reflection;
}
