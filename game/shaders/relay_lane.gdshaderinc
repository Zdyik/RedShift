// The lanes, shared by the ships (relay_fleet) and the light behind them (relay_wake).
// INSTANCE_CUSTOM is place in the lane, pace, slot, seed.
uniform int lane = 0;                    // 0 round the ring, 1 through the freight locks, 2 straight, 3 up and down a beat
uniform float axis_y = 3760.;
uniform float radius = 4560.;            // lanes 0 and 3
uniform float depth = 1180.;             // station z of lanes 0 and 3
uniform vec2 spread = vec2(30.,60.);     // width of the lane: outward, and along z
uniform float speed = 60.;               // metres a second; the sign is the direction
uniform float size = 1.;
uniform vec3 from = vec3(0.);            // lane 2
uniform vec3 to = vec3(0.);
uniform vec3 cycle = vec3(70.,2600.,3912.);  // lane 1: seconds a round, how far out it starts, radius of the locks
uniform float reach = .05;               // lane 3: radians either side of its post
uniform float stand = 0.;                // lane 3: 1 turns the keel to the station's face
uniform float over = 0.;                 // lane 0: metres it swings aside to leave Bay 3's approach clear
vec3 out_from(float a){ return vec3(sin(a),-cos(a),0.); }
vec3 where(float t, vec4 me){
	if(lane==0){
		float a=6.283185*me.x+t*speed/radius;
		float b=mod(a+3.14159,6.283185)-3.14159;
		float r=radius+over*exp(-b*b/.0169)+spread.x*(me.z*2.-1.);
		return vec3(0.,axis_y,depth+spread.y*(fract(me.z*7.3)*2.-1.))+out_from(a)*r;
	}
	if(lane==3){
		float a=6.283185*me.x+reach*sin(t*speed/(radius*reach)*(.8+.4*me.y)+me.w*6.283);
		return vec3(0.,axis_y,depth+spread.y*(me.z*2.-1.))+out_from(a)*(radius+spread.x*(fract(me.z*5.1)*2.-1.));
	}
	if(lane==1){
		// In fast, brake, creep through the door; a while later out again on the other side of the lane.
		float a=6.283185*me.x;
		float u=fract(t/(cycle.x*(.85+.3*me.y))+me.z);
		float way=u<.5?1.:-1.;
		float v=fract(u*2.);
		float s=u<.5?1.-v:v;
		vec3 along=vec3(cos(a),sin(a),0.);
		float bow=pow(s,1.6)*(500.+500.*me.w)*sign(sin(a)+.001)*way;
		return vec3(0.,axis_y,821.+cycle.y*pow(s,2.4))+out_from(a)*(cycle.z+pow(s,2.)*(200.+500.*me.w))+along*(way*10.*smoothstep(0.,.1,s)+bow);
	}
	float s=fract(me.x+t*speed/distance(from,to));
	vec3 dir=normalize(to-from);
	return mix(from,to,s)+normalize(cross(vec3(0.,1.,0.),dir))*spread.x*(me.z*2.-1.)+vec3(0.,1.,0.)*spread.y*(fract(me.z*7.3)*2.-1.);
}
// Place, heading and up for one ship. Returns 0 while it is indoors.
float fly(vec4 me, float t, out vec3 p, out vec3 dir, out vec3 up){
	p=where(t,me);
	dir=where(t+.4,me)-p;
	if(lane==3) dir=mix(dir,vec3(cos(6.283185*me.x),sin(6.283185*me.x),0.),.999);
	float show=lane==1?step(840.,p.z):1.;
	if(dot(dir,dir)>1e6){ show=0.; dir=vec3(0.,0.,1.); }
	dir=normalize(dir);
	up=lane==2?vec3(0.,1.,0.):(lane==3 && stand>.5?vec3(0.,0.,1.):normalize(vec3(0.,axis_y,p.z)-p));
	return show;
}
