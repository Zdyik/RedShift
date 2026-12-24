// Interior surfaces without panel-line plating: soft-touch polymer, painted metal, brushed metal,
// quilted leather, carbon weave. Micro texture, smudges, dust on up-facing areas, edge wear.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D wool_boucle_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wool_boucle_r : repeat_enable, filter_linear_mipmap;
uniform int kind = 0;
uniform vec3 col : source_color = vec3(0.05, 0.052, 0.056);
uniform vec3 col2 : source_color = vec3(0.6, 0.6, 0.6);
uniform float rough = 0.6;
uniform float wear = 0.4;
uniform float dust = 0.3;
uniform float scale = 1.0;
varying vec3 P; varying vec3 local_n;
void vertex() { P = VERTEX * scale; local_n=NORMAL; }
void fragment() {
	vec3 an = abs(local_n);
	vec3 o = P;
	vec2 uv = (an.y > 0.6) ? o.xz : ((an.x > an.z) ? o.zy : o.xy);
	float n1 = fbm3(P * 6.0, 4);
	float px = length(fwidth(P));
	float near_ = 1.-smoothstep(.005,.024,px);
	float n2 = mix(.5,fbm3(P*40.,3),near_);
	float smudge = smoothstep(0.55, 0.8, fbm3(P * 3.0 + 7.0, 4));
	vec3 c = col; float r = rough; float m = 0.0; float H = 0.0;
	if (kind == 0) {          // soft-touch polymer
		c *= 0.92 + 0.16 * n1; r = rough + 0.1 * n2 - 0.25 * smudge; H = n2 * 0.4;
	} else if (kind == 1) {   // painted metal
		c *= 0.9 + 0.2 * n1; r = rough + 0.15 * (n2 - 0.5);
		float chip = near_*smoothstep(0.7, 0.76, fbm3(P * 55.0, 4)) * wear * smoothstep(0.45, 0.7, n1);
		c = mix(c, vec3(0.55), chip); m = chip; r = mix(r, 0.3, chip); H = -chip * 0.5 + n2 * 0.2;
	} else if (kind == 2) {   // brushed metal
		float br = mix(.5,fbm2(vec2(uv.x*400.,uv.y*4.),3),1.-smoothstep(.0008,.004,px));
		c = col2 * (0.85 + 0.2 * br); m = 1.0; r = 0.22 + 0.12 * br; H = br * 0.3;
	} else if (kind == 3) {   // quilted leather
		vec2 q = uv * 14.0; vec2 d = vec2(q.x + q.y, q.x - q.y) * 0.7071;
		vec2 f = abs(fract(d) - 0.5);
		float seam = smoothstep(0.06, 0.0, min(f.x, f.y));
		float puff = (0.5 - max(f.x, f.y)) * 2.0;
		c *= 0.85 + 0.25 * n2 - seam * 0.4; r = rough - 0.1 * puff + 0.1 * n2; H = puff * 0.7 - seam;
	} else {                  // carbon weave
		vec2 q = uv * 120.0; vec2 cc = floor(q);
		float w = mod(cc.x + cc.y, 2.0);
		float s = (w > 0.5) ? fract(q.x) : fract(q.y);
		c = col * (0.7 + 0.6 * sin(s * 3.14159)); r = 0.25; H = sin(s * 3.14159) * 0.3;
	}
	float up = smoothstep(0.4, 0.9, local_n.y);
	c = mix(c, vec3(0.32, 0.3, 0.28), up * dust * 0.25 * smoothstep(0.4, 0.7, n1));
	ALBEDO = c; ROUGHNESS = clamp(r, 0.04, 1.0); METALLIC = m; SPECULAR = 0.5;
	NORMAL = bump_dd(VERTEX, NORMAL, H * 0.0006, 1.0);

	vec2 scan_uv=uv*1.48;
	float response=clamp(kind==3 ? .84 : .19,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(wool_boucle_n,scan_uv).rg,response*.41);
	float micro_r=texture(wool_boucle_r,scan_uv).r-0.656;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*.5*micro_r,NORMAL);
}
