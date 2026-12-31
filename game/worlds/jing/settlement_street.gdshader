shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://worlds/jing/silk_motion.gdshaderinc"
#include "res://shaders/vessel_surface.gdshaderinc"

uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tea_sheet : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform float lamplight : hint_range(0.,1.) = 0.;
varying flat vec4 surface;
varying vec2 plane;
varying vec3 local;
varying flat vec2 half_span;
varying flat float phase;

float random2(vec2 p) {
	vec3 a = fract(p.xyx * vec3(.1031, .1030, .0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

void vertex() {
	surface = vec4(CUSTOM0.xy, CUSTOM0.z * 12., round(CUSTOM0.w * 32.));
	half_span = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[2].xyz)) * .5;
	plane = VERTEX.xz * 2. * half_span;
	phase = random2(mod(MODEL_MATRIX[3].xz,512.)) * TAU;
	local = VERTEX;
	if (surface.w == 5.) {
		silk_motion(VERTEX,NORMAL,MODEL_MATRIX,transpose(MODEL_NORMAL_MATRIX),
				phase,clamp((6.025-VERTEX.y)/4.16,0.,1.),.368,TIME);
	}
}

void fragment() {
	vec3 col = pow(COLOR.rgb, vec3(2.2));
	float roughness = surface.x;
	float metal = surface.y;
	if (surface.w == 20.) {
		vessel_surface(UV,UV2,phase*.15915,VERTEX,VIEW,NORMAL,col,roughness);
		SPECULAR=.36;
	} else if (surface.w >= 10.) {
		// Dressed flagstones, coloured borders, and the lozenge inlay of
		// the processional street. Tile size is independent of strip length.
		vec2 p = plane;
		p.y += half_span.y;
		float close = 1. - smoothstep(24., 110., -VERTEX.z);
		vec2 uv = p * vec2(.84, 1.36);
		uv.x += floor(uv.y) * .5;
		vec2 inset = min(fract(uv), 1. - fract(uv));
		float edge = min(inset.x, inset.y * .63);
		float fill = smoothstep(.003, .014, edge);
		float speck = texture(grain, p * .22).r;
		float patina = texture(grain, p * .047).r;
		float row = abs(p.x);
		float margin = half_span.x - row;
		float grout = .44 + fill * .56 + .09 * (1. - smoothstep(.013, .03, edge));
		float tone = .78 + .44 * random2(floor(uv));
		col *= mix(1., grout * tone, close) * (.58 + speck * 2.7 + patina * .79);
		if (surface.w == 10.) {
			float belt = min(abs(row - 4.45), abs(margin - .51));
			float brass = 1. - smoothstep(.017,.032, abs(belt - .29));
			vec2 diamond = abs(vec2(belt, fract(p.y * 1.5) - .5));
			float line = abs(diamond.x + diamond.y * .55 - .21);
			brass = max(brass, 1. - smoothstep(.011,.021,line));
			col *= .43 + .57 * smoothstep(.34,.39,belt);
			col = mix(col, vec3(.46,.304,.125) * (.66 + 2.6 * patina), brass * close);
		}
		if (surface.w == 12.) {
			float r = length(plane);
			float ring = abs(r - min(half_span.x,half_span.y) * .65);
			col *= .69 + .31 * smoothstep(.21, .25, ring);
		}
		col *= .76 + .24 * smoothstep(.03, .34, margin);
		vec2 bump = texture(relief, p * .28).xy * 2. - 1.;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(bump.x,0.,bump.y,0.)).xyz * .37);
		roughness = .47 + .41 * speck;
	} else if (surface.w == 8.) {
		// Use the same physical board and hand-painted work as the photo
		// variant. UV2 runs upright and unmirrored on both faces.
		float edition = mod(floor((mod(floor(MODEL_MATRIX[3].x*4.+.5)*.25,512.)
				+mod(floor(MODEL_MATRIX[3].z*4.+.5)*.25,512.))/5.)+step(.0,MODEL_MATRIX[2].x),4.);
		vec2 uv = vec2((edition+UV2.x)*.25,UV2.y);
		vec2 inset = min(vec2(.026),fwidth(uv)*1.5+.001);
		vec2 origin = vec2(edition*.25,0.);
		vec3 paint = textureGrad(tea_sheet,clamp(uv,origin+inset,origin+vec2(.25,1.)-inset),
				dFdx(uv),dFdy(uv)).rgb;
		float leaf = (edition==0. || edition==3.) ? smoothstep(.13,.48,paint.r-paint.b) : 0.;
		float tooth = texture(grain,UV*vec2(1.1,.29)).r;
		float frame = smoothstep(.004,.05,min(.295-abs(UV.x),.785-abs(UV.y)));
		col = paint*(.67+.36*frame+.53*tooth);
		roughness = .61+.16*tooth-.24*leaf;
		metal = leaf*.48;
	} else if (surface.w == 4.) {
		// Sky and reflected eaves break into ripples between the lotus pads.
		vec2 a = texture(relief,plane * .093 + vec2(.014, .023) * TIME).xy - .5;
		vec2 b = texture(relief,plane.yx * .14 - vec2(.026, .017) * TIME).xy - .5;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(a.x+b.x,0.,a.y-b.y,0.)).xyz * .49);
		float fresnel = pow(1. - max(dot(NORMAL, VIEW), 0.), 3.);
		col = mix(col, vec3(.17,.29,.32), fresnel * .59);
	} else {
		vec2 face = abs(UV2) - abs(UV);
		float rim = 1. - smoothstep(.001, .019, min(face.x, face.y));
		float fleck = texture(grain, UV * vec2(1.1,.29)).g;
		col *= .76 + 1.63 * fleck + rim * .18;
		col *= .71 + .29 * smoothstep(.0,.51,local.y);
		if (surface.w == 5.) col *= .76 + .31 * sin(6. * local.x + phase);
		if (surface.w == 6.) col *= .81 + .23 * sin(local.y * 67.);
	}
	ALBEDO = col;
	ROUGHNESS = roughness;
	METALLIC = metal;
	EMISSION = col * surface.z;
	if (surface.w == 6.) {
		// Preserve the ribs and red edges around an amber paper core.
		float pulse = .96 + .04*sin(TIME*3.4+phase);
		EMISSION += (col + vec3(.185,.12,.019))*lamplight*3.8*pulse;
	}
}
