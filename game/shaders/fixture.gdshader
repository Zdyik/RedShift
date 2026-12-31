// Shared by legacy kit parts and imported running lights. Physical units on
// boxes, a view-dependent luminous jacket on lathed and arbitrary glTF meshes.
shader_type spatial;
#include "res://shaders/emitter.gdshaderinc"
uniform vec3 plastic : source_color;
uniform vec3 source : source_color;
uniform float power;
uniform float gloss_width;
uniform float metal;
uniform sampler2D scratches : filter_linear_mipmap, repeat_enable;
instance uniform vec3 fixture_span = vec3(0.);
varying vec3 metres;
varying vec3 axes;
varying flat vec3 dims;
void vertex() {
	vec3 stretch = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	metres = VERTEX*stretch;
	dims = fixture_span*stretch;
	axes = NORMAL;
}
void fragment() {
	vec3 n = abs(axes);
	bool top = n.y>max(n.x,n.z);
	bool end = n.z>n.x && !top;
	vec2 st = top?metres.xz:(end?metres.xy:metres.zy);
	vec2 face = top?dims.xz:(end?dims.xy:dims.zy);
	float thick = top?dims.y:(end?dims.z:dims.x);
	float px = max(.0001,length(fwidth(metres))*.71);
	float mu = max(.0,dot(NORMAL,VIEW));
	float wear = (1.-smoothstep(.007,.068,px))*textureLod(scratches,st*1.8,max(.0,log2(1840.*px))).r;
	float angle = max(n.x,max(n.y,n.z));
	bool plate = min(face.x,face.y)>.0001;
	float side = plate?smoothstep(1.13,3.4,thick/min(face.x,face.y)):.0;
	float seat = plate?smoothstep(1.2,2.3,thick/max(face.x,face.y)):.0;
	float cover = (1.-.93*seat)*(1.-.53*side)*smoothstep(.49,.985,angle);
	vec3 flux = source*power;
	vec3 lens = led_lens(flux,st,plate?.5*face:vec2(999.),px,mu,source.r);
	if(!plate){
		// No usable face charts on imported ship sections. Keep the light
		// attached in object space and avoid seams as the hull turns.
		float band = dot(metres,vec3(51.4,68.,46.8));
		float reveal = 1.-smoothstep(.012,.062,px);
		lens *= .94+.095*cos(band)*reveal;
		cover = .94;
	}
	vec2 margins=face*.5-abs(st);
	float lip=clamp(min(face.x,face.y)*.11,.001,.019);
	float rim=plate ? (1.-smoothstep(.26*lip,lip+.5*px,min(margins.x,margins.y)))*min(1.,lip/px):.0;
	float frame=max(rim,seat);
	float fresnel=pow(1.-clamp(mu,0.,1.),4.);
	ALBEDO = mix(plastic*.25+vec3(.012),vec3(.041,.049,.056),frame)+.08*wear;
	EMISSION = lens*cover*(1.-(.45+.28*fresnel)*wear)*(1.-.81*rim);
	METALLIC = mix(metal,.58,frame);
	ROUGHNESS = clamp(gloss_width*.78+.37*wear+.12*frame,.14,.72);
}
