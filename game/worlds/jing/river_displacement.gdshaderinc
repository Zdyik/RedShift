#include "res://worlds/jing/river_level.gdshaderinc"
uniform vec2 origin;
uniform vec4 bridge_anchors;
uniform vec4 vessel = vec4(0.);
uniform int foam_count = 0;
uniform vec4 foam_path[12]; // atlas xz, seconds since passage, speed at passage

// Air shed by the hull spreads outward and breaks into filaments. Positions
// come from the historic course. Only the short bow curl turns with the boat.
// Both the standing train and the released lip sample the same pulse.
// Do not multiply absolute time by a changing speed when decelerating.
float release_phase(float age, vec2 side) {
	return (TIME-age)*11.7+dot(side,vec2(1.9,2.45));
}

float boat_shape(vec2 p,inout vec2 tilt,out vec2 air,out vec2 shift) {
	float h = 0.;
	air = vec2(0.);
	shift = vec2(0.);
	float speed = length(vessel.zw);
	if (speed>.05 && distance(p,vessel.xy)<6.) {
		vec2 astern = -vessel.zw/speed;
		vec2 side = vec2(-astern.y,astern.x);
		vec2 rel = p-vessel.xy;
		float back = dot(rel,astern)+3.83;
		float across = dot(rel,side);
		float power = smoothstep(.1,5.,speed)*smoothstep(-.5,.6,back)*(1.-smoothstep(2.,5.2,back));
		float phase = abs(across)-.27-.33*back;
		float crest = power*exp(-abs(phase)*2.85);
		h = wave_train(phase,.75,power*.132,side*sign(across)-.33*astern,tilt);
		air = vec2(crest,1.18*crest);
	}
	if (foam_count==0 || distance(p,foam_path[0].xy)>26.) return h;
	vec4 head = speed>.2 ? vec4(vessel.xy,0.,speed) : foam_path[0];
	float nearest = 900.;
	vec4 best = head;
	vec2 away = vec2(0.);
	vec2 tangent = -vessel.zw/max(.05,speed);
	for(int i=0;i<foam_count;i++) {
		vec4 tail = foam_path[i];
		vec2 edge = tail.xy-head.xy;
		float u = clamp(dot(p-head.xy,edge)/max(dot(edge,edge),.0001),0.,1.);
		vec4 q = mix(head,tail,u);
		vec2 d = p-q.xy;
		if (dot(d,d)<nearest) {
			best = q;
			nearest = dot(d,d);
			away = d;
			if(dot(edge,edge)>.0001)tangent=edge*inversesqrt(dot(edge,edge));
		}
		head = tail;
	}
	float age = best.z;
	float r = sqrt(nearest);
	float energy = smoothstep(.4,4.65,best.w)*(1.-smoothstep(.51,1.7,age));
	// A projection clamped to the bow is not part of the trail.
	// Fade it into the short bow curl, avoiding a ring ahead of the hull.
	if(speed>.2) energy*=smoothstep(-.68,1.12,dot(vessel.xy-p,vessel.zw)/speed);
	// Emission time stays with the parcel while it drifts and the ferry
	// turns. The pressure ridge fans outward, but the foam behind it
	// slows and tears into older and younger packets.
	vec2 outward = away/max(r,.1);
	float distance_aft = age*best.w;
	float id = release_phase(age,outward*smoothstep(.035,.56,r));
	float packet = sin(1.74*id+.73*sin(2.91*id));
	float breakup = sin(4.14*id-5.68*age+1.64*r);
	float phase = r-(1.26+age*min(3.74,.327*best.w))+.19*packet+.061*breakup;
	float crest = energy*exp(-abs(phase)*(3.84-1.26*age));
	float turn = r-.99+.35*(distance_aft-3.61)+.113*packet;
	float roll = energy*smoothstep(1.53,3.3,distance_aft)*exp(-2.42*abs(turn));
	float trench = energy*smoothstep(3.23,4.55,distance_aft)*exp(-r*r*.83);
	float curl = sin(5.48*r+2.21*id-8.2*age);
	float backwash = exp(-abs(phase+.56))*energy*smoothstep(.11,.82,age);
	// A return wave moves inwards at both shoulders. In the trough
	// behind the transom its two fronts form a rolling cross wake.
	float merge = energy*smoothstep(3.55,5.22,distance_aft);
	float width = 1.21+.84*age;
	float core = merge*exp(-r*r/(width*width));
	float crestline = 27.3*(age-TIME)-5.4*age-1.31*r*r;
	float bore = sin(crestline);
	float cap = core*smoothstep(-.18,.96,bore);
	float column = .63*crest+.54*core+.61*roll+.17*backwash;
	float rim = .93*crest+1.26*cap+1.05*roll+.19*backwash;
	air = max(air,vec2(column,rim)*(.84+.17*curl+.17*breakup));
	h += wave_train(phase,.77+.35*age,energy*(.16+.035*curl),outward,tilt);
	h += wave_train(phase-1.11,.94,energy*smoothstep(.09,.52,age)*.081,outward,tilt);
	h += wave_train(turn,.72,.121*energy*smoothstep(1.53,3.3,distance_aft),outward+.35*tangent,tilt);
	// Outward crestlets intersect the oblique train. Their transverse
	// slope is analytic, avoiding per-triangle flashes in the stern wash.
	float fan=5.48*r+2.21*id-8.2*age;
	float amplitude=.046*backwash+.023*crest;
	h+=amplitude*curl-.044*trench;
	tilt-=outward*5.48*amplitude*cos(fan);
	h+=core*.103*(bore+.29*(bore*bore-.5));
	vec2 slope=tangent*(21.9/max(4.,best.w))-2.62*away;
	tilt-=slope*(.103*core*cos(crestline)*(1.+.58*bore));
	// Rotate the air film in counter-flowing eddies. Follow the
	// historical course, so old bubbles don't yaw with the boat.
	float spin=.76*id+3.73*age;
	shift=outward*(.104*core*cos(spin)+.081*roll*sin(spin))
		+tangent*(.154*core*sin(spin)+.12*backwash*curl+.05*crest);
	return h;
}

// Match the 12.5 cm wave field near the boat. river_medium.gdshader
// uses the inverse mapping to reconstruct the actual camera waterline.
vec2 river_node(vec2 i) {
	vec2 k = abs(i);
	vec2 apron = exp(max(k-96.,vec2(0.))*.274573)-1.;
	vec2 rim = clamp(k-64.,vec2(0.),vec2(32.));
	return sign(i)*(min(k,vec2(64.))*.125+rim*.25+.8*apron);
}

float river_displacement(vec2 p,vec2 offset,out vec2 tilt,out vec2 foam,out vec2 shift) {
	vec2 air, breaker;
	float swell = surface_swell(p,tilt);
	float fade = 1.-smoothstep(16.,23.,max(abs(offset.x),abs(offset.y)));
	float ridge = boat_shape(p,tilt,air,shift);
	vec2 q0 = p-bridge_anchors.xy, q1 = p-bridge_anchors.zw;
	ridge += pier_shape(dot(q0,q0)<dot(q1,q1) ? q0 : q1,tilt,breaker);
	foam = max(air,breaker)*fade;
	shift *= fade;
	tilt *= fade;
	return (swell+ridge)*fade + wake_height(p);
}
