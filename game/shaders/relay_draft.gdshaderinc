#include "res://shaders/local_air.gdshaderinc"

// The ring is a collection of tilted deck facets. Take the wind in the
// station's world frame, then project it onto the two in-plane axes of
// each planting. Undo instance scale so a metre stays a metre.
vec2 deck_plane(mat4 frame,vec3 impulse){
	vec3 x=frame[0].xyz;
	vec3 z=frame[2].xyz;
	return vec2(dot(x,impulse),dot(z,impulse))/max(vec2(dot(x,x),dot(z,z)),vec2(.0001));
}
