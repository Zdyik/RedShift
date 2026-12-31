// Light fittings: strips, ceiling panels, marker lamps. See lens.gdshaderinc.
// The face size comes from FaceFitter (CUSTOM0) on imported meshes and from Geo.rbox (UV2) on built ones.
shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/lens.gdshaderinc"
uniform vec3 colour : source_color = vec3(1.);      // of the light
uniform float energy = 3.;
uniform vec3 case_col : source_color = vec3(.33,.34,.35);
uniform float pitch = .045;                         // from one LED to the next, metres
varying vec4 fit;
void vertex(){
	float m=length(MODEL_MATRIX[0].xyz);
	fit=CUSTOM0.w>0.?CUSTOM0*m:(UV2.y>0.?vec4(UV.x,-UV.y,abs(UV2))*m:vec4(0.));
}
void fragment(){
	float housing=0.;
	float lens=1.;
	if(fit.w>0. && fwidth(fit.z)+fwidth(fit.w)<.002*(fit.z+fit.w)){
		vec2 cx=dFdx(fit.xy);
		vec2 cy=dFdy(fit.xy);
		lens=lamp_lens(fit.xy,fit.zw,max(length(cx),length(cy)),pitch,housing);
	}
	// A diffuser is dimmer seen along its face than square on.
	lens*=mix(.62,1.,sqrt(clamp(dot(NORMAL,VIEW),0.,1.)));
	ALBEDO=mix(vec3(.138,.151,.16),case_col,housing);
	METALLIC=housing*.7;
	ROUGHNESS=mix(.32,.42,housing);
	float drive=energy*lens;
	EMISSION=colour*(drive/(1.+.17*max(.0,drive-2.2)))*(1.-housing);
}
