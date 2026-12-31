#include "res://shaders/local_air.gdshaderinc"

// Beds come in mirrored pairs. Convert metres, including a negative
// instance scale, before displacing each local mesh.
vec2 street_plane(mat4 frame,vec2 metres){
	vec2 x=frame[0].xz;
	vec2 z=frame[2].xz;
	return vec2(dot(x,metres),dot(z,metres))/max(vec2(dot(x,x),dot(z,z)),vec2(.0001));
}

// Phases have whole numbers of turns over Vesper's 192 m origin stride.
vec2 street_phase(vec2 xz){
	return mod(xz,vec2(192.))*(6.28318530718/192.);
}
