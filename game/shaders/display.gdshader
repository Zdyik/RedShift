// A screen that shows something: one of the eight readouts in assets/aboard/screens.webp behind glass,
// in a thin bezel.
shader_type spatial;
// Lamps do not mirror in it as points: a desk lamp a hand away would burn a disc into the picture.
render_mode specular_disabled;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform int page = 0;
uniform float energy = 1.35;
varying vec4 fit;
varying vec3 look;
void vertex(){
	float m=length(MODEL_MATRIX[0].xyz);
	fit=CUSTOM0.w>0.?CUSTOM0*m:(UV2.y>0.?vec4(UV.x,-UV.y,abs(UV2))*m:vec4(0.));
	look=NORMAL;
}
void fragment(){
	vec2 half_=fit.zw;
	float narrow=min(half_.x,half_.y);
	bool front=narrow>.05;
	vec2 cx=dFdx(fit.xy);
	vec2 cy=dFdy(fit.xy);
	float px=max(length(cx),length(cy));
	vec3 light=vec3(0.);
	float glass=0.;
	if(front){
		float bezel=clamp(narrow*.045,.006,.018);
		vec2 open_=half_-bezel;
		vec2 q=fit.xy/open_;
		glass=smoothstep(1.+px/open_.x,1.-px/open_.x,abs(q.x))*smoothstep(1.+px/open_.y,1.-px/open_.y,abs(q.y));
		// Keep the picture's own two to one. A squarer screen shows it with a margin, a longer one repeats nothing.
		float want=open_.x/open_.y/2.;
		vec2 u=q*(want>1.?vec2(want,1.):vec2(1.,1./want));
		float in_=step(abs(u.x),.995)*step(abs(u.y),.995);
		vec2 cell=vec2(float(page&1),float(page>>1));
		vec2 scale_=vec2(.5,-.5)/open_*(want>1.?vec2(want,1.):vec2(1.,1./want))/vec2(2.,4.);
		vec3 pic=textureGrad(art,(cell+vec2(u.x,-u.y)*.5+.5)/vec2(2.,4.),cx*scale_,cy*scale_).rgb*in_;
		// The black of a panel is never quite black.
		light=(pic*energy+vec3(.0035,.0055,.0065))*glass;
		// Up close there are pixels.
		vec2 dot_=fract(fit.xy*620.)-.5;
		light*=mix(1.,1.32-1.5*dot(dot_,dot_),1.-smoothstep(.0003,.0009,px));
		light*=mix(.55,1.,sqrt(clamp(dot(NORMAL,VIEW),0.,1.)));
	}
	ALBEDO=mix(vec3(.030,.032,.035),vec3(.010),glass);
	METALLIC=0.;
	SPECULAR=.22;                 // coated glass: a lamp shows in it, it does not burn a hole in the picture
	ROUGHNESS=mix(.42,.12,glass);
	EMISSION=light;
}
