// People and small robots who know their own way. The clock and four numbers place each one on the ring's
// floor; no script runs. INSTANCE_CUSTOM: angle in degrees, station z, pace in m/s (0 to stand), seed.
uniform float floor_r = 3809.8;
uniform float axis_y = 3760.;
uniform float slab = 1.5;                // the decks are flat slabs this many degrees long
uniform float span = 16.;                // they turn round out of sight, this far from the lift
uniform vec2 across = vec2(0.);          // set to two z values for people who cross the street instead
uniform float hide = 1.1;                // nobody walks through the camera
varying flat vec4 mine;
vec3 ring_place(vec4 me, float t, out vec3 fore, out vec3 up){
	float a=me.x;
	float z=me.y;
	float way=me.z<0.?-1.:1.;
	bool crossing=across.y>across.x;
	if(crossing){
		float run=across.y-across.x;
		float u=fract(abs(me.z)*t/(run*2.)+me.w);
		way=u<.5?1.:-1.;
		z=across.x+run*(u<.5?u*2.:2.-u*2.);
	} else if(me.z!=0.) a=mod(a+me.z*t/floor_r*57.29578+span,span*2.)-span;
	float r=floor_r/cos(radians(a-slab*round(a/slab)));
	float q=radians(a);
	vec3 along=vec3(cos(q),sin(q),0.);
	up=vec3(-sin(q),cos(q),0.);
	if(crossing) fore=vec3(0.,0.,way);
	else if(me.z!=0.) fore=along*way;
	else { float f=me.w*6.283185+.25*sin(t*.31+me.w*40.); fore=along*cos(f)+vec3(0.,0.,1.)*sin(f); }
	return vec3(0.,axis_y,z)-up*r;
}
