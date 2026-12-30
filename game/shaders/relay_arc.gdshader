// Floating arcs and claws, in the finish of the Kestrel's collar: nacre scales, a dark inlay, titanium trim
// and energy rails. UV.x runs 0..1 along the part, UV.y once round its section.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/orbital_surface.gdshaderinc"
uniform float scales = 10.;
uniform float drive = .5;                                  // how hard the rails are running
uniform float speed = .35;                                 // comets per second along the part
uniform float comets = 2.;
uniform vec3 energy : source_color = vec3(.10,.56,1.);
uniform vec3 energy_b : source_color = vec3(.10,.56,1.);  // the ridge and the seams
uniform vec3 pearl : source_color = vec3(.47,.52,.60);
float line(float d, float w){
	float a=max(fwidth(d),1e-5);
	// Rails thinner than a pixel keep their light instead of vanishing.
	return (1.-smoothstep(w-a*.5,w+a*.5,abs(d)))*min(1.,w*2./a+.25);
}
void fragment(){
	float s=UV.x;
	float u=min(UV.y,1.-UV.y);
	float across=sin(6.283185*u);                           // 0 on the ridge, 1 at the edge
	float front=step(.25,u);
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	float phase=s*scales+.22*across;
	float seam=line(fract(phase+.5)-.5,.010);
	float dark=front*(1.-smoothstep(.60,.62,across));
	float trim=front*line(across-.61,.014);
	vec3 skin=mix(pearl,vec3(.42,.6,.9),rim);
	skin*=.9+.14*fract(sin(floor(phase)*37.7)*91.3);
	ALBEDO=mix(mix(skin,vec3(.012,.02,.036),dark),vec3(.46,.42,.36),trim);
	ALBEDO*=1.-.7*seam;
	METALLIC=mix(.2,.83,max(trim,dark*.6));
	ROUGHNESS=.3+.13*seam;
	CLEARCOAT=.35;
	CLEARCOAT_ROUGHNESS=.28;
	float transmission=1.;
	if(orbital_finish){
		vec2 chart=vec2(s*scales*2.,UV.y*4.);
		vec2 metres=vec2(s*UV2.x,UV.y*clamp(UV2.x/scales*2.7,10.,260.));
		float segment=hash12(floor(chart)+14.);
		float band=(1.-smoothstep(.033,.105+fwidth(chart.x)*.26,abs(fract(chart.x+.5)-.5)));
		float occlusion=clamp(max(band*.79,seam),0.,1.);
		float service=step(.78,segment)*(1.-band);
		float grit=vnoise2(metres*vec2(.045,.33));
		vec4 plate=yard_coating(metres,chart,vec2(0.),occlusion,service,dark,grit);
		vec3 titanium=plate.rgb*mix(.67,.39,segment);
		vec3 inlay=mix(vec3(.011,.021,.036),plate.rgb*vec3(.24,.35,.56),.78);
		vec3 coat=mix(titanium,inlay,dark);
		coat*=1.-.48*occlusion;
		ALBEDO=mix(coat,vec3(.37,.32,.25)*(.48+.52*grit),trim);
		METALLIC=mix(.22,.76,max(service,max(trim,dark)));
		ROUGHNESS=filtered_roughness(.33+.18*grit+.15*occlusion+.076*dark,NORMAL);
		NORMAL=bump_dd(VERTEX,NORMAL,plate.a-.12*band-.062*service+.045*trim,.88);
		AO=1.-.52*occlusion-.23*service;
		CLEARCOAT=.15*(1.-occlusion);
		transmission=(.53+.31*segment)*(1.-band*.82);
	}
	// Each rail is a thin hot core in a saturated halo. Comets have a soft nose and a long tail.
	float run=fract(s*comets-TIME*speed);
	float comet=pow(run,6.)*smoothstep(1.,.97,run);
	float d=abs(across-.40);
	float core=front*line(d,.012);
	float halo=front*exp(-d*13.)*dark;
	float ridge=front*line(across,.010);
	float power=(.35+drive)*transmission;
	EMISSION=vec3(.02,.03,.05)*(.3+rim)
		+mix(energy,vec3(.75,.93,1.),.45)*core*(.9*power+5.*comet*power)
		+energy*halo*(.10*power+1.5*comet*power)
		+energy_b*(ridge*(.9*power+3.*comet*power)+front*exp(-across*7.)*dark*(.07*power+.8*comet*power))
		+mix(energy,energy_b,.5)*seam*dark*(.25*power+2.*comet*power);
}
