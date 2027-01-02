// One instance per tenement. The local bay grid also locates the projecting
// stone sills, iron balconies, hanging signs and shop doors built in streets.gd.
shader_type spatial;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/horizon_surface.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"
#include "workshop_sheet.gdshaderinc"
#include "skyline_filter.gdshaderinc"
#include "street_weather.gdshaderinc"
#include "wall_bond.gdshaderinc"
#include "res://shaders/town_front.gdshaderinc"
varying flat float edition;
varying flat float property;
uniform sampler2D parlours : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D limewash : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D freestone : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
varying flat float rendered;

uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D glass_deposits : repeat_enable, filter_linear_mipmap_anisotropic;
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
varying flat vec2 party;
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
	// The lot hash is stored by Batch before origin shifting. A change
	// in the number of neighbouring instances must not repaint a house.
	property = INSTANCE_CUSTOM.z;
	edition = 0.; // brick tenement
	if (style==1) edition = property<.83 ? 2. : 0.;
	else if (style==2) edition = property<.84 ? 1. : 3.;
	else if (style==3) edition = property<.84 ? 3. : 1.;
	else if (style==4) edition = property<.47 ? 2. : (property<.74 ? 0. : 1.);
	else if (rendered>.5) edition = 1.;
	int spacing = code%8;
	pitch = spacing==1 ? 2.73 : (spacing==2 ? 3.68 : (spacing==3 ? 4.15 :
		(spacing==4 ? 2.96 : (spacing==5 ? 3.42 : (spacing==6 ? 4.61 : (spacing==7 ? 3.93 : 3.25))))));
	annex = float(code%16 >= 8);
	// Start the blind spandrel on the arch head (5.80 m). The 4 m
	// storey grid still drives all the upper sashes and physical reveals.
	if (style<8 && VERTEX.y<0.) {
		if ((int(INSTANCE_CUSTOM.w)&16)!=0) VERTEX.y += 1.8/size.y;
		if ((int(INSTANCE_CUSTOM.w)&32)!=0) VERTEX.y += 4./size.y;
	}
	// Separate inset shop shell, excluded from the upper window system.
	if (INSTANCE_CUSTOM.w==64.) annex=0.;
	gable = 0.;
	north_light = 0.;
	apex = 0.;
	hip = 100.;
	bool x_wall = abs(NORMAL.x) > .5;
	int wall = x_wall ? (NORMAL.x>0. ? 2 : 8) : (NORMAL.z>0. ? 1 : 4);
	// Negative denotes a service return with the regular upstairs grid.
	if ((int(INSTANCE_CUSTOM.x)&wall)!=0) annex=-1.;
	// Only exposed corners collect vertical run-off. A party line
	// behind a shared eave is not a pair of wet, freestanding edges.
	int mask = int(round(INSTANCE_CUSTOM.w));
	int left = x_wall ? (NORMAL.x>0. ? 1 : 4) : (NORMAL.z>0. ? 8 : 2);
	int right_end = x_wall ? (NORMAL.x>0. ? 4 : 1) : (NORMAL.z>0. ? 2 : 8);
	party = vec2(float((mask & left)!=0),float((mask & right_end)!=0));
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
#include "brume_optics.gdshaderinc"

// The masonry aperture and the inset sash have the same profile. Projecting
// one onto the other leaves the visible timber and brick reveals at an angle.
float opening(vec2 p,float r,float spring,bool pointed,bool square) {
	if (square) return max(p.x-r,p.y-spring);
	float setback = pointed ? r*.59 : 0.;
	return length(vec2(p.x+setback,max(0.,p.y-spring)))-r-setback;
}

// A shallow, glazed bay. A ray can hit the side shelves, the back wall
// or the shade of the pendant. The foreground stock is real geometry.
vec3 shop_bay(vec2 at, vec2 bay, vec3 ray, vec2 room, float px) {
	float depth = 1.95+room.x*1.51;
	vec2 sides = mix(at,bay-at,step(vec2(0.),ray.xy))/max(abs(ray.xy),vec2(.001));
	float t = min(min(sides.x,sides.y),depth/ray.z);
	vec3 hit = vec3(at,0.)+ray*t;
	float x = t==sides.x ? hit.z : hit.x;
	vec3 wood = vec3(.116,.067,.035);
	vec3 c = wood;
	vec3 bulb = vec3((.34+room.x*.32)*bay.x,2.73+.17*room.y,.85);
	float d = length(hit-bulb);
	if (t==sides.y) {
		c *= .51+.17*step(.043,fract(hit.z*4.));
	} else {
		// Shop stock in the side display has physical depth. Fit a different
		// workroom to each wall behind it, rather than repeating opaque icons.
		float page=t==sides.x ? (room.x<.5 ? 2. : 7.) : (room.y<.37 ? 5. : (room.y<.67 ? 4. : 2.));
		float width=t==sides.x ? depth : bay.x;
		vec2 uv=vec2(x/width,1.-hit.y/bay.y);
		vec3 work=patina_face(parlours,page,.5+(uv-.5)*.87,px*1.84/min(width,bay.y));
		float inset=min(x,width-x);
		c=work*(.52+.59*smoothstep(.03,.34,inset));
		c=mix(c,wood*.59,step(hit.y,.51));
		c*=1.-.37*cover(abs(hit.y-2.79)-.039,px);
	}
	c *= .21+2.34/(.62+d*d);
	float z = ray.z*t;
	vec2 slope = ray.xy/ray.z;
	if (z>bulb.z) {
		vec2 p = at+slope*bulb.z-bulb.xy;
		float r = length(p);
		c += vec3(.48,.39,.24)*.18/(.19+r*r*7.);
		float wick = exp(-dot(p*vec2(16.,10.),p*vec2(16.,10.)));
		float bulb_edge = 1.-smoothstep(.041,.124,r);
		float filament = mix(2.33,.56+1.72*bulb_edge+5.66*wick,1.-smoothstep(.027,.113,px));
		c = mix(c,vec3(1.,.81,.49)*filament,cover(r-.119,px));
		float hood = max(abs(p.y-.115)-.082,abs(p.x)-.323+p.y*1.34);
		float cord = max(.191-p.y,abs(p.x)-.011);
		c = mix(c,wood*.27,cover(min(hood,cord),px));
	}
	// A shallow reveal shades the glazing but keeps the workbench visible.
	float rebate=min(min(at.x,bay.x-at.x),min(at.y,bay.y-at.y));
	c*=.55+.45*smoothstep(.32,.69,rebate);
	return c;
}

void fragment() {
	vec2 mdx = dFdx(metres);
	vec2 mdy = dFdy(metres);
	vec2 footprint = max(fwidth(metres),vec2(.001));
	float px = max(.001,max(footprint.x,footprint.y)*.59);
	float near = 1.-smoothstep(.025,.126,px);
	float mid = 1.-smoothstep(.14,.48,px);
	vec3 ink = COLOR.rgb;
	vec3 light = vec3(0.);
	float rough = .82;
	float rain_gloss = 1.;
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
			// Full lights at both verges. The heavy glazing bars in
			// TallRoofs follow every fourth join on this same grid.
			vec2 rate = max(vec2(1.),round(span*vec2(1.34,.89)))/span;
			vec2 glass = metres*rate;
			vec2 cells = footprint*rate;
			vec2 area = bay_coverage(glass-.029,vec2(.942),cells);
			float bar = 1.-area.x*area.y;
			float visible_cell = 1.-smoothstep(.2,.96,max(cells.x,cells.y));
			// Reflect the actual camera direction in sloped glass. The rafters
			// are below the glazing, with a second offset for cast shadows.
			vec3 cast=reflect(-VIEW,NORMAL);
			vec2 slope=vec2(dot(VIEW,right),dot(VIEW,cross(NORMAL,right)))/max(.13,dot(NORMAL,VIEW));
			vec2 below=metres-.26*slope;
			vec2 grid=vec2(5./span.x,2./span.y);
			vec2 truss=abs(fract(below*grid)-.5)/grid;
			float crossbar=(1.-smoothstep(.034,.08+px,min(truss.x,truss.y)))*visible_cell;
			float shade=(1.-smoothstep(.037,.235+px,abs(truss.x-.171)))*visible_cell;
			float facing=clamp(dot(NORMAL,VIEW),.0,1.);
			float fresnel=.043+.68*pow(1.-facing,4.);
			float cloud=smoothstep(-.25,.59,dot(cast,up)+.13*soot);
			float panel_age=hash12(floor(glass)+fract(seed));
			float grime_edge=1.-smoothstep(.04,.38,min(metres.y,span.y-metres.y));
			vec2 bead=(.5-abs(fract(glass)-.5))/rate;
			float stop=1.-smoothstep(.017,.118+px,min(bead.x,bead.y));
			float channel=texture(grime,metres*vec2(1.64,.136)+fract(seed)).r;
			float deposit=texture(glass_deposits,metres*vec2(.634,.371)+fract(seed)).r;
			float film=smoothstep(.16,.55,grit+.44*channel+.16*deposit);
			float residue=visible_cell*(.64*stop+.48*film);
			float dust=clamp(.28*grit+.35*grime_edge+.16*soot+.44*residue,.0,.91);
			float openness=(1.-bar)*(1.-.82*crossbar)*(1.-.37*shade);
			vec3 bounce=mix(vec3(.021,.033,.036),vec3(.29,.37,.42),cloud);
			vec3 interior=style==14 ? vec3(.045,.072,.055) : vec3(.173,.086,.031);
			light=interior*openness*(.31+.73*soot)*(.81+.33*fract(seed));
			light+=bounce*fresnel*(1.-dust)*(1.-bar);
			ink=mix(vec3(.028,.046,.048),vec3(.124,.119,.094),min(.91,residue));
			ink=mix(ink,mix(vec3(.023,.029,.027),vec3(.103,.051,.026),film),bar);
			ink*=.64+.56*openness+.27*dust+.31*deposit;
			light*=1.-.42*residue;
			light+=bounce*(.033+.089*film+.054*channel)*openness;
			rough=.156+.39*bar+.45*dust;
			relief=(hash22(floor(glass)+seed)-.5)*.034*visible_cell;
			light*=1.+.51*(panel_age-.5)*visible_cell;
			h=(.018*bar+.003*grit+.004*stop*visible_cell+.0017*channel)*near;
			metal=.065+.44*bar;
		} else if (side<.5) {
			// Rolled lead with standing seams on low-pitch ridge flats.
			vec2 sheet = metres/vec2(.682,2.46);
			vec2 sheet_area = bay_coverage(sheet-vec2(.014/.682,.017/2.46),
				vec2(1.-.028/.682,1.-.034/2.46),footprint/vec2(.682,2.46));
			float roll = 1.-sheet_area.x;
			float seam = 1.-sheet_area.y;
			float pool = smoothstep(.26,.62,.55*soot+grit);
			ink = mix(vec3(.096,.111,.115),ink,.17)*(.68+.32*soot+grit);
			ink *= 1.-.24*roll-.17*seam;
			h = near*(.026*roll+.007*seam+.004*grit);
			metal = .31;
			rough = .56-.17*pool+.06*seam+.073*(1.-mid);
			rain_gloss = .27;
		} else {
			// One quarry and gauge for the whole terrace. The underlying
			// roof colour only tints the stock. Old repairs are local runs
			// of a few courses, never an entire different-coloured slope.
			vec2 gauge = vec2(.348,.231);
			vec2 cell_px = footprint/gauge;
			float fine = 1.-smoothstep(.004,.024,px);
			float tooth = texture(grime,metres*vec2(1.39,.73)+fract(seed)).g;
			float wash = texture(grime,metres*vec2(.68,.092)+fract(seed)).r;
			float course = (metres.y+.031*(tooth-.15)*fine)/gauge.y;
			float row = floor(course);
			float u = metres.x/gauge.x+row*.5+.052*hash12(vec2(row,seed));
			vec2 grade = hash22(vec2(floor(u),row)+seed);
			float run = fract(u)*gauge.x;
			float gap = min(run,gauge.x-run);
			float corner = grade.y>.5 ? run : gauge.x-run;
			float split = smoothstep(.78,.99,grade.x)*(1.-smoothstep(.0,.107,corner));
			float broken = split*(.032+.058*tooth);
			float lip = gauge.y*fract(course)-broken-.013*grade.y;
			// At a grazing angle keep the integrated shade of each lap,
			// even after the individual chipped noses disappear.
			vec2 gaps = bay_coverage(vec2(u+.005/gauge.x,course),vec2(.010,.022)/gauge,cell_px);
			float intact = 1.-smoothstep(.29,.91,max(cell_px.x,cell_px.y));
			float butt = mix(.010/gauge.x,gaps.x,1.-smoothstep(.3,.88,cell_px.y));
			float lap = mix(gaps.y,cover(lip-.014,footprint.y*.57),1.-smoothstep(.012,.059,footprint.y));
			float arris = brume_strip(lip-.020,.005,footprint.y)*intact;
			float phase_dist = min(gap/footprint.x,min(fract(course),1.-fract(course))/cell_px.y);
			float face = smoothstep(.0,.47,phase_dist)*intact;
			float replacement = smoothstep(.61,.88,soot+.23*grade.x)*face;
			float facing = (.75*(grade.y-.5)+.43*smoothstep(.93,.99,grade.x))*face;
			float edge_distance = min(metres.x,span.x-metres.x)-hip;
			float edge = cover(edge_distance-.125,px)*(1.-step(99.,hip));
			float ridge = span.y-metres.y;
			float flashing = max(edge,cover(ridge-.108,px));
			float roll = brume_strip(min(abs(edge_distance-.106),abs(ridge-.091)),.009,footprint.y)*near;
			float eaves = 1.-smoothstep(.09,.89+wash,metres.y);
			float moss = eaves*smoothstep(.20,.57,grit+.26*soot);
			float wet = smoothstep(.14,.49,wash+.26*soot+.17*eaves)*(.32+.68*planet_weather.y);
			float shadow = (1.-.64*lap)*(1.-.40*butt);
			ink = mix(vec3(.087,.100,.109),min(ink,vec3(.118)),.18);
			ink *= .63+.93*grit+.63*tooth+.27*soot+.45*wash;
			ink *= shadow*(1.+facing+.37*replacement+.64*arris);
			float chalk = smoothstep(.28,.63,wash+.37*tooth)*intact;
			ink = mix(ink,vec3(.172,.162,.132)*shadow,.32*chalk);
			ink = mix(ink,vec3(.052,.059,.035)*shadow,.64*moss);
			ink = mix(ink,vec3(.112,.131,.135)*(.69+grit+.46*wash+.42*roll),flashing);
			// The rain-darkened cleft still scatters light. Keep the small
			// cloud reflection broken up by the exposed faces and wet runs.
			float sky = smoothstep(-.36,.69,dot(reflect(-VIEW,NORMAL),up));
			float glint = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
			light = vec3(.022,.028,.033)*(.28+.72*sky)*(.24+.64*wet)*(.59+glint)*shadow;
			rough = mix(.652-.164*wet+.14*moss-.078*facing,.48-.068*wet,flashing);
			rain_gloss = .23;
			metal = .038+.31*flashing;
			relief = (grade-.5)*vec2(.054,.068)*face*(1.-flashing);
			float cleft = .011*(1.-fract(course))-.006*butt-.009*lap+.003*arris;
			h = near*(mix(intact*cleft,.013+.011*roll,flashing)+.006*tooth+.004*grit);
		}
	} else if (annex<.5 && metres.y>=4.) {
		// All four LODs of a sealed house. The first four metres belong
		// to the actual fitted shops below. Oriel boxes keep their own grid.
		vec2 count = max(vec2(2.,1.),round(span/vec2(pitch,4.)));
		vec2 bay = span/count;
		vec2 rate = vec2(1.,-1.)/bay;
		vec2 origin = floor(4.*hash22(vec2(property*17.83,floor(seed))));
		vec2 unit = metres*rate+origin;
		vec3 ray = vec3(-dot(VIEW,right),dot(VIEW,up),dot(VIEW,NORMAL));
		vec2 tilt;
		float pane, resolved;
		// The physical reveals take over from height tracing near the viewer.
		// Moving the flat glass a second time would unseat it from its jambs.
		float fitted = 1.-smoothstep(25.,37.,length(VERTEX));
		vec4 plate = town_plate(unit,mdx*rate,mdy*rate,edition,ray,.245*(1.-fitted)/bay,tilt,pane,resolved);
		vec2 uv = fract(unit);
		// The timber and putty are actual geometry up close. Do not
		// resample painted drapes across the projecting stone sill.
		tilt*=1.-fitted*pane;
		vec2 room = hash22(floor(unit)+seed);
		float on = mix(.31,night_watch(floor(unit),seed,room.x),resolved);
		vec3 lamp = mix(vec3(1.,.316,.084),vec3(1.,.612,.29),mix(.5,room.y,resolved));
		if (style==2) lamp = mix(lamp,vec3(.5,.81,.68),.33);
		// The same runoff crosses several floors. It remains visible
		// after individual crevices and the lamp lottery average out.
		vec2 wash_rate = vec2(.123,.031);
		float wash = textureGrad(grime,metres*wash_rate+property*16.,mdx*wash_rate,mdy*wash_rate).g;
		float corner = min(metres.x+party.x*2.,span.x-metres.x+party.y*2.);
		float age = .76+.56*grit+.57*wash+.18*property;
		float damp = (1.-smoothstep(.08,1.1+wash,corner))*.28;
		float eave = 1.-smoothstep(.03,1.36,span.y-metres.y);
		vec3 tint = mix(vec3(.84,.86,.91),COLOR.rgb*3.4,.30);
		if (edition==1.) tint *= .72;
		if (edition==3.) tint *= .80;
		ink = plate.rgb*tint*age*(1.-damp-.31*eave)*(1.-.46*pane);
		float gleam = pow(1.-clamp(ray.z,0.,1.),3.);
		// Curtains transmit a pool of light from a source inside, with a
		// darker reveal around it. Average the pool as the floor shrinks.
		vec2 source = vec2(.36+.28*room.y,.43+.26*room.x);
		// Keep the light fixed in the room. Only the clear part of the
		// glass sees the recessed lamp shift relative to the mullion.
		vec2 q = (uv-source)*bay;
		float d2 = dot(q,q);
		float pool = mix(.59,.19+.91/(1.+1.76*d2),resolved);
		float ember = smoothstep(.1,.42,plate.r-plate.b)*smoothstep(.28,.76,plate.r);
		// Scattered light passes through the drape while direct light
		// falls off at grazing angles. Retain folds in bright windows.
		float cloth = smoothstep(.043,.34,dot(plate.rgb,vec3(.27,.62,.11)));
		float through = mix(1.,.55+.72*cloth,resolved);
		light = lamp*(on*pool*through+(.13+.41*on)*ember)*plate.a*.75*(1.-.68*gleam);
		light += pane*vec3(.009,.015,.018)*(.54+1.22*gleam);
		float view_depth=1.-smoothstep(.028,.134,px);
		if(pane>.005 && view_depth>0.){
			float room_id=edition==2. ? 1. : floor(4.*room.y);
			vec2 pt=vec2(uv.x,1.-uv.y)*bay;
			vec3 inward=vec3(ray.x,-ray.y,ray.z);
			vec3 inner=brume_parlour(pt,bay,inward,room,room_id,on,lamp,px);
			vec3 exterior=brume_street(metres,inward,px,wash);
			float gap=view_depth*pane;
			light=mix(light,inner*(1.+.36*on)+exterior,gap);
			ink=mix(ink,vec3(.012,.021,.026)*(.86+.53*wash),gap);
		}
		// Contact darkens towards the rebate and the underside of the arch.
		float rim = edition==2. ? .325 : .249;
		float t = clamp(abs(uv.x-.5)/rim,0.,1.);
		float top = edition==3. ? .082+.218*(1.-sqrt(max(0.,1.-pow(t,1.43)))) : .157+.045*t*t;
		float jamb = min((rim-abs(uv.x-.5))*bay.x,min(uv.y-top,.8025-uv.y)*bay.y);
		float contact = fitted*(1.-smoothstep(.035,.267,jamb));
		ink *= 1.-.54*contact;
		light *= (1.-.53*contact)*(1.-.31*fitted*pane*wash);
		rough = mix(.79-.13*damp,.29+.23*(1.-resolved)+.12*wash,pane);
		// Deep reveals throw a shadow onto the glass. Fade the final
		// sash bars by footprint so they survive a zoom without moiré.
		if(mid>.001){
			vec2 drip_rate=vec2(1.19,.082);
			float trails=textureGrad(grime,metres*drip_rate+property,mdx*drip_rate,mdy*drip_rate).g;
			vec3 use_marks=brume_weather(metres,span,bay.x,edition,grit,wash,trails,px);
			float lip=(1.-smoothstep(.005,.213+px,abs(jamb)))*resolved;
			ink*=max(.16,1.-(use_marks.x*.44+use_marks.y)*(1.-pane)-.27*lip);
			float shadow=pane*(1.-smoothstep(.031,.28+px,max(.0,jamb)));
			light*=1.-shadow*.37*resolved;
			rough-=use_marks.z*.174*(1.-pane);
			float distance_to_bar=min(abs(uv.x-.5)*bay.x,abs((1.-uv.y)*bay.y-2.22));
			float bar=brume_strip(distance_to_bar,.033,px)*pane*resolved;
			bar*=smoothstep(117.,164.,length(VERTEX));
			ink=mix(ink,vec3(.021,.018,.016),.74*bar);
			light*=1.-.87*bar;
		}
		metal = .14*pane;
		relief = tilt*.72;
		occlusion = .26*pane+.18*eave+.21*damp+.24*contact;
		if (near>0.) {
			vec2 rate_n = vec2(.64,-.64);
			vec2 n = textureGrad(ashlar_n,metres*rate_n+property,mdx*rate_n,mdy*rate_n).rg;
			relief += (n-.5)*near*.55*(1.-pane);
		}
	} else {
		bool service = annex<-.5 && metres.y<4.;
		bool shop = metres.y < 4. && annex<.5 && !service;
		vec2 n = round(span / vec2(service ? 4.16 : (shop ? 3.25 : pitch),4.));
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
		vec2 gauge = vec2(1.,-1.)*(cut_stone ? .365 : .815);
		// Slight settlement of the beds over a longer run. Stay in the
		// address frame through every origin change and mesh transition.
		vec2 uv = metres*gauge+fract(seed);
		uv += vec2(.009*(stain-.5),.022*(soot-.5)+.008*(grit-.15))*mid;
		vec2 dx=mdx*gauge;
		vec2 dy=mdy*gauge;
		vec3 bed_ray=vec3(-dot(VIEW,right),dot(VIEW,up),dot(VIEW,NORMAL));
		vec3 face;
		if (cut_stone) {
			if(finish_detail)uv=brume_bed_uv(ashlar,uv,dx,dy,bed_ray,px,true);
			face = textureGrad(ashlar,uv,dx,dy).rgb;
			relief = textureGrad(ashlar_n,uv,dx,dy).rg-.5;
			rough = textureGrad(ashlar_r,uv,dx,dy).r;
		} else {
			if(finish_detail)uv=brume_bed_uv(brick,uv,dx,dy,bed_ray,px,false);
			face = textureGrad(brick,uv,dx,dy).rgb;
			relief = textureGrad(brick_n,uv,dx,dy).rg-.5;
			rough = textureGrad(brick_r,uv,dx,dy).r;
		}
		BrumeBond bond=brume_bond(uv,face,cut_stone,property,px,grit,stain);
		face *= cut_stone ? vec3(1.94,2.38,3.35) : vec3(5.65,9.7,11.5);
		face *= bond.tint;
		ink *= .71+.32*stain+1.49*grit;
		ink *= mix(vec3(.83),min(face,vec3(2.61)),mid*.92);
		relief+=bond.tilt;
		rough = clamp(rough*.73+.29-.16*stain-.085*bond.porosity,.39,.98);
		h = grit*.007*near;
		float exposed_bed=1.;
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
			exposed_bed-=plaster;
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
		// Projecting oriels have a physical semicircular arch at 2.59 m.
		bool square = shop || (annex<.5 && !mill && !lancet && fract(seed*.0247)<.29);
		if (square && !shop) spring = 3.21;
		if(service){
			// Delivery courts have small recessed workroom lights. Keep
			// blind bays between them, with worn brick down to the flags.
			spring = 2.47;
			square = room.x<.51;
			radius = min(.62,bay.x*.152);
			sill = 1.14+.35*room.y;
			if(room.x<.19) {sill=5.;spring=-1.;}
			ink *= .81+.21*smoothstep(.37,2.45,metres.y);
		}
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
		float frame=max(max(surround,key),trim);
		exposed_bed*=1.-frame;
		relief *= near*1.85*(1.-frame*.94);
		h+=bond.height*exposed_bed;
		occlusion+=bond.cavity*exposed_bed*.31;
		h += (.036*surround-.045*aperture-.019*pane+.019*key-.009*chip)*near;
		// Window muntins and a transom. Fade fine bars into the glass.
		float lift = shop ? 0. : smoothstep(.921,.999,room.y)*.365;
		float bar = (shop ? 2.48 : 1.88)+lift;
		float vertical = brume_strip(sash_p.x,.035,footprint.x);
		float horizontal = brume_strip(sash_q.y-bar,.047,footprint.y);
		float sash = max(max(vertical,horizontal),cover(-inside-.067,px));
		float pane_row = (sash_p.y-min(lift,max(.0,sash_p.y-sill))-.16)*1.82;
		float lattice = max(brume_strip(sash_p.x-radius*.53,.019,footprint.x),
			brume_strip(fract(pane_row)-.5,.035,footprint.y*1.82));
		sash = max(sash*mid,lattice*near*.84);
		float open_gap = cover(sash_p.y-sill-lift,px)*step(.036,lift);
		sash *= 1.-open_gap;
		float glass = pane*(1.-sash)*(1.-open_gap);
		occlusion *= 1.-glass;
		float on = shop ? .24+.64*smoothstep(.30,.69,room.x) : night_watch(floor(unit),seed,room.x);
		vec3 lamp = mix(vec3(1.,.33,.071),vec3(1.,.65,.31),room.y);
		if (style == 2) lamp = mix(lamp,vec3(.48,.88,.72),.41);
		float shade = .35+.65*smoothstep(.04,.34,-max(dist,inside));
		vec3 interior = lamp*((shop ? .175 : .31)+.15*room.y)*(.46+.54*q.y/bay.y);
		if (near > .0 && pane > .0) {
			vec3 trace;
			if (shop) {
				trace = shop_bay(q,bay,ray,room,px)*lamp;
			} else {
				trace=brume_parlour(sash_q,bay,ray,room,floor(room.y*4.),on,lamp,px);
			}
			interior = mix(interior,trace,near*(shop ? .963 : .83));
		}
		float silk = (1.-smoothstep(.05,.13,radius-sash_p.x))*near;
		// A stained drip line comes from each real sill end. Wrap it across
		// the head of the bay below, then catch runoff where the pipe meets
		// the corner and where rain splashes from the footway.
		float drop = mod(sill-p.y+bay.y,bay.y);
		float wash = texture(grime,metres*vec2(1.78,.17)+fract(seed)).g;
		float sill_end = abs(p.x-(service ? .79 : .303*bay.x)+.066*(stain-.5));
		float tears = (1.-smoothstep(.013,.079+.27*wash,sill_end))*
			(1.-smoothstep(.14,.71+2.74*soot,drop))*float(id.y>.5 || (service && sill<4.));
		float splash = 1.-smoothstep(.09,1.18+1.64*stain,metres.y);
		float leak = 1.-smoothstep(.076,.21+.64*stain,corner);
		float damp = mid*clamp(.66*tears+.62*splash+.68*leak,0.,1.);
		float chalk = smoothstep(.17,.38,wash)*smoothstep(.09,.42,damp)*(1.-smoothstep(.42,.7,damp));
		float streak = smoothstep(.16,.97,.46*soot+.54*stain);
		float darken = .96-.46*streak;
		darken *= 1.-.48*(1.-smoothstep(0.,1.85,span.y-metres.y))*stain;
		darken *= 1.-.41*(1.-smoothstep(.11,2.52,metres.y))*soot;
		ink *= mix(1.,darken,mid);
		ink *= 1.-damp*vec3(.53,.42,.51);
		ink += vec3(.058,.057,.047)*chalk;
		// Films on the brick shoulders catch a broken specular reflection
		// of the lantern. Recessed lime remains absorbent even in rain.
		float water=pore_wetness(.5*damp+.47*bond.porosity);
		float sheen=near*exposed_bed*water*(.19+.83*bond.porosity);
		rough = mix(rough,.303,.60*damp+.33*sheen);
		rough = mix(rough,.818,bond.cavity*exposed_bed*.88);
		rain_gloss*=1.-.86*bond.cavity*exposed_bed;
		if(service && near>.001){
			// Narrow runs under a dripping sill, wider stains as the water
			// wicks along a bed. The blind bays have no sill to feed them.
			vec2 channel=vec2(4.82,.253);
			float trail=textureGrad(grime,metres*channel+property,mdx*channel,mdy*channel).g;
			float strands=smoothstep(.11,.29,trail+.14*stain+.23*grit);
			float flow=(1.-smoothstep(.21,.965,p.x))*float(sill<4.)*
				smoothstep(.04,.22,sill-p.y)*(1.-smoothstep(.24,.68+1.26*strands,sill-p.y))*near;
			ink*=1.-flow*(.095+.46*strands);
			rough=mix(rough,.242,flow*strands*(.34+.52*water));
			// One course of dressed plinth above the real projecting stone
			// foot. Fit the top behind the grilles and below the lowest sill.
			float lip=.923+.047*(grit-.13)+.014*(trail-.12)-metres.y;
			float plinth=smoothstep(-px,px,lip)*near;
			if(plinth>.001){
				vec2 bed_rate=vec2(.284,-.337);
				vec2 bed=metres*bed_rate+vec2(property,.647);
				vec3 blocks=textureGrad(ashlar,bed,mdx*bed_rate,mdy*bed_rate).rgb;
				vec2 worn=textureGrad(ashlar_n,bed,mdx*bed_rate,mdy*bed_rate).rg-.5;
				float moss=smoothstep(.27,.54,trail+.64*grit+.24*leak)*splash;
				vec3 granite=blocks*vec3(.283,.355,.464)*(.52+.43*soot+grit);
				granite*=mix(vec3(1.),vec3(.48,.71,.38),moss)*(1.-.47*flow*strands);
				ink=mix(ink,granite,plinth);
				rough=mix(rough,.67-.31*water+.17*moss,plinth);
				relief=mix(relief,worn*1.12,plinth);
				h-=plinth*bond.height*exposed_bed;
				occlusion-=plinth*bond.cavity*exposed_bed*.31;
				h+=.014*smoothstep(-.005-px,.026+px,lip)*near;
			}
		}
		ink = mix(ink,vec3(.017,.029,.037)+vec3(.1,.09,.062)*silk,pane);
		float exposed = smoothstep(.2,.37,grit+.17*wash)*near;
		ink = mix(ink,mix(dark,vec3(.133,.079,.041),exposed),pane*sash);
		float dirt = smoothstep(.11,.39,wash+.17*stain)*(1.-smoothstep(.03,.61,-max(dist,inside)));
		float dust = clamp(.213*stain+.68*dirt,0.,1.);
		ink = mix(ink,vec3(.043,.044,.037),dust*glass);
		// The projecting bays use the same room treatment as the flat
		// elevation. Keep reflected street light when the lamps are off.
		vec3 transmission=on*interior*(1.+.56*on);
		if(!shop)transmission=mix(on*lamp*.284,interior,near);
		vec3 reflection=brume_street(metres,ray,px,dust);
		light=(transmission*shade*(.7+.54*room.y)*(1.-dust)+reflection)*glass;
		light+=transmission*open_gap*pane*.32;
		rough = mix(rough,.122+.32*dust,glass);
		metal = .23*glass;
		// Hand-set panes have slightly different slopes and wavy reflections.
		vec2 sheet = floor(vec2((sash_q.x-.5*bay.x)*1.96/radius,pane_row+.5));
		relief = mix(relief,(hash22(sheet+room)-.5)*.074+vec2(wash,grit)*.036,glass*near);
		h += pane*sash*.023*near;
		// Even a narrow return wall can have individually resolved floors.
		// Integrate each axis independently. A distant bay keeps its stone,
		// glazing and warm lighting ratios as the bright mullions disappear.
		vec2 cycles = footprint/bay;
		float span_px = max(cycles.x,cycles.y);
		float distant = smoothstep(.093,.315,span_px);
		if (distant>0.) {
			float arch = square ? 0. : radius*(lancet ? .96 : .785);
			vec2 size = vec2(2.*radius,spring+arch-sill);
			vec2 low = vec2(.5*bay.x-radius,sill);
			vec2 holes = bay_coverage(unit-low/bay,size/bay,cycles);
			vec2 rims = bay_coverage(unit-(low-.15)/bay,(size+.30)/bay,cycles);
			float opening_area = holes.x*holes.y;
			float reveal_area = max(0.,rims.x*rims.y-opening_area);
			vec3 stock = mix(COLOR.rgb,vec3(.405,.326,.239),rendered*.34)*.745;
			stock *= .77+.23*smoothstep(.0,1.3,min(span.y-metres.y,corner));
			vec3 diffuse = mix(stock,vec3(.021,.028,.031),opening_area);
			diffuse += (vec3(.144,.111,.082)-stock)*reveal_area;
			float merged = smoothstep(.155,.57,span_px);
			vec3 lit_window = lamp*on*(shop ? .135 : .208);
			vec3 mean_light = vec3(.051,.024,.009);
			vec3 emission = (mix(lit_window,mean_light,merged)+vec3(.008,.011,.013))*opening_area;
			ink = mix(ink,diffuse,distant);
			light = mix(light,emission,distant);
			metal = mix(metal,.135*opening_area,distant);
			rough = mix(rough,.782-.29*opening_area,distant);
		}
	}
	float glaze = rain_on_wall(mat3(INV_VIEW_MATRIX)*NORMAL);
	ink *= 1.-.161*glaze;
	rough = mix(rough,min(rough,.28),.63*glaze*rain_gloss);
	NORMAL = bump_dd(VERTEX,NORMAL,h,.82);
	NORMAL = normalize(NORMAL+right*relief.x+up*relief.y);
	ALBEDO = ink;
	AO = 1.-occlusion;
	AO_LIGHT_AFFECT = .12;
	METALLIC = metal;
	horizon_surface(VERTEX,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,metal>.3?3.:1.,NORMAL,rough);
	ROUGHNESS = filtered_roughness(rough,NORMAL);
	EMISSION = light;
}
