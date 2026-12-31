shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://worlds/jing/trees/branch_wind.gdshaderinc"

#include "res://shaders/common.gdshaderinc"
uniform sampler2D sprays : filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 pigment;
varying vec3 local_p;
varying vec3 soft_normal;

void vertex(){
	local_p = VERTEX;
	// Sample per-instance tint on the basis. World-origin shifts and
	// regrouping the forest into new batches won't change a tree's colour.
	float hue = hash12(MODEL_MATRIX[0].xz * 19.32);
	pigment = pow(COLOR.rgb, vec3(2.2)) * mix(vec3(.74,.86,1.01), vec3(1.29,1.09,.83), hue);
	if (UV2.x==1.) {
		meadow_wind(VERTEX,NORMAL,MODEL_MATRIX,transpose(MODEL_NORMAL_MATRIX),TIME,0.);
	} else if (UV2.x < 1.5 || UV2.x > 2.5) {
		branch_wind(VERTEX,NORMAL,local_p,MODEL_MATRIX,transpose(MODEL_NORMAL_MATRIX),
				MAIN_CAM_INV_VIEW_MATRIX[3].xyz,TIME,0.,UV2.y,jing_leaf_margin(UV2.x,UV,COLOR.a));
	}
	soft_normal = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

void fragment(){
	vec3 c = pigment;
	vec3 n = normalize(soft_normal);
	float dist = length(VERTEX);
	float light = .0;
	if (UV2.x > 2.5) {
		// Cut the silhouettes out of the same sprays at every LOD.
		// Compensate for how the narrow twigs average out of the mip chain.
		vec2 u = UV * vec2(.25,.5);
		vec2 grad = fwidth(UV);
		float coarse = smoothstep(.016,.21,max(grad.x,grad.y));
		vec4 ink = texture(sprays,u);
		vec2 d = fract(UV)*2.-1.;
		float leaf = 1. - smoothstep(.53,1.17,length(d));
		float density = mix(ink.a, leaf, coarse * .78);
		if (density < .382) discard;
		vec3 detail = ink.rgb/max(ink.a,.02);
		detail = mix(detail, vec3(.64,0.,0.),coarse);
		c *= .26 + detail.r*1.19;
		c = mix(c, vec3(.075,.045,.029), detail.g*.90);
		c = mix(c, vec3(1.,.42,.067),detail.b);
		light = .47*(1.0-detail.g);
	} else if (UV2.x > 1.5) {
		if (dist < 170.) {
			// Strata, fissures, moss on sky-facing ledges.
			vec3 p = local_p * vec3(2.7,6.,2.7);
			float field = fbm3(p,3);
			float grain = vnoise3(7.*p);
			float vein = smoothstep(.83,.99,sin(19.*field + 3.*p.y + grain));
			float up = (INV_VIEW_MATRIX*vec4(n,0.)).y;
			float moss = smoothstep(.6,1.,up*.37+field+.12*grain);
			float near = 1.-smoothstep(55.,165.,dist);
			n = bump_dd(VERTEX,n,field + .17*grain - .09*vein,.045*near);
			c = mix(c,vec3(.108,.149,.063),moss*near*.79);
			c *= 1. + near*(.76*(field-.5) + .42*(grain-.5) - .35*vein);
		}
	} else if (UV2.x > .5) {
		// Raised knots on the culms.
		float ring = abs(fract(UV.y*2.14)-.5);
		c *= 1. + .33*smoothstep(.42,.489,ring) - .42*(1.-smoothstep(.01,.04,abs(ring-.407)));
		c *= .90 + .24*vnoise2(UV*vec2(187.,1.3));
	} else if (dist < 78.) {
		vec2 p = UV*vec2(19.,2.);
		p.x += vnoise2(.35*p)*2.1;
		float fissure = fbm2(p,3);
		float scale = vnoise2(3.*p);
		float near = 1.-smoothstep(34.,77.,dist);
		c *= 1. + near*(1.09*(fissure-.5)+.41*(scale-.5));
		n = bump_dd(VERTEX,n,fissure+.13*scale,.014*near);
	}
	NORMAL = n;
	ALBEDO = c;
	SPECULAR = .19;
	ROUGHNESS = .84;
	BACKLIGHT = c * light * vec3(1.,.84,.45);
	EMISSION = c * light * .17;
}
