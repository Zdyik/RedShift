shader_type spatial;
render_mode blend_add, depth_draw_never, unshaded, shadows_disabled;
uniform sampler2D sorts : filter_linear_mipmap_anisotropic,repeat_disable;
instance uniform vec3 gas_colour;
float sample_run(vec2 q, vec2 dx, vec2 dy){
	vec2 at=vec2(floor(q.x),3.);
	vec2 glyph=vec2((fract(q.x)-.5)*.83+.5,q.y);
	return textureGrad(sorts,(at+glyph)/vec2(5.,4.),dx,dy).a;
}
void fragment(){
	vec2 pos=UV*vec2(4.,1.);
	vec2 dx=dFdx(pos)*vec2(.166,.25),dy=dFdy(pos)*vec2(.166,.25);
	vec2 separation=vec2(.019,.0);
	vec3 plate=vec3(sample_run(pos+separation,dx,dy),sample_run(pos,dx,dy),sample_run(pos-separation,dx,dy));
	float rows=UV.y*39.;
	float resolve=1.-smoothstep(.18,.52,fwidth(rows));
	float sweep=exp(-26.*abs(fract(UV.y+TIME*.26)-.5));
	float wave=.91+.17*cos(6.2831853*rows)*resolve+.21*sweep;
	float fog=1.-smoothstep(29.,71.,length(VERTEX));
	ALBEDO=plate*mix(vec3(.56,.84,1.),gas_colour,.48)*wave;
	ALPHA=.83*fog;
}
