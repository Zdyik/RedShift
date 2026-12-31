// Fittings are built once with RelayForge. Folds pick up specular highlights
// in grazing light; the backplates stay matte under the thin retaining bands.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/edge_finish.gdshaderinc"
#include "res://shaders/relay_diode.gdshaderinc"
uniform sampler2D tool_stock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gasket : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 finish;
varying vec3 pigment;
varying vec3 fitting_point;
varying vec2 shift;
void vertex(){
	finish=CUSTOM0.xyz;
	fitting_point=VERTEX;
	pigment=pow(COLOR.rgb,vec3(2.2));
	shift=hash22(MODEL_MATRIX[3].xy);
}
void fragment(){
	vec2 chart=UV*.22+shift;
	vec3 sheet=texture(tool_stock,chart).rgb;
	vec3 foil=texture(gasket,chart*vec2(1.9,.93)).rgb;
	vec2 d=UV2-abs(UV);
	float edge=min(d.x,d.y);
	float px=length(fwidth(UV));
	float wear=(1.-smoothstep(.013,.065+px*.48,edge))*(1.-smoothstep(.08,.31,px));
	float polished=wear*smoothstep(.07,.22,foil.r);
	float bevel=1.-smoothstep(.0,.11,edge);
	float v=clamp(dot(sheet,vec3(.8,1.1,.6)),.25,1.25);
	vec3 base=pigment*mix(vec3(.59)+foil*3.1,vec3(v),.63);
	ALBEDO=mix(base,vec3(.38,.39,.41),.57*polished);
	ROUGHNESS=clamp(finish.x+.18*(.74-v)-.144*polished,.21,.9);
	METALLIC=mix(finish.y,.82,polished);
	float nick=edge_finish(fitting_point,d,UV2,px,CUT_ALLOY,.76,ALBEDO,ROUGHNESS);
	NORMAL=bump_dd(VERTEX,NORMAL,.021*v-.046*bevel+nick,.77);
	ROUGHNESS=filtered_roughness(ROUGHNESS,NORMAL);
	EMISSION=finish.z*12.*pigment;
	if(finish.z>.0 && min(UV2.x,UV2.y)>.001 && max(UV2.x,UV2.y)<500.){
		vec2 lens=relay_diffuser(UV,UV2,fwidth(UV),clamp(dot(NORMAL,VIEW),0.,1.));
		EMISSION*=lens.x;
		ALBEDO=mix(ALBEDO,vec3(.034,.045,.063),lens.y);
	}
}
