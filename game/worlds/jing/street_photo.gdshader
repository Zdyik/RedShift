shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://worlds/jing/silk_motion.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/surface_rain.gdshaderinc"
#include "res://shaders/pavement_flow.gdshaderinc"
#include "res://worlds/jing/avenue_contact.gdshaderinc"
#include "res://worlds/jing/lantern_light.gdshaderinc"
#include "res://worlds/jing/wear.gdshaderinc"
#include "res://worlds/jing/workshop.gdshaderinc"
#include "res://worlds/jing/quarry.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/vessel_surface.gdshaderinc"
uniform sampler2D wrapper_sheet : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D loom_sheet : source_color, filter_linear_mipmap, repeat_disable;

uniform bool harbour = false;
uniform vec2 rain_origin;
#include "res://shaders/rain_shelter.gdshaderinc"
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
uniform sampler2D leaf_litter : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D path_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D path_nor_gl : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D path_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_porcelain : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_labels : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_silk : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_lamps : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_valance : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_canopy : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_tea : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_cakes : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_scales : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_harvest : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D art_rush : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

varying flat vec4 finish;
varying flat float edition;
varying flat vec2 span;
varying flat vec4 bearings;
varying flat vec2 across_road;
varying flat float seed;
varying vec3 local;
varying vec3 place;
varying vec2 face;

void vertex() {
	finish = vec4(CUSTOM0.xy,CUSTOM0.z*12.,round(CUSTOM0.w*32.));
	local = VERTEX;
	span = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz))*.5;
	bearings = INSTANCE_CUSTOM;
	across_road = MODEL_MATRIX[0].xz/max(.001,2.*span.x);
	if (!harbour && finish.w == 10. && abs(VERTEX.x)<.49) {
		// Match the drain centre on both the 17 m gate apron and 29 m avenues.
		VERTEX.x *= 14.5/span.x;
		NORMAL.x *= 2.*span.x;
		if (UV2.x>2.) {
			// The invert is 12 mm and the underside of the grate is 22.5 mm.
			// Sink the separate meniscus below the invert once the drain empties.
			VERTEX.y = avenue_level(abs(UV.x));
		}
	}
	place = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face = VERTEX.xz*span*2.;
	seed = hash12(mod(floor(MODEL_MATRIX[3].xz*4.),2048.));
	// Match bay spacing and remain stable when the origin shifts by 512 m.
	vec2 bay = mod(floor(MODEL_MATRIX[3].xz*4.+.5)*.25,512.);
	float stagger = floor((bay.x+bay.y)/(finish.w==6. ? 8. : 5.));
	edition = harbour ? round(INSTANCE_CUSTOM.r) : stagger+step(.0,MODEL_MATRIX[2].x);
	if (!harbour && finish.w == 5.) {
		silk_motion(VERTEX,NORMAL,MODEL_MATRIX,transpose(MODEL_NORMAL_MATRIX),
				seed*TAU,clamp((6.025-VERTEX.y)/4.16,0.,1.),.368,TIME);
	} else if (harbour && (finish.w == 3. || finish.w == 7. || finish.w == 9.)) {
		silk_motion(VERTEX,NORMAL,MODEL_MATRIX,transpose(MODEL_NORMAL_MATRIX),
				seed*TAU,clamp((2.72-VERTEX.y)/.61,0.,1.),.104,TIME);
	} else if (finish.w == 7. || finish.w == 9.) {
		silk_motion(VERTEX,NORMAL,MODEL_MATRIX,transpose(MODEL_NORMAL_MATRIX),
				seed*TAU,1.-smoothstep(2.005,2.398,VERTEX.y),.057,TIME);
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

// Work a cut face at three scales: mineral bands, exposed grains and the
// short strokes left along the margin by a mason's point. The centre of a
// tread gets rubbed smooth. Keep the work local to the stone, and fade the
// tooling as soon as its pitch becomes too fine to resolve.
void hewn(vec2 st, float shoulder, float polish, float visibility,
		inout vec3 color, inout float gloss, inout float height) {
	vec2 bed = vec2(st.x+.28*st.y,st.y-.21*st.x);
	float silica = texture(grit,bed*.75).g;
	float vein = texture(grit,bed*vec2(.18,.63)).r;
	float rock = clamp((silica-.155)*1.62+(vein-.164)*.94,-.35,.4);
	float pits_on_face = 1.-smoothstep(.035,.098,silica+.16*(vein-.17));
	float pitch = (st.x+.19*st.y)*33.+.34*vein+.088*silica;
	float resolve = 1.-smoothstep(.19,.51,fwidth(pitch));
	float tool = (1.-smoothstep(.045,.23,abs(fract(pitch)-.5)))*resolve;
	tool *= shoulder*smoothstep(.081,.269,vein+.16*silica);
	float cut = visibility*(1.-.53*polish);
	color *= 1.+cut*(rock-.16*pits_on_face-.24*tool);
	height += cut*(.0026*rock-.00063*pits_on_face-.0016*tool);
	gloss = clamp(gloss+cut*(.09*pits_on_face-.13*rock+.07*tool),.19,.97);
}

// Preserve the short axis of an oblique sign. Take both derivatives before
// a cylindrical join or edge clamp, with a continuous guard for the upper mip.
vec3 plate_color(sampler2D sheet, vec2 count, float tile, vec2 st, bool cylindrical) {
	vec2 pixels = vec2(textureSize(sheet,0))/count;
	vec2 dx = dFdx(st);
	vec2 dy = dFdy(st);
	float span_px = max(1.,max(length(dx*pixels),length(dy*pixels)));
	float limit = min(1.,min(pixels.x,pixels.y)*.125/span_px);
	vec2 guard = (1.5*span_px*limit+.5)/pixels;
	if (cylindrical) st.x = fract(st.x);
	vec2 origin = vec2(mod(tile,count.x),floor(tile/count.x));
	vec2 coord = origin+clamp(st,guard,1.-guard);
	return textureGrad(sheet,coord/count,dx*limit/count,dy*limit/count).rgb;
}

#include "res://worlds/jing/ritual_urn.gdshaderinc"
void fragment() {
	vec3 tint = pow(COLOR.rgb,vec3(2.2));
	float luma = dot(tint,vec3(.21,.72,.07));
	vec3 base = mix(tint,vec3(luma),.16);
	vec3 glow = tint*finish.z;
	float rough = finish.x;
	float metal = finish.y;
	float near = 1.-smoothstep(21.,94.,-VERTEX.z);
	float hand = 1.-smoothstep(8.,24.,-VERTEX.z);
	float h = 0.;
	float shelter = 0.;
	float pool = 0.;
	float rain_skin = 0.;
	vec2 current = vec2(0.);
	vec2 stream_slope = vec2(0.);
	float pixel_m = length(fwidth(place.xz));
	if (!FRONT_FACING) NORMAL = -NORMAL;
	if (!harbour && finish.w==10.) {
		// The same road section is stretched to 17 or 29 m. Recover the
		// true slope of the 28 mm rim in view space after that scaling.
		vec3 plane = cross(dFdx(VERTEX),dFdy(VERTEX));
		NORMAL = normalize(plane)*sign(dot(VIEW,plane));
	}
	vec2 bounds = abs(UV2)-abs(UV);
	float edge = min(bounds.x,bounds.y);
	float rim = 1.-smoothstep(.001,.017,edge);
	if (!harbour && finish.w==10. && UV2.x>2.) {
		// A thin capillary fringe climbs the side of the moving water.
		// The rough bank holds fine sediment and small ochre flakes.
		float edge_m = .099-abs(UV.x);
		float toe = 1.-smoothstep(.001,.029,edge_m);
		vec2 along = vec2(UV.x,place.x+place.z);
		float wash = texture(grit,along*vec2(1.52,.75)).g;
		float grit_band = smoothstep(.21,.37,wash+.138*toe);
		float rim_wet = smoothstep(.12,.27,wash);
		float station = bearings.x+face.y;
		float to_drain = bearings.z>.5 ? avenue_drain(station,bearings.y,sign(face.x),bearings.w) : face.y+span.y;
		vec2 fall = -sign(to_drain)*vec2(-across_road.y,across_road.x);
		vec3 survey = place+vec3(rain_origin.x,0.,rain_origin.y);
		float exposed = rain_exposure(survey,length(VERTEX));
		base = mix(vec3(.023,.032,.026),vec3(.076,.055,.024),grit_band)*(.53+2.34*wash);
		pool = (1.-grit_band*.53*(1.-planet_runoff.x))*exposed;
		rough = mix(.56,.084+.041*grit_band+.069*toe,pool);
		current = runoff_velocity(fall,1.,pool);
		stream_slope = runoff_slope(vec2(-abs(to_drain),UV.x),fall,wash,1.,pixel_m*.64,pool);
		glow+=vec3(.156,.188,.19)*inlet_bubbles(vec2(-abs(to_drain),UV.x),pool,pixel_m*.64);
		h = (.0014*toe+.0009*rim_wet*toe)*near;
		shelter = .36*toe*near;
	} else if (finish.w >= 14.) {
		// Hand-scale profiles use their own metric coordinates. Raised bamboo
		// strips trade places as they pass over and under the vertical stakes.
		if (finish.w==32. && UV2.x>2.5) {
			// Counter block. Wet prints follow the same axes as the fish,
			// including one impression left by the fish now on the plate.
			bool serving = UV2.x>4.;
			vec2 block_at = UV2-vec2(serving ? 5. : 3.,0.);
			vec2 grain_uv = UV.yx*vec2(.54,1.23)+vec2(COLOR.r,seed);
			vec3 cutwood = texture(boards_diff,grain_uv).rgb;
			float score = texture(scoring,grain_uv*1.73).r;
			float runoff = texture(grit,block_at*2.84+seed).g;
			float drop = .0;
			for(int i=0;i<4;i++){
				float n = float(i);
				vec2 plank = block_at+vec2(.076,.246-.162*n);
				float slope = .075;
				if(serving){
					plank = block_at+vec2(.1,.219-.22*n);
					slope = i==0 ? .23 : (i==1 ? -.24 : .04);
					if(i==3) plank=block_at-vec2(.094,.218);
				}
				plank.y += plank.x*slope;
				float radial = length(plank*vec2(4.24,11.28));
				float print_d = radial+.27*score-.69*runoff;
				drop = max(drop,1.-smoothstep(.82,1.16,print_d));
			}
			drop *= hand;
			base = mix(tint,cutwood*vec3(1.69,1.36,.98),.77)*(.79+.38*score);
			base *= (1.-.51*drop)*(.88+.26*runoff);
			rough = mix(.64+.18*score,.118+.089*runoff,drop);
			h = (.0048*cutwood.r-.0018*score+.0012*drop)*hand;
			SPECULAR = .28+.29*drop;
		} else if (finish.w==32.) {
			// Muster yard. Work in object metres so marks are independent of
			// instance scale, arc tessellation and the direction of the end cap.
			vec2 pos = local.xy-vec2(0.,UV2.x>1.5 ? 1.77 : 2.05);
			float radius = length(pos);
			float angle = atan(pos.y,pos.x+.000001);
			vec2 uv = pos+vec2(seed,local.z);
			float stain = texture(grit,uv*.68).g;
			float worn = texture(scoring,uv*1.8).g;
			float hide_grain = texture(flaked_wood,uv*.84).r;
			if(UV2.x<.5){
				// Stretched hide. A darkened, burnished patch centred a little
				// off the painted circle, plus puckering at each tension nail.
				float edge_fold = smoothstep(.82,.985,radius);
				float draw = pow(max(.0,cos(angle*36.)),4.)*edge_fold;
				float strike = 1.-smoothstep(.08,.51,length(pos+vec2(.057,-.088))+.14*stain-.11*hide_grain);
				float ink = 1.-smoothstep(.013,.022,abs(radius-.502+.009*stain));
				float wrap = smoothstep(.968,1.06,radius);
				base *= (.78+.31*stain+.23*hide_grain+.13*worn)*(1.-.45*strike-.26*draw-.34*wrap);
				base = mix(base,vec3(.221,.033,.018),ink*(.9-.46*hide_grain));
				rough = .77-.23*strike+.092*stain;
				h = near*(.0016*worn+.002*stain-.004*draw-.002*strike);
				shelter = .18*edge_fold;
			}else if(UV2.x<1.5){
				vec2 barrel = vec2(angle*1.17,local.z);
				vec2 wood_uv = barrel.yx*vec2(.41,.88)+seed;
				float timber = texture(boards_diff,wood_uv).r;
				float loss = texture(flaked_wood,wood_uv*1.21).r;
				float seam = 1.-smoothstep(.006,.037,abs(fract(angle*3.81972+.5)-.5));
				float band = 1.-smoothstep(.032,.093,abs(abs(local.z)-.547));
				float bare = smoothstep(.64,.91,loss+.26*band+.083*timber);
				base = mix(base,vec3(.35,.167,.073),bare)*(.59+timber*1.25+.23*loss);
				base *= 1.-.42*seam-.2*band;
				rough = .38+.26*bare+.16*loss;
				h = near*(timber*.009-.004*seam+.0011*loss);
			}else{
				// The colour sinks into wound straw, broken by real fibre
				// direction and a seeded cluster of punctures on each target.
				vec2 reeds = vec2(angle*.34,radius)*vec2(1.8724,3.2)+seed;
				float flax = texture(weave_diff,reeds).r;
				float coil = radius*17.+angle*.159155+.063*(stain-.2);
				float ridge = .5+.5*cos(6.283185*coil);
				float fade = 1.-smoothstep(.17,.56,fwidth(radius)*17.);
				float tint_r = radius+.021*(hide_grain-.3)+.021*(flax-.24);
				float red = (1.-smoothstep(.074,.102,abs(mod(tint_r+.17,.34)-.17)))*(1.-smoothstep(.776,.813,radius));
				float wear = smoothstep(.36,.88,.61*hide_grain+.53*stain+.18*(1.-smoothstep(.21,.6,radius)));
				vec2 grid = (pos+seed)*9.2;
				vec2 cell = floor(grid);
				vec2 offset = vec2(hash12(cell),hash12(cell+16.));
				float wound = length(fract(grid)-.24-.52*offset);
				float hits = (1.-smoothstep(.057,.218,wound))*step(radius,.16+offset.y*.43);
				base = mix(vec3(.526,.354,.166),vec3(.286,.036,.013),red*(.98-.64*wear));
				base *= (.51+1.27*flax+.27*stain)*mix(.88,.58+.55*ridge,fade);
				base *= 1.-.93*hits;
				h = near*(.006*flax+.006*ridge*fade-.014*hits);
				rough = .79+.11*wear;
			}
		} else if (finish.w==31.) {
			// The same projection works for a pressed crust and a heap in
			// the open bin. Physical sesame and loose grains still cast shade.
			if (UV2.y>.5) {
				vec3 grain = plate_color(art_harvest,vec2(2.),round(UV2.x),UV,false);
				base = mix(grain,base,.096)*.84;
				h = .0032*dot(grain,vec3(.44,.42,.14))*hand;
				rough = .77;
			} else {
				vec3 pastry = plate_color(art_cakes,vec2(3.),round(UV2.x),UV,false);
				float top = smoothstep(.011,.047,UV2.y);
				base = mix(base*.64,pastry*.84,.39+.61*top);
				float crust = dot(pastry,vec3(.44,.42,.14));
				rough = .73-.25*crust;
				h = .00145*crust*hand;
			}
		} else if (finish.w==30.) {
			// Wrapped parcels and runners share this mesh with the old tea
			// slips. All coordinates belong to the paper or the cloth itself.
			float page_px = max(length(dFdx(UV)),length(dFdy(UV)));
			vec2 paper = UV*(UV2.y>2.5 ? vec2(.57,.41) : vec2(.132,.177));
			float fibre = texture(weave_diff,paper*1.7).g;
			vec2 margin = min(UV,1.-UV);
			float stain = 1.-smoothstep(.002,.057,min(margin.x,margin.y));
			if (UV2.y>2.5) {
				vec2 cut = vec2(.03,.14)+UV*vec2(.94,.72);
				vec3 dye = patina_face(loom_sheet,UV2.x,cut,page_px);
				float gold = smoothstep(.031,.17,dye.g-dye.b)*step(2.5,UV2.x);
				float hem = 1.-smoothstep(.003,.009+page_px,abs(min(margin.x,margin.y)-.021));
				float stitch = hem*(.57+.43*cos(228.*(UV.x+UV.y)))*(1.-smoothstep(.006,.024,page_px));
				base = dye*(.72+.61*fibre-.22*stain)+vec3(.18,.094,.025)*stitch;
				rough = clamp(.61+.22*fibre-.31*gold,.28,.89);
				metal = .22*gold;
				h = hand*(.00054*fibre+.00087*stitch+.00028*gold);
				NORMAL = mapped(VERTEX,NORMAL,paper,texture(weave_nor_gl,paper*1.7).rg*2.-1.,.43*near);
			} else {
				if (UV2.y<.5) {
					base = plate_color(art_labels,vec2(4.,2.),round(UV2.x),UV,false);
				} else {
					if (UV2.y<1.5)
						base = patina_face(wrapper_sheet,UV2.x,.025+UV*.95,page_px);
					float crease = texture(scoring,paper*2.17+UV2.x).r;
					float foot = smoothstep(.87,1.,UV.y);
					base *= 1.-.15*crease-.22*foot;
					shelter = .34*foot;
				}
				// Darker pigment settles amongst raised fibres. Cast this
				// imprint through the same normals as the curved wrapper.
				float pigment = 1.-smoothstep(.026,.26,dot(base,vec3(.28,.57,.15)));
				float pores = texture(weave_rough,paper*2.61).r;
				float chalk = smoothstep(.66,.86,pores)*pigment;
				base *= .74+.39*fibre-.16*stain;
				base = mix(base,vec3(.34,.233,.139),.14*chalk);
				rough = .74+.088*fibre+.069*stain-.112*pigment;
				h = hand*(.00024*fibre-.00036*stain-.000086*pigment);
				NORMAL = mapped(VERTEX,NORMAL,paper,texture(weave_nor_gl,paper*1.7).rg*2.-1.,.17*hand);
			}
		} else if (finish.w==29.) {
			// Cut plank ends, grain, dried drops and a local burnished area
			// where trays are pushed over the counter. All coordinates in metres.
			vec3 axis = abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
			vec2 face_uv = vec2(local.x,axis.y>.55 ? local.z : -local.y);
			// Choose a single strip of timber per physical board. Its long
			// fibres follow the counter instead of crossing the mitres.
			float plank = hash12(vec2(seed,COLOR.r));
			vec2 st = vec2(.117+.112*floor(plank*7.)+UV.y*.25,local.x*.26+plank);
			vec3 timber = texture(boards_diff,st).rgb;
			float ray = texture(flaked_wood,face_uv*vec2(.47,1.83)+seed).r;
			float score = texture(scoring,face_uv*vec2(.72,1.32)+seed).r;
			float joint = 1.-smoothstep(.002,.024,edge);
			float damp = smoothstep(.095,.212,texture(grit,face_uv*1.24+seed).g+.13*ray);
			float touch = smoothstep(.067,.14,timber.g+.13*ray)*smoothstep(.19,.47,abs(local.z));
			vec3 oak = timber*vec3(1.37,1.26,1.17)*(.69+.39*plank);
			float fibres = smoothstep(.015,.113,ray);
			float scar = (1.-texture(flake,face_uv*vec2(.6,1.74)+plank).r)*(.36+.64*joint);
			base = oak*(.62+.62*fibres+.19*score-.19*damp)*(1.-.31*joint);
			base += vec3(.128,.076,.033)*hand*(.12*joint+.56*score+.18*touch+scar);
			rough = clamp(.41+.39*texture(boards_rough,st).r-.15*damp-.19*touch,.33,.89);
			h = hand*(.004*ray-.0015*joint-.0006*score);
			fir_cut(face_uv+vec2(4.71,1.7)*plank,.72*near,base,rough,h);
			NORMAL = mapped(VERTEX,NORMAL,st,texture(boards_nor_gl,st).xy*2.-1.,.74*hand);
		} else if (finish.w==28.) {
			// Dark vermilion over wood: transparent rubbed lacquer, its
			// lighter layers showing at corners and deeper cuts to bare wood.
			vec2 fibre = UV2.x>UV2.y ? UV : UV.yx;
			vec2 st = fibre*vec2(.78,2.26)+vec2(seed,local.y*.29);
			float streak = texture(flaked_wood,st).g;
			float score = texture(scoring,fibre*2.13+seed).r;
			float cut = 1.-texture(flake,st).r;
			float rubbed = 1.-smoothstep(.001,.009,edge+.0024*streak);
			float scar = smoothstep(.47,.84,cut*.48+rubbed*.48+score);
			float shine = smoothstep(.018,.109,streak+.08*score);
			base = tint*(.48+3.8*streak+.27*shine+.31*rubbed);
			base = mix(base,vec3(.21,.09,.023)*(.68+4.1*streak),scar*near);
			rough = .43-.16*shine+.29*scar+.12*score;
			metal = 0.;
			h = (.00082*streak-.00054*scar-.00028*score-.0011*rubbed)*near;
			NORMAL = mapped(VERTEX,NORMAL,st,texture(flake_n,st).xy*2.-1.,.43*near);
		} else if (finish.w==27.) {
			vec2 st = local_chart(local,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz)*.87;
			float stain = texture(grit,st*.5+seed).r;
			float grain = texture(paving_diff,st).g;
			float pore = 1.-texture(spall_arm,st+.31*seed).r;
			float dust = 1.-smoothstep(.17,.57,length(local.xz)+stain*.62);
			base = vec3(.149,.147,.13)*(.32+1.72*grain+.67*stain)*(1.-.59*pore-.32*dust);
			h = .005*(grain-pore)*near;
			rough = .86;
			// Three footprints under the feet of the casting shed copper
			// salts onto the upper step, concentrated at the foot rims.
			float r = length(local.xz);
			float theta = atan(-local.z,local.x+.00001)-.27;
			float feet = abs(mod(theta+PI/3.,TAU/3.)-PI/3.);
			float toe = length(vec2(r*cos(feet)-.581,r*sin(feet)))-.125;
			float patina = 1.-smoothstep(.0,.094,toe+.059*(stain-.14)-.042*pore);
			float band = 1.-smoothstep(.002,.009,abs(abs(r-.753)-.013)+.007*(grain-.2));
			float ring = band*smoothstep(.254,.27,local.y);
			base = mix(base,vec3(.021,.052,.036)*(.41+3.1*stain),.79*patina);
			base *= 1.-.47*ring-.23*(1.-smoothstep(.074,.16,local.y));
			h -= .0029*ring*hand;
			hewn(st,.87,0.,hand,base,rough,h);
			NORMAL = mapped(VERTEX,NORMAL,st,texture(paving_nor_gl,st).rg*2.-1.,near*.75);
		} else if (finish.w==25. || finish.w==26.) {
			vec2 st=urn_bronze(local,UV2.y,UV,seed,near,hand,base,rough,metal,h,shelter);
			vec2 hammer=texture(pits_n,st*1.37).xy*2.-1.;
			NORMAL=mapped(VERTEX,NORMAL,st,hammer,.43*near);
		} else if (finish.w == 24.) {
			vec2 uv = place.xz*.5;
			base = texture(leaf_litter,uv).rgb*vec3(.8,.83,.74);
			base *= .49+.51*smoothstep(.14,.82,length(local.xz));
			h = (.028*base.r+.006*texture(grit,uv*2.).r)*near;
			rough = .88;
		} else if (finish.w == 14.) {
			// Split bamboo on steamers, heavy willow around fish hampers
			// and sackcloth on grain bins. Keep the wire hoops in geometry.
			float page = UV2.x>6.5 && UV2.x<8.5 ? round(UV2.x) : 6.;
			vec2 warp = UV*(page==7. ? 4.23 : (page==8. ? 7.9 : 5.36));
			float px = max(length(dFdx(warp)),length(dFdy(warp)));
			vec3 woven = patina_repeat(loom_sheet,page,warp,px);
			float strand = dot(woven,vec3(.33,.55,.12));
			float strand_lift = clamp(2.39*strand,.0,1.);
			base = mix(base,woven,.76)*(.66+.54*strand_lift);
			rough = .86-.21*strand_lift;
			h = .0028*strand_lift*near;
			shelter = .31*(1.-strand_lift)*hand;
			if (harbour) {
				vec3 mat = texture(art_rush,UV*vec2(.88,1.28)).rgb;
				float threads = clamp(sqrt(dot(mat,vec3(.39,.46,.15)))*3.23,.29,1.56);
				base *= .82+.24*threads;
				h += .00066*threads*near;
			}
		} else if (finish.w == 15. || finish.w == 16. || finish.w == 22. || finish.w == 23.) {
			vec2 fabric = finish.w==22. ? UV*vec2(1.,.54) : UV;
			if (finish.w==16. || finish.w==15.) fabric *= vec2(.35,.134);
			float glaze = texture(paving_diff,fabric*4.7).g;
			float phase = finish.w==23. ? 0. : UV2.x+seed;
			float wash = vnoise3(local*43.)-.5;
			if (finish.w!=23.) {
				bool saucer = finish.w==15.;
				float design = mod(round(UV2.x)+edition,4.);
				vec2 st = vec2(UV.x,1.-UV2.y);
				float band = 1.-smoothstep(.483,.50,abs(st.y-.5));
				band *= smoothstep(.0,.051,min(fract(st.x),1.-fract(st.x)));
				if (saucer) {
					float bloom = design<.5 ? .226 : (design<1.5 ? .18 : (design<2.5 ? .327 : .627));
					st = vec2(bloom+(UV.x-.5)*.24,UV.y);
					band = UV2.y;
				}
				vec3 pigment = plate_color(art_porcelain,vec2(1.,4.),design,st,!saucer);
				vec3 slip = mix(base,vec3(.68,.72,.74),.124);
				base = mix(base,pigment*slip*vec3(1.18,1.18,1.23),band*near);
			}
			vec3 cells = voronoi2(fabric*61.+wash*.44+phase);
			float crazing = (1.-smoothstep(.0,.045,cells.y-cells.x))*(1.-smoothstep(1.,4.,-VERTEX.z));
			float rib = sin(fabric.y*361.+.19*wash+phase);
			float grit_pin = texture(spall_arm,fabric*2.61+phase).r;
			float scratch = texture(scoring,fabric*2.35+phase).r;
			float stain = smoothstep(.42,.95,.47+wash+.54*(1.-grit_pin));
			base *= (.86+.45*glaze+.093*wash+.021*rib);
			base *= 1.-.27*crazing-.12*stain-.29*(1.-grit_pin);
			base *= mix(vec3(1.),vec3(1.11,.91,.76),.72*stain*crazing);
			rough = .116+.16*glaze+.16*crazing+.18*scratch+.073*stain;
			h = (.000077*rib+.00016*glaze-.000054*crazing-.000087*scratch)*near;
		} else if (finish.w == 17.) {
			float flour = texture(paving_diff,UV*13.8).g;
			float crumbs = texture(grit,local.xz*4.9+local.yy*3.2).r;
			base *= .59+1.13*flour+.97*crumbs;
			h = (flour*.0018+crumbs*.0027)*near;
			rough = .71+.13*flour;
		} else if (finish.w == 18.) {
			vec2 skin_uv = vec2((UV.x+.335)*1.466,UV2.y);
			vec3 skin = plate_color(art_scales,vec2(1.,3.),round(UV2.x),skin_uv,false);
			float trunk = smoothstep(-.35,-.276,UV.x)*(1.-smoothstep(.244,.358,UV.x));
			float gill = abs(UV.x+.318+pow(abs(UV.y-.169)*2.,2.));
			base = mix(base*.86,skin*.86,trunk*.94);
			base *= 1.-.46*(1.-smoothstep(.002,.014,gill));
			float angle = 1.-abs(dot(VIEW,NORMAL));
			base += vec3(.056,.097,.131)*trunk*angle*angle;
			float scute = dot(skin,vec3(.17,.69,.14));
			h = .0014*trunk*scute*near;
			float film = texture(grit,skin_uv*vec2(1.45,.63)+seed).g;
			rough = .283-.104*trunk*scute-.103*film;
			SPECULAR = .52;
			CLEARCOAT = .41*near;
			CLEARCOAT_ROUGHNESS = .26;
		} else if (finish.w == 19.) {
			float lay = (UV.x*.81+UV.y)*235.;
			float visible = 1.-smoothstep(.75,3.5,fwidth(lay));
			float cord = (.5+.5*cos(lay))*visible;
			vec2 fibre = vec2(UV.x-UV.y,lay*.015);
			float flax = texture(weave_diff,fibre*2.47).g;
			float waterline = texture(grit,local.xy*1.1+seed).r;
			float thread = sin(5.*lay+flax*3.)*(1.-smoothstep(.09,.61,fwidth(lay)));
			float dyed = smoothstep(.036,.29,waterline+.14*flax);
			base *= (.62+.39*cord+.088*thread)*mix(1.,.52+.19*dyed+.83*flax,near);
			h = (.0027*cord+.00058*thread+.0018*flax)*near;
			rough = .65+.19*dyed;
		} else if (finish.w == 20.) {
			vessel_surface(UV,UV2,seed,VERTEX,VIEW,NORMAL,base,rough);
			SPECULAR=.36;
		} else {
			vec2 curl = UV+vec2(.17*UV.y,0.);
			float fold = abs(UV.x+.025*sin(UV.y*7.));
			float spine = 1.-smoothstep(.013,.059,fold);
			float specks = texture(grit,curl*.34+seed).r;
			float vein = abs(fract((UV.y-.52*fold)*7.2)-.5);
			float ribs = (1.-smoothstep(.0,.074,vein))*(1.-smoothstep(.21,.52,fold));
			base *= .42+.63*specks+.19*spine+.14*ribs;
			h = hand*(.0013*spine+.00045*ribs+.0023*specks);
			shelter = .23*(1.-abs(UV.x))*hand;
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
		float rill = 0.;
		vec2 bump = texture(paving_nor_gl,uv).xy*2.-1.;
		float abrasion = texture(paving_rough,uv).r;
		if (finish.w==11. && UV2.x>8. && UV2.x<10.) {
			// Metric UVs of an actual rim stone. Its tread and riser meet at
			// a hewn crown. Do not run the plaza's mortar grid across it.
			vec2 half_block = UV2-vec2(8.,0.);
			float end = max(0.,half_block.x-abs(UV.x));
			float footpath = exp(-.066*pow(min(abs(face.x),abs(face.y)),2.));
			float top = smoothstep(.17,.84,axis.y);
			float crown = top*(1.-smoothstep(.0,.21,UV.y+half_block.y));
			float polish = footpath*(.32*top+.68*crown);
			vec2 slab_uv = uv*vec2(1.,.79)+half_block.x*3.;
			float grit_age = texture(spall_arm,slab_uv).r;
			float wash = texture(earth,p*.5).g;
			float silt = smoothstep(.17,.53,moisture+wash*.58+.14*(1.-top));
			float damp = (1.-smoothstep(.0,.092,end))*.72+silt*.47;
			float fine = texture(scoring,slab_uv*1.5).r;
			float deposit = (1.-smoothstep(.018,.16,end))*(.39+.44*silt);
			base = vec3(.173,.176,.155)*(.45+1.47*grain+.59*aggregate.g);
			base *= (.42+1.58*luma)*(.83+.17*grit_age)*(.64+.36*max(top,.44));
			base *= 1.-.43*damp+.065*polish+.071*crown;
			float tide = smoothstep(.12,.38,wash*.55+moisture*.7+.33*(1.-grit_age));
			float leach = texture(spall,slab_uv*.53).r;
			base *= mix(vec3(1.),vec3(.54,.61,.45),tide*(1.-polish)*.65);
			base *= .67+.32*leach+.13*grit_age;
			base = mix(base,vec3(.034,.041,.021),deposit*(.33+.42*wash));
			bump *= 1.-.72*polish;
			rough = clamp(.55+.28*abrasion-.21*damp-.27*polish+.11*fine,.27,.91);
			h = (.006*grain-.0024*fine+.004*grit_age-.003*damp+.008*leach)*near;
			vec2 work = UV+vec2(half_block.x,half_block.y)*5.33;
			float tooling = max(crown,1.-smoothstep(.014,.091,end));
			float bed_id = 6.+floor(hash12(half_block*19.37)*3.);
			quarry_cut(bed_id,work*.92,length(fwidth(UV))*.92,near*.79,base,rough,h);
			hewn(work,tooling,polish,hand,base,rough,h);
			// Each successive course retreats 50 cm on all four sides.
			// Only the rear toe of the tread traps leaf mould. Leave the
			// exposed granite noses and the top landing clear.
			vec2 margin_m = bearings.xy-abs(face);
			float back = abs(.5-min(margin_m.x,margin_m.y));
			float seat = mix(abs(local.y),back,top);
			float contact = mix(1.,bearings.z,top)*near;
			float bed = smoothstep(.13,.51,.25*fine+.29*wash+.83*(1.-grit_age)+.31*moisture);
			float wick = contact*(1.-smoothstep(.006,.085+.076*bed,seat+.019*(leach-.72)));
			float damp_ring = wick*smoothstep(.19,.71,bed+.28*damp+.18*(1.-polish));
			vec3 clay = mix(vec3(.154,.111,.066),vec3(.041,.053,.026),bed)*(.58+wash*2.34);
			base = mix(base,clay,damp_ring*.86);
			rough = mix(rough,.85-.46*damp_ring,wick);
			h += hand*wick*(.009*bed-.0048);
			shelter = contact*(1.-smoothstep(.002,.073,seat))*.56;
		} else if (finish.w == 13.) {
			// Compressed earth in the cart lanes. Grass survives on the verges.
			vec3 soil = texture(earth,p*.25).rgb;
			float track = abs(abs(face.x+.058*grain)-.86);
			float rut = 1.-smoothstep(.035,.18,track+.1*aggregate.r);
			float grass = smoothstep(1.9,3.5,abs(face.x)+aggregate.g);
			base = mix(vec3(.204,.143,.081)*(.51+1.94*grain),soil*(.81+1.32*moisture),.36+.59*grass);
			base *= .9+.41*aggregate.g-rut*.34;
			rough = .89-.22*rut;
			h = (.005*grain-.017*rut)*near;
			float bed = .364+.86*(moisture-.148)+.74*(aggregate.g-.152)+.252*rut;
			pool = paving_water(bed,pixel_m*.64)*(1.-.86*grass);
			rill = rut;
		} else if (finish.w == 11. && span.x<14. && UV2.x<8. && !riser) {
			// Irregular paving is confined to alleys, keeping the cut stone
			// of the altar steps and the main processional roads legible.
			vec2 stone_uv = p*.25;
			vec3 scan = texture(path_diff,stone_uv).rgb;
			vec3 arm = texture(path_arm,stone_uv).rgb;
			float damp = smoothstep(.145,.34,moisture+.07*grain-.025*arm.r);
			damp*=.18+.82*pore_wetness(damp);
			base = mix(scan,vec3(dot(scan,vec3(.21,.72,.07))),.63);
			base *= vec3(.85,.91,.94)*(.65+.41*arm.r)*(1.-.29*damp);
			base *= .77+.23*smoothstep(0.,.95,margin);
			rough = clamp(arm.g-.18*damp,.36,.89);
			bump = mix(bump,texture(path_nor_gl,stone_uv).xy*2.-1.,.91);
			uv = stone_uv;
			float bed = .367+.97*(moisture-.148)+.64*(aggregate.g-.152)+.91*(1.-arm.r);
			pool = paving_water(bed,pixel_m*.64);
			rill = smoothstep(.055,.24,1.-arm.r);
		} else {
			// Vary the length, joint width and stone tone along staggered courses.
			// Non-periodic hash inputs are reduced modulo the rebase period.
			vec2 metres_px = fwidth(p);
			float width = max(.0008,length(metres_px)*.51);
			vec2 courses = vec2(.875,1.6875);
			vec2 cells_px = metres_px*courses;
			float resolved = 1.-smoothstep(.2,.86,max(cells_px.x,cells_px.y));
			vec2 cell = p*courses;
			cell.y += .104*sin(p.y*(TAU*183./512.));
			float row = mod(floor(cell.y),864.);
			float slide = hash11(row);
			cell.x += .5*mod(row,2.)+.37*slide+.153*sin(p.x*(TAU*107./512.)+slide*19.);
			vec2 id = vec2(mod(floor(cell.x),448.),row);
			// Keep the physical quarry cut fixed while its colour and wet
			// response converge to the course average at subpixel scale.
			float slab_key = hash12(id);
			float slab = mix(.5,slab_key,resolved);
			vec2 joint = (.5-abs(fract(cell)-.5))*vec2(1.143,.593);
			float seam = min(joint.x,joint.y)+.021*(grain-.25)+.009*(aggregate.r-.18);
			float gap = .0035+.008*slab;
			float intact = mix(.945,smoothstep(gap-width,gap+.007+width,seam),resolved);
			float grit_line = mix(.83,smoothstep(.003,.067+width,seam),resolved);
			float valid = 1.-smoothstep(.035,.29,width);
			float chalk = grain+aggregate.g*.36;
			vec3 rock = mix(vec3(.072,.083,.092),vec3(.19,.178,.15),.12+slab*.72);
			rock *= (.36+1.71*chalk)*(.78+texture(grit,p*.0625).g*1.26);
			float bevel = smoothstep(.002,.036+width,seam);
			float wet = smoothstep(.17,.46,moisture+.09*aggregate.g)*(.52+.48*(1.-grit_line));
			vec3 moss = mix(vec3(.038,.031,.022),vec3(.037,.056,.022),wet);
			float path = abs(face.x+.061*sin(face.y*.43)+.19*chalk);
			float wear = 1.-smoothstep(.037,.166,abs(path-.87));
			float track = wear*float(finish.w == 10.);
			base = mix(rock,mix(moss,rock*(.89+.11*grit_line),intact),valid);
			base *= (1.-.29*wet)*(.81+.19*smoothstep(0.,.44,margin))*(1.+.11*track);
			if (!harbour && finish.w==10. && bearings.z>.5 && span.x>14. && !riser) {
				// Same 15 m plots and three transfer landings as _avenue().
				// Loading carts swing out of the through lane. Tea wash and
				// spilled dust run downhill to the corresponding side drain.
				float station=bearings.x+face.y;
				float plot=floor((station-37.5)/15.);
				float z=station-45.-plot*15.;
				float x=abs(face.x);
				float trade=mod(plot+bearings.y+sign(face.x)+2.,7.);
				bool transfer=plot==6. || plot==15. || plot==22.;
				bool recess=plot==0. || plot==13. || plot==25.;
				float run=1.-smoothstep(5.1,7.48,abs(z));
				float detail_mix=run*smoothstep(1.7,4.4,x)*(.84+.16*valid);
				float grade=clamp((x-5.76)*.186,.0,1.);
				float noise=.31*(chalk-.32)+.16*(slab-.5);
				float footway=exp(-abs(z+.74*grade+noise)*.52);
				float flow=0.;
				if (transfer) {
					float lane=z-4.+1.9*pow(clamp((10.7-x)*.146,0.,1.),2.);
					float wheel=1.-smoothstep(.044,.238+width,abs(abs(lane+.26*noise)-.717));
					float mark=detail_mix*wheel*(1.-smoothstep(10.,12.9,x));
					track=max(track,mark);
					base*=1.-.36*mark;
					footway=.28+.36*exp(-abs(lane)*.68);
					flow=.36*smoothstep(8.2,10.6,x);
				} else if (!recess && (trade==1. || trade==5.)) {
					footway=.57*exp(-abs(z-2.28*grade+noise)*.57)+.74*exp(-abs(z+1.42+noise)*.73);
					float trail=abs(z-1.95*grade+noise+.21*sin(2.3*x));
					flow=(1.-smoothstep(.076,.74+.24*grain,trail))*smoothstep(5.42,5.94,x)*(1.-smoothstep(10.1,11.38,x));
				} else if (recess) {
					footway*=1.5;
				}
				float polish=detail_mix*footway;
				track=max(track,polish*.79);
				wet=max(wet,flow*detail_mix);
				base*=1.+.24*polish-.23*flow*detail_mix;
				bump*=1.-.39*polish;
			}
			if (finish.w==12. && abs(span.x-75.5)<.08 && abs(span.y-36.)<.08) {
				// The audience court's first riser measures 64 x 44 m.
				vec2 q = abs(face-vec2(0.,-12.))-vec2(32.,22.);
				float d = length(max(q,vec2(0.)));
				float collar = near*(1.-smoothstep(.013,.125+.086*wet,d+.031*(chalk-.37)));
				base = mix(base,moss,collar*(.37+.38*wet));
				shelter = near*(1.-smoothstep(.004,.103,d))*.56;
				wet = max(wet,.79*collar);
			}
			if (finish.w == 10.) {
				float x = abs(face.x);
				float trim = 1.-smoothstep(.19,.24+width,abs(x-4.45));
				float dirt = smoothstep(6.,14.,x+.93*(aggregate.g+wet));
				base *= (1.-trim*.23)*(1.-.21*dirt);
				base = mix(base,moss,dirt*(1.-grit_line)*.51);
			}
			rough = clamp(.44+.43*abrasion+.17*(1.-intact)-.23*wet-.105*track,.32,.96);
			h = ((bevel-1.)*.0085+.0053*(slab-.5)*intact+.0028*chalk)*valid;
			vec2 slab_uv = fract(cell)*vec2(1.143,.593)+vec2(slide,slab_key)*4.17;
			float bank_d = abs(abs(face.x)-5.76)-1.36;
			float waterway = float(finish.w==10. && bank_d<0.);
			float bed_id = (finish.w==12. ? 6. : 3.*waterway)+floor(slab_key*3.);
			float strength = finish.w==10. ? smoothstep(0.,.41,abs(bank_d)) : 1.;
			quarry_cut(bed_id,slab_uv,width*2.3,.69*strength*near*valid*intact,base,rough,h);
			if (hand>0.) {
				// Use the slab's own coordinates: neighbouring stones come
				// from different beds and carry distinct dressed margins.
				vec2 tool_uv = slab_key<.26 ? slab_uv.yx : slab_uv;
				hewn(tool_uv,1.-smoothstep(.015,.079,seam),track,
					hand*valid*intact,base,rough,h);
			}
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
				// Water and grime collect in the two long side channels.
				float runoff = float(finish.w == 10.)*(1.-smoothstep(.1,1.36,abs(abs(face.x)-5.76)));
				float stain_band = texture(grit,p*.0625+vec2(.154,.8)).g;
				depression += .072*runoff+.17*(stain_band-.13)+.013*wet;
				// The scan's median linear green is .147. Retain its small
				// height differences while the water climbs out of the seams.
				float bed_score = .105+2.01*depression-.046*grain;
				pool = paving_water(bed_score,width);
				rill = max(runoff,.67*track);
				float damp = smoothstep(.171,.287,depression+.045*planet_weather.y);
				damp*=.14+.86*pore_wetness(smoothstep(.35,.73,bed_score));
				base *= 1.-.34*damp-.08*track;
				rough = max(.27,rough-.125*damp);
				h -= .0034*track+.0021*damp;
				if (finish.w == 10.) {
					float u = abs(abs(face.x)-5.76);
					float channel = 1.-smoothstep(.109,.134+width,u);
					float rimstone = 1.-smoothstep(.242,.265+width,u);
					float silt = texture(earth,p*.5).g;
					float silt_map = texture(grit,p*vec2(.75,.5)).g;
					float bed = smoothstep(.13,.25,silt_map+.24*moisture);
					float film = (1.-smoothstep(.084,.102+width,u))*paving_water(bed_score+.219-.085*bed,width);
					pool = max(pool,film);
					// Keep the coping sunlit. The recess is below the curb,
					// so water and sediment follow the two inside arrises.
					float toe = 1.-smoothstep(.003,.036+width,abs(u-.096));
					float bead = 1.-smoothstep(.003,.009+width,abs(u-.144));
					float trace = (1.-smoothstep(.012,.114,abs(u-.139)))*hand;
					float block = fract((place.x+place.z)*.9375+.012*bed);
					float cut = (1.-smoothstep(.003,.018+width,min(block,1.-block)))*trace;
					base *= 1.-.11*rimstone-.23*channel+.12*bead*hand;
					base = mix(base,vec3(.022,.029,.013)*(.46+2.1*silt+1.58*bed),channel*.53);
					base = mix(base,vec3(.091,.067,.033)*(.4+3.22*silt),trace*bed*.62);
					base *= 1.-.29*cut;
					shelter = max(shelter,max(toe*.42*near,.39*cut));
					h *= 1.-.95*channel;
					h += (.0046*channel*bed-.0029*toe+.0019*bead)*hand-.0051*cut;
					rough = mix(rough,.36+.28*abrasion,channel);
				}
			}
		}
		vec3 survey=place+vec3(rain_origin.x,0.,rain_origin.y);
		float exposed=rain_exposure(survey,length(VERTEX));
		pool*=exposed*smoothstep(.68,.95,axis.y);
		float film_left=pore_wetness(smoothstep(.17,.48,moisture+.79*aggregate.g+.13*rill));
		rain_skin=film_left*exposed*smoothstep(.68,.95,axis.y);
		float soaked = film_left*(1.-pool)*(.25+.75*axis.y)*mix(.37,1.,exposed);
		base *= 1.-.21*soaked-.346*pool;
		rough = mix(rough*(1.-.38*soaked),.074+.042*abrasion,pool);
		bump *= (1.-.34*soaked)*(1.-.97*pool);
		if (pool>.001 && pixel_m<.14) {
			// Crossfall points away from the crown, then reverses on the
			// shop side. Never pan a texture across both sides of a gutter.
			float target = finish.w==10. ? 5.76 : (finish.w==13. ? .86 : span.x);
			float dx = abs(face.x)-target;
			vec2 fall = -sign(dx)*sign(face.x)*across_road;
			float along = (finish.w==10. ? bearings.x : .0)+face.y;
			vec2 course = vec2(-abs(dx),along);
			stream_slope = runoff_slope(course,fall,moisture+aggregate.g,rill,pixel_m*.64,pool);
			current = runoff_velocity(fall,rill,pool);
		}
		// Thin snow is slow to settle on the more travelled lane.
		float verge = smoothstep(1.4,5.5,abs(face.x));
		float dust = smoothstep(.12,.74,planet_wind.z)*smoothstep(.61,.92,axis.y);
		dust *= smoothstep(.18,.43,moisture+.53*grain+.079*verge)*(1.-pool)*exposed;
		base = mix(base,vec3(.53,.59,.63)*(.58+.82*grain),dust*.79);
		rough = mix(rough,.88,dust);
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
		if (harbour) {
			float wash = texture(grit,place.xz*.25+vec2(.17,.4)).g;
			float splash = smoothstep(.14,.27,wash+.29*soak);
			damp = min(1.,damp+splash*.51);
			base *= (1.-.29*splash)*(.83+.16*strip);
			float algae = 1.-smoothstep(.05,.48,place.y+.43*(wash-.12));
			base = mix(base,vec3(.014,.031,.013),algae*.64);
		}
		base = mix(base,vec3(.019,.027,.018),.32*tide);
		rough = clamp(.4+.47*sheen-.28*damp,.26,.95);
		h = (-.003*(1.-wear)+.003*scanned.g)*near;
		fir_cut(grain.yx+vec2(5.61*strip,1.77*seed),(.67-.21*damp)*near,base,rough,h);
		// Abrasion follows the individual piece of wood and its grain.
		// Exposed edges bleach, protected pores trap silt, and raised
		// fibres become smooth where hands or feet have worn them down.
		vec2 fibre = grain.yx*vec2(.54,1.38)+vec2(strip,seed);
		float scuff = texture(scoring,grain.yx*.82+strip).r;
		float peeled = 1.-texture(flake,fibre).r;
		float weather = texture(flaked_wood,fibre).r;
		float water = smoothstep(.13,.29,texture(grit,place.xz*.125+vec2(.59,.21)).r);
		float split = (1.-smoothstep(.002,.044,edge))*(.28+.72*peeled);
		float polished = smoothstep(.22,.75,.37*water+.33*rim+.29*strip+.24*scuff);
		float bleach = near*clamp(.51*split+.43*scuff+.44*peeled*water,0.,.86);
		base = mix(base,vec3(.204,.153,.097)*(.61+1.92*weather),bleach);
		base *= 1.-.21*water+.17*polished;
		rough = clamp(rough+(.15*split-.18*polished+.12*scuff)*near,.22,.96);
		if (harbour && abs(bearings.w)>1.1 && hand>0.) {
			// Socket centres come from the landing batch. A thin rusty
			// halo follows the shoe. The outer wet mark follows the grain.
			float along = min(abs(local.z-bearings.y),abs(local.z-bearings.z));
			float post = length(vec2(abs(local.x)-bearings.x,along))-.222;
			float winch = length(local.xz-vec2(bearings.w,1.5))-.263;
			float d = min(post,winch);
			float halo = hand*(1.-smoothstep(.023,.181,d+.071*(water-.46)+.064*split));
			shelter = hand*(1.-smoothstep(-.015,.057,d))*.52;
			base = mix(base,vec3(.055,.024,.008)*(.22+weather+scuff),halo*(.36+.29*split));
			rough = mix(rough,.25+.14*scuff,halo);
		}
		h -= (.00071*peeled+.00086*scuff+.0018*split)*near;
		if (hand>0.) {
			// Run-out and seasoning checks follow a board's fibres and its
			// cut ends. Recesses hold a darker, rougher film of water.
			vec2 cut_uv = grain.yx*vec2(.33,1.91)+vec2(seed,strip);
			float band = texture(flaked_wood,cut_uv).g;
			float knots = texture(grit,cut_uv*vec2(.63,.42)).g;
			float growth = smoothstep(.013,.104,band);
			float pores = 1.-smoothstep(.036,.061,scanned.g);
			float run = texture(fir_face,vec2(.5)+.487*sin(cut_uv*vec2(.91,1.56)+strip*4.3)).g;
			float checking = (1.-smoothstep(.012,.039,run))*(1.-smoothstep(.004,.026,fwidth(grain.x)));
			float end = horizontal ? bounds.x : bounds.y;
			float wick = 1.-smoothstep(.011,.22,end+.11*knots);
			float split_at_end = checking*smoothstep(.11,.45,knots+wick*.41);
			float lift = .78+.48*growth+.31*strip-.12*pores;
			base *= mix(1.,lift*(1.-.52*split_at_end-.18*wick-.22*damp*pores),hand);
			rough = clamp(rough+(.13*pores+.17*split_at_end-.11*growth)*hand,.21,.96);
			h += (.00053*growth-.00063*pores-.0019*split_at_end)*hand;
		}
		bump = bump*(1.-.52*polished)+(texture(flake_n,fibre).yx*2.-1.)*.54;
		NORMAL = mapped(VERTEX,NORMAL,sample_uv,bump,.83*near);
	} else if (finish.w == 8.) {
		// The woodgrain and flecks are part of the sign painting; the
		// lighting gets a separate brushed-lacquer and gold-leaf response.
		float style = mod(edition,4.);
		vec3 paint = plate_color(art_tea,vec2(4.,1.),style,UV2,false);
		vec2 fibre = UV*vec2(1.23,.43)+seed;
		float patina = texture(flaked_wood,fibre).r;
		float gilt = (style==0. || style==3.) ? smoothstep(.19,.6,paint.r-paint.b) : 0.;
		vec2 margin = min(UV2,1.-UV2);
		float worn = 1.-smoothstep(.0,.044,min(margin.x,margin.y));
		float stroke = style==2. ? 1.-smoothstep(.024,.14,paint.r) : smoothstep(.09,.33,paint.g);
		float age = texture(scoring,fibre*1.33).r;
		float lift = smoothstep(.17,.66,age+.15*worn+.05*stroke);
		float split = (1.-smoothstep(.033,.127,patina))*lift;
		gilt *= 1.-.67*split;
		vec3 exposed = vec3(.183,.085,.037)*(.69+1.51*patina);
		base = mix(paint*(.88+.52*patina-.25*worn),exposed,.45*split);
		rough = clamp(.51+.22*patina+.13*worn-.23*gilt+.15*split,.28,.86);
		metal = .54*gilt;
		h = (.0011*patina-.0012*worn-.0006*split-.00078*stroke+.00029*gilt)*hand;
		shelter = .23*worn;
		NORMAL = mapped(VERTEX,NORMAL,fibre,texture(flake_n,fibre).rg*2.-1.,.35*near);
	} else if (finish.w == 3. || (!harbour && finish.w == 5.) || finish.w == 6. || finish.w == 7. || finish.w == 9.) {
		vec2 uv = (finish.w == 5. ? local.xy : UV)*1.48;
		vec3 linen = texture(weave_diff,uv).rgb;
		vec2 fold = texture(weave_nor_gl,uv).xy*2.-1.;
		float fold_rough = texture(weave_rough,uv).r;
		float patina = texture(grit,local.xy*.31+seed).r;
		float ripple = sin(local.x*10.+seed*5.)*.051;
		base *= (.44+.62*linen.g+ripple+.53*patina)*(.83+.17*smoothstep(.01,.17,edge));
		rough = .63+.31*fold_rough;
		NORMAL = mapped(VERTEX,NORMAL,uv,fold,.35*near);
		if (!harbour && finish.w==3. && UV2.x>=12. && UV2.x<=19.) {
			float bolt=floor((UV2.x-12.)*.5+.05);
			vec2 st=UV2-vec2(12.+bolt*2.,0.);
			vec3 print_color=plate_color(art_silk,vec2(4.,1.),mod(bolt+edition,4.),st,false);
			vec2 margin=min(st,1.-st);
			float hem=1.-smoothstep(.006,.021,min(margin.x,margin.y));
			base=print_color*(.65+.43*linen.g+.19*patina-.28*hem);
			h=(.0014*linen.g+.0018*hem)*hand;
		} else if (finish.w==7. || finish.w==9.) {
			// The broad canopy and narrow drop use different paintings. UV2
			// keeps one image continuous over folds and separate sewn panels.
			float bolt = floor(UV2.x*.5+.15);
			vec2 st = vec2(UV2.x-bolt*2.,UV2.y);
			bool awning = finish.w==9.;
			float style = mod(bolt+((harbour && awning) ? 0. : edition),4.);
			vec3 dye = awning ? plate_color(art_canopy,vec2(2.),style,st,false)
					: plate_color(art_valance,vec2(1.,4.),style,st,false);
			float seam = 1.-smoothstep(.006,.023,min(st.y,1.-st.y));
			float crease = harbour ? COLOR.r : 1.;
			base = dye*(.80+.36*linen.g+ripple+.19*patina-.14*seam)*crease;
			h = (.0012*linen.r+.0009*seam)*hand;
		} else if (finish.w == 6.) {
			float shade = 1.;
			vec2 lantern = vec2(.5);
			float phase = seed;
			if (UV2.x<5.01 && UV2.y<1.01) {
				shade = smoothstep(.0,.27,min(UV2.y,1.-UV2.y));
				float skin = floor(UV2.x*.5+.15);
				float style = mod(skin+(harbour ? 0. : edition),3.);
				vec2 st = vec2(UV2.x-skin*2.,UV2.y);
				lantern = vec2(st.x,1.-st.y);
				phase = fract(seed+style*.303);
				base = plate_color(art_lamps,vec2(1.,3.),style,st,false)*(.83+.31*linen.g+.13*patina);
				base *= (.67+.33*shade)*(.83+.19*seed);
			}
			vec4 frame = jing_paper(lantern,phase,16.,8.);
			float rib = 1.-(.31*frame.x+.19*frame.y+.13*frame.z-.35*frame.w)*near;
			float fibre = .67+.47*linen.r+.12*patina;
			glow = jing_shade(lantern,base*fibre,dot(NORMAL,VIEW),lamplight,phase,frame);
			h = (.00141*frame.x+.0013*frame.y+.00046*frame.w)*hand;
			SPECULAR = .145;
			base *= rib*vec3(.82,.65,.52);
		} else if (!harbour && finish.w==5.) {
			// Topstitched woven borders. Individual hanging loops pull the
			// satin into small pleats that relax lower down the cloth.
			float knot = local.x*3.2+.056*sin(local.y*3.7+seed);
			float near_bar = smoothstep(4.89,6.2,local.y);
			float taut = sin(TAU*knot)+.36*sin(TAU*(knot*1.97+.16));
			float fold_h = taut*(.37+.63*near_bar);
			float dye = texture(grit,uv*.46+seed).r;
			float fade = smoothstep(.14,.32,dye+.24*patina);
			bool flag = UV2.x>=9.99 && UV2.x<=11.01;
			vec2 silk_uv = flag ? UV2-vec2(10.,0.) : vec2(.034,.86+.12*sin(2.*local.y));
			vec3 silk = plate_color(art_silk,vec2(4.,1.),mod(edition,4.),silk_uv,false);
			base = silk*(.78+.16*fold_h+.36*dye+.12*fade+.28*linen.r);
			base = mix(base,vec3(dot(base,vec3(.21,.72,.07))),.16*fade);
			float hem = abs(abs(local.x-1.01)-.709);
			float binding = 1.-smoothstep(.003,.008,abs(hem-.033));
			float stitch = .42+.58*smoothstep(.26,.41,fract(local.y*30.));
			float seam = binding*stitch*(1.-smoothstep(.22,.61,fwidth(local.y)*30.));
			base = mix(base,vec3(.64,.43,.21),.31*seam);
			h = (.018*fold_h+.0013*seam)*hand;
			rough = clamp(rough-.11*seam+.16*fade,.47,.94);
		}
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
		if (finish.w == 2.) {
			rough = .55+.32*texture(paving_rough,uv).r;
			hewn(UV+seed,1.-smoothstep(.007,.069,edge),0.,hand,base,rough,h);
			base *= 1.-.27*rim*hand;
		} else if (finish.w==0. && metal>.32 && hand>0.) {
			vec2 stock = UV*1.33+vec2(seed,local.y*.26);
			float oxide = texture(pits,stock).r;
			float touch = rim*(.21+oxide);
			float green = smoothstep(.44,.87,oxide+.44*texture(grit,stock*.63).r-.29*touch);
			float pit = texture(spall_arm,stock*1.96).g;
			float scuffed = texture(scoring,stock*1.61).r;
			vec3 tarnish = mix(vec3(.022,.014,.008),vec3(.033,.068,.049),green);
			base = mix(base*mix(1.,.68+.31*touch,hand),tarnish,hand*green*.78);
			base *= mix(1.,.31+1.14*pit,hand);
			base += vec3(.21,.137,.082)*(.84*scuffed+.12*touch)*hand;
			rough = clamp(rough+(.28*green-.13*touch)*hand,.23,.91);
			bump += hand*(texture(pits_n,stock).xy*2.-1.);
			h = hand*(.00076*oxide-.00064*green-.0018*rim);
		}
		NORMAL = mapped(VERTEX,NORMAL,uv,bump,.43*near);
	}
	NORMAL = bump_dd(VERTEX,NORMAL,h,1.-.964*pool);
	if (pool>.001) NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(stream_slope.x,0.,stream_slope.y));
	if (!harbour && max(pool,rain_skin)>.01 && planet_weather.x>.005) {
		// The dark cup precedes the glancing reflection on its lip.
		// Stones outside the gutter show a shorter, shallower splash.
		float footprint=.64*pixel_m;
		vec4 strike=struck_surface(place.xz+rain_origin,TIME,footprint,pool,current,(mat3(INV_VIEW_MATRIX)*VIEW).xz);
		strike*=max(pool,.69*rain_skin);
		NORMAL = normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(strike.x,0.,strike.y));
		base*=1.-.51*strike.z;
		base+=strike.w*(vec3(.094,.108,.119)+.38*base);
		rough=mix(rough,.116,.72*strike.w);
		rough += pool*rain_blur(pixel_m);
	}
	AO = 1.-shelter;
	AO_LIGHT_AFFECT = .36;
	ALBEDO = base;
	ROUGHNESS = filtered_roughness(rough,NORMAL);
	METALLIC = metal;
	EMISSION = glow;
}
