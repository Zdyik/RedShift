// Window glass: the room behind shows through, the street lies on top. No two panes hang quite true, so each
// throws back a slightly different piece of the street, and rolled glass ripples a little along its length.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
uniform float air = 1.;
varying vec3 tint_;
varying vec4 pay;
varying vec3 at;
void vertex(){ tint_=COLOR.rgb; pay=CUSTOM1; at=VERTEX; }
void fragment(){
	vec2 lean=(hash22(vec2(pay.w*91.7,pay.w*37.3))-.5)*.016+(vec2(vnoise2(UV*1.7+pay.w*50.),vnoise2(UV*1.3+pay.w*70.))-.5)*.010;
	vec3 t=normalize(dFdx(VERTEX)*dFdy(UV).y-dFdy(VERTEX)*dFdx(UV).y+vec3(1e-6));
	vec3 b=normalize(cross(NORMAL,t));
	vec3 n=normalize(NORMAL+t*lean.x+b*lean.y);
	float facing=clamp(dot(n,VIEW),0.,1.);
	float f=.045+.955*pow(1.-facing,5.);
	vec3 ray=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,n));
	float back=clamp(f+pay.y*.22,0.,1.);
	vec3 sky=skylight(ray,.6)*(back*1.25);
	float a=clamp(back*.85+.05,0.,.96);
	ALBEDO=vec3(0.); ROUGHNESS=.05; METALLIC=0.; SPECULAR=.5; NORMAL=n;
	vec3 w=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float thick=air_thick(length(VERTEX))*air;
	EMISSION=mix(sky*mix(vec3(1.),pow(tint_,vec3(2.2)),.4)/max(a,.05),air_tint(8.,w.x),thick*.5);
	ALPHA=mix(a,1.,thick*.5);
}
