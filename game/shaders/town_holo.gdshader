// A sign drawn in the air by the rail under it: light only, so whatever stands behind it shows through. Fine lines
// run up it, it thins toward its edges, and now and then a band of it slips a few millimetres.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float glow_gain = 1.;
varying vec4 pay;
varying vec3 at;
void vertex(){ pay=CUSTOM1; at=VERTEX; }
void fragment(){
	float slip=step(.985,hash11(floor(TIME*7.)+floor(at.y*3.)))*.0008;
	vec3 c=texture(art,UV+vec2(slip,0.)).rgb;
	float px=fwidth(at.y);
	float line=mix(.86,.72+.28*smoothstep(.2,.5,abs(fract(at.y/.022-TIME*.35)-.5)*2.),1.-smoothstep(.006,.016,px));
	float facing=clamp(abs(dot(NORMAL,VIEW)),0.,1.);
	ALBEDO=c*pay.z*12.*glow_gain*line*(.90+.10*sin(TIME*1.3+pay.w*40.))*smoothstep(.0,.25,facing);
}
