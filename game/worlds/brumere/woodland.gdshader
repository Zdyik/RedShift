shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D bark : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bark_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sprays : filter_linear_mipmap, repeat_disable;
varying vec3 pigment;
varying vec3 tree;
varying vec3 soft;
varying flat float winter;

void vertex(){
	tree = VERTEX;
	// Basis-derived variation survives a shift of the floating origin.
	float seed = hash12(MODEL_MATRIX[0].xz*13.85);
	winter = step(.79,seed);
	pigment = pow(COLOR.rgb,vec3(2.2))*mix(vec3(.76,.77,.79),vec3(1.34,1.12,.91),seed);
	if (UV2.y > .0) {
		float phase = seed*6.28+TIME*1.36+tree.y*.62;
		float wave = sin(phase)+.41*sin(phase*2.34+tree.x*.76);
		VERTEX += vec3(.036,.013,.043)*wave*UV2.y;
	}
	soft = MODELVIEW_NORMAL_MATRIX*NORMAL;
}

void fragment(){
	vec3 c = pigment;
	vec3 n = normalize(soft);
	float far = smoothstep(32.,113.,-VERTEX.z);
	float wax = .0;
	float gloss = .80;
	if (UV2.x < .5) {
		vec3 rough = texture(bark,UV).rgb;
		c = mix(c*.39+rough*.48,c*.66,far);
		float moss = (1.-smoothstep(.0,1.43,tree.y))*smoothstep(.36,.69,vnoise3(tree*vec3(6.,2.,6.)));
		c = mix(c,vec3(.043,.057,.026)*(.49+rough.r*3.1),moss*.82);
		float wet = 1.-smoothstep(.06,2.1,tree.y);
		c *= 1.-.34*wet;
		vec2 ridge = texture(bark_n,UV).rg-.5;
		n = bump_dd(VERTEX,n,rough.r+.073*ridge.x,.023*(1.-far));
		gloss = mix(.38+.49*texture(bark_r,UV).r-.17*wet,.8,far);
	} else if (UV2.x > 2.5) {
		float layer = vnoise3(tree*vec3(3.,19.,3.));
		float grain = vnoise3(tree*27.);
		float d = .13*grain+.22*layer;
		c *= .58+d*1.67;
		c = mix(c,vec3(.069,.085,.043),smoothstep(.62,.89,layer+.19*grain)*.74);
		n = bump_dd(VERTEX,n,d,.062*(1.-far));
	} else {
		vec2 uv = UV;
		if (UV2.x > 1.5) uv.x += winter;
		vec4 atlas = texture(sprays,uv*vec2(.25,.5));
		float coverage = smoothstep(.01,.16,length(fwidth(uv)));
		float threshold = mix(.36,.15,coverage);
		if (atlas.a < threshold) discard;
		vec3 ink = atlas.rgb/max(atlas.a,.01);
		c *= .31+1.09*ink.r;
		c = mix(c,vec3(.048,.036,.026),ink.g);
		wax = (1.-ink.g)*.37;
		gloss = .62+.17*ink.g;
	}
	NORMAL = n;
	ALBEDO = c;
	BACKLIGHT = c*wax*vec3(1.,.93,.65);
	ROUGHNESS = gloss;
	SPECULAR = .22;
}
