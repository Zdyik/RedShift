shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"

uniform bool harbour = false;
uniform float lamplight : hint_range(0.,1.) = 0.;
uniform sampler2D boards_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D boards_nor_gl : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D boards_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving_nor_gl : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D paving_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave_nor_gl : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weave_rough : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D earth : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

varying flat vec4 finish;
varying flat vec2 span;
varying flat float seed;
varying vec3 local;
varying vec3 place;
varying vec2 face;

void vertex() {
	finish = vec4(CUSTOM0.xy,CUSTOM0.z*12.,round(CUSTOM0.w*32.));
	local = VERTEX;
	span = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz))*.5;
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face = VERTEX.xz*span*2.;
	seed = hash12(mod(floor(MODEL_MATRIX[3].xz*4.),2048.));
	if (!harbour && finish.w == 5.) {
		float loose = clamp((6.18-VERTEX.y)*.38,0.,1.);
		VERTEX.z += loose * (.18*sin(2.7*VERTEX.y+TIME*2.2+seed*6.28)
			+ .09*sin(3.*VERTEX.x+TIME*4.6));
	} else if (harbour && finish.w == 3.) {
		float loose = max(0.,2.67-VERTEX.y);
		VERTEX.z += .115*loose*sin(TIME*2.1+seed*7.+VERTEX.x*3.);
		VERTEX.y += .053*loose*sin(TIME*4.2+VERTEX.x*5.);
	} else if (harbour && finish.w == 4.) {
		VERTEX.y += .025*sin(TIME*1.52+VERTEX.x*.9+seed*4.);
	}
}

// Forge exports metric face coordinates without tangents. Reconstruct a
// view-space basis after swapping UV axes for long planks or vertical posts.
vec3 mapped(vec3 v, vec3 normal, vec2 uv, vec2 bump, float amount) {
	vec3 a = cross(dFdy(v),normal);
	vec3 b = cross(normal,dFdx(v));
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
	vec3 tangent = a*dx.x+b*dy.x;
	vec3 axis = a*dx.y+b*dy.y;
	float scale = inversesqrt(max(max(dot(tangent,tangent),dot(axis,axis)),1.e-14));
	return normalize(normal + scale*amount*(tangent*bump.x-axis*bump.y));
}

void fragment() {
	vec3 tint = pow(COLOR.rgb,vec3(2.2));
	float luma = dot(tint,vec3(.21,.72,.07));
	vec3 base = mix(tint,vec3(luma),.16);
	vec3 glow = tint*finish.z;
	float rough = finish.x;
	float metal = finish.y;
	float near = 1.-smoothstep(21.,94.,-VERTEX.z);
	float h = 0.;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec2 bounds = abs(UV2)-abs(UV);
	float edge = min(bounds.x,bounds.y);
	float rim = 1.-smoothstep(.001,.017,edge);
	if (finish.w >= 10.) {
		// Long-axis paving is continuous through 64 m streamed districts.
		// All frequencies wrap on the same 512 m grid as the moving origin.
		vec2 p = place.xz;
		float margin = span.x-abs(face.x);
		vec3 aggregate = texture(grit,p*.25).rgb;
		vec2 uv = p*.5;
		float grain = texture(paving_diff,uv).g;
		float moisture = texture(grit,p*.03125).g;
		vec2 bump = texture(paving_nor_gl,uv).xy*2.-1.;
		float abrasion = texture(paving_rough,uv).r;
		if (finish.w == 13.) {
			// Compressed earth in the cart lanes. Grass survives on the verges.
			vec3 soil = texture(earth,p*.25).rgb;
			float track = abs(abs(face.x+.058*grain)-.86);
			float rut = 1.-smoothstep(.035,.18,track+.1*aggregate.r);
			float grass = smoothstep(1.9,3.5,abs(face.x)+aggregate.g);
			base = mix(vec3(.204,.143,.081)*(.51+1.94*grain),soil*(.81+1.32*moisture),.36+.59*grass);
			base *= .9+.41*aggregate.g-rut*.34;
			rough = .89-.22*rut;
			h = (.005*grain-.017*rut)*near;
		} else {
			// Vary the length, joint width and stone tone along staggered courses.
			// Non-periodic hash inputs are reduced modulo the rebase period.
			float width = max(.0008,length(fwidth(p))*.51);
			vec2 cell = p*vec2(.875,1.6875);
			cell.y += .104*sin(p.y*(TAU*183./512.));
			float row = mod(floor(cell.y),864.);
			float slide = hash11(row);
			cell.x += .5*mod(row,2.)+.37*slide+.153*sin(p.x*(TAU*107./512.)+slide*19.);
			vec2 id = vec2(mod(floor(cell.x),448.),row);
			float slab = hash12(id);
			vec2 joint = (.5-abs(fract(cell)-.5))*vec2(1.143,.593);
			float seam = min(joint.x,joint.y)+.021*(grain-.25)+.009*(aggregate.r-.18);
			float gap = .0035+.008*slab;
			float intact = smoothstep(gap-width,gap+.007+width,seam);
			float grit_line = smoothstep(.003,.067+width,seam);
			float valid = 1.-smoothstep(.035,.29,width);
			float chalk = grain+aggregate.g*.36;
			vec3 rock = mix(vec3(.085,.094,.098),vec3(.205,.20,.178),.19+slab*.69);
			rock *= (.36+1.71*chalk)*(.78+texture(grit,p*.0625).g*1.26);
			float bevel = smoothstep(.002,.036+width,seam);
			float wet = smoothstep(.17,.46,moisture+.09*aggregate.g)*(.52+.48*(1.-grit_line));
			vec3 moss = mix(vec3(.038,.031,.022),vec3(.037,.056,.022),wet);
			float wear = 1.-smoothstep(.08,.32,abs(abs(face.x)-.88+.15*chalk));
			float track = wear*float(finish.w == 10.);
			base = mix(rock,mix(moss,rock*(.89+.11*grit_line),intact),valid);
			base *= (1.-.29*wet)*(.81+.19*smoothstep(0.,.44,margin))*(1.+.11*track);
			if (finish.w == 10.) {
				float border = min(abs(abs(face.x)-4.45),abs(margin-.51));
				float trim = 1.-smoothstep(.29,.33+width,border);
				base *= 1.-trim*.32;
			}
			rough = clamp(.44+.43*abrasion+.17*(1.-intact)-.23*wet-.105*track,.32,.96);
			h = ((bevel-1.)*.0085+.0053*(slab-.5)*intact+.0028*chalk)*valid;
		}
		NORMAL = mapped(VERTEX,NORMAL,uv,bump,.57*near);
	} else if (finish.w == 1. && finish.z < .01) {
		// Each physical timber is mapped inside one strip of the plank scan.
		// Cross-board seams live on actual geometry, avoiding double joints.
		bool horizontal = UV2.x>UV2.y && UV2.x<90.;
		vec2 grain = horizontal ? UV.yx : UV;
		float width = horizontal ? UV2.y : UV2.x;
		float strip = hash12(vec2(seed,COLOR.r));
		float across = width>1. ? grain.x*.33 : grain.x*(.032/max(.138,width));
		vec2 sample_uv = vec2(.117+.112*floor(strip*7.)+across,grain.y*.26+strip);
		vec3 scanned = texture(boards_diff,sample_uv).rgb;
		float sheen = texture(boards_rough,sample_uv).r;
		vec2 bump = texture(boards_nor_gl,sample_uv).xy*2.-1.;
		float soak = texture(grit,place.xz*.125).g;
		float tide = harbour ? 1.-smoothstep(.04,1.37,place.y+.19*soak) : 0.;
		float damp = smoothstep(.17,.51,soak)*.58+tide*.55;
		float wear = smoothstep(.004,.12,edge);
		float timber = clamp(2.1*luma+.38,.48,1.13);
		base = scanned * mix(vec3(1.08,1.13,1.19),vec3(1.54,1.47,1.35),strip)*timber;
		base *= (.77+.23*wear+.16*rim)*(1.-.36*damp);
		base = mix(base,vec3(.019,.027,.018),.32*tide);
		rough = clamp(.4+.47*sheen-.28*damp,.26,.95);
		h = (-.003*(1.-wear)+.003*scanned.g)*near;
		NORMAL = mapped(VERTEX,NORMAL,sample_uv,bump,.83*near);
	} else if (finish.w == 3. || (!harbour && finish.w == 5.) || finish.w == 6.) {
		vec2 uv = (finish.w == 5. ? local.xy : UV)*1.48;
		vec3 linen = texture(weave_diff,uv).rgb;
		vec2 fold = texture(weave_nor_gl,uv).xy*2.-1.;
		float fold_rough = texture(weave_rough,uv).r;
		float patina = texture(grit,local.xy*.31+seed).r;
		float ripple = sin(local.x*10.+seed*5.)*.051;
		base *= (.44+.62*linen.g+ripple+.53*patina)*(.83+.17*smoothstep(.01,.17,edge));
		rough = .63+.31*fold_rough;
		NORMAL = mapped(VERTEX,NORMAL,uv,fold,.35*near);
		if (finish.w == 6.) {
			float rib = .84+.16*sin(local.y*72.);
			base *= rib;
			glow = (base+vec3(.14,.052,.016))*rib*(.029+4.38*lamplight);
		}
	} else if (!harbour && finish.w == 4.) {
		vec2 uv = local.xz*.14+TIME*vec2(.011,.018);
		vec2 waves = texture(paving_nor_gl,uv).xy*2.-1.;
		NORMAL = mapped(VERTEX,NORMAL,uv,waves,.34);
		base = mix(vec3(.012,.048,.033),vec3(.043,.074,.078),pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.));
		metal = 0.;
		rough = .135;
	} else {
		vec2 uv = UV*.86+seed;
		float grit_amt = texture(paving_diff,uv).g;
		vec2 bump = texture(paving_nor_gl,uv).xy*2.-1.;
		float damp = .72+.28*smoothstep(.03,.37,local.y);
		base *= (.66+1.02*grit_amt+.084*rim)*damp;
		if (harbour && finish.w == 5.) {
			float line = abs(sin(56.*local.y+.42*sin(UV.x*41.)));
			base = mix(base,vec3(.025,.061,.114),near*(1.-smoothstep(.12,.23,line)));
			rough = .24;
		}
		if (finish.w == 2.) rough = .55+.32*texture(paving_rough,uv).r;
		NORMAL = mapped(VERTEX,NORMAL,uv,bump,.43*near);
	}
	NORMAL = bump_dd(VERTEX,NORMAL,h,1.);
	ALBEDO = base;
	ROUGHNESS = rough;
	METALLIC = metal;
	EMISSION = glow;
}
