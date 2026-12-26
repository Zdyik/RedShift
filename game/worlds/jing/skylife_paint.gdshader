shader_type spatial;
uniform bool photo = false;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://shaders/common.gdshaderinc"

// The controller stops the clock for the travel atlas and other menus.
instance uniform float phase = 0.;
varying vec3 dye;
varying flat int finish;
varying vec3 p;

void vertex() {
	p = VERTEX;
	dye = pow(COLOR.rgb, vec3(2.2));
	finish = int(COLOR.a*255. + .5);
	int motion = int(UV2.x+.5);
	float t = UV2.y;
	if (motion == 1 || motion == 2) {
		// A shoulder stroke followed by wrist flex and a delayed downstroke
		// of the outer primaries. The rays undulate from head to trailing edge.
		float side = sign(VERTEX.x);
		float span = abs(VERTEX.x);
		float beat = phase - t*t*1.41;
		float lift = .20 + sin(beat)*(.48+.19*t) - sin(beat*2.)*.072;
		if (motion == 2) lift = .08 + sin(phase - p.z*1.64 - 2.8*t)*.33;
		float angle = lift*side;
		float c = cos(angle);
		float s = sin(angle);
		mat2 bend = mat2(vec2(c,s),vec2(-s,c));
		VERTEX.xy = bend*vec2(VERTEX.x-side*.11,VERTEX.y)+vec2(side*.11,0.);
		VERTEX.z += .073*span*cos(beat)*t;
		NORMAL.xy = bend*NORMAL.xy;
	} else if (motion == 3) {
		float wave = phase - p.z*2.12;
		VERTEX.x += .16*t*sin(wave*.72);
		VERTEX.y += .19*t*cos(wave);
	} else if (motion == 4) {
		float wave = phase*1.78-8.*t+sign(p.x);
		VERTEX.x += t*.22*sin(wave);
		VERTEX.z += t*.29*cos(phase*1.53-6.*t);
	} else if (motion == 5) {
		float wave = phase*1.2-7.5*t;
		VERTEX.x += t*.7*sin(wave);
		VERTEX.z += t*.85*cos(.78*wave);
	} else if (motion == 6) {
		float drift = fract(phase*.083+t);
		VERTEX.z += 4.74*drift;
		VERTEX.y += sin(phase+12.*t)*.26 - drift*.6;
		dye *= 2.*sin(drift*3.14159);
	}
}

void fragment() {
	vec3 c = dye;
	vec3 glow = vec3(0.);
	float sheen = .66;
	float metal = 0.;
	float zoom = 1.-smoothstep(12.,65.,length(VERTEX));
	if (finish==1 || finish==2) {
		// A fine vane on either side of each rachis, with a dark wet edge.
		float rib = smoothstep(.87,.99,abs(UV.x));
		float barb = sin((UV.y-.12*abs(UV.x))*277.);
		c *= 1.13-.20*abs(UV.x)+zoom*(.14*barb-.18*rib);
		sheen = .41;
		if (finish==2) glow = .73*c;
	} else if (finish==3) {
		metal = .47;
		sheen = .24;
		glow = .53*c;
	} else if (finish==4) {
		glow = 2.15*c;
	} else if (finish==5) {
		// Painted paper is translucent in high sun.
		float fibres = vnoise2(p.xy*vec2(111.,34.));
		c *= 1.+zoom*.29*(fibres-.5);
		glow = .24*c;
		BACKLIGHT = c*.34;
	}
	ALBEDO = c;
	EMISSION = glow + .095*c;
	if (photo) {
		ALBEDO = mix(c,vec3(dot(c,vec3(.27,.62,.11))),.21)*.76;
		EMISSION = glow*.28;
	}
	ROUGHNESS = sheen;
	METALLIC = metal;
}
