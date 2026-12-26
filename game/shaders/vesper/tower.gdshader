// Rain-blackened spandrels, glazed units and light wells. All patterns are
// attached to the box itself so they survive cell reloads and origin shifts.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_room.gdshaderinc"
#include "res://shaders/relay_office.gdshaderinc"
#include "res://shaders/relay_enamel.gdshaderinc"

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
varying flat vec3 tangent;
varying flat vec3 up;
varying vec2 meters;

void vertex(){
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	kind = int(round(COLOR.a*32.));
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
	seed = hash13(size + NORMAL*1.94 + ink*13.17 + normalize(MODEL_MATRIX[0].xyz)) * 67.;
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
	float window = mask.x*mask.y*smoothstep(.63,.94,room.x);
	vec3 lit = mix(vec3(1.,.48,.18),vec3(.52,.84,1.),room.y);
	float neon = line_aa(abs(mod(reflected.x+offset,38.)-19.),.34,px.x*3.7);
	return mix(vec3(.009),lit*window*.13 + neon*tint*.33,detail);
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
	if(kind == 7 || kind == 9){
		float pulse = kind == 9 ? .3 + 8.*smoothstep(.91, .97, sin(TIME*3.+seed)) : 3.4;
		glow = (ink + vec3(.031))*pulse;
	} else if(kind >= 10 && kind < 22){
		c = vec3(.023,.025,.031);
		if(side > .5 && span.x > 1.){
			float id = float(kind-10);
			vec2 tile = vec2(mod(id,6.),floor(id/6.));
			vec2 st = (tile + clamp(vec2(uv.x,1.-uv.y),.01,.99))/vec2(6.,2.);
			vec3 tubes = texture(signs,st).rgb;
			glow = tubes * (3.7+.19*sin(seed+TIME*4.2)) + ink*.018;
		}
	} else if(kind == 25){
		// Dense hanging foliage in the terraced district. Vary stem length
		// across the planter and darken the substrate between the fronds.
		float stem = hash12(vec2(floor(meters.x*4.1),seed));
		float leaf = vnoise2(meters*vec2(6.,4.)+seed);
		float lush = smoothstep(.33,.78,leaf*.61+stem*.39+uv.y*.23);
		c = mix(vec3(.008,.023,.018),ink*(.42+.68*leaf),mix(.51,lush,near));
		glow = c*vec3(.13,.42,.24);
		metal = 0.;
		rough = .53;
	} else if(kind == 0 || kind == 8 || side < .5 || kind >= 23){
		// Only a glass wall takes its tint from the tenants. Sheet roofs
		// are weathered zinc even over a red or turquoise shop sign.
		bool roof = side < .5 && kind != 0 && kind != 8 && kind < 23;
		if(roof) c = vec3(.064,.08,.095)+ink*.009;
		vec2 tile = meters / vec2(1.85,.89);
		vec2 joint = abs(fract(tile+.5)-.5)*vec2(1.85,.89);
		float seam = max(line_aa(joint.x,.015,px.x),line_aa(joint.y,.015,px.y));
		float lip = line_aa(abs(joint.y-.029),.01,px.y);
		float tooth = texture(scuffs, meters * .32).r;
		float soot = .5;
		if(near > 0.) soot = mix(soot, vnoise2(meters*vec2(1.9,.19)+seed), near);
		c *= (.61+.39*soot+.15*hash12(floor(tile)))* (1.-.85*seam) + .21*lip;
		c *= .69+.74*tooth;
		float trim = max(line_aa(edge.x,.023,px.x),line_aa(edge.y,.023,px.y));
		c += vec3(.2,.22,.25) * trim;
		if(kind == 8 && side > .5){
			float slat = smoothstep(.29,.7,fract(meters.y*5.5));
			c *= mix(.57,.18+.81*slat,1.-smoothstep(.042,.19,px.y));
		}
		rough = .18+.29*soot+.21*tooth-.13*trim;
		float varnish = kind == 0 || kind == 8 ? .065 : .58;
		metal = mix(varnish,.78,trim);
		if(near > .001){
			// Paired fasteners and bare steel on the chamfer at every seam.
			float stud = line_aa(length(joint-vec2(.071,.063)),.021,footprint);
			float pin = line_aa(length(joint-vec2(.071,.063)),.009,footprint);
			c = mix(c,vec3(.30,.34,.37),stud*near);
			c *= 1.-.85*pin*near;
			metal = mix(metal,.84,clamp((stud+seam*.69)*near,0.,1.));
			sheet_finish(meters,.83*near,max(seam,trim),VERTEX,c,NORMAL,rough);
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
		vec2 bay = vec2(span.x/max(1.,round(span.x/pitch)),4.);
		vec2 cell = meters/bay;
		vec2 index = floor(cell);
		vec2 q = fract(cell);
		vec2 rim = min(q,1.-q) * bay;
		vec2 cut = office ? vec2(.095,.29) : (home ? vec2(.47,.73) : vec2(.21,.54));
		if(factory) cut = vec2(.78,1.09);
		if(kind == 4) cut = vec2(.63,.37);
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
		float frame = line_aa(joint,.042,px.x);
		float lintel = line_aa(abs(bay.y-sash.y-cut.y-.48),.036,px.y);
		if(office || factory || kind == 4) frame = max(frame,lintel);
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
		float spill = max(0.,1.-meters.y/4.);
		cladding *= 1.-jamb*.65-.26*(1.-smoothstep(.0,1.3,edge.x));
		cladding *= (.52+.59*drip+.21*hash12(index+seed))*(1.-.76*seam);
		float gasket = line_aa(abs(rebate+.049),.032,footprint);
		cladding *= 1.-.73*gasket;
		cladding += vec3(.14,.165,.18)*line_aa(abs(rebate+.1),.021,footprint);
		// A blind bay around each riser. Every seventh floor on the
		// taller buildings houses cooling equipment behind horizontal fins.
		float riser = step(10.,span.x)*step(6.5,mod(index.x+floor(seed),8.));
		float service = step(31.,span.y)*step(5.5,mod(index.y+floor(seed*.26),7.));
		float louvre = max(riser,service);
		float coarse = smoothstep(.16,.6,footprint);
		float slat = line_aa(abs(fract(meters.y/.27)-.5)*.27,.046,px.y);
		cladding = mix(cladding,cladding*(.32+slat)*(.61+.39*reveal),louvre*pane*(1.-coarse));
		pane *= 1.-louvre;
		float suite = home ? 2. : (factory ? 4. : 3.);
		vec2 tenant = hash22(vec2(floor(index.x/suite),index.y)+seed);
		vec2 room = hash22(index+21.+seed*1.75);
		float on = smoothstep(.37,.69,tenant.x*.69+room.x*.31);
		vec3 lamp = mix(vec3(1.,.58,.30),vec3(.49,.78,1.),smoothstep(.32,.65,tenant.y));
		lamp = mix(lamp,ink,(office ? .13 : .32) + .36*step(.85,room.y));
		lamp *= (.025+.975*on)*(.21+.79*room.y);
		vec3 interior = lamp*(.13+.22*q.y+.42*smoothstep(.63,.82,q.y));
		interior += lamp*.64*line_aa(abs((1.-q.y)*bay.y-cut.y-.26),.09,px.y);
		if(near > .0 && pane > .0 && on > .0){
			// The same two depth planes and furnishing choices as the
			// station's curtain walls, in Vesper's 4 m storey grid.
			vec3 into = vec3(ray.xy*((home ? 3.6 : 5.2)/bay),ray.z);
			vec3 traced = atelier(sash/bay,into,px/bay,room,lamp*1.42,near);
			interior = mix(interior,traced,near);
		}
		float grazing = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
		vec3 reflection = mix(vec3(.008,.015,.026),ink*.041,room.x)*(.52+2.5*grazing);
		c = mix(cladding,vec3(.009,.014,.023),pane);
		rough = mix(.41+.15*drip,.13+.12*room.x,pane);
		metal = mix(home ? .012 : .081,.012,pane);
		if(near > .0){
			vec2 chart = meters*vec2(.35,-.35);
			float sand = texture(cast_d,chart).g-.149;
			float relief = texture(cast_r,chart).r-.51;
			vec2 grain = texture(cast_n,chart).rg;
			float masonry = (home ? .98 : (office ? .25 : .66))*(1.-pane)*near;
			c *= 1.+clamp(2.4*sand,-.36,.35)*masonry;
			rough = mix(rough,clamp(.64+relief,.41,.88),masonry);
			// Each lite bows slightly at its seals. Runoff on the outside
			// of the glass catches the signs and breaks up their reflections.
			vec2 bend = (q-.5)*(.016+.019*room.x);
			float streak = texture(scuffs,meters*vec2(1.85,-.28)).r-.52;
			bend.x += .062*streak;
			reflection += near*(.52+grazing)*city_glass(meters,ray,bend,ink,seed);
			vec2 lip = sign(q-.5)*(1.-smoothstep(vec2(.0),vec2(.086),abs(rim-cut)));
			NORMAL = normalize(NORMAL+(tangent*lip.x+up*lip.y)*near*(1.-pane)*.41);
			rough += near*pane*(.27*streak+.23*(1.-reveal));
			NORMAL = relief_normal(VERTEX,NORMAL,chart,grain,1.55*masonry);
			NORMAL = normalize(NORMAL+(tangent*bend.x+up*bend.y)*pane*near);
			rough = filtered_roughness(clamp(rough,.065,1.),NORMAL);
		}
		glow = (interior*(1.-.51*grazing)+reflection)*pane*mix(1.,.3+.7*reveal,near);
		glow += cladding*(vec3(.118,.17,.21)+ink*.82*spill*spill)*(1.-pane);
		float pilot = line_aa(abs(q.y-.54)*bay.y,.051,px.y)*line_aa(abs(q.x-.2)*bay.x,.26,px.x);
		glow += ink*pilot*louvre*(.4+2.*room.x);
		float narrow = max(px.x/bay.x,px.y/bay.y);
		if(narrow > .31){
			float dots = far_lights(cell,px/bay,seed);
			vec3 far = vec3(.012,.017,.024)+(.17+.092*ink)*dots;
			glow = mix(glow,far,smoothstep(.31,1.,narrow));
		}
	}
	ALBEDO = c;
	EMISSION = glow;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = .36;
}
