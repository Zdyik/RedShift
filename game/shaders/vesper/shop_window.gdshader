shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/motor_probe.gdshaderinc"
#include "res://shaders/vesper/reflected_frontage.gdshaderinc"
#include "res://shaders/vesper/shop_case.gdshaderinc"
#include "res://shaders/vesper/oxide_runoff.gdshaderinc"
#include "res://shaders/vesper/recess.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"
uniform sampler2D roller_stock : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D shop_plates : source_color, filter_linear_mipmap, repeat_disable;

// Intersect a ray from the viewer with a shallow shop beyond each
// piece of glass. Fixtures at different depths slide past one another.
uniform sampler2D patina : repeat_enable, filter_linear_mipmap;
uniform sampler2D promos : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D cabinets : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D service : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D timber : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D scoring : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cabinet : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D oxide : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 ray;
varying vec2 point;
varying flat vec2 extent;
varying flat float front;
varying flat float bay;
varying flat vec3 along;
varying flat vec3 across;

void vertex() {
	mat3 axes = mat3(normalize(MODEL_MATRIX[0].xyz), normalize(MODEL_MATRIX[1].xyz), normalize(MODEL_MATRIX[2].xyz));
	extent = .5 * vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	vec4 eye = MODELVIEW_MATRIX * vec4(VERTEX, 1.);
	ray = transpose(axes) * mat3(INV_VIEW_MATRIX) * eye.xyz;
	point = VERTEX.xy * extent * 2.;
	front = NORMAL.z;
	// Express the seed within a block. Floating-origin shifts are always
	// multiples of 192 m, so stains and replacement parts stay put.
	vec2 anchor = mod(floor(MODEL_MATRIX[3].xz*8.+.2),vec2(1536.));
	bay = fract(dot(anchor,vec2(.02734375,.11328125))+COLOR.a*.71);
	along = normalize(MODELVIEW_MATRIX[0].xyz);
	across = normalize(MODELVIEW_MATRIX[1].xyz);
	if(COLOR.a > .797 && COLOR.a < .816) {
		extent.y = .5*length(MODEL_MATRIX[2].xyz);
		point = VERTEX.xz*extent*2.;
		front = NORMAL.y;
		across = normalize(MODELVIEW_MATRIX[2].xyz);
	}
}

float band(float distance_from_centre, float radius, float aa) {
	return 1.-smoothstep(radius-aa*.4,radius+aa*.6,abs(distance_from_centre));
}

// Clearance to a fitting in its receiver's local metres. A narrow contact
// and a softer shoulder share an edge, including at the rounded corners.
float seat(vec2 offset, vec2 half_size, float radius, float reach, float px) {
	float gap = length(max(abs(offset)-half_size+radius,vec2(0.)))-radius;
	return .55*(1.-smoothstep(0.,.014+px,gap))+.45*(1.-smoothstep(0.,reach+px,gap));
}

// Match the origins and non-uniform scale in Street._counter. Beyond the
// appliance feet the brushed steel remains free to reflect the shop lights.
float worktop(vec2 p, float w, float station, float px) {
	vec2 till = vec2(p.x/min(1.,w*.124),p.y+.02);
	float shade = seat(till-vec2(0.,.04),vec2(.695,.195),.008,.096,px);
	shade = max(shade,seat(till-vec2(-.989,.071),vec2(.2325,.162),.009,.06,px));
	shade = max(shade,seat(till-vec2(.817,.245),vec2(.112),.112,.128,px));
	shade = max(shade,seat(till-vec2(1.086,.298),vec2(.063),.063,.159,px));
	shade = max(shade,seat(till-vec2(.995,-.171),vec2(.076),.076,.148,px));
	// Soft offset from the plate overhang and the tall crock under the eave.
	shade = max(shade,.42*seat(till-vec2(1.109,.271),vec2(.115),.115,.087,px));
	shade = max(shade,.41*seat(till-vec2(1.03,-.212),vec2(.108),.108,.092,px));
	float gap = w*.25+.51;
	vec2 left = (p+vec2(gap,.028))/.92;
	vec2 right = p-vec2(gap,-.028);
	if (station < .1) {
		shade = max(shade,seat(left,vec2(.83,.34),.012,.172,px));
		right.x -= .592*clamp(round(right.x/.592),-1.,1.);
		shade = max(shade,seat(right+vec2(0.,.056),vec2(.217),.217,.158,px));
	} else if (station < .85) {
		shade = max(shade,seat(left+vec2(.17,0.),vec2(.4905,.255),.012,.158,px));
		shade = max(shade,seat(left+vec2(.974,-.002),vec2(.163,.197),.012,.107,px));
		shade = max(shade,seat(left-vec2(.659,.153),vec2(.2305,.23),.005,.036,px));
		shade = max(shade,seat(left-vec2(1.211,.055),vec2(.084),.084,.126,px));
		shade = max(shade,seat(vec2(abs(right.x)-.56,right.y),vec2(.555,.358),.009,.072,px));
	} else {
		shade = max(shade,seat(left,vec2(.885,.33),.012,.08,px));
		shade = max(shade,seat(right-vec2(0.,.031),vec2(1.06,.348),.012,.113,px));
	}
	return shade;
}

float rand1(vec2 q) {
	vec3 p = fract(q.xyx * vec3(.1031, .1030, .0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

// A recessed menu with a warm wash of light across milled wood. The
// illustration changes with the worktop equipment outside the window.
vec3 backdrop(vec2 h, float variant, float aa, bool back) {
	float card = variant < .3 ? 0. : (variant < .58 ? 8. : 3.);
	float planks = h.x*5.42+.067*sin(h.x*8.51+bay);
	float groove = abs(fract(planks) - .5);
	float relief = smoothstep(.017,.042+aa*3.8,groove);
	float cut = rand1(vec2(floor(planks+.5),bay));
	float grain = texture(patina,h*vec2(.66,.23)+bay).r;
	grain += .82*(texture(timber,h*vec2(.21,1.43)+bay).g-.5);
	grain *= .67+.26*cut+1.34*texture(cabinet,h*vec2(.244,.38)+bay).r;
	vec3 walnut = variant < .58 ? vec3(.29,.114,.036) : vec3(.13,.045,.057);
	float cone = exp(-1.9*abs(h.y-1.26)) * (1.+.64*cos(h.x*3.71));
	vec3 light = walnut * (.11+cone) * (.38+.88*grain) * (.24+.76*relief);
	// Dark deposits above the cooking equipment, a cleaner section
	// where the backsplash has been cut out for the menu.
	float vapour = smoothstep(.1,.81,h.y)*exp(-.94*abs(abs(h.x)-2.26));
	light *= 1.-vapour*(.68-.42*grain);
	float rail = abs(h.y+.33);
	light += vec3(.87,.34,.093)*(1.-smoothstep(.012,.024+aa,rail));
	if (back) {
		vec2 p = (h-vec2(-.16,.708)) / vec2(2.18,1.09);
		float edge = max(abs(p.x),abs(p.y));
		if (edge < .538) {
			vec2 uv = p*vec2(1.,-1.)+.5;
			vec2 offset = vec2(mod(card,3.),floor(card / 3.));
			vec2 layout=vec2(3.,4.);
			vec2 a=dFdx(uv), b=dFdy(uv);
			float footprint=max(length(a),length(b));
			float keep=min(1.,.048/max(.00001,footprint));
			vec2 guard=vec2(.008+1.42*footprint*keep);
			vec3 menu=textureGrad(promos,(offset+clamp(uv,guard,1.-guard))/layout,a*keep/layout,b*keep/layout).rgb;
			// The same letter darkens below the canopy and at the turned
			// edge, taking the colour of the lights over the service bay.
			float lip=1.-.38*smoothstep(.445,.502,edge);
			menu*=vec3(1.,.921,.79)*(.48+.19*grain+.25*cone)*lip;
			light=mix(menu,vec3(.022,.017,.012),smoothstep(.492,.502+aa,edge));
			light += vec3(.49,.236,.078)*(1.-smoothstep(.002,.007+aa,abs(edge-.527)));
		}
	}
	return light;
}

// The shelves are attached to the far and return walls of a 3.4 m deep
// display. Round the number of runs, not the hit, so slim bays have no
// partial shelf and the image never slides over the foreground glass.
// Rotate within each trade. A return seen from the left projects behind
// the right side of the glass, so it gets the complementary stock.
float adjacent_stock(float id, bool left) {
	float step_id=left ? 1. : -1.;
	if(id>=4. && id<=7.) return 4.+mod(id-4.+step_id,4.);
	if(id==1.) return left ? 8. : 11.;
	if(id==8.) return left ? 11. : 1.;
	if(id==11.) return left ? 1. : 8.;
	if(id==9. || id==10.) return 19.-id;
	if(id==0.) return left ? 2. : 3.;
	if(id==2.) return left ? 3. : 0.;
	return left ? 0. : 2.;
}
vec3 cabinet_wall(vec2 hit, float depth, float aisle, vec3 tint, float aa) {
	bool rear = depth>=3.4;
	bool food = aisle>=3.;
	float h = 2.*extent.y;
	float width = rear ? 2.*extent.x : 3.4;
	float bays = max(1.,round(width/h));
	float sx = (rear ? hit.x+extent.x : (hit.x<0. ? depth : 3.4-depth))*bays/width;
	float run = min(floor(sx),bays-1.);
	float section = run-floor(bays*.5);
	float variant = fract(aisle);
	float id = floor(variant*12.);
	if(food) id = variant<.2 ? 4. : (variant<.3 ? 7. : (variant<.58 ? 5. : 6.));
	if(!rear || section!=0.) {
		bool left=rear ? section<0. : hit.x>=0.;
		id=adjacent_stock(id,left);
		if(rear && abs(section)>1.) id=adjacent_stock(id,left);
	}
	vec2 st = vec2(sx-run,.5-hit.y/h);
	if(fract(bay*7.3+run*.67)>.48) st.x=1.-st.x;
	vec3 photo = recessed_photo(cabinets,id,st,aa*1.4/h);
	float post = min(st.x,1.-st.x)*width/bays;
	float shadow = smoothstep(.0,.126+aa,post)*smoothstep(.0,.35+aa,extent.y-abs(hit.y));
	float casing = 1.-smoothstep(.013,.029+aa,post);
	// Pool the light under each fitting. The toe, frame and two return
	// walls occupy different depths and should not glow like the stock.
	float umbra=exp2(-4.8*abs(st.x-.46)-2.*st.y);
	float lamp=1.42+umbra*1.92+.22*bay;
	vec3 stock = photo*lamp*mix(vec3(1.),tint,.24);
	stock += tint*(.008+.011*st.y);
	stock *= (.67+.33*smoothstep(.01,.33,1.-st.y))*(.83+.17*smoothstep(.0,.17,st.y));
	return mix(stock*(.54+.46*shadow),vec3(.02,.016,.014)+.035*tint,casing)*(rear ? 1. : .63);
}
vec3 interior(vec2 slope, vec3 tint, float aa, float aisle) {
	vec2 edge = abs(mix(-extent, extent, step(vec2(0.), slope)) - point) / max(abs(slope), vec2(.00001));
	float depth = min(3.4, min(edge.x, edge.y));
	vec2 hit = point + slope * depth;
	float style = floor(aisle);
	float warm = style == 3. ? .0 : fract(aisle * 3.41);
	vec3 bulb = mix(vec3(1., .57, .24), vec3(.64, .88, 1.), warm);
	vec3 light = tint * (.26 + .24 * warm);
	if (depth >= 3.4 || edge.x <= edge.y) {
		light = cabinet_wall(hit,depth,aisle,tint,aa);
		if(style==3. && depth>=3.4){
			// Keep the menu and its light well at the original depth.
			float reveal = 1.-smoothstep(1.35,1.48+aa,abs(hit.x+.16));
			light = mix(light,backdrop(hit,fract(aisle),aa,true),reveal);
		}
	} else if (hit.y > 0.) {
		float strip = abs(fract((style == 3. ? depth : hit.x) * .5) - .5);
		float light_pan = 1.-smoothstep(.045,.067+aa,strip);
		float beam = 1.-smoothstep(.005,.023+aa,abs(fract(hit.x*.4)-.5));
		if(style==3.) {
			// Penetrations for extractor ducts and inset ceiling tracks.
			float vent = abs(fract((hit.x+.36)*.68)-.5);
			float end = 1.-smoothstep(.36,.393+aa,vent);
			float slot = abs(fract(vent*29.)-.5);
			float grille = 1.-smoothstep(.074,.097+aa,abs(strip-.229));
			float mesh = smoothstep(.18,.29+aa*29.,slot);
			light_pan *= end;
			light = bulb*(.018+.062*exp(-strip*5.)+.48*light_pan);
			light *= 1.-.76*grille*(1.-mesh);
			light *= .58+.54*texture(patina,vec2(hit.x,depth)*.58).r;
		} else {
			// Recessed diffuser cassettes stop short of the return-air
			// channel. Use the virtual ceiling hit for correct parallax.
			vec2 sheet = vec2(hit.x,depth);
			float wear = texture(patina,sheet*vec2(.49,1.17)+bay).r;
			float joint = abs(fract(depth*.79)-.5);
			float lip = band(joint,.02,aa);
			float collar = band(strip-.082,.008,aa*.5);
			float louvers = band(strip-.341,.063,aa*.5);
			float vent = band(fract(depth*14.)-.5,.26,aa*14.);
			louvers *= 1.-smoothstep(.02,.06,aa);
			light_pan *= smoothstep(.039,.073+aa,joint);
			light = tint*.042+bulb*(.024+.084*exp(-strip*6.)+.86*light_pan+.063*collar);
			light *= (.63+.7*wear)*(1.-.68*lip)*(1.-.81*louvers*vent);
		}
		light *= 1.-.88*beam;
	} else {
		// Back of the display case: segmented metal trays underneath
		// the lamps, with a ventilation cut along the glass channel.
		vec2 tray = vec2(hit.x,depth);
		float pitch = abs(fract(hit.x*1.2+aisle)-.5);
		float shade = texture(patina,tray*vec2(.68,1.46)+bay).r;
		float seam = band(pitch-.5,.022,aa);
		float reflection = exp(-pitch*6.)*smoothstep(.67,2.7,depth);
		light *= (.127+.257*shade+.29*reflection)*(1.-.76*seam);
		float grille = band(fract(hit.x*12.)-.5,.24,aa*12.)*band(depth-.72,.18,aa);
		light *= 1.-.84*grille*(1.-smoothstep(.024,.061,aa));
	}
	vec2 counter = point + slope * .94;
	if (depth > .94 && counter.y < -.27 && (style == 0. || style == 3.)) {
		// Folded stainless backsplash, with lap seams and drip lines
		// immediately below the rolled return and its retaining screws.
		vec2 apron = vec2(counter.x,-counter.y-.27);
		float joint = abs(fract(apron.x*.82+bay)-.5)*1.22;
		float brush = texture(patina,apron*vec2(.37,2.61)+bay).r;
		float splash = texture(patina,apron*vec2(2.84,.51)+bay).r;
		float line = band(joint,.007,aa);
		float screw = band(length(vec2(joint-.037,apron.y-.079)),.014,aa);
		float drip = smoothstep(.19,.78,1.-splash)*exp(-apron.y*2.);
		vec3 apron_light = mix(vec3(.08,.076,.072),bulb*.33,exp(-apron.y*6.));
		apron_light *= (.69+.53*brush)*(1.-.32*drip-.57*line-.71*screw);
		light = mix(bulb*(.59+.35*brush),apron_light,smoothstep(.014,.044+aa,apron.y));
	}
	// Black glazing bars and a satin safety band on the entrance.
	float x = point.x + extent.x;
	float y = point.y + extent.y;
	float bar = abs(fract((x - 2.27) / 1.78 + .5) - .5);
	float frame = max(step(x, 2.26), smoothstep(.009, .019 + aa, bar));
	frame *= smoothstep(.029, .049 + aa, abs(y - 2.43));
	if(style==3. && x>2.27) frame = 1.;
	if (x < 2.26 && abs(y - 1.32) < .074) {
		float frost=smoothstep(.011,.024+aa,abs(fract(x*7.)-.5));
		light=mix(light,vec3(.164,.155,.142)+tint*.084,.56*frost);
	}
	return light * mix(.04, 1., frame);
}

// The opposite side of the street has its own address and spelling. Trace
// one reflected ray into the live shop register, including after a rebase.
// The broad sky and upper windows use the existing six-view city capture.
vec3 across_avenue(vec3 world,vec3 r,vec3 normal,float eye,float aa,float mist){
	bool ns=abs(normal.x)>abs(normal.z);
	vec3 axis=ns?world:world.zyx;
	vec3 d=ns?r:r.zyx;
	float lod=clamp(1.03+3.6*mist+log2(1.+aa*57.),.9,4.74);
	vec3 street=motor_face(motor_market,r,lod)*.47;
	float top=1.-smoothstep(.13,.55,r.y);
	street*=.14+.86*top;
	if(abs(d.x)<.29 || abs(mod(axis.x+96.,192.)-96.)>17. || world.y>4.9)return street;
	float wall=axis.x-(mod(axis.x+96.,192.)-96.)+sign(d.x)*12.33;
	float hit=(wall-axis.x)/d.x;
	if(hit<6. || hit>74.)return street;
	float y=world.y+hit*d.y;
	if(y<.15 || y>8.)return street;
	float along_metres;
	ivec2 index=frontage_index(ns,d.x,wall,axis.z+hit*d.z,along_metres);
	if(index.y<0)return street;
	vec4 rack=texelFetch(sign_map,index,0);
	if(rack.z<.1 || rack.w<.0)return street;
	vec3 ink=texelFetch(sign_map,index+ivec2(0,1),0).rgb;
	float x=along_metres-rack.x;
	float dy=y-rack.y-.13-rack.z*.125;
	float spread=aa*(1.+hit/max(.5,eye));
	vec2 uv=vec2(x,-4.*dy)/rack.z+.5;
	float rim=max(abs(uv.x-.5),abs(uv.y-.5));
	if(rim>.62 || rack.w>31.5)return street;
	float mip=clamp(log2(max(2.,spread*1024./rack.z))+mist*2.,1.,5.);
	vec2 guard=(1.+exp2(mip)*1.2)/vec2(1024.,256.);
	vec2 cell=vec2(mod(rack.w,4.),floor(.25*rack.w));
	vec3 shot=shop_case(rack.w)?case_image(shop_plates,rack.w,uv,mip):
		textureLod(shop_plates,(cell+clamp(uv,guard,1.-guard))/vec2(4.,8.),mip).rgb;
	float fade=(1.-smoothstep(.448,.51+min(.11,spread*.5),rim))*(1.-smoothstep(52.,74.,hit));
	return mix(street,shop_print(shot*(shop_case(rack.w)?1.84:1.39),ink),fade);
}

void fragment() {
	float aa = clamp(length(fwidth(point)),.0006,.2);
	float detail = 1.-smoothstep(.013,.066,aa);
	float dirt = texture(patina, point * vec2(.33, .24) + bay).r;
	vec3 surface = vec3(.018, .027, .039);
	vec3 glow = vec3(.0);
	float matte = .23;
	float metal = .36;
	float shade = 0.;
	vec2 tilt = vec2(0.);
	RADIANCE=vec4(.0);
	if (front > .5) {
		if (COLOR.a > .95) {
			// A roll shutter or an equipment grille.
			vec2 xy = point+extent;
			float scrape = texture(scoring,point*vec2(.63,1.76)+bay).r;
			float bruise = length((xy-vec2(extent.x*(.4+1.13*bay),.45))*vec2(1.,2.1));
			float dent = 1.-smoothstep(.042,.37,bruise);
			if (COLOR.a < .99) {
				vec2 opening = point/extent*vec2(.5,-.5);
				float recess = smoothstep(.426,.495,max(abs(opening.x),abs(opening.y)));
				vec3 fan = recessed_photo(service,8.+floor(bay*4.),opening+.5,aa);
				surface = mix(fan*.93,vec3(.093,.117,.131),recess);
				matte = mix(.63,.37,recess);
			} else {
				// One press run across the whole door. The last two slats
				// take the handle dents and oxide deposits without a UV seam.
				vec2 st=vec2(.5)+vec2(point.x,-point.y-.021*dent)/max(2.*extent,vec2(.001));
				float px=aa/max(.01,2.*min(extent.x,extent.y));
				float model=floor(bay*9.);
				vec3 paint=patina_face(roller_stock,model,st,px);
				float valley=1.-smoothstep(.014,.068,paint.g);
				surface=paint*(.77+.47*dirt)*(.67+.33*smoothstep(.0,.083,extent.x-abs(point.x)));
				float rib=fract((point.y+.021*dent)*10.1);
				// The lowest interlocking slats catch trolley hits and
				// splashback. Oxide collects under the rolled joint.
				float rust = smoothstep(.31,.67,1.-dirt+.24*dent+.17*(1.-rib));
				rust *= (1.-smoothstep(.05,.57,xy.y))*(.28+.72*bay);
				float ridge = valley*detail;
				surface = mix(surface,texture(oxide,xy*.53+bay).rgb,rust*.81);
				surface *= 1.-.16*ridge-.36*dent;
				surface += vec3(.24,.23,.2)*scrape*(dent+.28);
				tilt.y = -.12*ridge+dent*(rib-.5)*.87;
				matte=.34+.21*valley+.18*rust;
				glow=surface*(.048+.081*smoothstep(.0,.45,st.y));
			}
		} else if (COLOR.a > .89) {
			// Real cabinet scans, sliced along the grain. A continuous
			// panel of repeated UVs makes the same knot appear every metre.
			float board = point.x * 5.34 + bay;
			float cut = rand1(vec2(floor(board),bay));
			float edge = fract(board)-.5;
			float joint = abs(edge);
			float lip = 1.-band(.5-joint,.017,aa*5.34)*detail;
			vec2 chart = vec2(.019+.11*floor(cut*8.)+.093*(edge+.5),point.y*.734+cut);
			vec2 du = dFdx(point)*vec2(.497,.734);
			vec2 dv = dFdy(point)*vec2(.497,.734);
			vec3 oak = textureGrad(cabinet,chart,du,dv).rgb;
			vec2 fibres = textureGrad(grain_normal,chart,du,dv).rg-.5;
			float grain = clamp(.54+2.41*oak.r,.4,1.6);
			float y = point.y + extent.y;
			float stain = texture(patina,point*vec2(2.15,.43)+bay).r;
			float streak = smoothstep(.23,.73,1.-stain)*exp(-max(.0,y-.18)*3.8);
			float scuff = texture(scoring,point*vec2(.45,1.74)+bay).r;
			float damage = smoothstep(.16,.59,scuff+.38*streak)*detail;
			float replacement = smoothstep(.91,.96,cut);
			surface = mix(COLOR.rgb,oak,.45)*(.77+.38*cut);
			surface = mix(surface,vec3(.34,.18,.074),replacement*.55+damage*.4);
			surface *= (.36+.64*smoothstep(.07,.39,y))*(1.-.69*streak)*(.17+.83*lip);
			glow = mix(vec3(.218,.068,.021),vec3(.316,.152,.051),replacement);
			glow *= (.2+.8*lip)*exp((point.y-extent.y)*3.33)*grain*(.78+.41*cut);
			glow *= (1.-.51*streak)*(.74+.35*stain)+damage*.4;
			tilt = vec2(.26*sign(edge)*band(.5-joint,.042,aa*5.34),0.) + fibres*.51;
			matte = .32+.24*streak+.22*damage+.17*cut;
			metal = .08;
			// Service hatch, four rail returns, straps and the projecting
			// steel lip. Use the fascia's own X scale for the anchor plates.
			float w = extent.x*2.;
			vec2 fix = vec2(abs(point.x)*7./w,point.y-.267);
			shade = seat(fix-vec2(3.26,0.),vec2(.046),.046,.067,aa);
			fix.x -= fix.x < 1.83 ? .88 : 2.78;
			shade = max(shade,seat(fix,vec2(.071),.071,.116,aa));
			shade = max(shade,seat(fix+vec2(0.,.649),vec2(.056,.0525),.006,.038,aa));
			shade = max(shade,seat(point+vec2(w*.25+.51,.151),vec2(.645,.2165),.014,.089,aa));
			shade = max(shade,seat(vec2(abs(point.x)-w*.26,point.y+.08),vec2(.018,.445),.002,.047,aa));
			shade = max(shade,seat(vec2(abs(point.x)-w*.4,point.y-.04),vec2(.065,.51),.006,.068,aa));
			shade = max(shade,.84*(1.-smoothstep(.028,.152,extent.y-point.y)));
			shade = max(shade,.67*(1.-smoothstep(.18,.253,y)));
			// The two return screws touch timber directly. A narrow oxide
			// streak follows the grain, then pools behind the folded toe.
			float screw=abs(point.x)-(abs(point.x)<.261*w?.88:2.78)*w/7.;
			float age=fract(.71*bay+.46*step(0.,point.x)+.63*step(1.83,abs(point.x)*7./w));
			float flakes=texture(oxide,vec2(point.x*1.64,-point.y*.57)+bay).g;
			float pits=clamp(.33+.59*stain+.27*(1.-lip)+.21*damage,0.,1.);
			float vein=clamp(.63*stain+.23*cut+.17*smoothstep(.01,.11,flakes),0.,1.);
			vec3 imprint=leach_trace(screw,.267-point.y,1.06,.043,aa,vein,pits,age);
			float sill=1.-smoothstep(.14,.294,y);
			imprint=max(imprint,leach_trace(screw,.62-point.y,.48,.036,aa,vein,pits,age)*.72);
			imprint=max(imprint,vec3(.39,.88,.17)*sill*pits*(1.-smoothstep(.067,.28,abs(screw))));
			float fade=detail*(1.-smoothstep(10.,19.,length(VERTEX)));
			deposit_oxide(imprint,vein,.2+.23*sill,fade,surface,matte);
			glow*=1.-.43*imprint.y*fade;
		} else if (COLOR.a >= .816) {
			// Recessed lightbox behind the physical drink trays.
			vec2 pos = point / extent;
			float rim = smoothstep(.944,.978,max(abs(pos.x),abs(pos.y)));
			glow = COLOR.rgb * (.052 + rim*.94);
			glow += vec3(.17) * step(pos.y,.0) * step(.67,fract(2.*pos.y));
		} else if (COLOR.a > .797) {
			// Scouring runs lengthwise. Dust under equipment, wiped bare
			// steel at the pass and a patch of dark hot oil near each hob.
			// Top is tagged .807. Keep the vending glass above .816.
			float brush = texture(patina,point*vec2(.16,4.91)+bay).r;
			float heat = abs(abs(point.x)-(.5*extent.x+.47));
			float mark = length(vec2(heat*.62,point.y*1.78));
			float spots = texture(patina,point*3.14+bay).r;
			float oil = (1.-smoothstep(.31,.9,mark+spots*.21))*smoothstep(.38,.79,1.-spots+.22*dirt);
			shade = worktop(point,2.*extent.x-.16,COLOR.r,aa);
			float polish = smoothstep(.31,.51,point.y);
			vec2 cup = point-vec2(-.54-.193*bay,.38);
			float ring = band(length(cup)-.062,.004,aa)*detail*smoothstep(.12,.66,spots);
			float score = texture(scoring,point*vec2(.77,2.13)+bay).r;
			surface = mix(vec3(.34,.362,.386),vec3(.139,.083,.038),oil);
			surface *= (.62+.52*brush+.23*polish)*(1.-.31*ring);
			surface += vec3(.22)*score;
			metal = .72-.28*oil;
			matte = .22+.26*brush-.14*oil-.11*polish+.31*ring+.37*score;
			tilt = vec2(.032*(spots-.5),.076*(brush-.5)+.07*score);
			// The polished serving lip catches a blurred image of the
			// lit grill, induction rings and the printed sign above it.
			vec2 reflected=ray.xz/max(.12,-ray.y);
			float centre=.5*extent.x+.47;
			vec2 sign_hit=point+reflected*.277-vec2(0.,.118);
			float panel=1.-smoothstep(.03,.137,abs(sign_hit.y));
			glow+=vec3(.157,.073,.027)*panel*(1.-smoothstep(.41,.63,abs(sign_hit.x)))*detail;
			if(COLOR.r<.1){
				vec2 burner=point+reflected*.059-vec2(centre,-.084);
				burner.x-=.592*clamp(round(burner.x/.592),-1.,1.);
				vec2 grill=point+reflected*.187+vec2(centre,.028);
				float strip=(1.-smoothstep(.22,.36,abs(grill.y)))*(1.-smoothstep(.65,.81,abs(grill.x)));
				float coil=1.-smoothstep(.018,.106,abs(length(burner)-.151));
				glow+=vec3(.32,.062,.009)*(strip+coil)*detail;
			}
		} else if (COLOR.a > .76) {
			// Brushed fluted metal, with narrow gasket lines and an uplight
			// picked up at the base of the recessed public entrance.
			float rib = fract(point.x * 12.);
			float bevel = mix(.56, smoothstep(.08, .93, rib), 1. - smoothstep(.021, .060, aa));
			vec2 edge = extent - abs(point);
			float join = smoothstep(.003, .014 + aa, min(edge.x, edge.y));
			surface = mix(vec3(.078,.12,.16), COLOR.rgb, .11) * (.36 + .67 * bevel) * join;
			glow = COLOR.rgb * (.033 + .17 * exp(-.98 * (point.y + extent.y))) * join;
			float skirt = 1.-smoothstep(.25,.85,point.y+extent.y);
			float channel = 1.-smoothstep(.05,.31,rib);
			float runoff = texture(patina,point*vec2(2.47,.32)+bay).r;
			float stain = smoothstep(.15,.71,1.-runoff+.25*channel);
			stain *= .25+.62*skirt+.24*exp(-edge.y*2.8);
			surface = mix(surface,texture(oxide,point*.38+bay).rgb,.52*stain);
			glow *= 1.-stain*.81;
			matte = .24+.42*stain;
			tilt.x = .179*(bevel-.57);
			if (extent.x < 1.4) {
				// Mirror the upright, but not the distinct equipment on each wing.
				vec2 panel = vec2(2.81+point.x*(COLOR.a>.785 ? 1. : -1.),point.y+1.77);
				shade = seat(panel-vec2(2.74,2.98),vec2(.605,.308),.014,.14,aa);
				shade = max(shade,.87*(1.-smoothstep(1.83,1.972,panel.x)));
				shade = max(shade,.75*smoothstep(3.518,3.625,panel.x));
				shade = max(shade,.84*(1.-smoothstep(.54,.685,panel.y)));
				if (COLOR.a > .785) {
					shade = max(shade,seat(panel-vec2(2.73,2.16),vec2(.795,.27),.006,.099,aa));
					shade = max(shade,seat(panel-vec2(2.37,1.38),vec2(.285,.409),.016,.093,aa));
				} else {
					shade = max(shade,seat(panel-vec2(2.73,1.86),vec2(.565,.74),.006,.093,aa));
				}
			}
		} else {
			vec2 slope = ray.xy / max(.001, -ray.z);
			glow = interior(slope, COLOR.rgb, aa, COLOR.a * 5.);
			float fresnel = pow(1. - max(.0, dot(NORMAL, VIEW)), 3.);
			bool booth = COLOR.a >= .6 && point.x+extent.x>2.27;
			float grime = texture(patina,point*vec2(.92,.137)).r;
			float rim = min(extent.y-abs(point.y),extent.x-abs(point.x));
			float seal = smoothstep(.012,.14+aa,rim);
			glow = mix(glow, COLOR.rgb * .043, fresnel * (booth ? .24 : .88));
			glow *= (.53+.22*dirt)*(.32+.68*seal);
			if(!booth) {
				float fogged = (1.-seal)*.5+smoothstep(.53,.88,grime)*.34;
				// Dirt collects at the glass stops. Smears stay around the
				// two handles, while the rest of the pane is wiped clean.
				vec2 xy = point+extent;
				vec2 hand = vec2(abs(xy.x-1.29)-.147,xy.y-1.175);
				shade = seat(vec2(hand.x,abs(hand.y)-.259),vec2(.055),.055,.072,aa);
				shade = max(shade,seat(xy-vec2(1.29,1.125),vec2(.055,1.26),0.,.046,aa));
				shade = max(shade,seat(xy-vec2(1.29,2.525),vec2(1.09,.08),0.,.099,aa));
				shade = max(shade,seat(xy-vec2(2.33,1.255),vec2(.065,1.265),0.,.087,aa));
				shade = max(shade,seat(xy-vec2(1.29,.133),vec2(.956,.145),.008,.06,aa));
				float smear = 1.-smoothstep(.043,.242,length(hand*vec2(1.,.46)));
				float print_mask = texture(patina,xy*vec2(4.9,2.77)+bay).r;
				float jamb = band(xy.x-2.33,.156,aa);
				float bottom = 1.-smoothstep(.25,.87,xy.y);
				float crust = smoothstep(.46,.83,1.-grime+.16*print_mask);
				fogged += (.29*bottom+.22*jamb)*crust + smear*(.51-.49*print_mask);
				// Skewed glue trace from a removed notice on some doors.
				vec2 notice = xy-vec2(.51+.38*bay,1.62+.28*bay);
				notice.y += notice.x*(bay-.6)*.39;
				float stamp = max(abs(notice.x)-.143,abs(notice.y)-.102);
				float gum = (1.-smoothstep(.004,.011+aa,stamp))*step(.42,bay);
				gum *= smoothstep(.42,.83,1.-print_mask+.39*band(stamp,.012,aa));
				fogged = clamp(fogged+gum*.55,0.,.82);
				matte = .071+fogged;
				surface = mix(vec3(.022,.035,.046),vec3(.16,.19,.184),fogged);
				surface += gum*vec3(.21,.16,.079);
				tilt.x = (grime-.53)*.041+gum*.062;
				glow *= 1.-fogged*.75;
				// Rain reaches the lower glass below the projecting fascia.
				// The moving normal sits over the fixed handle and seal wear.
				if(aa<.014 && planet_weather.x+planet_weather.y>.001){
					float windward=driving_rain(mat3(INV_VIEW_MATRIX)*NORMAL);
					float open_glass=seal*(1.-.69*smoothstep(1.2,2.6,xy.y));
					vec4 drops=beaded_rain(xy+bay*17.,aa*.6,TIME,.69,open_glass*windward);
					tilt+=drops.xy*drops.z*1.26;
					matte=mix(matte,.084,drops.z);
					glow*=1.-.32*drops.z+.07*drops.w;
				}
				float eye=length(VERTEX);
				float near=1.-smoothstep(21.,46.,eye);
				if(near>.0){
					vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
					vec3 glass_normal=normalize(NORMAL+detail*(along*tilt.x+across*tilt.y));
					vec3 r=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,glass_normal);
					vec3 street=across_avenue(world,r,mat3(INV_VIEW_MATRIX)*NORMAL,eye,aa,fogged);
					float gloss=near*seal*(1.-.84*fogged);
					glow+=street*(.048+.47*fresnel)*gloss;
					RADIANCE=vec4(.025,.028,.037,.91*near);
					metal*=1.-.87*near;
				}
			} else {
				matte = .86;
				metal = 0.;
				surface = vec3(.006);
			}
		}
	}
	// Reduce both reflected and baked light locally. Fade before the
	// mountings are culled so an empty pane cannot keep their silhouettes.
	shade *= detail*(1.-smoothstep(13.,20.,length(VERTEX)));
	AO = 1.-.68*shade;
	AO_LIGHT_AFFECT = .48;
	SPECULAR = .5-.32*shade;
	ALBEDO = surface * (.7 + .65 * dirt) * (1.-.46*shade);
	ROUGHNESS = clamp(matte + .14 * dirt+.29*shade,.075,.98);
	METALLIC = metal;
	EMISSION = glow*(1.-.73*shade);
	NORMAL = normalize(NORMAL+detail*(along*tilt.x+across*tilt.y));
}
