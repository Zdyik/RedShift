shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/water_field.gdshaderinc"
#include "bank_contact.gdshaderinc"
uniform vec2 origin;
uniform float pebble_zoom=1.;
uniform sampler2D quartz : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pits : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D river : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 site;
varying flat vec2 seed;
varying float rise;
varying vec2 cap;
// Centres and inscribed radii measured on the 1024 px preview of the
// Ganges scan. Every pebble receives an intact patch of its own mineral.
const vec3 PATCHES[12]=vec3[12](
	vec3(552.,456.,29.),vec3(700.,788.,31.),vec3(648.,200.,24.),
	vec3(123.,348.,24.),vec3(505.,105.,24.),vec3(933.,357.,19.),
	vec3(404.,626.,24.),vec3(747.,872.,20.),vec3(296.,71.,24.),
	vec3(531.,392.,19.),vec3(783.,425.,19.),vec3(728.,690.,19.));

void vertex(){
	seed=INSTANCE_CUSTOM.zw;
	float size=length(MODEL_MATRIX[0].xyz);
	float near_scale=1.-smoothstep(10.,24.,length(MODELVIEW_MATRIX[3].xyz)/pebble_zoom);
	// A worn superellipsoid with variable shoulders, a tapered nose and
	// oblique bedding. Account for the skew in the inverse-transpose.
	vec3 p=VERTEX;
	float curve=.62+.4*seed.x;
	vec3 axis=vec3(1.,INSTANCE_CUSTOM.y,INSTANCE_CUSTOM.x);
	vec3 v=sign(p)*pow(abs(p),vec3(curve))*axis;
	vec3 n=sign(p)*pow(abs(p),vec3(2.-curve))/axis;
	float taper=.30*(seed.x-.5);
	float lean=.31*(seed.y-.5);
	float width=1.+taper*v.x;
	n.z/=width;
	n.x-=n.z*taper*v.z+lean*n.y;
	v.y+=lean*v.x;
	v.z*=width;
	v*=1.+.067*p.x*p.z+.044*p.y*p.x+.035*sin(5.*p.z+seed.x*23.)*p.y;
	v.x+=.22*(seed.x-.5)*p.z*p.z+.085*p.y*p.z;
	vec3 patch=PATCHES[min(11,int(seed.y*12.))];
	cap=(patch.xy+(p.xz+.16*p.y)*patch.z)/1024.;
	NORMAL=normalize(n);
	local=v*size;
	rise=v.y/axis.y;
	VERTEX=v*near_scale-vec3(.0,1.3*(1.-near_scale),.0);
	site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	site.xz+=origin;
}

void fragment(){
	vec2 uv=vec2(local.x-.41*local.y,local.z+.82*local.y)*2.6+seed;
	vec3 chip=texture(mineral,uv).rgb;
	vec3 layers=texture(quartz,uv*.58+seed.yx).rgb;
	vec2 grain=texture(pits,uv*1.81).rg*2.-1.;
	float grey=dot(chip,vec3(.25,.63,.12));
	float vein=dot(layers,vec3(.25,.63,.12));
	vec3 tint=texture(river,cap).rgb*mix(.76,1.18,seed.x);
	vec3 rock=tint*(.57+1.78*grey+.77*vein)+.23*chip;
	float foot=smoothstep(-.19,.56,rise+.38*(grey-.25));
	vec2 wet=bank_contact(site,length(VERTEX),clamp(.35+grey,.0,1.));
	ALBEDO=rock*(.57+.43*foot)*(1.-.32*wet.y);
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(grain.x,.0,grain.y)*.24);
	AO=.32+.68*foot;
	ROUGHNESS=mix(.64+.14*grey,.19,wet.x);
	SPECULAR=mix(.26,.48,wet.x);
}
