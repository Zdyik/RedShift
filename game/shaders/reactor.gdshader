// A confined column behind a quartz sight tube. The glow is worked out along the line of sight through the
// tube, so it stays in the middle when the viewer walks round it: bright where the column is thick, tied in
// at the magnets, with a thin violet edge where it cools. What is left of the surface is dark quartz.
shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
uniform float tube = .66;                    // outer radius of the mesh this is on, metres
uniform float pitch = .62;                   // from one magnet to the next
uniform float energy = 3.1;
varying vec3 at;
varying vec3 eye;
float value(float x){ float i=floor(x); float f=fract(x); f=f*f*(3.-2.*f); return mix(fract(sin(i*91.7)*4375.5),fract(sin((i+1.)*91.7)*4375.5),f); }
void vertex(){
	at=VERTEX;
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}
void fragment(){
	vec3 dir=normalize(at-eye);
	// quartz bends the ray in a little
	vec3 n_=normalize(vec3(at.x,0.,at.z));
	dir=refract(dir,n_*-sign(dot(dir,n_)),1./1.22);
	dir=length(dir)<.5?normalize(at-eye):dir;
	float a=max(dot(dir.xz,dir.xz),1e-4);
	float go=-dot(at.xz,dir.xz)/a;           // where this ray passes closest to the axis
	vec3 p=at+dir*go;
	float t=TIME;
	float sway=(value(p.y*2.3+t*1.7)-.5)*.034;
	float side=sign(p.x*dir.z-p.z*dir.x);
	float b=abs(length(p.xz)*side+sway);
	float neck=.5+.5*cos((p.y/pitch)*6.2832);          // drawn in level with each magnet
	float w=mix(.175,.112,neck);
	float slant=1./sqrt(a);
	float core=exp(-b*b/(w*w));
	float halo=exp(-b*b/(w*w*5.5));
	float strands=.86+.20*value(b*46.+p.y*3.1-t*2.4)+.14*(value(p.y*9.-t*3.7)-.5);
	float beat=.985+.015*sin(t*37.)+.03*(value(t*5.)-.5);
	vec3 glow=(vec3(.70,.90,1.)*core*core*1.35+vec3(.14,.55,.95)*core*.55+vec3(.055,.17,.42)*halo*.42)*strands;
	float ends=smoothstep(0.,.10,1.55-abs(at.y));
	EMISSION=glow*energy*beat*min(slant,1.7)*ends;
	ALBEDO=vec3(.006,.009,.012);
	METALLIC=0.; SPECULAR=.55; ROUGHNESS=.055;
}
