// A wall of lamps showing adverts. It holds each picture, wipes to the next, and lets you see the pixels
// when you stand under it. Pictures come from the market's sign sheet.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 cells = vec2(4.,8.);
uniform float hold = 7.;
uniform float energy = 1.15;
uniform vec2 dots = vec2(436.,236.);
varying flat float seed;
varying vec3 w;
void vertex(){ seed=INSTANCE_CUSTOM.x; w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
float show(float k){
	// The dozen cells that are adverts, in a shuffled order that differs from wall to wall.
	int list[12]={20,21,22,1,7,27,0,16,8,6,3,10};
	return float(list[int(mod(k*5.+floor(seed*12.),12.))]);
}
vec3 cell(float id, vec2 uv, vec2 dx, vec2 dy){
	vec2 c=vec2(mod(id,cells.x),floor(id/cells.x));
	return textureGrad(art,(c+clamp(uv,.004,.996))/cells,dx/cells,dy/cells).rgb;
}
void fragment(){
	float t=TIME/hold+seed*9.;
	float k=floor(t);
	float f=fract(t);
	vec2 px=fwidth(UV)*dots;
	float near=1.-smoothstep(.25,.7,max(px.x,px.y));
	vec2 q=mix(UV,(floor(UV*dots)+.5)/dots,near);
	// Slow push in while it holds, a wipe of bright bars when it changes.
	vec2 z=(q-.5)*(1.-.05*f)+.5;
	float row=floor(q.y*14.);
	float gate=smoothstep(0.,.10,f-.88-.05*hash12(vec2(row,k)));
	float edge=gate*(1.-gate)*4.;
	vec2 slip=vec2(edge*.06*(hash12(vec2(row,k+3.))-.5),0.);
	vec3 c=mix(cell(show(k),z+slip,dFdx(UV),dFdy(UV)),cell(show(k+1.),(q-.5)+.5+slip,dFdx(UV),dFdy(UV)),gate);
	c+=vec3(.5,.8,1.)*edge*.25;
	// One bad column. There is always one.
	float bad=step(abs(q.x-fract(seed*3.7)),.004)*step(.4,fract(seed*17.));
	c=mix(c,vec3(0.,.35,.12),bad);
	vec2 d=fract(UV*dots)-.5;
	float dot_=mix(1.,smoothstep(.5,.28,length(d))*1.9,near);
	float roll=.94+.06*sin((UV.y+TIME*.22)*6.283);
	ALBEDO=vec3(.012);
	ROUGHNESS=.45;
	SPECULAR=.3;
	EMISSION=pow(max(c,vec3(0.)),vec3(1.15))*energy*dot_*roll;
	float thick=air_thick(length(VERTEX))*.9;
	EMISSION=mix(EMISSION,air_tint(17.,w.x),thick);
}
