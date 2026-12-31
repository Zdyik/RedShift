shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/water_field.gdshaderinc"
#include "bank_contact.gdshaderinc"
#include "root_visibility.gdshaderinc"
uniform vec2 origin;

uniform sampler2D colour_scan : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D finish : filter_linear_mipmap, repeat_disable;
uniform sampler2D lichen : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pores : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D needles : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grains : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D grains_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool mineral = false;
uniform sampler2D seam_rgb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D seam_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D seam_h : filter_linear_mipmap, repeat_enable;
uniform sampler2D seam_arm : filter_linear_mipmap, repeat_enable;
// A tilted bedding plane in object coordinates follows each rotated slab.
// Using the same chart for every channel keeps the fractured edges centred.
vec2 bedding(vec3 q,vec2 salt){
	return vec2(.403*q.x+.316*q.z,-.51*q.y+.113*q.z-.081*q.x)+salt;
}
uniform sampler2DArray ground_index : filter_nearest, repeat_disable;
instance uniform bool support_page = false;

float level_at(ivec2 xy,int page){
	int index = xy.x+xy.y*25;
	vec4 h = texelFetch(ground_index,ivec3((index/4)%64,60+index/256,page),0);
	return h[index%4];
}

// Read the rendering triangle, including the second half of its cell.
// Use the anchor plane until a neighbouring patch has actually arrived.
float support_height(vec2 p,int page,float fallback){
	ivec2 off = ivec2(floor(p/96.));
	if(any(notEqual(off,ivec2(0)))){
		vec2 key = texelFetch(ground_index,ivec3(63,0,page),0).xy;
		ivec2 dest = (ivec2(page%8,page/8)+off)&ivec2(7);
		page = dest.x+8*dest.y;
		vec3 other = texelFetch(ground_index,ivec3(63,0,page),0).xyz;
		if(other.z<.5 || any(notEqual(other.xy,key+96.*vec2(off)))) return fallback;
		p -= vec2(off)*96.;
	}
	vec2 grid = clamp(p*.25,vec2(0.),vec2(23.9999));
	ivec2 c = ivec2(grid);
	vec2 w = fract(grid);
	float x = level_at(c+ivec2(1,0),page);
	float y = level_at(c+ivec2(0,1),page);
	float z = 1.-w.x-w.y;
	if(z>=0.) return level_at(c,page)*z+x*w.x+y*w.y;
	return level_at(c+ivec2(1,1),page)*(-z)+x*(1.-w.y)+y*(1.-w.x);
}
uniform float foot = 0.0;
uniform float wicking = .14;
varying vec3 model;
varying vec3 slope;
varying flat vec2 seed;
varying flat float metres;
varying vec3 site;

void vertex() {
	// Orientation survives rebasing. Keep the overhead detail projection
	// in object space to avoid a moving pattern on sloping tiles.
	seed = hash22(MODEL_MATRIX[0].xz * 53.62 + MODEL_MATRIX[2].zx * 7.76);
	metres = length(MODEL_MATRIX[0].xyz);
	// The support and the original scanned outline stay fixed at the
	// soil line. Apply only the low-frequency component to the geometry.
	if(mineral && foot>.1) {
		float close=1.-smoothstep(8.,26.,length(MODELVIEW_MATRIX[3].xyz));
		float shelf=smoothstep(.04,.49,VERTEX.y*metres-.24);
		vec2 uv=bedding(VERTEX*metres,seed);
		float raised=textureLod(seam_h,uv,5.).r;
		VERTEX+=NORMAL*clamp((raised-.51)*.143,-.033,.034)*shelf*close/metres;
	}
	model = VERTEX;
	slope = MODEL_NORMAL_MATRIX * NORMAL;
	// Measured perpendicular to the supporting triangle, including
	// variable model scale. Outcrops tilt with that plane.
	site.xy = (MODEL_MATRIX*vec4(VERTEX,1.)).xz*.5;
	float depth = foot*normalize(MODEL_MATRIX[1].xyz).y;
	if(mineral && foot>.1) depth += .058*metres;
	if(!mineral && wicking<.05) depth = foot*metres;
	site.z = model.y*metres-depth;
	if(support_page && site.z<.55 && length(MODELVIEW_MATRIX[3].xyz)<49.){
		vec3 delta = mat3(MODEL_MATRIX)*model;
		float y = MODEL_MATRIX[3].y+delta.y;
		float cosine = max(.35,normalize(MODEL_MATRIX[1].xyz).y);
		float grade = support_height(INSTANCE_CUSTOM.xy+delta.xz,int(INSTANCE_CUSTOM.z),y-site.z/cosine);
		float actual = (y-grade)*cosine;
		// Flexible exposed roots follow the soil. Stones and fallen wood
		// retain their rigid silhouettes, including gaps underneath.
		if(!mineral && wicking<.05){
			float follow = clamp((site.z-actual)/cosine,-.079,.079);
			VERTEX += inverse(mat3(MODEL_MATRIX))*vec3(0.,follow,0.);
			actual += follow*cosine;
		}
		site.z = mix(actual,site.z,smoothstep(.31,.55,site.z));
	}
}

void fragment() {
	vec3 base = texture(colour_scan, UV).rgb;
	vec2 masks = texture(finish, UV).rg;
	float rough = mineral ? masks.r : masks.g;
	float occlusion = mineral ? 1. : masks.r;
	// Let the ground projection climb the vertical face at an angle.
	// A straight overhead projection streaks on steep stone.
	vec3 soil = texture(needles,site.xy+site.z*vec2(.26,-.44)).rgb;
	float fibres = smoothstep(.065,.44,soil.r);
	float rise = site.z / wicking;
	float dirt = 1. - smoothstep(.0,.19+.44*fibres,rise);
	float wet = 1. - smoothstep(.06,1.06+.67*fibres,rise+.23*seed.y);
	vec3 tint = mix(vec3(.76,.89,1.03),vec3(.99,.94,.84),seed.x);
	vec3 n = NORMAL;
	float fade = smoothstep(17.,48.,-VERTEX.z);
	if (fade < 1.) {
		vec2 normal_xy = texture(relief,UV).rg;
		n = relief_normal(VERTEX,n,UV,normal_xy,(1.-fade)*.88);
		if (mineral) {
			// Secondary stone grain in metres keeps small strata visible
			// on the large, oblique surfaces of the six boulder scans.
			float close = 1.-smoothstep(2.4,9.,length(VERTEX));
			if(close>.0 && foot>.1){
				vec3 q = model*metres*1.49;
				vec2 cut = vec2(dot(q.xz,vec2(.8,.6)),-q.y+.41*q.z-.29*q.x)+seed;
				vec3 vein = texture(grains,cut).rgb;
				float contrast = clamp(.68+vein.r*3.75,.61,1.42);
				base = mix(base,base*contrast*vec3(.92,.98,1.06),.84*close);
				n = relief_normal(VERTEX,n,cut,texture(grains_n,cut).rg,.51*close);
				vec2 plate=bedding(model*metres,seed);
				vec3 pale=texture(seam_rgb,plate).rgb;
				vec2 arm=texture(seam_arm,plate).rg;
				float elevation=texture(seam_h,plate).r;
				float cleft=1.-smoothstep(.24,.47,elevation);
				float crack=max(cleft*.68,1.-arm.r);
				float up=smoothstep(.26,.83,normalize(slope).y);
				float bare=close*(1.-.65*up)*(.74+.26*contrast);
				vec3 cut_stone=mix(vec3(dot(pale,vec3(.24,.65,.11))),pale,.67);
				base=mix(base,base*(.47+cut_stone*1.83)+cut_stone*.118,bare);
				base*=1.-bare*.47*crack;
				rough=mix(rough,.28+.59*arm.g,bare*.57);
				occlusion*=1.-bare*crack*.65;
				n=relief_normal(VERTEX,n,plate,texture(seam_n,plate).rg,bare*.94);
				n=bump_dd(VERTEX,n,elevation,.026*bare);
			}
			// On upward ledges only, break up repeated boulder scans with
			// small lichen colonies at a constant world-space texel scale.
			vec2 ledge = model.xz * metres * 1.18 + seed;
			vec3 speckle = texture(lichen,ledge).rgb;
			float upwards = smoothstep(.32,.91,normalize(slope).y);
			float colonised = smoothstep(.009,.097,speckle.g - speckle.b);
			float cover = upwards * (1.-fade) * (.11+.65*colonised) * (.44+.56*seed.y);
			base = mix(base,speckle*vec3(.55,.62,.56),cover);
			n = relief_normal(VERTEX,n,ledge,texture(pores,ledge).rg,cover*.81);
			rough = mix(rough,.87,cover);
		}
	}
	// Scanned roots carry an apron of soil. Feather that support into
	// the needle bed before adding dampness, without a black AO border.
	bool apron = !mineral && wicking<.05;
	float transfer = max(dirt*(.45+.4*fibres),apron ? 1.-smoothstep(.0,.035,site.z) : 0.);
	vec3 surface = base*tint*(1.-.16*wet);
	if(!mineral) surface += vec3(.011,.008,.005)*(1.-.54*occlusion);
	ALBEDO = mix(surface,soil*vec3(.31,.35,.32),transfer);
	float gloss = mix(clamp(.17+.75*rough-.17*wet,.38,.96),.77,transfer);
	if(mineral && fade<1.){
		vec3 local = (INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float pore = clamp(.82*rough+.38*fibres,.0,1.);
		float r = distance(CAMERA_POSITION_WORLD.xz,local.xz);
		local.xz += origin;
		vec2 flood = bank_contact(local,r,pore);
		// Thin film smooths only the micro-relief. Exposed ledges retain
		// their stone colour while porous crevices stay darker for longer.
		ALBEDO *= 1.-flood.y*(.17+.29*pore)-.13*flood.x;
		gloss = mix(gloss,min(gloss,.34+.11*pore),.65*flood.y);
		gloss = mix(gloss,.20+.105*pore,flood.x);
		n = normalize(mix(n,NORMAL,.28*flood.x));
		wet = max(wet,flood.x);
	}
	if(finish_detail && mineral && fade<1.){
		vec3 relative=mat3(MODEL_MATRIX)*model;
		rock_grain(VERTEX,relative+vec3(seed.x,0.,seed.y),normalize(slope),(1.-fade)*(1.-transfer),wet,n,gloss);
	}
	NORMAL = n;
	ROUGHNESS = filtered_roughness(gloss,n);
	SPECULAR = mix(.27,.42,wet);
	float seam = (1.-smoothstep(.0,min(.086,wicking*.5),site.z))*(1.-fade);
	AO = mix(.62,1.,occlusion)*(1.-.14*dirt)*(1.-.24*seam);
	if(root_contact && support_page && apron && site.z<.128){
		float facing = dot(normalize(slope),normalize(MODEL_MATRIX[1].xyz));
		AO = min(AO,root_visibility(site.z,facing,length(VERTEX)));
	}
	AO_LIGHT_AFFECT = .21;
}
