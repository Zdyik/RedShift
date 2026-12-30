// Floors: polished stone plaza tiles, metal deck grating, wooden boards. World-space.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#define KESTREL_PASSAGE
#include "res://shaders/kestrel_cabin.gdshaderinc"

#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D metal_plate_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_r : repeat_enable, filter_linear_mipmap;
uniform int kind = 0;            // 0 polished tiles, 1 metal deck, 2 wood boards
uniform vec3 col_a : source_color = vec3(0.38, 0.38, 0.4);
uniform vec3 col_b : source_color = vec3(0.3, 0.3, 0.32);
uniform vec3 line_col : source_color = vec3(0.12, 0.12, 0.13);
uniform float tile = 1.5;
uniform float polish = 0.6;
uniform float grime = 0.4;
uniform vec3 inlay_col : source_color = vec3(0.3, 0.75, 1.0);
uniform float inlay = 0.0;
uniform float wet = 0.0;
uniform bool ship_deck = false;

varying vec3 WP;
varying vec3 vessel_position;
varying vec3 vessel_normal;
varying vec3 eye_ray;
void vertex() {
	WP = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vessel_position = VERTEX;
	vessel_normal = NORMAL;
	eye_ray = VERTEX + transpose(mat3(MODELVIEW_MATRIX))*MODELVIEW_MATRIX[3].xyz;
}

void fragment() {
	bool aisle_deck = passage_light.w>.5 && abs(vessel_position.x)<1.29 &&
		abs(vessel_position.y-4.)<.045 && vessel_position.z> -24.70 && vessel_position.z<15.86;
	bool deck_finish = ship_deck || aisle_deck;
	// Ship-local mapping must remain fixed to the vessel when indirect light
	// is off. Vertical risers use their own chart, not a collapsed XZ projection.
	vec2 p = deck_finish ? local_chart(vessel_position,vessel_normal) : WP.xz;
	float n1 = fbm2(p * 0.15, deck_finish ? 3 : 5);
	float n2 = fbm2(p * 2.5, deck_finish ? 3 : 4);
	float contact = 0.;
	float tooth = 1.;
	vec3 col; float rgh; float H = 0.0; float mtl = 0.0; vec3 em = vec3(0.0);
	if (kind == 0) {
		vec2 q = p / tile; vec2 c = floor(q); vec2 f = fract(q);
		float h = hash12(c);
		float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * tile;
		float gl = smoothstep(0.012, 0.004, e);
		col = mix(col_a, col_b, h) * (0.9 + 0.2 * fbm2(p * 1.3 + h * 10.0, 4));
		// veining
		col *= 1.0 - 0.15 * smoothstep(0.02, 0.0, abs(fbm2(p * 0.9 + h * 7.0, 5) - 0.5));
		col = mix(col, line_col, gl);
		rgh = mix(0.08, 0.5, 1.0 - polish) + 0.25 * smoothstep(0.4, 0.8, n1) * grime + gl * 0.5;
		H = -gl;
		if (inlay > 0.0) {
			float band = smoothstep(0.04, 0.02, abs(fract(p.x / (tile * 6.0)) - 0.5) * tile * 6.0 - 0.0);
			float ring = smoothstep(0.06, 0.03, abs(length(p) - 14.0));
			em = inlay_col * max(ring, 0.0) * inlay * 2.0;
		}
	} else if (kind == 1 && deck_finish) {
		float px=max(.0005,length(fwidth(p)));
		float resolved=1.-smoothstep(.011,.056,px);
		vec2 pitch=aisle_deck ? vec2(1.68,1.68) : vec2(1.24,1./tile);
		vec2 cell=p/pitch+vec2(.5,0.);
		vec2 from_edge=(.5-abs(fract(cell)-.5))*pitch;
		float e=min(from_edge.x,from_edge.y);
		float tone=hash12(floor(cell));
		float join=(1.-smoothstep(.004,.009+px,e))*min(1.,.016/px);
		float rim=(1.-smoothstep(.016,.038+px,e))*resolved;
		float stud_dist=length(from_edge-vec2(.064,.069));
		float stud=(1.-smoothstep(.015,.021+px,stud_dist))*resolved;
		float socket=(1.-smoothstep(.005,.009+px,stud_dist))*resolved;
		// Recessed lifting keys on the removable deck sections. Keep the
		// connecting stripe, seat rails and heads of the screws clear.
		vec2 at=(fract(cell)-.5)*pitch;
		vec2 key=abs(at-vec2(aisle_deck ? .606 : .377,.689))-vec2(.099,.033);
		float outline=length(max(key,vec2(0.)))+min(max(key.x,key.y),0.)-.012;
		float service=step(.47,tone)*resolved*smoothstep(.62,.93,vessel_normal.y);
		float keywell=(1.-smoothstep(-.004,.006+px,outline))*service;
		float collar=(1.-smoothstep(.005,.011+px,abs(outline-.013)))*service;
		float pull=(1.-smoothstep(.001,.006+px,max(key.x+.014,key.y+.022)))*keywell;
		float mill_rim=(1.-smoothstep(.003,.009+px,abs(e-.034)))*resolved;
		float up=smoothstep(.62,.93,vessel_normal.y);
		float tread=up*smoothstep(.037,.062,e);
		// Traction mesh stops before the machined lip. Retain the direction
		// of travel in the polished bands either side of the floor guidance.
		// Deck 02 wears in the aisle, then branches to the actual cabin
		// thresholds and the two pilot seats. Deck 01 carries freight.
		float upper=step(3.94,vessel_position.y);
		float traffic=abs(p.x+.19*(n1-.5));
		float path=1.-smoothstep(.13,.39,abs(traffic-.264));
		float door=min(min(abs(p.y+18.92),abs(p.y+5.)),abs(p.y-9.5));
		float crossing=(1.-smoothstep(.22,.88,door))*(1.-smoothstep(1.32,2.34,traffic));
		float bridge=smoothstep(28.9,33.87,-p.y)*(1.-smoothstep(34.1,35.55,-p.y));
		float aisle=mix(path,1.-smoothstep(.17,.69,abs(traffic-.861)),bridge);
		float wear=max(aisle,crossing*upper)*up*(.32+.68*n2);
		float brush=mix(.5,vnoise2(p*vec2(103.,2.1)),1.-smoothstep(.004,.018,px));
		float patina=exp(-e*18.)*(.34+.66*n2)*grime;
		col=mix(col_a,col_b,tone)*(.76+.39*n2+.18*wear);
		// Faded non-slip coating on the panel, exposed milled steel at
		// the perimeter and fasteners. Scuffed travel lanes polish first.
		float bare=max(.92*rim,max(stud,.48*wear));
		col=mix(col,vec3(.144,.157,.165),bare*.72);
		col=mix(col,line_col,max(keywell,max(join,socket)));
		col=mix(col,vec3(.132,.144,.155),max(pull,.74*collar));
		col*=1.+.184*mill_rim;
		col*=1.-.73*patina;
		mtl=mix(.21,.91,bare)*(1.-max(join,socket))*(1.-patina);
		rgh=.598+.18*(n2-.5)-.144*wear-.17*bare+.24*patina;
		rgh+=.175*(brush-.5)+.28*max(join,socket);
		H=-1.27*join-.48*stud-.53*socket+.33*rim+.08*brush*resolved;
		mtl=mix(mtl,.84,max(pull,collar));
		rgh+=.072*keywell-.18*pull-.122*mill_rim;
		H+=.23*mill_rim-2.54*keywell+1.88*pull+.47*collar;
		tooth=tread*(1.-.23*wear)*(1.-stud)*(1.-max(keywell,collar));
		contact=.52*join+.2*socket+.49*keywell-.41*pull;
		if(up>.5){
			vec2 pos=vec2(abs(p.x),p.y);
			// Rubber collects in pairs on the freight route. Scrubbed steel
			// shows through in broken swaths where people turn and step off.
			float lane=abs(abs(p.x+.17*(n1-.5))-.51);
			float cart=(1.-smoothstep(.031,.108+px,lane))*(1.-upper)*smoothstep(12.,17.,p.y);
			float rubber=cart*(.24+.73*brush)*smoothstep(.19,.58,n2);
			vec2 scrub=door<.64 && upper>.5 ? p.yx : p;
			float scuff=mix(.5,vnoise2(scrub*vec2(21.,2.83)),resolved);
			float pivot=smoothstep(.39,.75,.52*n2+.33*scuff+.15*n1);
			float burnish=tread*max(wear*1.17,bridge*pivot)*(.36+.64*pivot);
			float film=up*smoothstep(.06,.52,n1)*(1.-tread)*.14;
			col*=1.-film-.48*rubber;
			col=mix(col,vec3(.116,.126,.138),.58*burnish);
			mtl=mix(mtl,.84,.7*burnish)*(1.-.81*rubber);
			rgh+=.21*rubber+.37*film-.124*burnish;
			tooth*=1.-.44*burnish;
			vec3 ray=normalize(eye_ray);
			vec2 slope=ray.xz/max(.04,-ray.y);
			float glancing=.12+.56*pow(1.-clamp(-ray.y,0.,1.),3.);
			// Deck 02: the back of the seats, their slides and the dash cast
			// soft indirect shadows even when the five display viewports sleep.
			if(p.y< -31. && vessel_position.y>3.94){
				vec2 chair=abs(pos-vec2(1.04,-33.883))-vec2(.263,.401);
				vec2 console=abs(pos-vec2(.62,-33.95))-vec2(.15,.43);
				vec2 dash=abs(pos-vec2(0.,-35.))-vec2(1.14,.295);
				float gap=min(length(max(chair,vec2(0.))),min(length(max(console,vec2(0.))),length(max(dash,vec2(0.)))));
				contact+=.87*(1.-smoothstep(.015,.34,gap));
				float guide=1.-smoothstep(.018,.023+px,abs(pos.x-1.56));
				guide*=smoothstep(-35.48,-35.32,pos.y)*(1.-smoothstep(-31.42,-31.31,pos.y));
				guide*=clamp(.62+.44*n2-.39*join-.53*stud-.31*pivot,0.,1.);
				col=mix(col,vec3(.55,.293,.097),guide*.84);
				mtl*=1.-.97*guide;
				rgh=mix(rgh,.55,guide);
				em+=vec3(.135,.067,.012)*guide;
				// Glazing sill, overhead lamp and the warm pool on the deck
				// behind the chairs use the same coordinates as the fittings.
				float hull_width=min(4.03+.314*(p.y+40.2),5.222+.238*(p.y+36.4));
				float sill=abs(pos.x-hull_width+.13);
				contact+=.61*(1.-smoothstep(.01,.39,sill));
				vec2 roof=p+3.84*slope;
				float lamp=length(max(abs(roof-vec2(0.,-34.))-vec2(1.2,.115),vec2(0.)));
				vec2 spill=(p-vec2(0.,-33.31))*vec2(.48,.56);
				em+=vec3(.058,.035,.017)*exp(-dot(spill,spill));
				em+=vec3(.405,.247,.092)*glancing*exp(-lamp*1.41);
				em+=vec3(.008,.106,.183)*exp(-sill*3.68);
				if(p.y< -36.) em+=vec3(.011,.082,.141)*exp(-abs(p.y+40.06)*1.7);
			}
			if(aisle_deck){
				// Shallow channel cut in the floor for the two gratings. The
				// plates run under each pressure frame and up to the coaming.
				vec2 bay = passage_bay(p.y);
				float jamb = abs(door-.763);
				float rib = abs(abs(bay.x)-bay.y);
				float brace = 1.-smoothstep(.066,.192+px,rib);
				float wall = smoothstep(.68,1.185,pos.x);
				float opening = 1.-smoothstep(.62,.738,door);
				float gasket = 1.-smoothstep(.0,.083+px,abs(pos.x-.846));
				float outer = 1.-smoothstep(.012,.174+px,abs(pos.x-1.164));
				float occ = (.42*wall+.50*outer+.38*wall*brace)*(1.-.89*opening);
				occ += .29*gasket+.37*wall*(1.-smoothstep(.01,.175,jamb));
				contact = 1.-(1.-contact)*(1.-clamp(occ,0.,.92));
				float sheen = wear*(1.-join)*(1.-rim);
				rgh = mix(rgh,.367,.48*sheen);
				mtl = mix(mtl,.62,.42*sheen);
				// White low-level lights sit 65 mm off the deck. Bring their
				// soft horizontal pool across the drain, not through a door.
				float dz = max(0.,abs(bay.x)-.1425);
				vec2 d = vec2((1.166-pos.x)*3.67,dz*4.6);
				float pool = exp(-dot(d,d));
				em += vec3(.067,.057,.043)*pool;
			} else if(p.y> -25. && p.y<16. && vessel_position.y>3.94){
				float skirting=smoothstep(.67,1.11,pos.x)*(1.-smoothstep(1.23,1.46,pos.x));
				contact+=.77*skirting*(1.-.78*crossing);
				float spill=exp(-abs(pos.x-1.015)*9.71);
				em+=vec3(.008,.039,.061)*spill*(1.+2.33*crossing);
			}
			if(vessel_position.y<.06 && p.y>16. && p.y<22.){
				contact+=.64*smoothstep(.0,.7,pos.x)*(1.-smoothstep(16.22,16.78,pos.y));
				vec2 roof=p+slope*3.49;
				vec2 lamps=max(abs(vec2(abs(roof.x)-.753,roof.y-17.69))-vec2(.097,1.224),vec2(0.));
				vec2 pod=pos-vec2(2.269,16.52);
				vec2 pixel=p+slope*1.667;
				vec2 screen=vec2(abs(pixel.x)-2.269,pixel.y-16.37);
				em+=vec3(.48,.323,.182)*glancing*exp(-length(lamps)*2.56);
				em+=vec3(.013,.128,.214)*(exp(-dot(pod,pod)*.71)+glancing*exp(-dot(screen,screen)*1.7));
				em+=vec3(.092,.046,.015)*exp(-.35*dot(pos-vec2(.0,18.),pos-vec2(.0,18.)));
				contact+=.52*(1.-smoothstep(.01,.34,abs(pos.x-3.29)))*step(.0,p.x);
			}
		}
		contact=clamp(contact,0.,.88);
		col*=1.-.66*contact;
	} else if (kind == 1) {
		vec4 pn = panel2(p * tile);
		float e = pn.x / tile;
		float gl = smoothstep(0.012, 0.004, e);
		vec2 tr = fract(p * 9.0);
		float tread = step(0.5, fract((p.x + p.y) * 6.0 * (step(0.5, hash11(pn.y)) * 2.0 - 1.0)));
		col = mix(col_a, col_b, hash11(pn.y)) * (0.85 + 0.25 * n2);
		H = -gl + tread * 0.25;
		col = mix(col, line_col, gl);
		mtl = 0.7; rgh = 0.45 + 0.3 * n2 * grime;
		float wear = smoothstep(0.55, 0.8, n1) * grime;
		col = mix(col, col * 0.5, wear); rgh += wear * 0.2;
	} else {
		vec2 q = vec2(p.x * 5.0, p.y * 0.6);
		float row = floor(q.x); float off = hash11(row) * 7.0;
		float plank = floor(q.y + off);
		float h = hash12(vec2(row, plank));
		float e = min(min(fract(q.x), 1.0 - fract(q.x)) / 5.0, min(fract(q.y + off), 1.0 - fract(q.y + off)) / 0.6);
		float gl = smoothstep(0.004, 0.001, e);
		float grain = fbm2(vec2(p.x * 40.0, p.y * 2.0) + h * 20.0, 4);
		col = mix(col_a, col_b, h * 0.6 + grain * 0.5);
		col = mix(col, line_col, gl);
		rgh = 0.55 + 0.25 * grain; H = -gl + grain * 0.2;
	}
	col *= 1.0 - grime * 0.35 * smoothstep(0.45, 0.8, n1);
	if (wet > 0.0) {
		float w = smoothstep(0.42, 0.62, fbm2(p * 0.08 + 3.0, 5)) * wet;
		col *= 1.0 - 0.35 * w; rgh = mix(rgh, 0.06, w); mtl *= 1.0 - w * 0.5;
	}
	ALBEDO = col;
	ROUGHNESS = clamp(rgh, 0.03, 1.0);
	METALLIC = mtl;
	AO=1.-contact;
	AO_LIGHT_AFFECT=.48;
	EMISSION = em*(1.-contact);
	if (cabin_gain > 0.) EMISSION += cabin_bounce(vessel_position,vessel_normal,col)*(1.-contact);
	if (aisle_deck) EMISSION *= passage_light.rgb;
	NORMAL = bump_dd(VERTEX, NORMAL, H * 0.003, 1.0);

	vec2 scan_uv=deck_finish ? p*.834 : vessel_position.xz*.68;
	float response=(kind==1 ? .85 : 0.)*tooth*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(metal_plate_d,scan_uv).g-0.03;
	ALBEDO*=1.+response*clamp(variation*(deck_finish ? 11.4 : 6.2),-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(metal_plate_n,scan_uv).rg,response*(deck_finish ? .73 : .45));
	float micro_r=texture(metal_plate_r,scan_uv).r-0.589;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*.69*micro_r,NORMAL);
	if(deck_finish){
		// Tread crests lose paint while the valleys retain it. Let their
		// measured roughness break up spill from the strip lights too.
		float high=response*smoothstep(.053,.25,-micro_r);
		METALLIC=mix(METALLIC,.86,high*.63);
		ALBEDO+=vec3(.036,.037,.039)*high;
		EMISSION*=clamp(1.09-.38*ROUGHNESS+.71*response*variation,.68,1.);
	}
}
