// Rain-blackened spandrels, glazed units and light wells. All patterns are
// attached to the box itself so they survive cell reloads and origin shifts.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_room.gdshaderinc"
#include "res://shaders/relay_office.gdshaderinc"
#include "res://shaders/relay_enamel.gdshaderinc"
#include "res://shaders/vesper/plinth.gdshaderinc"
#include "res://shaders/vesper/recess.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"
uniform sampler2D compressors : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D workshops : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D elevations : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D wash : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D signs : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D scuffs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cast_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cast_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cast_r : filter_linear_mipmap, repeat_enable;
varying flat int kind;
varying flat vec3 ink;
varying flat vec2 span;
varying flat float side;
varying flat float seed;
varying flat float exposure_age;
varying flat float part;
varying flat vec3 tangent;
varying flat vec3 up;
varying vec2 meters;

void vertex(){
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	kind = int(round(COLOR.a*32.));
	exposure_age = clamp((COLOR.a*32.-float(kind))/.375,0.,1.);
	// Cut only the upper rim. Window coordinates remain level in world metres.
	if(kind == 22 && VERTEX.y > .0){
		VERTEX.y -= (VERTEX.x+.5)*(32./size.y);
	}
	// Keep the entire frustum inside the undeformed box, including its
	// shadow pass. These two sections let a whole spire share the block draw.
	if(kind == 23 || kind == 24){
		if(VERTEX.y > .0) VERTEX.xz *= kind == 23 ? .58 : .21;
	}
	bool xface = abs(NORMAL.x) > .5;
	side = 1. - abs(NORMAL.y);
	span = vec2(xface ? size.z : size.x, side > .5 ? size.y : size.z);
	meters = (vec2(xface ? -VERTEX.z*NORMAL.x : VERTEX.x*(NORMAL.z+NORMAL.y),
	                side > .5 ? VERTEX.y : VERTEX.z) + .5) * span;
	ink = COLOR.rgb;
	// The glazed face is local +Z even on the west and south elevations.
	// Use the regular weathered sheet finish on all five return faces.
	if(kind>=10 && kind<22 && NORMAL.z<.5){
		kind = 0;
		ink = vec3(.033,.043,.052);
	}
	seed = hash13(size + NORMAL*1.94 + ink*13.17 + normalize(MODEL_MATRIX[0].xyz)) * 67.;
	// The origin only ever moves by whole 192 m blocks. Repeated pieces of
	// the same gauge keep their own grain even across a rebase or LOD swap.
	vec3 local_center = mod(floor(MODEL_MATRIX[3].xyz*4.+.57),768.);
	part = hash13(local_center+exposure_age*51.2);
	// A shared rack advances 5–6 quarter-metres per unit, or 12 on a
	// refinery balcony. Both strides avoid copying the previous guard.
	if(kind==27){
		float serial=local_center.x+local_center.z+floor(local_center.y*.25);
		part=(mod(serial,9.)+.5)/9.;
	}
	tangent = xface ? -normalize(MODELVIEW_MATRIX[2].xyz)*NORMAL.x : normalize(MODELVIEW_MATRIX[0].xyz)*NORMAL.z;
	up = normalize(MODELVIEW_MATRIX[1].xyz);
	if(kind == 22 && NORMAL.y > .5){
		NORMAL = normalize(vec3(32./size.y,1.,0.));
	}
	if((kind == 23 || kind == 24) && side > .5){
		NORMAL.y = kind == 23 ? .21 : .395;
		NORMAL = normalize(NORMAL);
	}
}

// Thin details converge to their pixel coverage before they become subpixel.
float line_aa(float d, float radius, float px){
	return (1. - smoothstep(max(0., radius-.5*px), radius+.5*px, d)) * min(1., 2.*radius/px);
}

// Twelve full-bleed photographs. Compute derivatives before clamping, and
// reserve the filter radius of the coarser trilinear level at every seam.
vec3 blade_print(vec2 chart, int slot){
	vec2 layout_size = vec2(6.,2.);
	vec2 texels = vec2(textureSize(signs,0))/layout_size;
	vec2 dx = dFdx(chart)*texels, dy = dFdy(chart)*texels;
	float last = max(0.,floor(log2(min(texels.x,texels.y)))-4.);
	float lod = clamp(log2(max(1.,.84*max(length(dx),length(dy)))),0.,last);
	vec2 margin = 1.5*layout_size/vec2(textureSize(signs,int(ceil(lod))));
	vec2 tile = vec2(float(slot%6),float(slot/6));
	return textureLod(signs,(tile+clamp(chart,margin,1.-margin))/layout_size,lod).rgb;
}
// The neighbouring block is represented by a virtual plane behind the
// mirror. Parallax is tied to the observer instead of sliding with the rain.
vec3 city_glass(vec2 p, vec3 ray, vec2 bend, vec3 tint, float offset){
	vec2 reflected = p + (ray.xy+bend)*(36./max(.14,ray.z));
	vec2 grid = reflected/vec2(3.7,4.);
	vec2 px = clamp(fwidth(grid),vec2(.001),vec2(1.));
	vec2 border = abs(fract(grid)-.5);
	vec2 mask = 1.-smoothstep(vec2(.39,.31)-px*.52,vec2(.39,.31)+px*.52,border);
	vec2 room = hash22(floor(grid)+offset);
	float detail = 1.-smoothstep(.17,.72,max(px.x,px.y));
	float window = mask.x*mask.y*smoothstep(.55,.94,room.x);
	vec3 lit = mix(vec3(1.,.48,.18),vec3(.52,.84,1.),room.y);
	// Reflected silhouettes span many panes. Keep each run of mullions and
	// the crown attached to the virtual neighbour as the observer moves.
	float bay = (reflected.x+offset)/41.;
	float wing = hash11(floor(bay)+offset);
	float level = reflected.y-27.-145.*wing;
	float roof = smoothstep(-4.,2.,level);
	float tower = smoothstep(.02,.09,min(fract(bay),1.-fract(bay)));
	float neon = line_aa(abs(fract(bay)-.19)*41.,.38,px.x*3.7)*smoothstep(.56,.71,wing);
	vec3 block = (lit*window*.26+neon*tint*.48)*detail + vec3(.011,.017,.021);
	vec3 sky = vec3(.058,.092,.149)*(.69+.49*wing);
	return mix(sky,block,tower*(1.-roof));
}
void fragment(){
	vec2 px = max(vec2(.001), fwidth(meters));
	float footprint = max(px.x, px.y);
	float near = 1. - smoothstep(.055, .31, footprint);
	vec2 uv = meters / span;
	vec2 edge = min(meters, span-meters);
	vec3 c = ink;
	vec3 glow = vec3(0.);
	float metal = .32;
	float rough = .47;
	float occlusion = 1.;
	float range_fade = smoothstep(85.,380.,length(VERTEX));
	if(kind == 7 || kind == 9){
		float pulse = kind == 9 ? .3 + 8.*smoothstep(.91, .97, sin(TIME*3.+seed)) : 2.65;
		glow = (ink + vec3(.031))*pulse;
	} else if(kind >= 10 && kind < 22){
		// The 1:3 paper fits between two wider ventilation rails. Let the
		// diffuser fall off under the gasket without tinting the print.
		vec2 trim = vec2(.07,.41);
		vec2 chart = (meters-trim)/(span-2.*trim);
		vec3 print_color = blade_print(vec2(chart.x,1.-chart.y),kind-10);
		vec2 inner = edge-trim;
		vec2 coverage = smoothstep(-.5*px,.5*px,inner);
		float glass = coverage.x*coverage.y;
		float rim = min(inner.x,inner.y);
		float seal = line_aa(abs(rim+.014),.018,footprint);
		float glass_edge = 1.-smoothstep(.0,.29+footprint,rim);
		float crest = line_aa(abs(rim+.046),.012,footprint);
		float louvre = line_aa(abs(fract(meters.x*8.)-.5)*.125,.026,px.x);
		louvre *= line_aa(abs(edge.y-.223),.079,px.y)*smoothstep(.21,.33,edge.x);
		float hinge = line_aa(length(edge-vec2(.127,.194)),.034,footprint);
		vec3 casing = vec3(.072,.083,.091)*(1.-.77*seal-.59*louvre)+vec3(.15)*crest+vec3(.22)*hinge;
		float grazing = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
		float age = .16+.82*exposure_age;
		float output_gain = (1.82-.37*age+.18*part)*(1.-.32*glass_edge-.34*grazing);
		float peak = max(print_color.r,max(print_color.g,print_color.b));
		vec3 diffuser = print_color*output_gain/(1.+.29*peak);
		vec3 reflection = vec3(.007,.011,.016)*(1.+grazing);
		rough = .46;
		float deposits = 0.;
		if(near > .0){
			vec2 plate = meters+part*vec2(3.9,-7.1);
			sheet_finish(plate,near*(1.-glass),max(hinge,max(crest,louvre)),VERTEX,casing,NORMAL,rough);
			// Runoff starts at the cap. Mineral residue is strongest where
			// the rain pools in the lower channel, leaving clear glass above.
			float drip = texture(scuffs,plate*vec2(1.76,-.14)).r-.5;
			float grime = texture(scuffs,plate*vec2(.46,-.29)).r;
			float sill = 1.-smoothstep(.0,.38+.71*grime,meters.y-trim.y);
			float streak = smoothstep(.51,.86,grime+drip*.74);
			float seep = (1.-smoothstep(.0,1.67,span.y-trim.y-meters.y))*streak;
			deposits = near*age*clamp(.63*seep+.25*streak+.57*sill+.37*glass_edge,.0,1.);
			vec2 bend = (chart-.5)*.021+vec2(drip*.049,(grime-.5)*.019);
			vec3 ray = vec3(-dot(VIEW,tangent),-dot(VIEW,up),max(.001,dot(VIEW,NORMAL)));
			reflection += near*(.29+.89*grazing)*city_glass(meters,ray,bend,ink,seed);
			NORMAL = normalize(NORMAL+(tangent*bend.x+up*bend.y)*near*glass);
		}
		glow = glass*(diffuser*(1.-.38*deposits)+reflection*(1.-.57*deposits));
		c = mix(casing,vec3(.013,.017,.021)+.055*print_color+vec3(.036)*deposits,glass);
		rough = mix(rough,.14+.36*deposits,glass);
		metal = mix(.54,.016,glass);
		occlusion = 1.-.47*seal-.32*louvre;
	} else if(kind == 26 && side > .5 && span.x>4.){
		// Fluted transoms above the shopfronts. Each pair of units shares
		// either a lit workbench or the closed return-air grille behind it.
		vec2 f = vec2(meters.x/2.025,uv.y);
		float mullion = abs(fract(f.x+.5)-.5)*2.025;
		float unit_no=floor(f.x*.5);
		vec2 lease = hash22(vec2(unit_no,seed+part));
		float louvre = step(.71,lease.x);
		float rail = line_aa(abs(meters.y-span.y*.75),.03,px.y);
		float frame = max(rail,max(line_aa(mullion,.058,px.x),line_aa(edge.y,.095,px.y)));
		float filter_width = max(.003,px.x);
		float flute = cos(meters.x*115.)*(1.-smoothstep(.01,.045,filter_width));
		float bench = smoothstep(.22,.31,f.y+.06*flute-.26*lease.x);
		float slat = line_aa(abs(fract(meters.y*7.8)-.5)/7.8,.032,px.y);
		float tube = line_aa(abs(meters.y-span.y*.87),.054,px.y);
		float light = (.17+.78*lease.y)*(.19+.33*bench+.21*f.y+.14*flute+.89*tube);
		vec3 warmth = mix(vec3(1.,.62,.34),vec3(.5,.74,1.),smoothstep(.36,.63,lease.y));
		vec3 lamp = mix(warmth,ink,.33);
		glow = lamp*light*(1.-frame)*(1.-louvre)*(.49+.14*lease.x);
		// The glass remains fixed. A shallow workbench behind each pair
		// moves in parallax, with a different trade behind each neighbour.
		float trade=mod(floor(part*9.)+unit_no*5.,9.);
		vec2 eye=vec2(dot(VIEW,tangent),dot(VIEW,up));
		vec2 slope=clamp(eye/max(dot(VIEW,NORMAL),.18),vec2(-2.),vec2(2.));
		vec2 back=vec2(fract(f.x*.5),f.y)-slope*.34/vec2(4.05,span.y);
		vec2 photo_uv=vec2(back.x, .5-(back.y-.5)*span.y/3.27);
		photo_uv.x+=flute*.003;
		vec3 goods=patina_face(workshops,trade,photo_uv,footprint*.34);
		float well=smoothstep(-.056,.079,min(back.x,1.-back.x));
		vec3 lit=goods*mix(vec3(1.),lamp,.23)*(.88+.81*lease.y)*(.38+.62*well);
		float visible=(1.-frame)*(1.-louvre);
		glow=glow*.47+visible*(lit*(.87+.13*flute)+.027*lamp);
		c = mix(vec3(.012,.025,.029),vec3(.081,.094,.12)*(.24+.86*slat),louvre);
		c = mix(c,vec3(.05,.056,.061),frame);
		rough = mix(.22+.095*flute,.47,max(frame,louvre));
		metal = .04+.53*max(frame,louvre);
		occlusion = .57+.43*smoothstep(.03,.27,min(mullion,edge.y));
		if(near>.0){
			// Dirt collects on the bottom seal. Leaks trace one side of
			// a mullion and interrupt the glow of the frosted glass.
			float smudge = texture(scuffs,meters*vec2(.98,-.29)+part).r;
			float dirt = 1.-smoothstep(.0,.27+.25*smudge,meters.y);
			float leak = 1.-smoothstep(.02,.12+.18*smudge,mullion);
			float dust = (dirt+.62*leak)*smoothstep(.32,.81,smudge+.25*lease.x)*near*exposure_age;
			c *= 1.-.44*dust;
			glow *= 1.-.63*dust;
			rough += dust*.23;
		}
	} else if(kind == 27 && side > .5 && span.x>span.y){
		// The square guard sits to the left of a separate service strip.
		// Preserve its aspect ratio even on the taller rooftop units.
		float id=floor(part*9.);
		vec2 local=vec2(meters.x,span.y-meters.y)/span.y;
		float aa=min(.36,footprint/span.y);
		vec3 motor=patina_face(compressors,id,local,aa);
		float jamb=smoothstep(.993-aa,1.001+aa,local.x);
		float casing=line_aa(abs(local.x-1.),.01,aa);
		float rim=min(edge.x,edge.y);
		float shade=smoothstep(.0,.044+footprint,rim);
		float stain=texture(scuffs,meters*vec2(.91,-.35)+part).r;
		float brine=near*exposure_age*smoothstep(.31,.78,stain+.13*part)*(1.-smoothstep(.0,.48,uv.y));
		float recess=1.-smoothstep(.024,.113,motor.g);
		vec3 paint=ink*(.61+.63*stain);
		c=mix(motor*(.89+.33*ink),paint,jamb);
		c=mix(c,vec3(.16,.057,.027)*(.4+.69*stain),brine*.71);
		c*=(.52+.48*shade)*(1.-.71*casing);
		vec2 lamp_position=vec2(span.x-(span.x-span.y)*.54,span.y*.78);
		vec2 d=abs(meters-lamp_position);
		float tick=line_aa(d.x,.049,footprint)*line_aa(d.y,.016,footprint);
		glow=c*vec3(.18,.21,.25)+vec3(1.,.47,.12)*tick*jamb;
		occlusion=(.68+.32*shade)*(1.-.41*recess*(1.-jamb));
		metal=mix(.42-.26*recess,.49,jamb);
		rough=.36+.25*recess+.19*brine;
	} else if(kind == 0 || kind == 8 || side < .5 || kind >= 23){
		// Only a glass wall takes its tint from the tenants. Sheet roofs
		// are weathered zinc even over a red or turquoise shop sign.
		bool roof = side < .5 && kind != 0 && kind != 8 && kind < 23;
		if(roof) c = vec3(.064,.08,.095)+ink*.009;
		// Cut complete sheets to fit the opening instead of ending on an
		// orphaned screw or a sliver of sheet at the right-hand corner.
		vec2 panel = span / max(vec2(1.),round(span/vec2(1.85,.89)));
		vec2 tile = meters/panel;
		vec2 q = fract(tile);
		vec2 joint = min(q,1.-q)*panel;
		vec2 fitting = hash22(floor(tile)+part*41.);
		vec2 chart = meters + vec2(8.1,-7.7)*part;
		float tooth = texture(scuffs, chart * .32).r;
		float replacement = smoothstep(.885,.96,fitting.x)*exposure_age;
		float age = exposure_age*(1.-.91*replacement);
		float gauge = .008+.006*fitting.y;
		float seam = max(line_aa(joint.x,gauge,px.x),line_aa(joint.y,gauge,px.y));
		float lip = line_aa(abs(joint.y-.029),.01,px.y);
		float soot = .5;
		if(near > 0.) soot = mix(soot, vnoise2(chart*vec2(2.61,.32)+seed), near);
		c *= (.61+.39*soot+.15*fitting.y)*(1.-.85*seam)+.21*lip;
		c *= .69+.74*tooth;
		c = mix(c,c*vec3(.7,.89,.98)+vec3(.017,.025,.033),replacement*near);
		float trim = max(line_aa(edge.x,.018,px.x),line_aa(edge.y,.018,px.y));
		c += vec3(.093,.108,.12)*trim*(.53+.83*tooth);
		if(kind == 8 && side > .5){
			float slat = smoothstep(.29,.7,fract(meters.y*5.5));
			c *= mix(.57,.18+.81*slat,1.-smoothstep(.042,.19,px.y));
		}
		rough = .18+.29*soot+.21*tooth-.13*trim;
		float varnish = kind == 0 || kind == 8 ? .065 : .58;
		metal = mix(varnish,.78,trim);
		if(near > .001){
			// Exposed fasteners have a seating recess. Narrow bars use a
			// single bent section and cannot carry two rows of fasteners.
			float fastened = step(.26,min(panel.x,panel.y));
			vec2 anchor = vec2(.071,.063)+.009*(fitting-.5);
			float hole = length(joint-anchor);
			float stud = line_aa(hole,.023,footprint)*fastened;
			float pin = line_aa(hole,.009,footprint)*fastened;
			c = mix(c,vec3(.30,.34,.37),stud*near);
			c *= 1.-.85*pin*near;
			metal = mix(metal,.84,clamp((stud+seam*.69)*near,0.,1.));
			float exposed = max(seam,trim);
			if(side>.5){
				// The folded return catches light on one side only. Old paint
				// breaks first at high points, leaving the flat field intact.
				float loss = smoothstep(.47,.86,soot*.46+tooth*.45+age*.23);
				vec2 fold = (1.-smoothstep(vec2(.0),vec2(.021+loss*.022)+px*.55,joint))*sign(q-.5);
				float curled = max(abs(fold.x),abs(fold.y));
				float chip = curled*loss*age;
				c += vec3(.136,.126,.11)*chip;
				metal = mix(metal,.73,chip);
				NORMAL = normalize(NORMAL+(tangent*fold.x+up*fold.y)*near*(.35+.16*loss));
				exposed = max(chip,exposed);
				// Only a leaking upper fixing leaves an oxide tail below.
				// Its width and concentration diminish towards the bottom.
				float depth = panel.y*(1.-q.y)-anchor.y;
				float tail = smoothstep(-.04,.035,depth)*(1.-smoothstep(.0,.13+.72*fitting.y,depth));
				float drift = (tooth-.52)*.057+(soot-.5)*.049;
				float channel = abs(joint.x-anchor.x+drift);
				float streak = 1.-smoothstep(.0,.019+.093*tail+px.x*.37,channel);
				float stain = smoothstep(.33,.7,soot+.17*sign(q.x-.5))*tail*streak*age*fastened;
				float lip_dirt = (1.-smoothstep(.004,.044+.21*soot,joint.y))*age;
				c *= 1.-.36*lip_dirt*near;
				c = mix(c,c*vec3(.54,.31,.21)+vec3(.154,.048,.011),stain*near);
				occlusion *= 1.-near*(.39*seam+.28*lip_dirt);
				rough += (stain*.25+lip_dirt*.16)*near;
			}
			sheet_finish(chart,(.48+.52*age)*near,exposed,VERTEX,c,NORMAL,rough);
			if(kind==0 && side>.5 && abs(span.y-9.1)<.01 && span.x>70.){
				street_plinth(meters-vec2(.0,.22),exposure_age,footprint,tangent,up,c,rough,metal,NORMAL);
			}
		}
		if(roof){
			float standing = line_aa(abs(fract(meters.x/4.6)-.5)*4.6,.078,px.x);
			float run = line_aa(abs(fract(meters.y/9.3)-.5)*9.3,.094,px.y);
			float ribs = max(standing,run);
			c *= .76+1.56*ribs;
			rough = mix(rough,.23,1.-ribs);
		}
		glow = c*vec3(.09,.14,.22);
	} else {
		bool factory = kind == 2;
		bool office = kind == 3 || kind == 22;
		bool home = kind == 5 || kind == 6;
		// Local room axes and inset dimensions, in metres.
		float pitch = factory ? 5.3 : (office ? 2.97 : (kind == 6 ? 3.26 : 3.76));
		vec2 lease = hash22(vec2(seed,span.y+33.));
		vec2 bay = vec2(span.x/max(1.,round(span.x/pitch)),4.);
		vec2 cell = meters/bay;
		vec2 index = floor(cell);
		vec2 q = fract(cell);
		vec2 rim = min(q,1.-q) * bay;
		// Envelope specification changes by tenant zone, not random panes.
		float zone = hash12(vec2(floor(index.y/(factory ? 3. : 5.)),seed));
		float suite = home ? 2. : (factory ? 4. : 3.);
		vec2 address = vec2(floor((index.x+floor(seed))/suite),index.y);
		vec2 tenant = hash22(address+seed);
		vec2 room = hash22(index+21.+seed*1.75);
		// Mixed-use leases span many bays and floors. A two-storey restaurant,
		// a closed office suite and a row of flats have different sill lines.
		vec2 parcel = hash22(floor(address/vec2(2.,3.))+seed*2.73);
		// A maintenance crew refits a suite, not a random set of panes.
		// Keep the surviving stone separate from the new aluminium trim.
		float refit = smoothstep(.85,.95,tenant.y)*step(.32,parcel.x)*near;
		float age = exposure_age*(1.-.84*refit);
		vec2 cut = office ? vec2(.095,.29) : (home ? vec2(.47,.73) : vec2(.21,.54));
		if(factory) cut = vec2(.53+.31*zone,.78+.46*zone);
		if(kind == 4) cut = vec2(.63,.37);
		if(!factory) cut += vec2(.18,.21)*smoothstep(.52,.83,zone);
		if(!office && !factory) cut += vec2(.18,.19)*(lease.x-.56)+vec2(.07,.32)*(parcel.y-.5);
		if(office) cut += vec2(.0,.53)*smoothstep(.41,.83,lease.x);
		cut += near*((room-.5)*vec2(.015,.012)+vec2(.042,.048)*refit);
		if(kind == 6){
			float arch = clamp((.5-rim.x/bay.x)*2.8,.0,1.);
			cut.y += step(.5,q.y)*(.73-.88*sqrt(1.-arch*arch));
		}
		vec2 opening = smoothstep(cut-.5*px,cut+.5*px,rim);
		opening = mix(opening,1.-2.*cut/bay,smoothstep(bay*.34,bay*.82,px));
		// Trace across the depth of the window reveal first. The room and
		// blind recede behind the masonry, and the sill occludes low views.
		vec3 ray = vec3(-dot(VIEW,tangent),-dot(VIEW,up),max(.001,dot(VIEW,NORMAL)));
		float depth = office ? .077 : (home ? .28 : .17);
		vec2 sash = q*bay+ray.xy*(near*depth/max(.19,ray.z));
		vec2 recess = min(sash,bay-sash)-cut;
		vec2 back = smoothstep(-.5*px,.5*px,recess);
		float outer = opening.x*opening.y;
		float jamb = outer*(1.-back.x*back.y)*near;
		float joint = abs(sash.x-.5*bay.x);
		float frame = line_aa(joint,.042,px.x)*step(.17,lease.y);
		float lintel = line_aa(abs(bay.y-sash.y-cut.y-.48),.036,px.y);
		if(office || factory || kind == 4 || zone>.73) frame = max(frame,lintel);
		if(factory) frame = max(frame,line_aa(abs(joint-.91),.055,px.x));
		float pane = (outer-jamb)*(1.-frame);
		float rebate = min(rim.x-cut.x,rim.y-cut.y);
		float reveal = smoothstep(.0,.19,rebate);
		float seam = max(line_aa(rim.x,.026,px.x),line_aa(rim.y,.036,px.y));
		float drip = .61;
		if(near > 0.) drip = mix(drip, vnoise2(meters*vec2(2.81,.15)+seed),near);
		vec3 cladding = vec3(.068,.087,.106)+ink*.026;
		if(office) cladding = vec3(.148,.175,.201);
		if(kind == 6) cladding = vec3(.237,.119,.054);
		if(kind == 5) cladding = vec3(.17,.197,.184);
		if(kind == 4) cladding = vec3(.08,.045,.096)+ink*.04;
		if(factory) cladding = vec3(.174,.106,.072);
		cladding *= mix(vec3(.73,.81,.94),vec3(1.24,1.09,.96),zone);
		cladding *= (.57+.58*lease.y)*mix(vec3(.77,.85,.87),vec3(1.22,1.08,.93),parcel.y);
		cladding = mix(cladding,cladding*.57+vec3(.065,.088,.105),refit);
		float spill = max(0.,1.-meters.y/4.);
		cladding *= 1.-jamb*.65-.26*(1.-smoothstep(.0,1.3,edge.x));
		cladding *= (.52+.59*drip+.21*hash12(index+seed))*(1.-.76*seam);
		float gasket = line_aa(abs(rebate+.049),.032,footprint);
		cladding *= 1.-.73*gasket;
		float fold = line_aa(abs(rebate+.1),.021,footprint);
		cladding += vec3(.14,.165,.18)*fold*(1.-.67*age*drip);
		// A folded sill highlights the horizontal joint and throws a narrow
		// shadow underneath. Green-black run-off is strongest at both ends.
		float sill = q.y*bay.y-cut.y+.12;
		float lip_width = 1.-smoothstep(.0,.15,max(.0,cut.x-rim.x));
		float under = smoothstep(-.34,-.08,sill)*(1.-smoothstep(-.08,.0,sill))*near*lip_width;
		float scale = smoothstep(.17,.26,footprint);
		float flashing = line_aa(abs(sill),.041,px.y)*lip_width*(1.-scale);
		cladding = cladding*(1.-.67*under)+vec3(.15,.16,.18)*flashing*(1.-.51*age*drip);
		// Mechanical floors are grouped by use and vent to the outside.
		float riser = step(10.,span.x)*step(6.5,mod(index.x+floor(seed),8.));
		float period = factory ? 5. : (office ? 12. : 9.);
		float service = step(31.,span.y)*step(period-1.,mod(index.y+floor(seed*.26),period));
		float louvre = max(riser,service);
		// Precast panels have diffuse lime bloom visible even when the
		// little chips are too small to resolve. Offset the cast at joints.
		float readable = 1.-smoothstep(.23,.69,footprint);
		if(readable>0. && (pane<1. || louvre>.0)){
			vec2 sheet_uv = meters*vec2(.206,-.164)+room*.84;
			vec3 chalk = textureGrad(wash,sheet_uv,dFdx(meters)*vec2(.206,-.164),dFdy(meters)*vec2(.206,-.164)).rgb;
			cladding *= mix(vec3(1.),clamp(chalk/vec3(.272,.267,.247),.42,1.61),.68*readable);
		}
		float coarse = smoothstep(.16,.6,footprint);
		float slat = line_aa(abs(fract(meters.y/.27)-.5)*.27,.046,px.y);
		cladding = mix(cladding,cladding*(.22+mix(slat,.32,coarse))*(.61+.39*reveal),louvre*pane);
		if(louvre*pane*readable>.0){
			vec2 hatch = (sash-cut)/max(vec2(.5),bay-2.*cut);
			vec3 plant = recessed_photo(elevations,8.+floor(room.y*4.),vec2(hatch.x,1.-hatch.y),max(px.x,px.y)*.36);
			cladding = mix(cladding,(plant*.82+.014)*(.36+.64*reveal),louvre*pane*readable*.87);
		}
		pane *= 1.-louvre;
		// Hotel floors have independently occupied rooms, while whole
		// office suites change at once. An unlit pane still reflects its street.
		float occupancy = mix(tenant.x,room.x,office ? .14 : .49);
		float floor_use = hash12(vec2(index.y,seed+2.7));
		float on = smoothstep(.43,.65,occupancy+(floor_use-.51)*(office ? .85 : .31)
				+(parcel.x-.58)*.39+(lease.y-.45)*.16);
		float kelvin = .5*tenant.y+.19*room.x+.31*parcel.y;
		vec3 lamp = mix(vec3(1.,.48,.185),vec3(.54,.84,1.),
			smoothstep(.27,.74,kelvin+(office ? .18 : (home ? -.145 : .0))));
		lamp = mix(lamp,ink,.047+.51*step(.911,tenant.y));
		lamp *= (.007+.993*on)*(.32+.83*room.y)*(.59+1.33*floor_use);
		vec3 interior = lamp*(.13+.22*q.y+.42*smoothstep(.63,.82,q.y));
		interior += lamp*.64*line_aa(abs((1.-q.y)*bay.y-cut.y-.26),.09,px.y);
		if(near > .0 && pane > .0 && on > .0){
			// The same two depth planes and furnishing choices as the
			// station's curtain walls, in Vesper's 4 m storey grid.
			vec3 into = vec3(ray.xy*((home ? 3.6 : 5.2)/bay),ray.z);
			vec3 traced = atelier(sash/bay,into,px/bay,room,lamp*1.42,near);
			interior = mix(interior,traced,near);
		}
		// Move the back wall behind the frame. The nearer furnishings,
		// reveal, blind and reflections keep their own depth responses.
		if(readable*pane*on>.0){
			vec2 wall_uv = sash/bay+ray.xy*(.86/(bay*max(ray.z,.18)));
			float inset = min(min(wall_uv.x,wall_uv.y),min(1.-wall_uv.x,1.-wall_uv.y));
			float id = home ? floor(4.*room.y) : (factory ? 6. : 4.+floor(4.*room.y));
			if(parcel.y>.81) wall_uv.x=1.-wall_uv.x;
			vec3 image = recessed_photo(elevations,id,vec2(wall_uv.x,1.-wall_uv.y),max(px.x/bay.x,px.y/bay.y));
			vec3 reflected = (image*2.18+.037)*(.52*lamp+vec3(.48*max(lamp.r,lamp.b)));
			interior = mix(interior,reflected,readable*(.89-.22*near)*smoothstep(.005,.095,inset));
		}
		// Frosted privacy films, drawn roller blinds, and the rim of a
		// luminous suspended ceiling survive farther than interior props.
		float close_up = 1.-smoothstep(.22,.59,footprint);
		if(close_up>0. && pane>0.){
			float film = (1.-smoothstep(.05,.11,abs(q.y-.4)))*step(.82,parcel.x);
			float shorten = .15+.54*tenant.y+.12*room.x;
			float hem = (q.y-shorten)*bay.y;
			float blind = smoothstep(-px.y,px.y,hem)*step(.71,tenant.x)*step(room.y,.66);
			float slats = line_aa(abs(fract(hem*7.86)-.5)/7.86,.031,px.y);
			vec3 cloth = (.07+.12*q.y)*lamp+vec3(.018,.024,.027);
			cloth *= .61+.58*slats;
			cloth *= 1.-.8*line_aa(abs(hem),.044,px.y);
			interior = mix(interior,cloth,blind*close_up);
			interior = mix(interior,.19*lamp+vec3(.039,.045,.058),.61*film*close_up);
			float tube = line_aa(abs(bay.y-sash.y-cut.y-.18),.048,px.y);
			interior += lamp*tube*step(.67,parcel.y)*(1.-blind)*close_up;
		}
		float grazing = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
		vec3 reflection = mix(vec3(.006,.012,.024),ink*.031,room.x)*(.52+1.71*grazing);
		c = mix(cladding,vec3(.009,.014,.023),pane);
		rough = mix(.41+.15*drip,.13+.12*room.x,pane);
		metal = mix(home ? .012 : .081,.012,pane);
		if(near > .0){
			vec2 chart = meters*vec2(.35,-.35)+part;
			float sand = texture(cast_d,chart).g-.149;
			float relief = texture(cast_r,chart).r-.51;
			vec2 grain = texture(cast_n,chart).rg;
			float masonry = (home ? .98 : (office ? .25 : .66))*(1.-pane)*near;
			c *= 1.+clamp(2.4*sand,-.36,.35)*masonry;
			rough = mix(rough,clamp(.64+relief,.41,.88),masonry);
			// Each lite bows slightly at its seals. Runoff on the outside
			// of the glass catches the signs and breaks up their reflections.
			vec2 bend = (q-.5)*(.016+.019*room.x);
			float streak = texture(scuffs,meters*vec2(1.85,-.28)+part).r-.52;
			bend.x += .062*streak;
			// Water leaves the folded sill at both end caps. Only failed
			// seals shed rust. Stone around sound joints holds dark moisture.
			float debris = smoothstep(.33,.79,drip+.38*streak-.83*sand);
			float dx = abs(rim.x-cut.x-.041+.079*streak+.048*(drip-.5));
			float rain_line = 1.-smoothstep(.012,.084+.17*debris,dx);
			float tail = (1.-smoothstep(.0,.35+.98*debris,-sill))*smoothstep(-.04,.035,-sill);
			float runoff = rain_line*tail*(.36+.95*age)*near;
			float leach = smoothstep(.51,.88,room.x+.18*sign(q.x-.5))*age;
			float damage = smoothstep(.21,.68,age)*debris*near;
			float chip = max(fold,flashing)*damage;
			float stain = clamp(runoff*leach+chip,.0,.91);
			float band = (1.-smoothstep(.0,.24+debris*.25,rim.y))*debris*age*near;
			c *= 1.-vec3(.42,.46,.39)*runoff-.43*band;
			c = mix(c,vec3(.183,.068,.024)*(.64+drip),stain);
			occlusion *= 1.-.47*jamb-.46*seam-.19*runoff-.22*under;
			// Mineral deposits stay against the gasket, with a wider tide
			// line where the pane meets the horizontal bottom rail.
			float basin = 1.-smoothstep(.12,.35,sill);
			float glass_edge = 1.-smoothstep(.0,.16+.17*debris+.19*basin,rebate);
			float deposits = glass_edge*(.19+.81*debris)*age*pane*near;
			c += vec3(.051,.061,.064)*deposits;
			interior *= 1.-.37*deposits;
			reflection += near*(.35+.81*grazing)*city_glass(meters,ray,bend,ink,seed);
			reflection *= 1.-.54*deposits;
			vec2 lip = sign(q-.5)*(1.-smoothstep(vec2(.0),vec2(.086),abs(rim-cut)));
			NORMAL = normalize(NORMAL+(tangent*lip.x+up*lip.y)*near*(1.-pane)*(.41-.18*damage));
			metal = mix(metal,.67,max(fold,flashing)*near*(1.-stain));
			rough += near*pane*(.27*streak+.19*(1.-reveal))+.34*deposits+.24*stain-.12*runoff;
			NORMAL = relief_normal(VERTEX,NORMAL,chart,grain,1.55*masonry);
			NORMAL = normalize(NORMAL+(tangent*bend.x+up*bend.y)*pane*near);
			rough = filtered_roughness(clamp(rough,.065,1.),NORMAL);
		}
		glow = (interior*(1.-.51*grazing)+reflection)*pane*mix(1.,.3+.7*reveal,near);
		glow += mix(cladding,c,1.-pane)*(vec3(.118,.17,.21)+ink*.82*spill*spill)*(1.-pane);
		float pilot = line_aa(abs(q.y-.54)*bay.y,.051,px.y)*line_aa(abs(q.x-.2)*bay.x,.26,px.x);
		glow += ink*pilot*louvre*(.3+1.1*room.x)*step(.48,room.y);
		float narrow = max(px.x/bay.x,px.y/bay.y);
		if(narrow > .31){
			float dots = far_lights(cell,px/bay,seed);
			vec3 far = vec3(.012,.017,.024)+(.17+.092*ink)*dots;
			glow = mix(glow,far,smoothstep(.31,1.,narrow));
		}
	}
	AO = clamp(occlusion,.25,1.);
	AO_LIGHT_AFFECT = .55;
	ALBEDO = c*(1.-.24*range_fade);
	EMISSION = glow*(1.-.35*range_fade);
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = .36;
}
