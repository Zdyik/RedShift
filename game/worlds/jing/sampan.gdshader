shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
varying vec3 local;
uniform sampler2D planks : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool photo = false;
uniform float lamplight = 0.;
varying flat int kind;
varying vec3 pigment;

void vertex() {
	local = VERTEX;
	kind = int(COLOR.a*255.+.5);
	pigment = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	vec3 c = pigment;
	float fine = 1.-smoothstep(.01,.08,length(fwidth(UV)));
	float gloss = .59;
	float relief = 0.;
	if (kind == 5) {
		vec2 strands = vec2(local.z*64.,atan(local.y-.49,local.x)*89.);
		vec2 cross_weave = sin(3.14159*strands);
		float twill = cross_weave.x*cross_weave.y;
		float splint = pow(abs(cross_weave.x),6.);
		c *= .72+.41*vnoise2(strands*.11) + (.35*twill+.24*splint)*fine;
		relief = .0026*(twill+splint);
		gloss = .47;
	} else if (kind == 8) {
		EMISSION = (c+vec3(.12,.065,.013))*(1.82+.26*sin(local.y*152.))*(photo ? lamplight : 1.);
	} else if (kind == 7) {
		METALLIC = .67;
		gloss = .36;
	} else {
		float grain = vnoise2(UV*vec2(4.,106.));
		c *= 1.+(grain-.5)*.48*fine;
		float board = abs(fract((kind == 0 ? local.y : local.x)*6.35)-.5);
		if (kind <= 1) {
			float seam = 1.-smoothstep(.008,.046,board);
			relief = (.003*grain-.006*seam);
			c *= 1.-.39*seam*fine;
		}
	}
	NORMAL = bump_dd(VERTEX,NORMAL,relief,fine);
	if (photo && kind<=4) {
		vec2 chart = vec2((kind==0 ? local.y : local.x)*.51,local.z*.24);
		vec3 board = texture(planks,chart).rgb;
		c = mix(c*.54,board,.58)*(.65+.35*smoothstep(.06,.31,local.y));
		gloss = .74;
	}
	ROUGHNESS = mix(.24,gloss,smoothstep(.08,.32,local.y));
	ALBEDO = c;
}
