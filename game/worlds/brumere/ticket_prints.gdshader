shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/common.gdshaderinc"

uniform sampler2D cards : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D mail : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D forms : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D plates : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D covers : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D news : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D papers : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D reviews : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibres : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;

varying flat int book;
varying flat float printed;
varying vec2 sheet;
varying vec2 stock;

void vertex() {
	int item = int(COLOR.a*32.+.5);
	book = item/4;
	printed = step(.99,NORMAL.z);
	vec2 page = vec2(VERTEX.x,-VERTEX.y)+.5;
	// The atlas and seed catalogue end at row 600 of the 1254px scan.
	// Keep a narrow unprinted gutter inside every page for mip filtering.
	vec2 split = vec2(.5,book == 3 ? 600./1254. : .5);
	vec2 quadrant = vec2(float(item%2),float((item/2)%2));
	vec2 corner = quadrant*split;
	vec2 span = mix(split,1.-split,quadrant);
	sheet = corner+span*(page*.982+.009);
	vec2 metres = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	stock = page*metres*2.6+INSTANCE_CUSTOM.z*vec2(3.1,7.3);
}

void fragment() {
	vec3 ink = vec3(.56,.428,.278);
	if (printed>.5) {
		if (book==0) ink = texture(cards,sheet).rgb;
		else if (book==1) ink = texture(mail,sheet).rgb;
		else if (book==2) ink = texture(forms,sheet).rgb;
		else if (book==3) ink = texture(plates,sheet).rgb;
		else if (book==4) ink = texture(covers,sheet).rgb;
		else if (book==5) ink = texture(news,sheet).rgb;
		else if (book==6) ink = texture(papers,sheet).rgb;
		else ink = texture(reviews,sheet).rgb;
	}
	// A slight sheen on carbon-rich ink. Leave the paper diffuse even
	// under the warm spot at the booking hatch. All illumination is live.
	float dark = 1.-smoothstep(.04,.43,dot(ink,vec3(.2126,.7152,.0722)));
	// A pressed impression leaves the fibres slightly compressed under
	// the forme. Gold blocking on the book covers stands proud instead.
	vec2 tooth = texture(fibres,stock).rg;
	float gilt = book==4 ? smoothstep(.08,.37,ink.r-ink.b)*smoothstep(.14,.46,ink.g) : 0.;
	float exposed = smoothstep(.10,.27,length(tooth-.5))*dark*printed;
	float height = (.000115*gilt-.000053*dark)*printed;
	vec3 n = bump_dd(VERTEX,NORMAL,height,1.);
	NORMAL = relief_normal(VERTEX,n,stock,tooth,(.21-.088*dark)*printed);
	ALBEDO = mix(ink*.915,vec3(.51,.368,.23),exposed*.065);
	METALLIC = .48*gilt;
	ROUGHNESS = filtered_roughness(.86-.17*dark-.304*gilt+.048*exposed,NORMAL);
}
