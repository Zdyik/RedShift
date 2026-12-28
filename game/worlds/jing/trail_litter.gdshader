shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://worlds/jing/soil_pressure.gdshaderinc"
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool twig;
varying float age;

void vertex() {
	// MODEL_MATRIX is the rebased instance at the centre of the scatter.
	// Bend each vertex over the true diagonal, including during shadow passes.
	float d = distance(MAIN_CAM_INV_VIEW_MATRIX[3].xyz, MODEL_MATRIX[3].xyz);
	float f = 1.-smoothstep(10.,21.,d);
	VERTEX *= f;
	vec3 v = (MODEL_MATRIX*vec4(VERTEX,0.)).xyz;
	vec2 slope = INSTANCE_CUSTOM.xy;
	float diag = INSTANCE_CUSTOM.z;
	float bend = INSTANCE_CUSTOM.w;
	float step_down = max(0.,diag+v.x+v.z)-max(0.,diag);
	float sink = 0.;
	if (print_frame.w>0. && d<10.) {
		sink = pressed_cover(MODEL_MATRIX[3].xz+v.xz,-1.).z*(1.-smoothstep(7.5,10.,d));
		sink *= twig ? .012 : .006;
	}
	VERTEX.y += (dot(slope,v.xz)+bend*step_down-sink)/max(.001,length(MODEL_MATRIX[1].xyz));
	vec3 wn = mat3(MODEL_MATRIX)*NORMAL;
	wn.xz -= (slope+step(-diag,v.x+v.z)*bend)*wn.y;
	NORMAL = normalize(wn*mat3(MODEL_MATRIX));
	age = fract(MODEL_MATRIX[0].x*31.41+MODEL_MATRIX[2].z*73.27);
	UV += vec2(age,age*.73);
}

void fragment() {
	vec3 tint = texture(grain,UV).rgb;
	float light = dot(tint,vec3(.25,.64,.11));
	vec3 mineral = mix(vec3(.69,.68,.65),vec3(1.19,1.02,.79),age);
	vec3 wood = mix(vec3(.51,.37,.25),vec3(1.25,.96,.71),age);
	ALBEDO = COLOR.rgb * mix(vec3(light),tint,.48)*(twig?wood:mineral);
	ROUGHNESS = .83-.09*age;
	AO = .47+.53*COLOR.a;
	AO_LIGHT_AFFECT = .32;
	SPECULAR = .22;
	vec2 micro = texture(relief,UV).rg*2.-1.;
	// Reconstruct the UV frame from the deformed faces in view space.
	vec3 a = cross(dFdy(VERTEX), NORMAL), b = cross(NORMAL, dFdx(VERTEX));
	vec3 t = a*dFdx(UV.x)+b*dFdy(UV.x), u = a*dFdx(UV.y)+b*dFdy(UV.y);
	float inv_len = inversesqrt(max(1.e-18, max(dot(t,t),dot(u,u))));
	NORMAL = normalize(NORMAL+(micro.x*t-micro.y*u)*(.39*inv_len));
}
