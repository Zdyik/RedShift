// Holographic ephemeris. The limb and latitudes are schematic, the approach
// vector, range, heading and cruise charge are supplied by the ship.
shader_type canvas_item;
render_mode unshaded;
#include "res://shaders/common.gdshaderinc"

uniform float course;
uniform float charge;

void fragment() {
	vec2 px = UV * vec2(700.,400.);
	vec2 q = (px-vec2(255.,369.))/209.;
	float r = length(q);
	float sun = clamp(dot(normalize(q), vec2(.65,-.76)), 0., 1.);
	vec3 ice = mix(vec3(.11,.66,1.),vec3(.44,.32,1.),charge);
	vec3 col = vec3(.009,.026,.055) + vec3(.016,.052,.076)*(1.-UV.y);
	// A pin-sharp terminator and a softer blue scattering skirt.
	float arc = abs(r-1.);
	col += ice*(.11*exp(-arc*5.) + .48*exp(-arc*25.))*(sun+.15);
	col += vec3(.81,.96,1.)*exp(-arc*130.)*sun;
	if (r <= 1.) {
		float z = sqrt(max(0.,1.-r*r));
		vec2 lon_lat = vec2(atan(q.x, z)+course, asin(q.y));
		vec3 sphere = vec3(sin(lon_lat.x)*cos(lon_lat.y), q.y, cos(lon_lat.x)*cos(lon_lat.y));
		float relief = fbm3(sphere*7.2+vec3(21.,2.,7.),4);
		float lit = smoothstep(.12,1.1,sun-z*.64);
		float terrain = smoothstep(.39,.61,relief);
		col += ice * (.11+.41*terrain)*(.19 + .81*lit);
		col += vec3(.21,.27,.31)*smoothstep(.56,.73,relief)*lit;
		float graticule = min(abs(sin(12.*lon_lat.x)), abs(sin(12.*lon_lat.y)));
		col += ice*.17*(1.-smoothstep(.03,.11,graticule))*z;
		float cities = smoothstep(.73,.99,hash12(floor(sphere.xy*112.+sphere.z*8.)));
		col += vec3(.95,.68,.33)*cities*terrain*(1.-lit)*.48;
	}
	// Suppress the limb beneath the inboard numerals.
	col *= 1. - .79*smoothstep(355.,485.,px.x);
	COLOR = vec4(col,1.);
}
