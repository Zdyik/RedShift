shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

varying vec3 tint;
uniform bool photo = false;
uniform sampler2D cloth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying flat vec3 finish;

void vertex() {
	tint = pow(COLOR.rgb, vec3(2.2));
	finish = vec3(CUSTOM0.xy, round(CUSTOM0.w * 32.));
}

void fragment() {
	vec3 col = tint;
	float near_view = 1. - smoothstep(5.,18.,-VERTEX.z);
	float glow = 0.;
	if (finish.z == 1. || finish.z == 2.) {
		// Embroidered silk with a scalloped cloud repeat. UV is in metres.
		vec2 thread = UV * 70.;
		float pearl = cos(thread.x * 5.) * cos(thread.y * 4.);
		float weave = .967 + .033 * pearl;
		float brocade = 0.;
		if (finish.z == 2.) {
			vec2 p = UV * vec2(13.,14.);
			p.x += floor(p.y) * .5;
			float r = length(vec2(fract(p.x)-.5,fract(p.y)*.57));
			float curl = 1. - smoothstep(.033,.061,abs(fract(r*4.)-.5));
			brocade = .28 * curl * (1. - smoothstep(.44,.54,r));
		}
		col *= mix(1., weave,near_view);
		col = mix(col,vec3(.87,.62,.28),brocade * near_view);
		float silk = pow(1. - abs(dot(NORMAL,VIEW)),3.);
		col += silk * sqrt(col) * .18;
	} else if (finish.z == 3.) {
		col *= .845 + near_view * .115 * sin(UV.x * 860.);
	} else if (finish.z == 4.) {
		col *= .93;
		glow = .14;
	} else if (finish.z == 5.) {
		glow = 1.18;
	}
	ALBEDO = col;
	if (photo) {
		vec3 muted = mix(col,vec3(dot(col,vec3(.26,.61,.13))),.36);
		if (finish.z==1. || finish.z==2.) {
			muted *= vec3(.62,.58,.54)*(.76+texture(cloth,UV*2.4).rgb);
		}
		ALBEDO = muted*.87;
	}
	ROUGHNESS = finish.x;
	METALLIC = finish.y;
	EMISSION = col * glow;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}
