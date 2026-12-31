// The circle of light a low lamp lays on the path. Cheaper than a lamp, and there are two hundred of them.
shader_type spatial;
render_mode unshaded, blend_add, fog_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(1.,.66,.34);
uniform float power = .2;
void fragment(){
	float r=length(UV-.5)*2.;
	float d2=r*r;
	float roll=(.68*exp(-16.*d2)+.32*exp(-3.9*d2))*(1.-smoothstep(.72,.998,r));
	ALBEDO=tint*power*roll;
}
