#include "res://shaders/water_field.gdshaderinc"
#include "swell.gdshaderinc"
#include "inland.gdshaderinc"
// Absolute altitude of the last wet part of the garment, or below the map.
uniform float fabric_mark = -20.;
uniform vec2 origin;
varying vec2 gear_level;

vec2 gear_height(vec3 world,float t,vec3 camera){
	if(fabric_mark< -10.) return vec2(2.);
	vec2 xz=world.xz+origin;
	float salt=smoothstep(22900.,23900.,xz.y);
	float d=distance(world.xz,camera.xz);
	float h=swell_height(xz-jetty,t,d,salt)+inland_waves(xz,t,lake_fade(salt,d)).x;
	h+=wake_height(xz)+pile_runup(xz-jetty,t)*(1.-smoothstep(9.,18.,d));
	return world.y-vec2(h,fabric_mark);
}

// The film is specular only on the air side. Pore moisture follows the
// previous immersion depth up the bank and stays behind as the film drains.
vec2 gear_wet(float grain) {
	vec2 h=gear_level-vec2(.023,.049)*grain;
	float liquid=1.-smoothstep(-.005,.058,h.x);
	float soaked=max(liquid,1.-smoothstep(-.046,.043,h.y));
	float film=liquid*smoothstep(-.063,-.003,h.x);
	return vec2(soaked,film);
}
