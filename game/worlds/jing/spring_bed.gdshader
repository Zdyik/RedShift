shader_type spatial;
render_mode cull_disabled;
#include "spring_domain.gdshaderinc"
uniform sampler2D grit: source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pits: hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief: repeat_enable, filter_linear;
varying float submergence;

void vertex(){
	vec2 site=chart_to_site(UV);
	float t=-UV.y/7.5;
	float half_width=1.38-.63*t+.38*sin(PI*t)-.19;
	float fade=1.-smoothstep(.0,.24,abs(UV.x)-half_width);
	vec4 flow=section(UV);
	float gravel=textureLod(relief,site*.71,0.).r;
	float h=.026+.205*t;
	float floor_m=.76*min(h+.046,flow.x-flow.w)+.037*(gravel-.38);
	// Only the upper skin of the channel is new. Outcrops are separate
	// meshes. Tuck its outer edges under the existing island and lip.
	fade*=smoothstep(-7.5,-7.31,UV.y)*(1.-smoothstep(-.63,-.32,UV.y));
	VERTEX=vec3(site.x,mix(-.068,floor_m,fade),site.y);
	submergence=flow.w;
	UV=site*.71;
	NORMAL=vec3(.0,1.,.0);
	TANGENT=vec3(1.,.0,.0);
	BINORMAL=vec3(.0,.0,1.);
}
void fragment(){
	float wet=smoothstep(.0,.11,submergence);
	ALBEDO=texture(grit,UV).rgb*vec3(.55,.48,.39)*(1.-wet*.38);
	NORMAL_MAP=texture(pits,UV).rgb;
	NORMAL_MAP_DEPTH=.88;
	SPECULAR=.19;
	ROUGHNESS=.56+.17*wet;
}
