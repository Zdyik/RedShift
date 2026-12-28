shader_type spatial;
#include "res://shaders/common.gdshaderinc"

// The skinned glove carries baked occlusion and paint in COLOR. The sewn
// overlays share its skeleton and carry millimetre coordinates in UV.
uniform bool overlays = false;
varying vec3 p;
varying vec4 prop;
void vertex() {
	p = VERTEX*1000.;
	prop = CUSTOM0;
}

void fragment() {
	float occl = mix(.28,1.,COLOR.a);
	vec3 base = pow(COLOR.rgb,vec3(2.2));
	float rough = clamp(prop.x,.38,.82);
	float metal = prop.y;
	float relief = 0.;
	float spec = .31;
	float fresnel = pow(1.-max(dot(VIEW,NORMAL),0.),3.);
	vec3 glow = vec3(0.);
	if (overlays) {
		float kind = UV2.x;
		float edge = UV2.y;
		float grain = vnoise2(UV*2.35)-.5;
		float d = vnoise2(UV*.45)-.5;
		float scuff = smoothstep(.24,.63,grain*.55+d);
		metal = 0.;
		spec = .255;
		rough = .62;
		occl = .96;
		// Leather panels with raised double lockstitch and recessed welt.
		if (kind < 1.5) {
			base = kind < .5 ? vec3(.025,.032,.037) : vec3(.044,.038,.033);
			base *= 1.+.59*grain+.26*d;
			float thread = smoothstep(.35,.83,edge)*(1.-smoothstep(.9,1.35,edge));
			float stitch = smoothstep(.02,.25,fract(UV.x*.34))*(1.-smoothstep(.72,.9,fract(UV.x*.34)));
			base = mix(base,vec3(.20,.165,.12),thread*stitch*.76);
			relief = thread*stitch*.20 + grain*.064 + d*.048;
			rough += .13*grain;
		} else if (kind < 2.5) {
			// Warm ceramic.
			base = vec3(.28,.236,.181)*(1.+grain*.15+d*.12);
			base = mix(base,vec3(.078,.062,.055),scuff*.67);
			// The palm guard carries the same three-stripe stamp as the pack.
			if (UV.x > 52.) {
				vec2 stamp = UV-vec2(66.,20.);
				float down = clamp(stamp.y+5.2,0.,10.);
				float stripe = smoothstep(.42,.72,mod(down,3.45));
				float mark = (1.-smoothstep(0.,.32,abs(stamp.x)+down*.74-7.))*stripe;
				vec2 pin = vec2(abs(UV.x-67.)-9.3,UV.y-17.);
				float rivet = 1.-smoothstep(1.,1.28,length(pin));
				base = mix(base,vec3(.28,.049,.017),mark*(1.-scuff));
				base = mix(base,vec3(.042,.038,.032),rivet);
			}
			rough = .34+d*.12;
			relief = .017*grain;
		} else if (kind < 3.5) {
			base = vec3(.21,.032,.011);
			rough = .44;
			relief = grain*.035;
		} else if (kind < 4.5) {
			base = vec3(.064,.072,.083)*(1.+grain*.4);
			metal = .78;
			rough = .46;
		} else if (kind > 5.5) {
			base = vec3(.16,.32,.34);
			glow = vec3(.09,.62,.74);
		} else {
			// Transverse grooves in the rubber grip.
			float ridge = smoothstep(.22,.72,.5+.5*sin(3.55*UV.x+cos(UV.y*.53)));
			base = vec3(.016,.021,.023)*(1.+.41*ridge+.55*grain);
			relief = ridge*.073+grain*.076;
			rough = .53+.09*d;
		}
	} else {
		float grain = vnoise3(p*2.)-.5;
		float kind = prop.w*32.;
		if (abs(kind-3.) < .8 || abs(kind-7.) < .8 || prop.x > .78) {
			float ridge = cos((p.x*.72+p.y*.3+p.z)*7.9)*sin((p.y-p.x)*6.25);
			float tooth = vnoise3(p*.41)-.5;
			base = max(base,vec3(.009,.012,.014))*(1.+.64*grain+.23*tooth+.09*ridge);
			rough = .64+.15*grain;
			relief = .052*grain+.044*tooth+.011*ridge;
		} else {
			base *= 1.+.21*grain;
			relief = grain*.016;
			glow = vec3(.32,.83,.95)*prop.z*2.;
		}
		// Contact shadow where the optical mount compresses the leather.
		float mount = length(p.xz-vec2(57.,-2.));
		occl *= mix(1.,.48,(1.-smoothstep(17.,26.,mount))*step(p.y,-5.));
	}
	vec3 dx = dFdx(VERTEX*1000.), dy = dFdy(VERTEX*1000.);
	vec3 a = cross(dy,NORMAL), b = cross(NORMAL,dx);
	float det = dot(dx,a);
	vec3 bumped = abs(det)*NORMAL-sign(det)*(dFdx(relief)*a+dFdy(relief)*b);
	if (dot(bumped,bumped)>.0000001) NORMAL = normalize(bumped);
	ALBEDO = base*occl;
	SPECULAR = spec;
	ROUGHNESS = rough;
	METALLIC = metal;
	AO = occl;
	EMISSION = glow + (vec3(.046,.073,.091)*fresnel+.018*metal)*occl;
}
