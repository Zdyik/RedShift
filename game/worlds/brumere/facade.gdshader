// One instance per tenement. The local bay grid also locates the projecting
// stone sills, iron balconies, hanging signs and shop doors built in streets.gd.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_room.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"
#include "workshop_sheet.gdshaderinc"
uniform sampler2D parlours : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D limewash : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D freestone : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
varying flat float rendered;

uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ashlar : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ashlar_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ashlar_r : repeat_enable, filter_linear_mipmap_anisotropic;
varying flat vec2 span;
varying flat float side;
varying flat float seed;
varying flat int style;
varying flat float pitch;
varying flat float annex;
varying flat float gable;
varying flat float north_light;
varying flat float apex;
varying float hip;
varying flat vec3 right;
varying flat vec3 up;
varying vec2 metres;

void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	int code = int(round(COLOR.a*256.));
	style = code/16;
	// Builders finish an entire property together, including its returns.
	// Leave factory brick exposed. More of the coastal stock is rendered.
	float chance = style==1 ? 0. : (style==2 || style==4 ? .61 : .38);
	rendered = float(INSTANCE_CUSTOM.z<chance);
	int spacing = code%8;
	pitch = spacing==1 ? 2.73 : (spacing==2 ? 3.68 : (spacing==3 ? 4.15 :
		(spacing==4 ? 2.96 : (spacing==5 ? 3.42 : (spacing==6 ? 4.61 : (spacing==7 ? 3.93 : 3.25))))));
	annex = float(code%16 >= 8);
	gable = 0.;
	north_light = 0.;
	apex = 0.;
	hip = 100.;
	bool x_wall = abs(NORMAL.x) > .5;
	side = 1. - abs(NORMAL.y);
	span = vec2(x_wall ? size.z : size.x, side > .5 ? size.y : size.z);
	right = x_wall ? -normalize(MODELVIEW_MATRIX[2].xyz)*NORMAL.x : normalize(MODELVIEW_MATRIX[0].xyz)*NORMAL.z;
	up = normalize(MODELVIEW_MATRIX[1].xyz);
	seed = hash13(size + NORMAL*1.28 + COLOR.rgb*73.)*371.;
	metres = (vec2(x_wall ? -VERTEX.z*NORMAL.x : VERTEX.x*(NORMAL.z+NORMAL.y),
		side > .5 ? VERTEX.y : VERTEX.z) + .5)*span;
	// Taper roof boxes to a mansard, or steep hipped roof. Retain flat
	// end faces on factory sheds and give the sloping sides true normals.
	if (style >= 11) {
		// Narrow ridge of a gable or saw-tooth. Keep brick end walls
		// vertical and map the slopes in true metres rather than in plan.
		float shift = style==13 ? .32 : 0.;
		float run = size.x*(.487-shift*NORMAL.x);
		if (VERTEX.y>0.) VERTEX.x = VERTEX.x*.026+shift;
		if (x_wall) {
			north_light = float(style==14 || (style==13 && NORMAL.x>.5));
			NORMAL.y = run/size.x;
			metres.y *= length(vec2(size.y,run))/size.y;
			span.y = length(vec2(size.y,run));
		} else if (side>.5) {
			gable = 1.;
			apex = shift*NORMAL.z;
			metres.x = (VERTEX.x*NORMAL.z+.5)*size.x;
		}
	} else if (style >= 8) {
		vec2 inset = min(size.xz*.42,vec2(size.y * (style == 9 ? 1.14 : .63)));
		if (style == 10) inset = vec2(.14,size.z*.48);
		if (VERTEX.y > 0.) VERTEX.xz *= 1.-2.*inset/size.xz;
		if (side > .5) {
			float run = x_wall ? inset.x : inset.y;
			NORMAL.y = run/(x_wall ? size.x : size.z);
			// Lay straight courses right up to the hip, without stretching
			// the texture across the two triangles of a tapered slope.
			hip = VERTEX.y>0. ? (x_wall ? inset.y : inset.x) : 0.;
			metres.x = (.5+(x_wall ? -VERTEX.z*NORMAL.x : VERTEX.x*NORMAL.z))*span.x;
			span.y = length(vec2(size.y,run));
			metres.y = (.5+VERTEX.y)*span.y;
		}
	}
	if (side<.5) {
		metres = (VERTEX.xz+.5)*size.xz;
	}
}

float cover(float d, float px) {
	return 1.-smoothstep(-px,px,d);
}

// The masonry aperture and the inset sash have the same profile. Projecting
// one onto the other leaves the visible timber and brick reveals at an angle.
float opening(vec2 p,float r,float spring,bool pointed,bool square) {
	if (square) return max(p.x-r,p.y-spring);
	float setback = pointed ? r*.59 : 0.;
	return length(vec2(p.x+setback,max(0.,p.y-spring)))-r-setback;
}

// A shallow, glazed bay. A ray can hit the side shelves, the back wall,
// the shade of the pendant, or a shelf immediately behind the sash.
vec3 shop_bay(vec2 at, vec2 bay, vec3 ray, vec2 room, float px) {
	float depth = 1.95+room.x*1.51;
	vec2 sides = mix(at,bay-at,step(vec2(0.),ray.xy))/max(abs(ray.xy),vec2(.001));
	float t = min(min(sides.x,sides.y),depth/ray.z);
	vec3 hit = vec3(at,0.)+ray*t;
	float x = t==sides.x ? hit.z : hit.x;
	vec3 wood = vec3(.116,.067,.035);
	vec3 paper = vec3(.79,.623,.38);
	vec3 c = wood;
	vec3 bulb = vec3((.34+room.x*.32)*bay.x,2.73+.17*room.y,.85);
	float d = length(hit-bulb);
	if (t==sides.y) {
		c *= .51+.17*step(.043,fract(hit.z*4.));
	} else {
		float row = (hit.y-.564)*2.19;
		float v = fract(row);
		float stock = hash12(vec2(floor(row),room.x));
		float slot = x*(4.24+stock*2.67);
		vec2 lot = hash22(vec2(floor(slot)+room.y*33.,floor(row)+room.x*22.));
		float u = abs(fract(slot)-.5);
		float h = v/(.46+.48*lot.x);
		float neck = smoothstep(.65,.83,h)*step(.53,stock);
		float bottle = cover(u-.395+neck*.26,px*4.)*cover(h-1.,px*3.)*step(.08,lot.y);
		vec3 tint = mix(vec3(.067,.113,.091),vec3(.41,.207,.09),lot.y);
		tint *= .42+.78*(1.-u*2.);
		tint += .35*cover(abs(fract(slot)-.24)-.036,px*6.)*(1.-neck);
		tint = mix(tint,paper*.68,step(.24,h)*step(h,.46)*step(.32,lot.y));
		c = mix(wood*.21,tint,bottle);
		c *= .58+.42*smoothstep(.01,.26,v);
		c = mix(c,wood*1.31,step(.915,v));
		c = mix(c,wood*.66,step(2.83,hit.y)+step(hit.y,.55));
		c *= .58+.42*step(.077,fract(x*.89));
		// Some bays open on the workroom. Project onto the fixed rear
		// wall only; the side shelves, lamp and front stock stay in relief.
		if(t!=sides.x && room.x>.18){
			float page = room.y<.25 ? 2. : (room.y<.5 ? 4. : (room.y<.75 ? 5. : 7.));
			float width = max(bay.x,bay.y);
			vec2 uv = .5+(hit.xy-bay*.5)*vec2(1.,-1.)/width;
			vec3 work = patina_face(parlours,page,uv,2.31*px/width);
			vec2 reach = min(hit.xy,bay-hit.xy);
			float shadow = smoothstep(.035,.21,min(reach.x,reach.y));
			c = mix(c,work*(.68+.52*shadow),.96);
		}
	}
	c *= .21+2.34/(.62+d*d);
	float z = ray.z*t;
	vec2 slope = ray.xy/ray.z;
	if (z>bulb.z) {
		vec2 p = at+slope*bulb.z-bulb.xy;
		float r = length(p);
		c += vec3(.48,.39,.24)*.18/(.19+r*r*7.);
		c = mix(c,vec3(2.93,2.39,1.32),cover(r-.119,px));
		float hood = max(abs(p.y-.115)-.082,abs(p.x)-.323+p.y*1.34);
		float cord = max(.191-p.y,abs(p.x)-.011);
		c = mix(c,wood*.27,cover(min(hood,cord),px));
	}
	if (z>.314) {
		vec2 p = at+slope*.314;
		float shelf = (.91+room.y*.51);
		float u = p.x*4.53;
		float v = p.y-shelf;
		float a = abs(fract(u)-.5);
		float h = hash12(vec2(floor(u),room.x*17.));
		float body = max(abs(v-.142*h)-.142*h,a*.22-.09);
		float label = step(.048,v)*step(v,.074)*step(.64,h);
		vec3 object = mix(wood*vec3(.41,.64,.72),vec3(.27,.129,.065),h);
		object *= .49+.53*smoothstep(.0,.12,v)-a*.53;
		c = mix(c,object+label*.18,cover(body,px)*step(.24,h));
		c = mix(c,wood*.38,cover(abs(v+.026)-.032,px));
	}
	return c;
}

void fragment() {
	float px = max(.001,max(fwidth(metres).x,fwidth(metres).y)*.59);
	float near = 1.-smoothstep(.025,.126,px);
	float mid = 1.-smoothstep(.14,.48,px);
	vec3 ink = COLOR.rgb;
	vec3 light = vec3(0.);
	float rough = .82;
	float metal = .0;
	float occlusion = 0.;
	float h = .0;
	vec2 relief = vec2(0.);
	float grit = texture(grime,metres*.234+fract(seed)).r;
	if (style >= 8 || side < .5) {
		float soot = vnoise2(metres*vec2(.5,.21)+seed);
		if (gable>.5) {
			vec2 uv = metres*vec2(.81,-.81)+fract(seed);
			vec3 field = texture(brick,uv).rgb;
			relief = (texture(brick_n,uv).rg-.5)*near*1.43;
			float rise = metres.y/span.y;
			float edge = abs(metres.x/span.x-.5-apex*rise);
			float verge = smoothstep(.342,.492,edge+.487*rise);
			ink = field*(.65+.28*soot+.54*grit)*(1.-verge*.55);
			h = grit*.008*near;
			metal = .0;
			rough = .68;
		} else if (north_light>.5) {
			vec2 glass = metres*vec2(1.34,.89);
			vec2 line = abs(fract(glass)-.5);
			float bar = max(smoothstep(.439,.495,line.x),smoothstep(.445,.498,line.y));
			float clarity = (.71+.28*hash12(floor(glass)))*(1.-bar*near);
			ink = mix(vec3(.021,.028,.025), vec3(.086,.127,.121),clarity);
			light = (style==14 ? vec3(.121,.153,.119) : vec3(.22,.128,.049))*clarity*(.4+.6*soot);
			rough = .23+.38*bar+.27*grit;
			h = (.019*bar+.006*grit)*near;
			metal = .16;
		} else if (side<.5) {
			// Rolled lead with standing seams on low-pitch ridge flats.
			vec2 sheet = metres/vec2(.682,2.46);
			vec2 fold = abs(fract(sheet+.5)-.5);
			float roll = cover(fold.x*.682-.014,px);
			float seam = cover(fold.y*2.46-.017,px);
			float pool = smoothstep(.26,.62,.55*soot+grit);
			ink = mix(ink,vec3(.118,.126,.128),.37)*(.41+.43*soot+grit);
			h = near*(.026*roll+.007*seam+.004*grit);
			metal = .41;
			rough = .54-.31*pool+.06*seam;
		} else {
			// Split slate laid with a staggered bond. Butt joints are
			// narrow; the lower edge of each course casts a wider shadow.
			float course = metres.y/.211;
			float row = floor(course);
			float u = metres.x/.312+row*.5+.058*hash12(vec2(row,seed));
			vec2 grade = hash22(vec2(floor(u),row)+seed);
			float gap = min(fract(u),1.-fract(u))*.312;
			float broken = smoothstep(.94,1.,grade.x)*cover(gap-.086,px)*.046;
			float lip = .211*fract(course)-broken-.011*grade.y;
			float lap = cover(lip-.007,px);
			float butt = cover(gap-.004,px);
			float flashing = cover(min(metres.x,span.x-metres.x)-hip-.098,px);
			flashing *= 1.-step(99.,hip);
			float eaves = 1.-smoothstep(.09,.79,metres.y);
			float wet = smoothstep(.18,.53,grit+.29*soot+.17*eaves);
			float moss = eaves*smoothstep(.22,.55,grit+.24*soot);
			float facing = (grade.y-.5)*.78+.49*smoothstep(.916,.99,grade.x);
			ink *= .79+grit*1.74+soot*.32+near*(facing-.47*lap-.22*butt);
			ink = mix(ink,vec3(.052,.059,.035),moss*.78);
			ink = mix(ink,vec3(.072,.084,.087)*(.72+grit),flashing*.82);
			rough = mix(.64-.33*wet+.17*moss,.36,flashing);
			metal = .12+flashing*.37;
			h = near*(.008*(1.-fract(course))-.006*butt-.008*lap+.015*flashing+.006*grit);
		}
	} else {
		bool shop = metres.y < 4. && annex<.5;
		vec2 n = round(span / vec2(shop ? 3.25 : pitch,4.));
		vec2 bay = span / max(n,vec2(1.));
		vec2 unit = metres/bay;
		vec2 id = floor(unit);
		vec2 q = fract(unit)*bay;
		vec2 p = vec2(abs(q.x-bay.x*.5),q.y);
		vec2 room = hash22(id+seed);
		bool mill = style == 1;
		bool lancet = style == 3;
		bool cut_stone = style == 2 || style == 3;
		float corner = min(metres.x,span.x-metres.x);
		vec3 stone = vec3(.252,.197,.136);
		vec3 dark = vec3(.022,.025,.023);
		float stain = .5;
		float soot = .5;
		if (mid > .001) {
			stain = vnoise2(metres*vec2(4.31,.31)+seed);
			soot = vnoise2(metres*vec2(.33,.26)+seed);
		}
		// Five bricks across and fourteen courses in the red brick scan.
		// Sample in the local bay frame to lock both mortar and normals.
		vec2 uv = metres*vec2(1.,-1.)*(cut_stone ? .365 : .815)+fract(seed);
		vec3 face;
		if (cut_stone) {
			face = texture(ashlar,uv).rgb*vec3(1.94,2.38,3.35);
			relief = texture(ashlar_n,uv).rg-.5;
			rough = texture(ashlar_r,uv).r;
		} else {
			face = texture(brick,uv).rgb*vec3(5.65,9.7,11.5);
			relief = texture(brick_n,uv).rg-.5;
			rough = texture(brick_r,uv).r;
		}
		ink *= .61+.32*stain+1.44*grit;
		ink *= mix(vec3(.83),min(face,vec3(2.61)),mid*.92);
		rough = clamp(rough*.7+.22-.19*stain,.4,.98);
		h = grit*.009*near;
		// Small patches of bare masonry survive below a crumbling coat
		// at the gutter corners and along the splash line.
		vec2 wall_uv=metres*vec2(1.,-1.);
		vec2 stock_key=vec2(seed,fract(seed)*49.);
		if(rendered>.5 && mid>.001){
			vec3 lime=workshop_sheet(limewash,wall_uv*.174,stock_key);
			float wash=dot(lime,vec3(.32,.57,.11));
			float rain=max(1.-smoothstep(.15,2.,corner),1.-smoothstep(.1,1.3,metres.y));
			float loss=smoothstep(.32,.86,rain*.56+.53*(1.-wash)+grit*.38);
			float plaster=mid*(1.-.86*loss);
			vec3 tint=mix(COLOR.rgb,vec3(.405,.326,.239),.47);
			ink=mix(ink,tint*lime*(.77+.32*soot+.34*grit),plaster);
			rough=mix(rough,.68+.13*stain+.075*wash,plaster);
			relief*=1.-.84*plaster;
			h+=near*plaster*(.011+.003*(wash-1.));
		}
		if(mid>.001){
			vec3 cut_face=workshop_sheet(freestone,wall_uv*.448,stock_key.yx);
			stone*=mix(vec3(1.),cut_face,.83*mid);
			if(cut_stone && rendered<.5){
				ink*=mix(vec3(1.),cut_face,.49*mid);
				rough+=.089*(cut_face.g-1.)*near;
			}
		}
		// Alternating quoins, string courses and the shadow of a cornice.
		float quoin = cover(corner - .32 - mod(floor(metres.y*2.),2.)*.19,px);
		float cut = cover(abs(fract(metres.y*2.)-.5)-.46,px*2.);
		float band = cover(abs(p.y-.27)-.098,px);
		float trim = max(quoin*(.43+.57*cut),band);
		ink = mix(ink,stone*(.56+.45*stain+.72*grit),trim*.84);
		h += trim*near*.026;
		ink *= .6+.4*smoothstep(.01,.56,span.y-metres.y);
		// Reserve part of the original dark base for directional occlusion.
		// The true plinth rises to 0.50 m and each projecting quoin covers
		// 0.39 m of the wall. Oriel boxes start above the street.
		ink *= .77+.23*smoothstep(.13,1.23,metres.y);
		if(annex<.5){
			float skirting = 1.-smoothstep(.49,.67,metres.y);
			float quoin_edge = (1.-smoothstep(.38,.53,corner))*(1.-smoothstep(3.9,4.,metres.y));
			float stringer = 1.-smoothstep(.20,.38,abs(metres.y-4.));
			occlusion = near*max(.22*skirting,max(.19*quoin_edge,.17*stringer));
		}

		// Window head, sill and arch stones, all measured in metres.
		float radius = bay.x*(shop ? .382 : (mill ? .325 : .249));
		float sill = shop ? .49 : .79;
		float spring = shop ? 3.14 : (lancet ? 2.27 : 2.59);
		bool square = shop || (!mill && !lancet && fract(seed*.0247)<.29);
		if (square && !shop) spring = 3.21;
		float crown = opening(p,radius,spring,lancet,square);
		float dist = max(sill-p.y,crown);
		vec3 ray = vec3(-dot(VIEW,right),-dot(VIEW,up),max(.02,dot(VIEW,NORMAL)));
		float recess = shop ? .0 : mix(.143,.241,fract(seed*.07))*mid;
		vec2 sash_q = q+ray.xy*(recess/ray.z);
		vec2 sash_p = vec2(abs(sash_q.x-bay.x*.5),sash_q.y);
		float inside = max(sill-sash_p.y,opening(sash_p,radius,spring,lancet,square));
		float aperture = cover(dist,px);
		float pane = cover(max(dist,inside),px);
		float surround = cover(dist-(mill ? .13 : .18),px);
		float outer = cover(dist-.222,px);
		float key = cover(abs(p.x-.01)-.12,px)*cover(spring-p.y,px)*cover(crown-.289,px);
		ink *= 1.-outer*.65;
		float stone_cut = fract(atan(p.y-spring,p.x+.001)*5.);
		float voussoir = smoothstep(.9,.98,stone_cut)*step(spring,p.y)*near;
		float jamb = cover(min(fract(p.y*3.),1.-fract(p.y*3.))-.035,px*3.);
		float joint = mix(jamb,voussoir,step(spring,p.y));
		float chip = smoothstep(.17,.35,grit)*cover(abs(dist-.169)-.032,px);
		ink = mix(ink,stone*(.81+grit-.31*joint-.31*chip)*(mill ? .55 : .84),max(surround,key));
		ink = mix(ink,dark,cover(dist-.048,px));
		vec3 reveal = mix(stone*.39,dark,.24+.61*smoothstep(.0,.31,-dist));
		ink = mix(ink,reveal*(.58+.68*grit),aperture);
		// Sill runoff near each end and an undercut shadow below the ledge.
		float under = smoothstep(.0,.15,sill-p.y)*(1.-smoothstep(.15,.68,sill-p.y));
		ink *= 1.-under*(.57*cover(p.x-radius-.14,px)+
			.26*cover(abs(p.x-radius)-.12*stain,px));
		relief *= near*1.63*(1.-max(max(surround,key),trim)*.86);
		h += (.036*surround-.045*aperture-.019*pane+.019*key-.009*chip)*near;
		// Window muntins and a transom. Fade fine bars into the glass.
		float lift = shop ? 0. : smoothstep(.921,.999,room.y)*.365;
		float bar = (shop ? 2.48 : 1.88)+lift;
		float vertical = cover(sash_p.x-.035,px);
		float horizontal = cover(abs(sash_q.y-bar)-.047,px);
		float sash = max(max(vertical,horizontal),cover(-inside-.067,px));
		float pane_row = (sash_p.y-min(lift,max(.0,sash_p.y-sill))-.16)*1.82;
		float lattice = max(cover(abs(sash_p.x-radius*.53)-.019,px),
			cover(abs(fract(pane_row)-.5)-.035,px*1.82));
		sash = max(sash*mid,lattice*near*.84);
		float open_gap = cover(sash_p.y-sill-lift,px)*step(.036,lift);
		sash *= 1.-open_gap;
		float glass = pane*(1.-sash)*(1.-open_gap);
		occlusion *= 1.-glass;
		float on = shop ? .45+.48*smoothstep(.19,.56,room.x) : smoothstep(.5,.79,room.x);
		vec3 lamp = mix(vec3(1.,.33,.071),vec3(1.,.65,.31),room.y);
		if (style == 2) lamp = mix(lamp,vec3(.48,.88,.72),.41);
		float shade = .35+.65*smoothstep(.04,.34,-max(dist,inside));
		vec3 interior = lamp*((shop ? .175 : .31)+.15*room.y)*(.46+.54*q.y/bay.y);
		if (near > .0 && pane > .0) {
			vec3 trace;
			if (shop) {
				trace = shop_bay(q,bay,ray,room,px)*lamp;
			} else {
				trace = room_view(sash_q,vec3(bay,4.1),ray,room.y*133.,lamp,vec3(.61,.49,.31));
				// Intersect a furnished alcove behind the glass. Only the
				// central part of each bay sees the back of this recess.
				// At grazing angles retain the actual side walls and ceiling.
				float depth = .94+.61*room.y;
				vec2 hit = sash_q+ray.xy*(depth/ray.z);
				vec2 reach = min(hit,bay-hit);
				float visible = smoothstep(.04,.31,min(reach.x,reach.y));
				if (visible>0. && on>0.) {
					float plate = floor(9.*hash12(id+vec2(71.5,seed)));
					float width = max(bay.x,bay.y);
					vec2 page = .5+(hit-bay*.5)*vec2(1.,-1.)/width;
					vec3 decor = patina_face(parlours,plate,page,1.84*px/width);
					// The plate contains warm bounce light. Apply the
					// property lamp tint once and roll off small highlights.
					decor *= (.29+1.07*lamp)/(.62+.65*dot(decor,vec3(.3,.6,.1)));
					trace = mix(trace,decor,.92*visible);
				}
				vec2 drape = sash_q+.14*ray.xy/ray.z;
				float fold = sin(drape.x*39.+drape.y*.43);
				float curtain = abs(drape.x-bay.x*.5)-radius*(.26+.66*room.y);
				curtain += .09*sin(drape.y*2.73)+.09*(room.x-.5);
				float fabric = smoothstep(-px,px,curtain)*step(.22,room.x);
				vec3 linen = vec3(.21,.147,.1)*(.74+.38*fold);
				trace = mix(trace,linen*lamp,fabric*.88);
				float blind = smoothstep(-px,px,drape.y-1.4-room.x*2.7);
				trace = mix(trace,lamp*.15,blind*.85*step(.62,room.y));
			}
			interior = mix(interior,trace,near*(shop ? .963 : .83));
		}
		float gleam = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
		float silk = (1.-smoothstep(.05,.13,radius-sash_p.x))*near;
		// A stained drip line comes from each real sill end. Wrap it across
		// the head of the bay below, then catch runoff where the pipe meets
		// the corner and where rain splashes from the footway.
		float drop = mod(sill-p.y+bay.y,bay.y);
		float wash = texture(grime,metres*vec2(1.78,.17)+fract(seed)).g;
		float sill_end = abs(p.x-.303*bay.x+.066*(stain-.5));
		float tears = (1.-smoothstep(.013,.079+.27*wash,sill_end))*
			(1.-smoothstep(.14,.71+2.74*soot,drop))*step(.5,id.y);
		float splash = 1.-smoothstep(.09,1.18+1.64*stain,metres.y);
		float leak = 1.-smoothstep(.076,.21+.64*stain,corner);
		float damp = mid*clamp(.66*tears+.62*splash+.68*leak,0.,1.);
		float chalk = smoothstep(.17,.38,wash)*smoothstep(.09,.42,damp)*(1.-smoothstep(.42,.7,damp));
		float streak = smoothstep(.16,.97,.46*soot+.54*stain);
		float darken = .94-.54*streak;
		darken *= 1.-.48*(1.-smoothstep(0.,1.85,span.y-metres.y))*stain;
		darken *= 1.-.41*(1.-smoothstep(.11,2.52,metres.y))*soot;
		ink *= mix(1.,darken,mid);
		ink *= 1.-damp*vec3(.53,.42,.51);
		ink += vec3(.058,.057,.047)*chalk;
		rough = mix(rough,.328,.76*damp);
		ink = mix(ink,vec3(.017,.029,.037)+vec3(.1,.09,.062)*silk,pane);
		float exposed = smoothstep(.2,.37,grit+.17*wash)*near;
		ink = mix(ink,mix(dark,vec3(.133,.079,.041),exposed),pane*sash);
		float dirt = smoothstep(.11,.39,wash+.17*stain)*(1.-smoothstep(.03,.61,-max(dist,inside)));
		float dust = clamp(.213*stain+.68*dirt,0.,1.);
		ink = mix(ink,vec3(.043,.044,.037),dust*glass);
		light = (on*interior*shade*(.7+.54*room.y)*(1.-dust)+vec3(.037,.055,.062)*(.18+gleam))*glass;
		light += on*interior*open_gap*pane*.32;
		rough = mix(rough,.122+.32*dust,glass);
		metal = .23*glass;
		// Hand-set panes have slightly different slopes and wavy reflections.
		vec2 sheet = floor(vec2((sash_q.x-.5*bay.x)*1.96/radius,pane_row+.5));
		relief = mix(relief,(hash22(sheet+room)-.5)*.074+vec2(wash,grit)*.036,glass*near);
		h += pane*sash*.023*near;
		float blur = smoothstep(.58,1.86,px);
		light = mix(light,vec3(.033,.017,.006),blur);
		ink = mix(ink,COLOR.rgb*.77,blur);
	}
	NORMAL = bump_dd(VERTEX,NORMAL,h,.82);
	NORMAL = normalize(NORMAL+right*relief.x+up*relief.y);
	ALBEDO = ink;
	AO = 1.-occlusion;
	AO_LIGHT_AFFECT = .12;
	METALLIC = metal;
	ROUGHNESS = filtered_roughness(rough,NORMAL);
	EMISSION = light;
}
