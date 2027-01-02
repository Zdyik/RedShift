shader_type spatial;
// Rasterize only the exit surface of a unit box. The opaque scene can cut
// through the illuminated air well before this surface, including from inside.
render_mode unshaded, blend_add, cull_front, depth_test_disabled, depth_draw_never, fog_disabled, shadows_disabled;
#include "res://shaders/air_weather.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
uniform sampler2D surface : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 ink : source_color;
instance uniform float delay = 0.;
varying vec3 box_exit;
varying flat vec3 eye;
varying flat vec3 size_m;
varying flat float strength;

void vertex(){
	box_exit=VERTEX;
	eye=inverse(MODELVIEW_MATRIX)[3].xyz;
	size_m=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	float range_m=length(MODELVIEW_MATRIX[3].xyz);
	strength=(1.-smoothstep(268.,672.,range_m))*(.58+.43*air_weather.w+.47*planet_weather.x);
}

// Transform to projector coordinates. A straight sightline stays straight
// here, but equal steps now sample more densely at the narrow, bright lens.
vec3 project_air(vec3 p){
	p.y+=.5;
	return p/(.019+.45*p.y);
}

void fragment(){
	if(strength<.002)discard;
	float span=length(VERTEX);
	vec3 ray=(box_exit-eye)/span;
	vec3 bounds=(.5+sign(ray)*box_exit)/max(abs(ray),vec3(.0000001));
	float far_m=min(span,min(bounds.x,min(bounds.y,bounds.z)));
	float z=textureLod(surface,SCREEN_UV,0.).r;
	#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		z=z*2.-1.;
	#endif
	vec4 hit=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float near_m=max(0.,span-length(hit.xyz)/max(.000001,hit.w));
	if(near_m>=far_m)discard;
	vec3 a=project_air(box_exit-ray*near_m);
	vec3 b=project_air(box_exit-ray*far_m);
	vec3 step_q=b-a;
	// Clip the visible segment to a unit disk before evaluating any noise.
	float inv_len2=1./max(dot(step_q.xz,step_q.xz),.00000001);
	float centre=-dot(a.xz,step_q.xz)*inv_len2;
	vec2 closest=a.xz+centre*step_q.xz;
	float chord=sqrt(max(0.,(1.-dot(closest,closest))*inv_len2));
	float lo=max(0.,centre-chord);
	float hi=min(1.,centre+chord);
	if(hi<=lo)discard;

	float t=air_seconds(TIME)+delay;
	vec2 drift=vec2(-.31,.083)*t;
	float sum=0.;
	for(int i=0;i<5;i++){
		vec3 q=a+step_q*mix(lo,hi,(float(i)+.5)*.2);
		vec3 p=q*(.019/(1.-.45*q.y));
		vec3 m=p*size_m;
		float edge=max(0.,1.-dot(q.xz,q.xz));
		float plume=(1.-smoothstep(.49,.99,p.y))*(1.+3.6*smoothstep(.012,.43,p.y));
		float mist=vnoise2((m.xy+vec2(.62,-.33)*m.z+drift)*vec2(.135,.215));
		float aperture=vnoise2(q.xz*4.+delay);
		sum+=edge*edge*plume*(.18+.92*mist+.65*aperture);
	}
	// The Jacobian cancels inverse-square falloff in the expanding beam.
	float column=(far_m-near_m)*(hi-lo)*.2*(1.-.45*a.y)*(1.-.45*b.y)/(.019*.019);
	// Henyey-Greenstein, g=.42, with an isotropic component for wet haze.
	float mu=clamp(-ray.y*size_m.y,-1.,1.);
	float phase=.57+.43*.8236*pow(1.1764-.84*mu,-1.5);
	float light=sum*column*phase*.000074*strength;
	ALBEDO=mix(ink,vec3(1.),.065);
	ALPHA=light/(1.+light*2.);
}
