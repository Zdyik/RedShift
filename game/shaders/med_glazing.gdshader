shader_type spatial;
render_mode blend_mix, cull_back, depth_draw_never, unshaded;

// The sliding fronts were merged into the cabin mesh. Local coordinates
// remain in metres relative to the vessel, including during orbital flight.
varying vec3 pos;
void vertex() { pos=VERTEX; }

void fragment() {
	vec3 ray=normalize(transpose(mat3(VIEW_MATRIX * MODEL_MATRIX))*reflect(-VIEW,NORMAL));
	float f=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),5.);
	vec2 plate=vec2(5.-pos.z,pos.y-5.8);
	float cut=min(.38-abs(plate.y),abs(mod(plate.x+.3215,.643)-.3215));
	float edge=1.-smoothstep(.001,.009+length(fwidth(plate)),abs(cut));
	// Project the overhead diffuser into the pane. A finite emitter has
	// a soft penumbra even in the centre of a perfectly clean panel.
	vec3 ceiling=pos+ray*((7.16-pos.y)/max(.06,ray.y));
	vec2 d=abs(ceiling.xz-vec2(-3.54,6.71))-vec2(.62,1.37);
	float panel=(1.-smoothstep(-.09,.34,max(d.x,d.y)))*smoothstep(.04,.25,ray.y);
	vec3 wall=pos+ray*((-1.43-pos.x)/max(.07,ray.x));
	float strip=exp(-abs(wall.y-6.86)*7.)*smoothstep(.2,.75,ray.x);
	float film=.066+.285*f+.075*panel+.061*strip;
	vec3 radiance=mix(vec3(.035,.063,.077),vec3(.32,.42,.48),smoothstep(-.1,.7,ray.y));
	radiance+=vec3(.49,.57,.60)*(panel+.47*strip);
	ALBEDO=mix(radiance,vec3(.074,.126,.131),edge*.76);
	ALPHA=min(.66,film+.27*edge);
}
