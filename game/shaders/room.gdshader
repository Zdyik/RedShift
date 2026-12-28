// The rooms behind the hall's windows (art/hall.py). Their light was worked out corner by corner when they were
// modelled and is stored in the vertex colours, so a lit office costs one flat colour a pixel.
shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform float power = 1.;
varying flat vec4 use;                   // per room: how bright, how warm
void vertex(){ use=INSTANCE_CUSTOM; }
void fragment(){
	vec3 c=COLOR.rgb*COLOR.rgb*4.;
	vec3 tint=mix(vec3(.90,.97,1.06),vec3(1.10,.97,.80),use.y);
	ALBEDO=c*tint*use.x*power;
}
