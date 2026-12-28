shader_type spatial;
#include "res://shaders/relay_reflect.gdshaderinc"

// Each square film sheet has two different 2:1 panoramas. The room's two
// opposing walls share the same trim mesh but expose different negatives.
uniform sampler2D survey : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D cinder : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D drift : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying flat int sheet;
varying flat float wall;

void vertex(){
	sheet=int(CUSTOM0.x*2.+.5);
	wall=INSTANCE_CUSTOM.x;
}

void fragment(){
	// Keep the anisotropic footprint inside this image at grazing angles.
	// The atlas split sits at y=0.5 on all three source images.
	vec2 q=UV*vec2(1.,.5)+vec2(0.,wall*.5);
	vec2 dx=dFdx(q);
	vec2 dy=dFdy(q);
	float inset=clamp(2.*(abs(dx.y)+abs(dy.y))+.002,.003,.077);
	q.y=clamp(q.y,wall*.5+inset,wall*.5+.5-inset);
	dx=clamp(dx,vec2(-.034),vec2(.034));
	dy=clamp(dy,vec2(-.034),vec2(.034));
	vec3 film;
	if(sheet==0){
		film=textureGrad(survey,q,dx,dy).rgb;
	}else if(sheet==1){
		film=textureGrad(cinder,q,dx,dy).rgb;
	}else{
		film=textureGrad(drift,q,dx,dy).rgb;
	}

	// Recessed dye film under satin glass. Keep the backlight even and let
	// the room's actual lamps add highlights to the cover via the BRDF.
	vec2 edge=min(UV,1.-UV)*vec2(9.238,4.65);
	float gasket=smoothstep(.004,.066,min(edge.x,edge.y));
	vec3 ray=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	ray.xz*=1.-2.*wall;
	float sheen=arch_fresnel(dot(VIEW,NORMAL));
	vec3 room=precinct(ray,2.7);
	ALBEDO=film*.38+vec3(.003,.004,.005);
	ROUGHNESS=.34+.16*(1.-gasket);
	METALLIC=0.;
	SPECULAR=.32;
	AO=.53+.47*gasket;
	EMISSION=film*(.54+.34*gasket)*(1.-.21*sheen)+room*(.014+.16*sheen);
}
