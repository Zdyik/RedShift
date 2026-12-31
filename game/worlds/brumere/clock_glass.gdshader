shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "skyline_filter.gdshaderinc"
uniform sampler2D smoke : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D medallion : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
varying vec2 at;
void vertex() { at = VERTEX.xz*12.44; }

void fragment(){
	float r = length(at);
	float phi = atan(at.x,at.y+.00001);
	// The tangential and radial widths separate on the oblique face of
	// the clock. Differentiate before wrapping the angle or folding spokes.
	vec2 axis=at/max(.001,r);
	vec2 tangent=vec2(axis.y,-axis.x);
	vec2 dx=dFdx(at), dy=dFdy(at);
	float dr=max(.006,abs(dot(axis,dx))+abs(dot(axis,dy)));
	float dt=max(.006,abs(dot(tangent,dx))+abs(dot(tangent,dy)));
	float footprint=max(dr,dt);
	float grit = texture(smoke,at*vec2(.32,.11)).g;
	float iron = min(abs(r-4.04),min(abs(r-5.61),abs(r-2.55)));
	float spoke=r*abs(fract(phi*3.81971863+.5)-.5)*.26179939;
	float rings=brume_strip(iron,.041,dr);
	float bars=brume_strip(spoke,.040,dt)*brume_strip(r-3.315,.735,dr);
	float joints=(1.-rings)*(1.-bars);
	float seed = hash12(vec2(floor(phi*3.81972),floor(r*.59)));
	float seam=min(spoke,abs(fract(r*.59+.5)-.5)/.59);
	seed=mix(.5,seed,smoothstep(.0,.54*footprint,seam)*(1.-smoothstep(.16,.62,footprint)));
	float glass = (.67+.29*seed+.61*grit)*(1.-.76*smoothstep(5.83,6.21,r));
	// Keep the chapter ring clear. The hands and numerals remain physical.
	vec2 uv = at/12.44;
	vec3 opal = texture(medallion,.5+uv*mix(1.10,.98,smoothstep(3.6,6.2,r))).rgb;
	// Light from separate gas jets behind the dial. Soot follows the
	// leadwork. The chapter ring transmits more light than the centre.
	float arc=cos(phi*6.+.22);
	float wick=exp(-.41*(r-4.64)*(r-4.64))*(.78+.22*arc);
	float bed=min(iron,spoke+max(.0,abs(r-3.315)-.735));
	float tarnish=exp(-bed*8.7)*(1.-smoothstep(.061,.34,footprint));
	float sunken=1.-smoothstep(.53,1.73,r);
	float smoked=texture(smoke,at*vec2(.127,.052)+.283).r;
	float haze=clamp(.89+.56*grit-.36*smoked-.29*tarnish-.21*sunken,.31,1.13);
	vec3 pane = opal * vec3(1.29,.96,.58) * glass*haze;
	ALBEDO = mix(vec3(.013,.02,.019),pane*.28,joints);
	EMISSION = pane*joints*(.47+.64*wick);
	ROUGHNESS = .27+.34*grit;
	METALLIC = .16+.42*(1.-joints);
}
