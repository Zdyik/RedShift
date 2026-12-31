// Ray in a unit room, in an elevation's right/down coordinates. The front
// plane has z=0, the rear z=1. Return the first wall, floor or ceiling hit.
// travel is the full rear-plane displacement as a fraction of the bay.
vec3 room_exit(vec2 front,vec2 travel) {
	vec2 towards = mix(front,1.-front,step(vec2(0.),travel));
	vec2 run = towards/max(vec2(.00001),abs(travel));
	float depth = min(1.,max(0.,min(run.x,run.y)));
	return vec3(clamp(front+travel*depth,vec2(0.),vec2(1.)),depth);
}

// A frontal perspective plate already contains the floor and side returns.
// Reproject the ray hit into its original perspective. Retreat from the
// corners on the rear wall, but let the four sides reach the image edges.
vec2 room_projection(vec3 hit,float perspective) {
	return .5+(hit.xy-.5)/(1.+perspective*hit.z);
}