shader_type spatial;
render_mode depth_draw_never, cull_disabled, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
varying vec2 metres;
void vertex(){
	metres = VERTEX.xy*vec2(37.66,3.8);
}
void fragment(){
	float d = length(VERTEX);
	float close = 1.-smoothstep(2.7,12.,d);
	vec2 p = metres*vec2(8.4,6.9);
	vec2 tile = floor(p);
	vec2 jitter = hash22(tile);
	vec2 dot_uv = fract(p)-.5+(jitter-.5)*.79;
	float bead = (1.-smoothstep(.017,.074,length(dot_uv)))*smoothstep(.44,.78,jitter.y);
	vec2 run = metres*vec2(3.75,1.1);
	float h = hash12(vec2(floor(run.x),.345));
	run.y += TIME*(.127+.26*h);
	float x = fract(run.x)-.5+sin(run.y*6.)*.027+(.5-h)*.52;
	float y = fract(run.y+h*13.);
	float stream = (1.-smoothstep(.002,.018,abs(x)))*smoothstep(.53,.93,h)*exp(-4.*y);
	float drop = max(bead,stream)*close;
	float fresnel = pow(1.-abs(dot(VIEW,NORMAL)),3.);
	float seal = (1.-smoothstep(.01,.29,1.9-abs(metres.y)));
	ALBEDO = vec3(.041,.132,.193);
	EMISSION = vec3(.36,.62,.79)*(.76*drop+.42*fresnel);
	ROUGHNESS = .124;
	METALLIC = .37;
	ALPHA = clamp(.062+.29*fresnel+.6*drop+.23*seal,.035,.76);
}
