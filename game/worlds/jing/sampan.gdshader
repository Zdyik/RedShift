shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
varying vec3 local;
uniform sampler2D planks : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_rough : repeat_enable, filter_linear_mipmap_anisotropic;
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
	if (photo && dot(NORMAL,VIEW)<0.) NORMAL = -NORMAL;
	if (kind == 5) {
		vec2 strands = vec2(local.z*64.,atan(local.y-.49,local.x)*89.);
		vec2 cross_weave = sin(3.14159*strands);
		float twill = cross_weave.x*cross_weave.y;
		float splint = pow(abs(cross_weave.x),6.);
		c *= .72+.41*vnoise2(strands*.11) + (.35*twill+.24*splint)*fine;
		relief = .0026*(twill+splint);
		gloss = .47;
		if (photo) {
			vec2 cane = vec2(local.z,atan((local.y-.49)/1.43,local.x/1.07))*vec2(27.,68.);
			float over = mod(floor(cane.x)+floor(cane.y),2.);
			float fade = 1.-smoothstep(.35,1.35,length(fwidth(cane)));
			float arc = sin(PI*mix(fract(cane.y),fract(cane.x),over));
			float gap = min(fract(cane.x),fract(cane.y));
			float twill_shade = (.52+.63*arc+.24*hash12(floor(cane)))*(.63+.37*smoothstep(.0,.12,gap));
			float tar = texture(planks,cane*.013).g;
			c = vec3(.043,.04,.031)*(.46+2.37*tar)*mix(.88,twill_shade,fade);
			gloss = .6+.17*arc*fade;
			relief = .003*arc*fade;
		}
	} else if (kind == 8) {
		if (photo) c = vec3(.49,.067,.021)*(.81+.15*sin(local.y*153.));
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
	if (photo && kind<=4) {
		// Work in hull coordinates so grain crosses all twenty curved segments.
		bool crossboard = kind == 1 && local.y>.385 && abs(local.z)<3.345;
		vec2 wood = crossboard ? local.zx : vec2(kind==0 ? local.y : local.x,local.z);
		if (kind==4) wood = vec2(local.x+local.z,local.y);
		float row = wood.x*6.29;
		float plank = hash11(floor(row)+11.);
		float edge = .5-abs(fract(row)-.5);
		float joint = (1.-smoothstep(.009,.042,edge))*fine;
		vec2 chart = vec2(.117+.112*floor(plank*7.)+(fract(row)-.5)*.062,wood.y*.25+plank);
		if (kind>=2) chart = wood*vec2(.44,.26);
		vec3 board = texture(planks,chart).rgb;
		float dry = smoothstep(.053,.317,local.y+.15*board.g);
		c = mix(pigment*.57,board,kind==3 ? .21 : .67)*(.49+.51*dry);
		if (kind<=1) c *= (.82+.34*plank)*(1.-.71*joint);
		if (kind==0) c *= .62;
		relief = .008*board.g-(kind<=1 ? .005*joint : 0.);
		gloss = .31+.52*texture(grain_rough,chart).r;
	}
	NORMAL = bump_dd(VERTEX,NORMAL,relief,fine);
	ROUGHNESS = mix(.24,gloss,smoothstep(.08,.32,local.y));
	ALBEDO = c;
}
