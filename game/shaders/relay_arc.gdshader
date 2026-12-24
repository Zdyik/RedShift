// Floating arcs and claws, in the finish of the Kestrel's collar: nacre scales, a dark inlay, titanium trim
// and energy rails. UV.x runs 0..1 along the part, UV.y once round its section.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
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
	// Each rail is a thin hot core in a saturated halo. Comets have a soft nose and a long tail.
	float run=fract(s*comets-TIME*speed);
	float comet=pow(run,6.)*smoothstep(1.,.97,run);
	float d=abs(across-.40);
	float core=front*line(d,.012);
	float halo=front*exp(-d*13.)*dark;
	float ridge=front*line(across,.010);
	float power=.35+drive;
	EMISSION=vec3(.02,.03,.05)*(.3+rim)
		+mix(energy,vec3(.75,.93,1.),.45)*core*(.9*power+5.*comet*power)
		+energy*halo*(.10*power+1.5*comet*power)
		+energy_b*(ridge*(.9*power+3.*comet*power)+front*exp(-across*7.)*dark*(.07*power+.8*comet*power))
		+mix(energy,energy_b,.5)*seam*dark*(.25*power+2.*comet*power);
}
