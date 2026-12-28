shader_type spatial;
render_mode cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap;
varying vec3 chart;
varying vec3 outward;
varying vec3 shade;
varying vec2 height_m;

void vertex() {
	// Bend each cobble about its own contact plane. All vertices in
	// a closed shell share the same shear, even after an origin shift.
	vec2 key = vec2(INSTANCE_CUSTOM.a,UV.y);
	vec2 jitter = hash22(key*48.+vec2(.31,.13));
	float height = .76+.44*jitter.y;
	vec2 tilt = (jitter-.5)*.43;
	VERTEX.xz += VERTEX.y*tilt;
	VERTEX.y *= height;
	NORMAL.y = (NORMAL.y-dot(tilt,NORMAL.xz))/height;
	vec3 offset = mat3(MODEL_MATRIX)*VERTEX;
	outward = normalize(MODEL_NORMAL_MATRIX*NORMAL);
	chart = offset*vec3(.92,-.92,.92)+vec3(jitter.x,key.x,jitter.y)*8.41;
	height_m = vec2(length(MODEL_MATRIX[1].xyz)*VERTEX.y,MODEL_MATRIX[3].y+offset.y);
	shade = pow(COLOR.rgb,vec3(2.2))*(.76+.4*jitter.y);
}

void fragment() {
	vec3 n = normalize(outward);
	vec3 w = tri_w(n,3.6);
	vec3 scan = texture(stone,chart.zy).rgb*w.x + texture(stone,chart.xz).rgb*w.y
			+ texture(stone,chart.xy).rgb*w.z;
	float luma = dot(scan,vec3(.24,.63,.13));
	float wear = 1.-smoothstep(11.,36.,length(VERTEX));
	float grain = .64;
	vec3 slope = vec3(0.);
	if (wear>0.) {
		vec2 x = texture(pores,chart.zy).rg*2.-1.;
		vec2 y = texture(pores,chart.xz).rg*2.-1.;
		vec2 z = texture(pores,chart.xy).rg*2.-1.;
		slope = vec3(0.,x.y,x.x)*w.x + vec3(y.x,0.,-y.y)*w.y + vec3(z.x,z.y,0.)*w.z;
		grain = mix(grain,texture(grit,chart.zy).r*w.x+texture(grit,chart.xz).r*w.y
				+texture(grit,chart.xy).r*w.z,wear);
	}
	// Capillary stain follows the tilted bed, whereas the waterline is
	// level. Dry inland stones only retain a thin film close to the soil.
	float shore = 1.-smoothstep(.28,2.36,height_m.y);
	float rise = height_m.x+.086*(luma-.14)+.032*(grain-.64);
	float foot = 1.-smoothstep(.003,.069+.063*shore,rise);
	float wet = max(foot*(.27+.58*shore),1.-smoothstep(.012,.097,height_m.y+.06*luma));
	vec3 mineral = mix(vec3(luma),scan,.41)*(.57+1.24*shade);
	vec3 oxide = vec3(.096,.068,.038)*(.54+3.67*luma);
	ALBEDO = mix(mineral,oxide,foot*.32)*(1.-.32*wet);
	AO = (.51+.49*smoothstep(.021,.146,luma))*(1.-.47*foot);
	AO_LIGHT_AFFECT = .32;
	vec3 detail = slope-n*dot(n,slope);
	NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*detail*(wear*.72));
	ROUGHNESS = filtered_roughness(clamp(.33+.59*grain-.37*wet,.17,.96),NORMAL);
	SPECULAR = .27+.16*wet;
}
