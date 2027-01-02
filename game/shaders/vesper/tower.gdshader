// Rain-blackened spandrels, glazed units and light wells. All patterns are
// attached to the box itself so they survive cell reloads and origin shifts.
shader_type spatial;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/horizon_surface.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_enamel.gdshaderinc"
#include "res://shaders/vesper/plinth.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"
#include "res://shaders/vesper/night_palette.gdshaderinc"
uniform sampler2D compressors : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D workshops : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D distant_bays : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

uniform sampler2D signs : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D scuffs : filter_linear_mipmap_anisotropic, repeat_enable;
varying flat int kind;
varying flat int frontage;
varying flat int kit;
varying flat int ward;
varying flat float floor_origin;
varying flat float lease_side;
varying flat vec2 schedule;
// Centre offset, street width, roof height and alignment of the opposing mass.
varying flat vec4 across;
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
	float fraction=COLOR.a*32.-float(kind);
	frontage=0;
	kit=0;
	ward=0;
	floor_origin=round((MODEL_MATRIX[3].y-size.y*.5-9.)*.25);
	if((kind>=1 && kind<=6) || kind==22){
		int packed=int(round(fraction*524288.));
		int design=packed/512;
		frontage=design%10;
		kit=(design/10)%6;
		ward=design/60;
		exposure_age=float(packed%512)/511.;
	}else{
		exposure_age=clamp(fraction/.375,0.,1.);
	}
	// Cut only the upper rim. Window coordinates remain level in world metres.
	// A roof cassette carries drainage on its upper surface only. Keep
	// the former finish on the fascia and soffit, including their ribs.
	if(kind>=28 && NORMAL.y<.5) kind=kind==30?0:8;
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
	lease_side=.0;
	schedule=vec2(.0);
	across=vec4(.0,34.,.0,.0);
	if((kind>=1 && kind<=6) || kind==22){
		ink=vec3(.39,.52,.62);
		if(side>.5 && COLOR.b>.12){
			// The origin rebases only in multiples of the 192 m block.
			// Work in the stationary lot frame, including the setbacks.
			int lot=int(round(COLOR.b*4.))-1;
			vec2 centre=vec2((lot&1)==0?52.5:139.5,(lot&2)==0?52.5:139.5);
			vec2 normal=normalize((mat3(MODEL_MATRIX)*NORMAL).xz);
			lease_side=lease_offset(normal);
			// Finish age and building programme stay fixed across the
			// setbacks. Keep the same plant floors and cladding batch.
			schedule=service_plan(round(exposure_age*511.)+float(ward)*519.+float(kit)*13.);
			bool east_west=abs(normal.x)>abs(normal.y);
			float facing=east_west?normal.x:normal.y;
			float coordinate=east_west?centre.x:centre.y;
			float step_to_lot=(coordinate<96.)==(facing>.0)?87.:105.;
			vec2 axis=east_west?vec2(sign(facing),.0):vec2(.0,sign(facing));
			vec2 delta=centre+axis*step_to_lot-mod(MODEL_MATRIX[3].xz,vec2(192.));
			float wall=.5*(xface?size.x:size.z);
			float distance_to_face=dot(delta,normal)-wall-31.;
			float shift=dot(delta,vec2(normal.y,-normal.x));
			int pair=int(round((east_west?COLOR.r:COLOR.g)*65535.));
			int stories=facing<.0?pair/256:pair%256;
			across=vec4(shift,clamp(distance_to_face,8.,95.),stories==0?.0:9.+4.*float(stories),
					smoothstep(.74,.97,abs(facing)));
		}
	}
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
	// Keep the aircraft marker visible with a bounded footprint.
	if(kind==9 && !IN_SHADOW_PASS){
		float pixel_m=max(.0001,2.*abs(MODELVIEW_MATRIX[3].z*INV_PROJECTION_MATRIX[1][1])/VIEWPORT_SIZE.y);
		vec3 gain=clamp(vec3(2.28*pixel_m)/max(size,vec3(.02)),vec3(1.),vec3(3.));
		VERTEX*=gain;
	}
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
#include "res://shaders/vesper/suite.gdshaderinc"
uniform sampler2DArray glass_ribbons : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
#include "res://shaders/vesper/elevation.gdshaderinc"
#include "res://shaders/vesper/panorama.gdshaderinc"
#include "res://shaders/vesper/rain_walk.gdshaderinc"
void fragment(){
	vec2 metre_dx = dFdx(meters);
	vec2 metre_dy = dFdy(meters);
	vec2 px = max(vec2(.001), abs(metre_dx)+abs(metre_dy));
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
	if(kind==9){
		vec2 width=max(px,vec2(.001));
		vec2 overlap=min(meters+.5*width,span)-max(meters-.5*width,vec2(0.));
		vec2 area=clamp(overlap/width,vec2(0.),vec2(1.));
		// A continuously lit red lens with a soft pulse through its
		// prismatic cover. Units on one roof share the same controller.
		float phase=fract(TIME*.63+exposure_age*8.);
		float pulse=1.-smoothstep(.034,.158,abs(phase-.42));
		vec2 lens=2.*uv-1.;
		float cap=1.-smoothstep(.22,.96,abs(lens.y));
		float core=exp2(-4.*dot(lens,lens));
		float gain=(.83+1.24*cap+3.14*core)*(1.+1.28*pulse);
		glow=ink*gain*area.x*area.y;
		c=ink*(.033+.11*cap);
		metal=.18;
		rough=.32;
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
		float filtered=smoothstep(.047,.31,max(px.x/span.x,px.y/span.y));
		vec3 diffuser=print_color*output_gain*1.59*(1.+.079*filtered)/(1.+(.22+.32*filtered)*peak);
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
			reflection += near*(.29+.89*grazing)*city_glass(meters,ray,bend,seed,metre_dx,metre_dy,length(VERTEX));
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
		vec3 lamp = mix(vec3(1.,.78,.59),vec3(.84,.93,1.),smoothstep(.36,.63,lease.y));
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
	} else if(kind>=28){
		rain_walk(edge,footprint,VERTEX,VIEW,NORMAL,c,glow,rough,metal,occlusion);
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
		vec2 shoulder=vec2(.0);
		if(side>.5 && (kind==0 || kind==8) && near>.001){
			// Rolled steel at the ends of piers, eaves and gratings. Keep
			// the fold narrow on thin rails and filter each axis separately.
			float radius=min(.039,.134*min(span.x,span.y))*(.81+.31*part);
			float loss=smoothstep(.46,.78,tooth*.73+soot*.27+age*.14);
			float curve=radius*(.89+.28*loss);
			shoulder=(1.-smoothstep(vec2(.0),vec2(curve)+.48*px,edge))*min(vec2(1.),vec2(curve)/px);
			// Light comes from the turning normal. Only isolated damage
			// exposes silver under the paint, instead of a full white line.
			trim=mix(trim,max(shoulder.x,shoulder.y)*(.22+.78*loss*age),near);
		}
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
				vec2 roll=mix(fold*(.35+.16*loss),sign(uv-.5)*.93,shoulder);
				NORMAL = normalize(NORMAL+(tangent*roll.x+up*roll.y)*near);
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
		if(kind==8 && side>.5 && span.x>6. && span.y>1.16 && span.y<4.21 && footprint<1.18){
			// Short task lamps under selected plant-room hoods. A narrow
			// lens sits above a broader pool broken up by the actual slats.
			float bay=span.x/max(1.,round(span.x/10.7));
			float ticket=hash12(vec2(floor(meters.x/bay),part*71.));
			if(ticket>.57){
				float dx=abs((fract(meters.x/bay)-.5)*bay);
				float drop=span.y-.28-meters.y;
				float lens=line_aa(dx,.33,px.x)*line_aa(abs(drop),.066,px.y);
				float pool=exp2(-1.9*dx*dx-1.74*abs(drop))*smoothstep(-.085,.16,drop);
				float dim=(.52+.48*ticket)*(1.-smoothstep(.46,1.18,footprint));
				glow+=vec3(1.46,.57,.152)*dim*(1.56*lens+pool*(.025+.63*c.r));
			}
		}
		if((roof || kind==23 || kind==24) && span.x>4.){
			// Wet roof pans and sloped zinc catch nearby offices. The
			// standing seams stay dull. Keep broad runoff at skyline LOD.
			vec2 run=meters*vec2(.078,.027)+part;
			float moisture=textureGrad(scuffs,run,metre_dx*vec2(.078,.027),metre_dy*vec2(.078,.027)).r;
			float wet=smoothstep(.32,.68,moisture)*(1.-.72*seam)*planet_weather.y;
			vec3 reflected=(INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
			vec2 skyline=reflected.xz*.41+meters*vec2(.014,-.018)+part;
			vec3 light=textureLod(distant_bays,skyline,clamp(3.+footprint*1.46,3.,7.)).rgb;
			float fresnel=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),3.);
			glow+=(light+.016)*(.041+.23*wet)*(.41+fresnel);
			c*=.83+.58*moisture;
			rough=mix(rough,.22,wet*.74);
		}
	} else if(uses_curtain_wall()){
		panorama(metre_dx,metre_dy,VIEW,length(VERTEX),NORMAL,c,glow,rough,metal,occlusion);
	} else {
		elevation(metre_dx,metre_dy,VIEW,length(VERTEX),NORMAL,c,glow,rough,metal,occlusion);
	}
	AO = clamp(occlusion,.25,1.);
	AO_LIGHT_AFFECT = .55;
	ALBEDO = c*(1.-.24*range_fade);
	// Glass already integrates neighbouring rooms in the distance and
	// receives aerial extinction. Only reduce the other detail passes.
	bool glazed=side>.5 && ((kind>=1 && kind<=6) || kind==22);
	// Glass already has a resolved reflected facade. Suppress the second
	// unoccluded sky lobe, most strongly in the narrow lower canyons.
	float opening=smoothstep(-18.,54.,meters.y+floor_origin*4.+9.-across.z);
	RADIANCE=vec4(.006,.009,.014,glazed?(.93-.35*opening):.0);
	EMISSION = glow*(1.-(glazed || kind==9?.09:.35)*range_fade);
	METALLIC = metal;
	horizon_surface(VERTEX,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,metal>.22?3.:0.,NORMAL,rough);
	ROUGHNESS = rough;
	SPECULAR = .36;
}
