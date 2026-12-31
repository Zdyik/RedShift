// Project in metres on horizontal paving. Use the same UV derivatives
// throughout the relief search so neighbouring pixels choose the same mip.
uniform sampler2D setts : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D setts_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D setts_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D setts_h : repeat_enable, filter_linear_mipmap;
uniform sampler2D litter : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D litter_cut : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D litter_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool parallax = true;

struct Paving {
	vec3 colour;
	vec2 slope;
	float ao;
	float rough;
	float water;
};

Paving cobbles(vec2 point, vec3 eye, float metre, float near_weight, float flood, float grime) {
	vec2 uv = point/metre;
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec2 home = uv;
	float level = textureGrad(setts_h,uv,dx,dy).r;
	if(parallax && near_weight>.001 && eye.y>.02){
		// Intersect the viewed stone at a shallow physical depth, fading to
		// the undisplaced plane at grazing angles and beyond the pavement.
		vec2 drift = eye.xz*(.032*near_weight/metre)/max(.28,eye.y);
		float low = 0.;
		float high = 1.;
		for (int i=0;i<5;i++) {
			float t = .5*(low+high);
			float z = textureGrad(setts_h,home-drift*t,dx,dy).r;
			if (z+t<1.) low=t; else high=t;
		}
		uv = home-drift*(low+high)*.5;
		level = textureGrad(setts_h,uv,dx,dy).r;
	}
	vec3 albedo = textureGrad(setts,uv,dx,dy).rgb;
	vec2 slope = textureGrad(setts_n,uv,dx,dy).rg*2.-1.;
	vec2 arm = textureGrad(setts_arm,uv,dx,dy).rg;
	// The water line crosses a whole depression. Ridges that protrude
	// through it retain their soft highlights and the relief of the scan.
	float film = smoothstep(.25,.62,flood);
	float water = smoothstep(.01,.15,flood*1.28-level*.53-.34);
	Paving s;
	s.colour = mix(albedo,vec3(dot(albedo,vec3(.28,.57,.15))),.54)*vec3(.96,1.,1.09);
	s.colour *= (1.-.22*film-.14*water)*(.78+.36*grime);
	s.slope = slope*vec2(1.,-1.)*(.69-.19*film)*(1.-.98*water);
	s.ao = mix(.43,1.,arm.x)*(1.-.19*(1.-level));
	s.rough = mix(arm.y*(.96-.42*film),.161+.051*grime,water);
	s.water = water;
	return s;
}

// Windrows collect in sheltered places. Integrate the cutout in the opaque
// ground pass to keep moving edges stable and avoid a decal per block.
void drift_leaves(inout Paving scan, vec2 p, float bank, float close) {
	vec2 uv = p*.314+vec2(2.12,.29);
	float cluster = vnoise2(p*1.52)*.58+vnoise2(p*.52)*.42+bank*.29;
	float patch = smoothstep(.725,.865,cluster)*close;
	if(patch>.002){
		float shape = texture(litter_cut,uv).r;
		float under = texture(litter_cut,uv+vec2(.004,.002)).r;
		float leaf = shape*patch;
		vec3 colour = texture(litter,uv).rgb*vec3(.47,.54,.55);
		vec2 crease = texture(litter_n,uv).xy*2.-1.;
		scan.colour = mix(scan.colour*(1.-under*.45*patch),colour,leaf);
		scan.rough = mix(scan.rough,.423,leaf);
		scan.slope = mix(scan.slope,crease*vec2(.68,-.68),leaf);
		scan.water *= 1.-leaf;
	}
}

#include "res://shaders/water_field.gdshaderinc"
// Sparse drops breaking only the shallow reflective film. Each ring perturbs
// the water normal, with no luminous painted circle on dry stone.
vec2 disturbance(vec2 p, float t) {
	vec2 tile = p*2.85;
	vec2 id = floor(tile);
	vec2 key = hash22(id);
	vec2 offset = fract(tile)-.5-(key-.5)*.32;
	float age = fract(t*.66+dot(key,vec2(9.67,1.83)));
	float r = length(offset);
	float delta = 45.*(r-age*.79);
	float pulse = cos(delta)*exp(-delta*delta*.057)*smoothstep(.015,.082,age);
	pulse *= (1.-smoothstep(.15,.4,age))*step(.58,key.y);
	return pulse*offset/max(r,.003)*.023;
}
