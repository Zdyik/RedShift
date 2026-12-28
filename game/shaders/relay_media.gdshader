// A wall of lamps showing adverts. It holds each picture, wipes to the next, and lets you see the pixels
// when you stand under it. Pictures share the illuminated shop prints.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/relay_street_print.gdshaderinc"
uniform float hold = 7.;
uniform float energy = 1.15;
uniform vec2 dots = vec2(436.,236.);
varying flat float seed;
varying vec3 w;
void vertex(){ seed=INSTANCE_CUSTOM.x; w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
int show(float k){
	// A coprime increment visits every print once per wall cycle.
	return int(mod(k*7.+floor(seed*20.),20.));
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
	// Every row completes its wipe before the next seven-second hold.
	float gate=smoothstep(0.,.10,f-.84-.05*hash12(vec2(row,k)));
	float edge=gate*(1.-gate)*4.;
	vec2 slip=vec2(edge*.06*(hash12(vec2(row,k+3.))-.5),0.);
	vec2 dx=dFdx(UV),dy=dFdy(UV);
	vec3 c=street_picture(show(k),z+slip,dx,dy);
	if(gate>0.)c=mix(c,street_picture(show(k+1.),q+slip,dx,dy),gate);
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
