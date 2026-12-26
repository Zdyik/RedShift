shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform vec2 origin;
uniform vec2 jetty;
varying vec2 bed;

void vertex() {
	bed = (MODEL_MATRIX*vec4(VERTEX,1.)).xz+origin;
}

void fragment() {
	// Short cross-chop in the estuary, quieter sheltered pools inland.
	float salt = smoothstep(22900.,23900.,bed.y);
	float near_field = 1.-smoothstep(20.,156.,-VERTEX.z);
	float t = TIME;
	vec2 drift = vec2(.34,-.63)*t;
	vec2 p = bed+drift;
	float swell = sin(dot(bed,vec2(.53,1.62))+t*1.23);
	float long_wave = fbm2(p*vec2(.39,1.41)+vec2(swell*.21),3);
	float cross_wave = fbm2(bed.yx*vec2(1.5,.45)-drift*.95+long_wave*.43,3);
	float ripple = 0.;
	float foam = 0.;
	if(near_field>.001){
		ripple = vnoise2(p*vec2(5.,13.)+cross_wave*3.)-.5;
		// The same 8 m pitch as the iron piles, with a wider final gallery.
		vec2 q = bed-jetty;
		float post = clamp(round(q.y*.125),0.,16.);
		vec2 to = vec2(abs(q.x)-mix(4.64,14.8,step(11.5,post)),q.y-post*8.);
		float r = length(to);
		if(r<2.) {
			// Break up the crests against the current-facing side of the pile.
			vec2 eddy = to + vec2(.07*swell,.14*cross_wave-.07);
			float flecks = fbm2(eddy*8.+post-drift*.33,3);
			float broken = length(eddy)+.116*(flecks-.5);
			float wake = 1.-smoothstep(.42,1.84,r);
			float ring = sin(19.*broken-4.*t+long_wave*4.+post);
			float surf = smoothstep(.29,.64,flecks+.25*ripple+.1*ring);
			float fringe = 1.-smoothstep(.42,.71,broken);
			ripple += wake*ring*.61;
			foam = wake*surf*(fringe*.73+.4*smoothstep(.49,.98,ring));
		}
	}
	vec2 gradient = vec2(cross_wave-.5,long_wave-.5);
	gradient *= mix(.11,.26,salt)*(.47+.53*near_field);
	gradient += vec2(.019*swell,.023*cross_wave)*salt + near_field*ripple*vec2(.028,.05);
	NORMAL = normalize((VIEW_MATRIX*vec4(gradient.x,1.,gradient.y,0.)).xyz);
	float fresnel = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	vec3 channel = mix(vec3(.015,.048,.042),vec3(.014,.041,.059),salt);
	vec3 water = mix(channel,vec3(.058,.098,.119),fresnel)*(.67+.57*long_wave);
	ALBEDO = mix(water,vec3(.43,.5,.49),foam*.66);
	ROUGHNESS = .095+.081*cross_wave+.31*foam;
	SPECULAR = .48;
}
