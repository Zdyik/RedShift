shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "res://worlds/jing/silk_motion.gdshaderinc"
#include "res://shaders/vessel_surface.gdshaderinc"

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying flat vec4 finish;
varying vec3 tint;
varying vec3 local;
varying flat float seed;
varying vec3 pos;

float grain(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031, .1030, .0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

void vertex() {
	finish = vec4(CUSTOM0.xy,CUSTOM0.z*12.,round(CUSTOM0.w*32.));
	tint = pow(COLOR.rgb,vec3(2.2));
	local = VERTEX;
	seed = grain(mod(floor(MODEL_MATRIX[3].xz*2.),1024.));
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	if (finish.w == 3.) {
		silk_motion(VERTEX,NORMAL,MODEL_MATRIX,transpose(MODEL_NORMAL_MATRIX),
				seed*TAU,clamp((2.72-VERTEX.y)/.61,0.,1.),.104,TIME);
	} else if (finish.w == 4.) {
		VERTEX.y += .025 * sin(TIME*1.52+VERTEX.x*.9+seed*4.);
	}
}

void fragment() {
	vec3 c = tint;
	float rough = finish.x;
	float near = 1. - smoothstep(26.,85.,-VERTEX.z);
	vec2 inset = abs(UV2) - abs(UV);
	float rim = 1. - smoothstep(.0,.012,min(inset.x,inset.y));
	float wear = texture(stone,UV*.64).g;
	if (finish.w == 20.) {
		vessel_surface(UV,UV2,seed,VERTEX,VIEW,NORMAL,c,rough);
		SPECULAR=.36;
	} else if (finish.w == 1.) {
		float v = UV.y + .018 * sin(UV.x*2.3+seed*9.) + .03 * wear;
		float fiber = texture(stone,vec2(UV.x*.14,v*1.84)).g;
		float lines = sin(216.*v + 1.6*sin(90.*v));
		c *= .67 + .26*seed + (1.61*fiber + .057*lines + rim*.21)*near;
		c = mix(c * .35,c,smoothstep(-.22,.82,pos.y));
		rough = mix(.37,.78,smoothstep(.05,.98,pos.y));
	} else if (finish.w == 2.) {
		c *= .68 + 2.37*wear;
		c *= .68 + .32*smoothstep(.01,.41,local.y);
	} else if (finish.w == 3.) {
		float band = step(.81,fract(local.x*1.74));
		c *= 1. + .36*band + .14*sin(local.x*10.) + wear;
	} else if (finish.w == 5.) {
		float y = local.y;
		float band = abs(sin(UV.x*54.+y*6.))*.015;
		float floral = smoothstep(.72,.9,sin(112.*UV.x + sin(48.*y)*2.));
		c = mix(c,vec3(.02,.06,.16),near*floral*step(.72,sin(y*38.+band)));
		c *= .86 + .87*wear;
	} else {
		c *= .79 + 1.08*wear;
	}
	ALBEDO = c;
	METALLIC = finish.y;
	ROUGHNESS = rough;
	EMISSION = tint * finish.z;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
