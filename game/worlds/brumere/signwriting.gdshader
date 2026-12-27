shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/common.gdshaderinc"

// Each print contains four horizontal boards in the order of Streets.SHOPS.
uniform sampler2D sign_a : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D sign_b : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D sign_c : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D sign_d : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibres : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D varnish : repeat_enable, filter_linear_mipmap;
varying flat int sheet;
varying flat float row;
varying vec2 grain;

void vertex() {
	int shop = int(floor(COLOR.a*16.));
	sheet = shop/4;
	row = float(shop%4);
	// Fixed to the lease, including when the world origin shifts.
	grain = UV*vec2(2.85,.36)+vec2(INSTANCE_CUSTOM.z,COLOR.r);
}

void fragment() {
	// Inset by the filter footprint to avoid the next sign bleeding in at
	// oblique angles. Gradients are taken before clamping to the panel.
	vec2 panel = vec2(UV.x, (row+UV.y)*.25);
	vec2 dx = dFdx(panel);
	vec2 dy = dFdy(panel);
	float guard = clamp(.85*(abs(dx.y)+abs(dy.y)), .005, .092);
	panel.y = row*.25+clamp(UV.y*.25,guard,.25-guard);
	vec3 pigment;
	if (sheet==0) pigment = textureGrad(sign_a,panel,dx,dy).rgb;
	else if (sheet==1) pigment = textureGrad(sign_b,panel,dx,dy).rgb;
	else if (sheet==2) pigment = textureGrad(sign_c,panel,dx,dy).rgb;
	else pigment = textureGrad(sign_d,panel,dx,dy).rgb;

	// Gilded strokes catch gaslight more sharply than the oil ground.
	float gold = smoothstep(.23,.62,pigment.r)*smoothstep(.095,.31,pigment.g-pigment.b);
	float wear = texture(varnish,grain).r;
	float damp = smoothstep(.62,1.,UV.y)*(.25+.75*wear);
	float grain_weight = .19+.25*wear-.09*gold;
	vec2 fibre = texture(fibres,grain).rg;
	float split = smoothstep(.15,.39,length(fibre-.5))*(.21+.53*wear);
	gold *= 1.-split;
	// Raised size under the gold leaf follows the same wood grain and
	// rain streaks as the oil-painted ground.
	vec3 n = bump_dd(VERTEX,NORMAL,gold,.00049);
	NORMAL = relief_normal(VERTEX,n,grain,fibre,grain_weight);
	ALBEDO = mix(pigment,vec3(.117,.054,.024),split)*(1.015-.12*wear-.09*damp);
	ROUGHNESS = filtered_roughness(.53+.27*wear-.13*gold-.16*damp,NORMAL);
	METALLIC = .32*gold;
}
