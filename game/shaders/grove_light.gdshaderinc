// Stem lookup stays fixed in the wind. The receiver follows this frame's
// deformed leaf, including deformation along the length of a blade.
uniform sampler2D grove_neighbours : hint_default_black, filter_nearest, repeat_disable;
uniform bool grove_light = false;
varying flat vec3 grove_anchor;

vec2 grove_ambient(float original, float direct_share, vec3 surface, vec3 n, float distance_m) {
	vec2 previous = vec2(original,direct_share);
	if(!grove_light || distance_m>=62.) return previous;
	vec2 anchor = grove_anchor.xz;
	ivec2 cell = ivec2(floor(anchor+.5)) & ivec2(255);
	vec4 slots = texelFetch(grove_neighbours,cell,0);
	if(slots.x<.5) return previous;
	float visible = 1.;
	// Four donors with the largest apparent crown area. Integrate a
	// porous ellipsoid, not an opaque sphere or a ground shadow stamp.
	for(int i=0;i<4;i++) {
		int id = int(slots[i]) - 1;
		if(id<0) break;
		ivec2 entry = ivec2(2*(id%128),256+id/128);
		vec4 crown = texelFetch(grove_neighbours,entry,0);
		vec4 shape = texelFetch(grove_neighbours,entry+ivec2(1,0),0);
		vec2 delta = mod(crown.xz-anchor+128.,256.)-128.;
		if(dot(delta,delta)<.001) continue;
		vec3 v = vec3(delta.x+shape.x,crown.y-grove_anchor.y,delta.y+shape.z)-surface;
		float lens = max(.25,dot(v,v));
		vec3 axis = v*inversesqrt(lens);
		float vertical = v.y/shape.y;
		float radial2 = dot(v.xz,v.xz)/(crown.w*crown.w);
		float area = 1./(1.+radial2+vertical*vertical);
		// A crown below a leaf removes some ground return, never the
		// incident zenith. A blade still admits light through its back.
		float upper = smoothstep(-1.1,.85,vertical);
		float facing = clamp(.63+.37*dot(n,axis),.25,1.);
		float intercepted = area*shape.w*(.22+1.03*upper)*(.57+.65*facing);
		visible *= 1.-min(.72,intercepted);
	}
	float local = (1.-visible)*(1.-smoothstep(36.,62.,distance_m));
	// Reduce the remaining sky component. Keep the authored cavities
	// and direct-light attenuation intact when AO_LIGHT_AFFECT is used.
	float base = min(original,1.);
	float result = base-max(.0,base-.22)*min(.81,1.26*local);
	if(result>=base) return previous;
	return vec2(result,direct_share*(1.-base)/max(.0001,1.-result));
}
