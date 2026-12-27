shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, depth_draw_always;
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/psrdnoise2.gdshaderinc"
uniform sampler2D behind : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_map : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec2 origin;
uniform vec4 bridge_anchors;
// Global map coordinates, then the signed velocity of the active boat.
uniform vec4 vessel = vec4(0.);
varying vec2 pos;

void vertex() {
	pos = (MODEL_MATRIX*vec4(VERTEX,1.)).xz + origin;
}

// Forward+ perspective, reverse Z. Screen space rays reflect piers, hulls
// and trees near the banks. Missing or off-screen hits fall back to the sky.
float eye_z(vec2 uv, mat4 ip) {
	float raw = textureLod(depth_map,uv,0.).r;
	return -ip[3].z/(ip[2].w*raw+ip[3].w);
}
vec3 bounce(vec3 at, vec3 ray,mat4 proj,mat4 ip) {
	float step_size = .053+min(85.,-at.z)*.0072;
	float march = step_size;
	float gap = 0.;
	vec2 pick = vec2(0.);
	float impact = 0.;
	for(int i=0; i<22; i++) {
		vec3 p = at+march*ray;
		vec4 clip = proj*vec4(p,1.);
		vec2 q = clip.xy/clip.w*.5+.5;
		if (p.z>-.08 || any(greaterThan(abs(q-.5),vec2(.499)))) break;
		float d = eye_z(q,ip);
		float delta = -p.z-d;
		if (delta>0. && delta<step_size*1.71+.19 && gap<=0.) {
			float t = min(1.,delta/max(.001,delta-gap));
			vec4 original = proj*vec4(at+(march-step_size*t)*ray,1.);
			pick = original.xy/original.w*.5+.5;
			if (abs(eye_z(pick,ip)-d) > step_size*1.83) pick = q;
			vec2 edge = min(q,1.-q);
			impact = smoothstep(0.,.046,min(edge.x,edge.y))*(1.-smoothstep(32.,90.,march));
			break;
		}
		gap = delta;
		step_size *= 1.24;
		march += step_size;
	}
	return vec3(pick,impact);
}
void fragment() {
	float t = TIME;
	vec2 skew = mat2(vec2(.915,.404),vec2(-.404,.915))*pos;
	vec2 a = skew*vec2(.51,2.45)+t*vec2(-.21,.63);
	vec2 b = skew*vec2(1.37,8.2)-t*vec2(-.31,1.19);
	float fetch = smoothstep(.05,.87,vnoise2(skew*.036+t*.022));
	vec2 swell, ripples;
	float large = psrdnoise(a,vec2(0.),t*.31,swell)*.45;
	float ripple = psrdnoise(b+large*.67,vec2(0.),-t*.49,ripples)*.48;
	float far = smoothstep(39.,226.,-VERTEX.z);
	float amp = (.68+fetch*.52)*(1.-far*.67);
	// Transform the analytic slopes back from the wind frame. Filter out
	// capillary waves smaller than the pixel footprint at grazing angles.
	float detail = 1.-smoothstep(.43,1.69,length(fwidth(b)));
	vec2 slope = swell*vec2(.0047,.018)+ripples*vec2(.0027,.0098)*detail;
	vec2 gradient = mat2(vec2(.915,-.404),vec2(.404,.915))*(-slope)*amp;
	float froth = 0.;
	float meniscus = 0.;
	vec2 q0 = pos-bridge_anchors.xy, q1 = pos-bridge_anchors.zw;
	vec2 bridge = dot(q0,q0)<dot(q1,q1) ? q0 : q1;
	if (abs(bridge.x)<11. && abs(bridge.y)<39. && far<1.) {
		// Signed distance to the two sloping faces and the rectangular stem
		// of each 3 m pier. Ripples curve around its actual pointed nose.
		float station = abs(bridge.y)<24.5 ? 13.5 : 35.5;
		float cross_stream = abs(bridge.y)-station;
		vec2 wall = vec2(abs(bridge.x)-8.84,abs(cross_stream));
		vec2 edge = normalize(vec2(1.5,2.34));
		float along = wall.y-1.5;
		float bow = dot(wall,edge);
		float sep = max(along,bow);
		vec2 side = (bow>along ? edge : vec2(0.,1.))*vec2(sign(bridge.x),sign(bridge.y*cross_stream));
		float turn = (1.-smoothstep(.06,1.47,sep))*smoothstep(-.07,.025,sep)*(1.-far);
		float curl = sin(sep*24.-t*2.8+large*2.2+.7*sin(pos.y*8.+t));
		gradient += side*turn*(curl*.042+.042*ripple);
		meniscus = turn*(1.-smoothstep(.012,.16,sep));
		froth = turn*smoothstep(.49,.95,.39*curl+.63*ripple+.34*large+.19)*.42;
	}
	float speed = length(vessel.zw);
	if (speed>.05 && length(pos-vessel.xy)<28.) {
		vec2 astern = -vessel.zw/speed;
		vec2 side = vec2(-astern.y,astern.x);
		vec2 rel = pos-vessel.xy;
		float back = dot(rel,astern)+2.86;
		float across = dot(rel,side);
		float trail = 7.2+speed*.79;
		float wake = smoothstep(.05,5.,speed)*smoothstep(-1.,1.5,back)
			*(1.-smoothstep(trail*.43,trail*1.41,back));
		float phase = abs(across)-.68-back*.304;
		float crest = wake*exp(-abs(phase)*1.51);
		gradient += (side*sign(across)-.304*astern)*crest*.154*sin(phase*7.+large*2.);
		froth = max(froth,crest*smoothstep(-.13,.5,ripple+large*.49)*.57);
	}
	vec3 n = normalize(vec3(gradient.x,1.,gradient.y));
	NORMAL = mat3(VIEW_MATRIX)*n;
	float cosi = clamp(dot(NORMAL,VIEW),0.,1.);
	float f = .021+.979*pow(1.-cosi,5.);
	float path = max(0.,eye_z(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z);
	// A perturbed reflection normal should not change water depth. Use
	// the actual vertical component of the eye ray for the wet edge.
	float depth = path*max(.018,abs(dot(mat3(VIEW_MATRIX)*vec3(0,1,0),VIEW)));
	float shallow = 1.-smoothstep(0.,.92,depth);
	vec2 under = SCREEN_UV+gradient*.034*smoothstep(.0,.31,path);
	if (eye_z(under,INV_PROJECTION_MATRIX)<-VERTEX.z) under = SCREEN_UV;
	vec3 bed = textureLod(behind,under,0.).rgb;
	vec3 ray = reflect(-VIEW,NORMAL);
	vec3 hit = vec3(0.);
	if (-VERTEX.z<136. && dot(ray,mat3(VIEW_MATRIX)*vec3(0,1,0))>.002) {
		hit = bounce(VERTEX,ray,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
		hit.z *= 1.-smoothstep(76.,136.,-VERTEX.z);
	}
	vec3 mirror = min(textureLod(behind,hit.xy,0.).rgb,vec3(5.));
	float silt = vnoise2(pos*.142+vec2(-t*.027,0.)+large*.26);
	vec3 body = mix(vec3(.007,.021,.021),vec3(.019,.035,.026),silt);
	body = mix(body,vec3(.05,.058,.031),shallow*(.47+.33*silt));
	vec3 transmission = .84*exp(-vec3(1.95,1.37,1.51)*min(32.,path));
	float wrack = (1.-smoothstep(.0,.175,depth))*(1.-far);
	float fleck = max(froth,smoothstep(.67,.94,ripple+large*.31+.45)*wrack*(1.-.67*meniscus));
	ALBEDO = body*(1.-transmission)*(1.-.69*f)*(.86+fetch*.21)+vec3(.37,.38,.34)*fleck;
	EMISSION = bed*transmission*(1.-f)*(.94+.08*silt);
	// Use the HDR sky for reflections that leave the frame.
	RADIANCE = vec4(mirror,hit.z);
	SPECULAR = .31;
	ROUGHNESS = .099+.084*fetch+.23*fleck+.066*far-.051*meniscus;
}
