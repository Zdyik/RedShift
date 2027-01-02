shader_type spatial;
uniform bool photo = false;
uniform sampler2D kite_paper : source_color, repeat_disable, filter_linear_mipmap;
uniform sampler2D bird_face : source_color, repeat_disable, filter_linear_mipmap;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://shaders/common.gdshaderinc"

// The controller stops the clock for the travel atlas and other menus.
instance uniform float phase = 0.;
instance uniform float pattern_id = 0.;
varying vec3 dye;
varying flat int finish;
varying vec3 p;

void vertex() {
	p = VERTEX;
	dye = pow(COLOR.rgb, vec3(2.2));
	finish = int(COLOR.a*255. + .5);
	int motion = int(UV2.x+.5);
	float t = UV2.y;
	if (motion == 4) {
		float wave = phase*1.78-8.*t+sign(p.x);
		VERTEX.x += t*.22*sin(wave);
		VERTEX.z += t*.29*cos(phase*1.53-6.*t);
	} else if (motion == 5) {
		float wave = phase*1.2-7.5*t;
		VERTEX.x += t*.7*sin(wave);
		VERTEX.z += t*.85*cos(.78*wave);
	}
}

// Keep both contributing mip levels within the same painted swatch,
// especially on the small trailing roundels as the kite rises away.
vec3 painted_sheet(sampler2D paper,vec2 uv,float row,float rows) {
	vec2 grid = vec2(3.,rows);
	vec2 pixels = vec2(textureSize(paper,0))/grid;
	float span = max(length(dFdx(uv)*pixels),length(dFdy(uv)*pixels));
	float lod = log2(clamp(span,1.,min(pixels.x,pixels.y)*.0625));
	vec2 pad = (2.+1.5*exp2(ceil(lod)))/pixels;
	vec2 sheet = vec2(pattern_id,row)+clamp(uv,pad,1.-pad);
	return textureLod(paper,sheet/grid,lod).rgb;
}

void fragment() {
	vec3 c = dye;
	vec3 glow = vec3(0.);
	float sheen = .66;
	float metal = 0.;
	float zoom = 1.-smoothstep(12.,65.,length(VERTEX));
	if (finish==3) {
		metal = .47;
		sheen = .24;
		glow = .53*c;
	} else if (finish==4) {
		glow = 2.15*c;
	} else if (finish>=6) {
		if (dot(NORMAL,VIEW)<0.) NORMAL = -NORMAL;
		vec3 paint = finish==8 ? painted_sheet(bird_face,UV,0.,1.)
			: painted_sheet(kite_paper,UV,finish==7 ? 1. : 0.,2.);
		float fibre = vnoise2(p.xy*vec2(143.,70.))-.5;
		float light = dot(paint,vec3(.23,.69,.08));
		c = paint*(1.+.15*zoom*fibre);
		sheen = clamp(.81+.13*fibre-.16*light,.55,.92);
		BACKLIGHT = c*(.27+.42*light);
		glow = .075*c;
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
