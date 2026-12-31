// Local +Z points downstream. Integrate radiance and transmittance up to
// the first opaque surface, including views down the nozzle or from inside it.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler3D eddies : repeat_enable, filter_linear;
uniform float plume_len = 20.;
uniform float r0 = 1.;
uniform float throttle = .68;
uniform float energy = 1.;
uniform bool recessed=false;
uniform vec3 col_mid : source_color;
uniform float seed = 0.;
uniform int steps = 40;
varying vec3 local;
varying vec3 viewer;

void vertex(){
	local = VERTEX;
	viewer = (inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}
float fog(vec3 v){
	return textureLod(eddies,v,0.).r;
}
void fragment(){
	if(throttle<=.001) discard;
	vec3 ray = normalize(local-viewer);
	vec3 origin = viewer + vec3(0.,0.,plume_len*.5);
	float power = clamp(throttle,0.,1.35);
	float drive = min(1.,power);
	float len = plume_len*min(1.,.12+.84*power);
	float width = r0*3.42;
	vec3 inv = 1./(ray+vec3(.0000002));
	vec3 p0 = (vec3(-width,-width,0.)-origin)*inv;
	vec3 p1 = (vec3(width,width,len)-origin)*inv;
	vec3 enter = min(p0,p1), leave=max(p0,p1);
	float near_t = max(0.,max(enter.x,max(enter.y,enter.z)));
	float far_t = min(leave.x,min(leave.y,leave.z));
	float zdepth = texture(depth_tex,SCREEN_UV).r;
	vec4 hit = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,zdepth,1.);
	far_t = min(far_t,length(hit.xyz)/max(abs(hit.w),.0000001));
	if(far_t<=near_t) discard;
	// Skip the empty corners of the bounding box.
	float side2 = max(.00001,dot(ray.xy,ray.xy));
	float closest = clamp(-dot(origin.xy,ray.xy)/side2,near_t,far_t);
	if(length(origin.xy+ray.xy*closest)>width) discard;
	float dt = (far_t-near_t)/float(steps);
	float d = dt/r0;
	float jitter = fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))));
	vec3 p = (origin+ray*(near_t+dt*(.3+.4*jitter)))/r0;
	float speed = TIME*1.15+seed*9.4;
	float shock_spacing = 1.85+drive*.94;
	float heat = .95+.05*sin(TIME*26.+seed)*sin(TIME*9.5+seed*31.);
	float transmittance = 1.;
	vec3 total = vec3(0.);
	vec3 hot = vec3(.56,.89,1.);
	vec3 blue = mix(vec3(.008,.116,1.),col_mid,.17);
	for(int i=0;i<steps;i++){
		float t = clamp(p.z*r0/len,0.,1.);
		float fade = 1.-smoothstep(.54,1.,t);
		// Broad vortices carry the outer envelope. Advect the fine filaments faster.
		vec3 q = vec3(p.xy*.139,p.z*.064-speed*.62);
		float a = fog(q+seed);
		float b = fog(q.yzx*1.83+vec3(2.72,-speed*.23,seed));
		float tendril = fog(vec3(p.xy*.43,p.z*.084-speed*1.22)+a*.46);
		float eddy = .55*a+.28*b+.17*tendril;
		vec2 warp = (vec2(a,b)-.5)*(.06+1.97*t);
		float radial = length(p.xy+warp);
		float wind = clamp(eddy*2.-.43,.02,1.35);
		float phase = p.z/shock_spacing*(1.+t*.36);
		float shock = .5+.5*cos(phase*6.283-1.6+wind*.36);
		float hot_zone = 1.-smoothstep(.015,.45,t);
		float radius = max(.08,(.73-.66*t)*(.48+.52*shock)+.082*(b-.5));
		float inner = exp(-2.7*pow(radial/radius,2.))*hot_zone;
		float cells = pow(shock,6.)*exp(-8.*radial*radial)*hot_zone;
		float envelope = .85+.28*t+1.42*t*t+(.17+1.38*t)*(wind-.53);
		float x = radial/max(.25,envelope);
		float shell = exp(-pow(abs(x-.69)*4.,2.));
		float fray = smoothstep(.36,.7,tendril)*1.1+.11;
		float mist = exp(-2.26*x*x)*wind*wind*(.18+.96*fray);
		mist *= (1.-smoothstep(2.63,3.38,length(p.xy)))*fade*(1.-.64*t);
		float flame = (1.-smoothstep(.21,.79,x))*(1.-smoothstep(.02,.59,t));
		float lip = exp(-p.z*3.3)*(1.-smoothstep(.62,1.,radial));
		vec3 scatter = mix(vec3(.19,.043,.78),blue,1.-smoothstep(.23,1.07,x));
		vec3 source = hot*(inner*.96+cells*3.4+lip*2.85);
		source += mix(blue,vec3(.03,.48,1.),hot_zone)*flame*.47;
		source += scatter*mist*(.36+.60*shell);
		float density = .26*inner+.11*mist+.075*flame;
		total += transmittance*source*d;
		transmittance *= exp(-density*d);
		p += ray*d;
	}
	// Compress long axial paths so the separate exhaust cones still read from aft.
	float axial = pow(abs(ray.z),5.);
	total *= energy*(.46+.08*drive)*heat*smoothstep(.0,.42,power)*(.61+.39*power)/(1.+2.55*axial);
	// Do not integrate a luminous slab across the whole bell when looking
	// back along the jet. Preserve the visible wall, narrow axial core
	// and broad side-on shock cells at the same volumetric sample count.
	if(recessed){
		float aperture=length((origin-ray*(origin.z/max(abs(ray.z),.001)*sign(ray.z))).xy)/r0;
		float aft=smoothstep(.42,.92,-ray.z);
		float inside=1.-smoothstep(.34,.84,aperture);
		float gain=mix(.65,.135+.24*inside,aft);
		total*=gain*vec3(.64,.84,1.)*(.51+.49*drive);
		total/=1.+.13*total.b;
	}
	ALBEDO=total/(1.+total*.052);
	ALPHA=1.;
}
