shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D smoke : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D medallion : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
varying vec2 at;
void vertex() { at = VERTEX.xz*12.44; }

void fragment(){
	float r = length(at);
	float phi = atan(at.x,at.y+.00001);
	float px = clamp(length(fwidth(at))*.38,.006,.143);
	float grit = texture(smoke,at*vec2(.32,.11)).g;
	float iron = min(abs(r-4.04),min(abs(r-5.61),abs(r-2.55)));
	float spoke = r*abs(sin(12.*phi))*.08333;
	iron = min(iron,max(spoke,max(2.58-r,r-4.05)));
	float joints = smoothstep(.023,.054+px,iron);
	float seed = hash12(vec2(floor(phi*3.81972),floor(r*.59)));
	float glass = (.67+.29*seed+.61*grit)*(1.-.76*smoothstep(5.83,6.21,r));
	// Keep the chapter ring clear. The hands and numerals remain physical.
	vec2 uv = at/12.44;
	vec3 opal = texture(medallion,.5+uv*mix(1.10,.98,smoothstep(3.6,6.2,r))).rgb;
	vec3 pane = opal * vec3(1.24,1.06,.82) * glass;
	ALBEDO = mix(vec3(.013,.02,.019),pane*.42,joints);
	EMISSION = pane*joints;
	ROUGHNESS = .27+.34*grit;
	METALLIC = .16+.42*(1.-joints);
}
