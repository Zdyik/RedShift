// Shared by the soil, shadow grass, near blades and trail debris. The lookup
// only selects candidates. Sole contours are evaluated in continuous metres.
uniform sampler2D print_cells : repeat_disable, filter_nearest;
uniform vec4 print_pose[64];
uniform vec4 print_age[64];
uniform vec4 print_frame = vec4(0.);
uniform vec2 print_origin;

ivec4 nearby_steps(vec2 p) {
	vec2 uv = (p-print_frame.xy)*.05;
	if (max(abs(uv.x-.5),abs(uv.y-.5))>=.5) return ivec4(0);
	return ivec4(textureLod(print_cells,uv,0.)*255.+.5);
}

vec2 sole_xy(vec2 p,int i) {
	vec4 pose = print_pose[i];
	vec2 d = p-pose.xy;
	return vec2(dot(d,vec2(-pose.w,pose.z))*sign(print_age[i].y),dot(d,pose.zw));
}

float step_load(int i) {
	float life = print_age[i].w<0. ? 0. : (print_frame.z-print_age[i].w)*print_frame.w;
	return abs(print_age[i].y)*(1.-smoothstep(.06,1.,life));
}

// Directional bend and remaining compression. Only live blades spring
// back at toe-off. Stones and loose sticks follow the slower soil response.
vec3 pressed_cover(vec2 world, float damp) {
	vec2 p = world+print_origin;
	ivec4 ids = nearby_steps(p);
	vec3 amount = vec3(0.);
	for (int j=0;j<4;j++) {
		int i = ids[j]-1;
		if (i<0) break;
		vec2 q = sole_xy(p,i)*vec2(7.65,4.29);
		float weight = step_load(i)*(1.-smoothstep(.16,1.,dot(q,q)));
		if (weight<=0.) continue;
		if (damp>=0.) {
			vec4 stamp = print_age[i];
			weight *= smoothstep(.0,.072,print_frame.z-stamp.x+.018);
			if (stamp.w>=0.) {
				float t = (print_frame.z-stamp.w)*(1.-.26*damp);
				float bend = .19+.22*damp;
				if (t<1.2) {
					float response = exp(-5.6*t)*(cos(15.*t)+.373*sin(15.*t));
					bend += (1.-bend)*response;
				}
				weight *= bend;
			}
			amount.xy += print_pose[i].zw*(.12+.093*stamp.z)*weight;
		}
		amount.z += weight;
	}
	return amount/max(1.,amount.z);
}

// X is compaction, Y is pushed-up clay, Z is tread relief. Repeated steps
// converge on a limit to preserve surface colour.
vec3 soil_impression(ivec4 ids,vec2 p,float grit_noise,float px,float saturation,out vec2 liquid) {
	liquid = vec2(0.);
	vec3 field = vec3(0.);
	for (int j=0;j<4;j++) {
		int i = ids[j]-1;
		if (i<0) break;
		vec2 q = sole_xy(p,i);
		if (abs(q.x)>.11 || abs(q.y)>.2) continue;
		vec4 stamp = print_age[i];
		float elapsed = print_frame.z-stamp.x;
		float toe_off = stamp.w<0. ? 0. : print_frame.z-stamp.w;
		float rolling = smoothstep(-.09,.12,q.y);
		float loaded = smoothstep(-.04,.046,elapsed-rolling*.038*(1.-stamp.z));
		float relax = smoothstep(.015,.42,toe_off);
		float peel = smoothstep(.0,.085,toe_off)*(1.-relax);
		// The toe drags a few millimetres of wet clay forward on release.
		q.y -= .011*rolling*peel*stamp.z*saturation;
		// Round heel, asymmetric arch and broad ball, each in foot space.
		float heel = length((q-vec2(.004,-.091))/vec2(.053,.065));
		float waist = length((q-vec2(.019,-.025))/vec2(.032,.089));
		float ball = length((q-vec2(-.004,.062))/vec2(.066,.099));
		float d = (min(heel,min(waist,ball))-1.)*.062+.013*(grit_noise-.5);
		if (d>.059) continue;
		float edge = .004+min(.014,px*.51);
		float bed = 1.-smoothstep(-.009-edge,edge,d);
		float squeeze = loaded*stamp.z*(1.-relax)*(.32+.68*saturation);
		float ridge = 1.-smoothstep(.0,.014+edge+.009*squeeze,abs(d-.008-.009*squeeze));
		// A reversing heel brake, split lugs and a worn strip beneath the
		// ball of the foot. Break their edges with soil grains in metres.
		float across = abs(q.x);
		float line = q.y+mix(-.33,.49,smoothstep(-.07,-.015,q.y))*across+.005*(grit_noise-.5);
		float tread = abs(fract(line/.035)-.5);
		float groove = (1.-smoothstep(.08,.21,tread))*smoothstep(.002,.008,across);
		float rail = 1.-smoothstep(.001,.005+px,abs(d+.022));
		groove = max(groove,.75*rail)*(1.-smoothstep(.003,.012,px))*(1.-smoothstep(-.009,-.003,d));
		float pressure = step_load(i)*loaded;
		float amount = bed*pressure*(.72+.27*smoothstep(.038,.087,abs(q.y)));
		// Water re-enters from the displaced edge, washing out the small
		// ridges first. The deepest part of the heel holds wet sediment.
		float delay = .06+.26*clamp(-d*16.,0.,1.)+.052*rolling;
		float fill = saturation*smoothstep(delay,delay+.39,toe_off);
		liquid += vec2(pressure*ridge*(squeeze+.54*peel),amount*fill);
		field += vec3(amount*(1.-.16*fill),ridge*pressure*(.84+.42*squeeze),
			amount*groove*(1.-.59*fill));
	}
	liquid = min(liquid,vec2(1.));
	return 1.-exp(-field*vec3(2.07,1.43,1.88));
}
