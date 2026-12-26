shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, unshaded;
#include "res://shaders/common.gdshaderinc"
varying float progress;
uniform bool photo = false;
uniform float energy = 1.;
void vertex() {
	progress = .5-VERTEX.y;
	VERTEX.x += (sin(progress*5.+TIME*.65)*1.8+4.)*progress;
	VERTEX.z += 2.1*progress*progress;
}
void fragment() {
	vec2 p=vec2(UV.x*38., progress*6.3-TIME*1.3);
	float streak=fbm2(p,3);
	float burst=fbm2(p*vec2(.29,4.1)+TIME*.32,3);
	float fade = (1.-smoothstep(.14,.96,progress+.29*burst-.12)) * smoothstep(0.,.032,progress+.016);
	ALBEDO = mix(vec3(.046,.34,.46),vec3(.68,.92,.89),streak);
	ALPHA = fade * (.063+1.35*streak*streak) * (.52+.67*burst);
	if (photo) {
		ALBEDO = energy*mix(vec3(.18,.25,.26),vec3(.66,.77,.81),streak);
		ALPHA *= .43+.59*smoothstep(.29,.67,streak);
	}
}
