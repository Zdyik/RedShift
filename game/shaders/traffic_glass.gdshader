shader_type spatial;
render_mode cull_back, shadows_disabled;
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
varying vec3 cabin;
void vertex(){cabin=VERTEX;}
void fragment(){
	vec3 ray=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz);
	float f=arch_fresnel(dot(NORMAL,VIEW));
	float tint=smoothstep(.17,1.2,cabin.z);
	float fade=clamp(.656+.274*f+.113*tint,.0,.94);
	// The rubber strip catches a little dust. The clear centre of each
	// window keeps both the interior and the moving city reflection.
	float edge=1.-smoothstep(.084,.142,cabin.y);
	float dust=edge*vnoise2(cabin.xz*67.);
	float border=1.-smoothstep(.116,.124,cabin.y);
	float frit=1.-smoothstep(.125,.151,cabin.y);
	vec2 dotloc=vec2(cabin.x+cabin.z,cabin.y)*144.;
	frit*=1.-smoothstep(.12,.37,length(fract(dotloc)-.5));
	border=max(border,frit*(1.-smoothstep(.2,.95,length(fwidth(dotloc)))));
	ALBEDO=mix(vec3(.004,.013,.021),vec3(.019,.021,.023),border);
	EMISSION=skylight(ray,.94+dust*2.)*vec3(.55,.79,.89)*(.287+.649*f)*(1.-.89*border);
	ROUGHNESS=.112+.18*dust+.29*border;
	SPECULAR=.34;
	METALLIC=.02;
	ALPHA=mix(fade,1.,border);
}
