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
uniform sampler2D path_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D path_nor_gl : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D path_arm : repeat_enable, filter_linear_mipmap_anisotropic;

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

// A continuous brush stroke passing through pairs of tapered leaves and
// five-petal flowers. The circumferential coordinate wraps on the seam.
float underglaze(vec2 st, float turns, float wash) {
	float a = st.x*turns;
	vec2 p = vec2(fract(a+.5)-.5,st.y);
	float drift = wash*.028+.021*sin(4.*TAU*st.x);
	float wave = .147*sin(TAU*a);
	float stem = abs(p.y-wave-drift);
	float ink = 1.-smoothstep(.011,.032,stem);
	p.y -= drift;
	vec2 q = vec2(p.x*sign(p.y),abs(p.y));
	vec2 leaf = q-vec2(.235,.256);
	float tip = length(vec2(.82*leaf.x-.57*leaf.y,3.45*(.57*leaf.x+.82*leaf.y)));
	float blade = 1.-smoothstep(.163,.199,tip);
	vec2 bud = q-vec2(.07,.146);
	float small = length(vec2(.69*bud.x+.72*bud.y,2.9*(.69*bud.y-.72*bud.x)));
	ink = max(ink,max(blade,1.-smoothstep(.086,.123,small)));
	vec2 v = vec2(fract(a)-.5,p.y);
	float r = length(v);
	float petal = .134+.028*cos(5.*atan(v.y,v.x+.00001));
	float flower = 1.-smoothstep(petal-.017,petal+.014,r);
	return mix(ink, .28+.68*smoothstep(.05,.126,r)+.58*(1.-smoothstep(.011,.05,r)),flower);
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
	if (finish.w >= 14.) {
		// Hand-scale profiles use their own metric coordinates. Raised bamboo
		// strips trade places as they pass over and under the vertical stakes.
		if (finish.w == 14.) {
			vec2 reed = UV*vec2(24.,45.);
			float over = mod(floor(reed.x)+floor(reed.y),2.);
			float gaps = min(fract(reed.x),fract(reed.y));
			float arc = mix(sin(PI*fract(reed.y)),sin(PI*fract(reed.x)),over);
			float visible = 1.-smoothstep(.4,1.6,length(fwidth(reed)));
			float split = (.51+.45*arc+.22*hash12(floor(reed)))*(.67+.33*smoothstep(.0,.15,gaps));
			base *= mix(.85,split,visible);
			h = .003*arc*visible;
		} else if (finish.w == 16. || finish.w == 22. || finish.w == 23.) {
			bool vase = finish.w==22.;
			vec2 fabric = vase ? UV*vec2(1.,.54) : UV;
			float glaze = texture(paving_diff,fabric*4.7).g;
			float wash = (vnoise3(local*43.)-.5);
			float pigment = 0.;
			if (vase) {
				pigment = underglaze(vec2(UV.x,(UV.y-.416)*2.),6.,wash);
				float y = UV.y+wash*.003;
				float lines = min(abs(abs(y-.677)-.018),abs(abs(y-.135)-.012));
				float scallop = abs(abs(y-.777)-.052*abs(cos(TAU*UV.x*10.)));
				pigment = max(pigment,1.-smoothstep(.003,.008,min(lines,scallop)));
				pigment = max(pigment,.9*(1.-smoothstep(.005,.012,abs(y-.941))));
			} else if (finish.w==16.) {
				float y = (UV.y-.101)*6.8;
				pigment = underglaze(vec2(UV.x/(.2*TAU),y),5.,wash);
				pigment = max(pigment,1.-smoothstep(.001,.004,abs(abs(UV.y-.049)-.008)));
			}
			vec3 cells = voronoi2(fabric*61.+wash*.44);
			float crazing = (1.-smoothstep(.0,.045,cells.y-cells.x))*(1.-smoothstep(1.,4.,-VERTEX.z));
			float rib = sin(fabric.y*361.+.19*wash);
			float painted = smoothstep(-.025,.075,base.b-base.r);
			vec3 cobalt = mix(base*.21,vec3(.007,.04,.113),painted);
			base *= (.86+.45*glaze+.093*wash+.021*rib);
			base = mix(base,cobalt,pigment*(.76+.16*wash)*near*(1.-smoothstep(6.,16.,-VERTEX.z)));
			base *= 1.-.27*crazing;
			rough = .124+.16*glaze+.063*crazing;
			h = (.000082*rib+.00016*glaze-.000067*crazing)*near;
		} else if (finish.w == 17.) {
			float flour = texture(paving_diff,UV*13.8).g;
			float crumbs = texture(grit,local.xz*4.9+local.yy*3.2).r;
			base *= .59+1.13*flour+.97*crumbs;
			h = (flour*.0018+crumbs*.0027)*near;
			rough = .71+.13*flour;
		} else if (finish.w == 18.) {
			vec2 row = UV*vec2(34.,32.);
			row.x += .50*mod(floor(row.y),2.);
			float scale = length(fract(row)-.5);
			float show = 1.-smoothstep(.32,.89,length(fwidth(row)));
			float trunk = smoothstep(-.37,-.265,UV.x)*(1.-smoothstep(.275,.351,UV.x));
			float scute = smoothstep(.22,.64,scale)*show*trunk;
			float lateral = abs(UV.y-.174-.014*sin(UV.x*10.));
			float gill = abs(UV.x+.318+pow(abs(UV.y-.169)*2.,2.));
			base *= 1.-.39*scute-.27*(1.-smoothstep(.002,.012,lateral))*trunk;
			base *= 1.-.49*(1.-smoothstep(.002,.014,gill));
			base += vec3(.08,.115,.12)*trunk*pow(1.-abs(dot(VIEW,NORMAL)),2.);
			h = .00063*scute;
			rough = .198+.163*scute;
		} else if (finish.w == 19.) {
			float lay = (UV.x*.81+UV.y)*235.;
			float cord = (.5+.5*cos(lay))*(1.-smoothstep(.75,3.5,fwidth(lay)));
			base *= .73+.29*cord+.051*sin(5.*lay);
			h = .0027*cord;
			rough = .72;
		} else if (finish.w == 20.) {
			base *= .69+.31*clamp(dot(NORMAL,VIEW),0.,1.);
			rough = .065;
		} else {
			base *= .51+.56*smoothstep(.0,.11,abs(UV.x));
		}
	} else if (finish.w >= 10.) {
		// Long-axis paving is continuous through 64 m streamed districts.
		// All frequencies wrap on the same 512 m grid as the moving origin.
		vec3 axis = abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
		bool riser = axis.y < .51;
		vec2 p = riser ? vec2(axis.z>axis.x ? place.x : place.z,place.y) : place.xz;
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
		} else if (finish.w == 11. && span.x<14. && !riser) {
			// Irregular paving is confined to alleys, keeping the cut stone
			// of the altar steps and the main processional roads legible.
			vec2 stone_uv = p*.25;
			vec3 scan = texture(path_diff,stone_uv).rgb;
			vec3 arm = texture(path_arm,stone_uv).rgb;
			float damp = smoothstep(.145,.34,moisture+.07*grain-.025*arm.r);
			base = mix(scan,vec3(dot(scan,vec3(.21,.72,.07))),.63);
			base *= vec3(.85,.91,.94)*(.65+.41*arm.r)*(1.-.29*damp);
			base *= .77+.23*smoothstep(0.,.95,margin);
			rough = clamp(arm.g-.18*damp,.36,.89);
			bump = mix(bump,texture(path_nor_gl,stone_uv).xy*2.-1.,.91);
			uv = stone_uv;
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
			float path = abs(face.x+.061*sin(face.y*.43)+.19*chalk);
			float wear = 1.-smoothstep(.037,.166,abs(path-.87));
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
			if (finish.w == 11. && span.x>=14.) {
				// Worn stair treads on the palace terrace. Preserve the cut
				// risers even where a joint in the scan crosses their edge.
				vec2 tread_uv = p*.25;
				vec3 chip = texture(path_diff,tread_uv).rgb;
				vec2 arm = texture(path_arm,tread_uv).rg;
				base *= .72+.79*chip.g+.15*arm.x;
				rough = mix(rough,arm.y,.47);
				bump = mix(bump,texture(path_nor_gl,tread_uv).xy*2.-1.,.56);
			}
			if (riser) {
				float lip = smoothstep(.76,.98,local.y);
				base *= .53+.53*lip;
				base = mix(base,vec3(.031,.048,.023),wet*.48*(1.-smoothstep(.0,.38,local.y)));
			} else {
				// Water collects first in joints, shallow wheel ruts and below
				// eaves. Let the reflected sky fill it via the environment.
				float stain = texture(path_arm,p*.09375).r;
				float depression = .57*moisture+.15*(1.-stain)+.29*texture(grit,p*.171875).g;
				depression += .065*(1.-intact)+.037*track+.028*(1.-slab);
				float damp = smoothstep(.203,.317,depression);
				float puddle = smoothstep(.30,.335,depression);
				base *= 1.-.34*damp-.08*track;
				rough = mix(rough-.125*damp,.122,puddle);
				bump *= 1.-.9*puddle;
				h = (h-.0034*track-.0021*damp)*(1.-.88*puddle);
			}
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
			float rib = 1.-.32*pow(.5+.5*cos(local.y*91.),4.)*near;
			float fibre = .67+.47*linen.r+.12*patina;
			float core = pow(max(.0,dot(NORMAL,VIEW)),1.7);
			base *= rib*vec3(.82,.65,.52);
			glow = (base*vec3(1.23,.59,.27)+vec3(.11,.019,.004))*rib*fibre*
					(.02+(1.65+core*2.7)*lamplight)*(.78+.44*seed);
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
