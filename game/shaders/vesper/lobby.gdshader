shader_type spatial;
#include "res://shaders/vesper/lamp_return.gdshaderinc"
#include "res://shaders/emitter.gdshaderinc"
uniform sampler2D poster : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec4 entry_prints = vec4(18.,19.,20.,21.);
instance uniform vec4 rear_prints = vec4(22.,23.,2.,5.);
uniform sampler2D metal : filter_linear_mipmap, repeat_enable;
uniform sampler2D satin : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D vinyl : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D fabric : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D timber : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D walnut : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D walnut_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D walnut_r : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hairlines : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D planter : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D planter_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D planter_a : filter_linear_mipmap_anisotropic,repeat_disable;
varying flat int finish;
varying flat float lot;
varying flat float travel_kit;
varying vec3 stock;
varying vec3 paint;
varying vec3 p;
varying vec3 face;

void vertex(){
	finish = int(CUSTOM0.w * 32.0 + 0.5);
	lot = finish == 26 ? INSTANCE_CUSTOM.r : fract(float(INSTANCE_ID)*.618034);
	travel_kit=INSTANCE_CUSTOM.g;
	stock = CUSTOM0.xyz;
	paint = pow(COLOR.rgb,vec3(2.2));
	p = VERTEX;
	face = NORMAL;
	if(finish == 13){
		// The shared panel stores its socket in vertex alpha. Forge UVs
		// are in metres from the centre, with the positive Y edge on top.
		int slot = int(COLOR.a*8.);
		vec4 pages = slot<4 ? entry_prints : rear_prints;
		float page_i = pages[slot%4];
		UV = .5+UV/UV2*vec2(.5,-.5);
		UV2 = vec2(mod(page_i,6.),floor(page_i/6.));
	}
	if(finish == 7){
		float theta = TIME * 0.18;
		mat2 spin = mat2(vec2(cos(theta),sin(theta)),vec2(-sin(theta),cos(theta)));
		VERTEX.xz = UV2 + spin * (VERTEX.xz - UV2);
		NORMAL.xz = spin * NORMAL.xz;
	}
}

// Cotangent frame in view space. The counter is angled in the room and the
// bench and rail are independently rotated at each window.
vec3 fibre_normal(vec3 normal, vec3 dx, vec3 dy, vec2 uv, vec2 relief){
	vec3 x=cross(dy,normal);
	vec3 y=cross(normal,dx);
	vec2 a=dFdx(uv), b=dFdy(uv);
	vec3 t=x*a.x+y*b.x;
	vec3 v=x*a.y+y*b.y;
	float scale=inversesqrt(max(1e-18,max(dot(t,t),dot(v,v))));
	return normalize(normal+scale*(t*relief.x+v*relief.y));
}

// Distance to the underside of a rectangular object, in receiving-surface
// coordinates. The tight contact softens out into the wider penumbra.
float contact_distance(vec2 local,vec2 half_size){
	vec2 d=abs(local)-half_size;
	return length(max(d,vec2(0.)))+min(max(d.x,d.y),0.);
}
float support_shade(float distance_m,float spread,float pixel){
	float grip=1.-smoothstep(-pixel,.012+pixel,distance_m);
	float soft=1.-smoothstep(-.01,spread+pixel,distance_m);
	return .45*grip+.27*soft;
}
void fragment(){
	vec3 n = abs(face);
	vec2 metres = n.y > max(n.z,n.x) ? p.xz : (n.z > n.x ? p.xy : p.zy);
	vec3 ink = paint;
	float rough = stock.x;
	float metallic = stock.y;
	float grain = texture(metal,metres * 0.76).r - 0.63;
	float px = max(0.001, length(fwidth(p)));
	float detail = 1.0 - smoothstep(.007,.042,px);
	vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec3 light = ink * stock.b * 12.0;
	if(stock.b>.001 && finish!=3 && finish!=13 && finish!=7) {
		light = led_lens(light,UV,UV2,px*.71,dot(NORMAL,VIEW),lot);
	}
	float blocked=0.;
	if(finish == 13){
		// The 6 x 4 atlas has no gutters. Allow 1.2% bleed under glass,
		// then confine both trilinear levels to the current print, even
		// from the side aisle. Derivatives come from the unclamped UVs.
		vec2 grid = vec2(6.,4.);
		vec2 cell_px = vec2(textureSize(poster,0))/grid;
		vec2 sheet = mix(vec2(.012),vec2(.988),UV);
		vec2 du = dFdx(sheet);
		vec2 dv = dFdy(sheet);
		float footprint = max(1.,max(length(du*cell_px),length(dv*cell_px)));
		float keep = min(1.,32./footprint);
		vec2 guard = vec2(1.25*footprint*keep)/cell_px;
		vec2 sample_at = (UV2+clamp(sheet,guard,1.-guard))/grid;
		vec3 print_color = textureGrad(poster,sample_at,du*keep/grid,dv*keep/grid).rgb;
		vec2 edge = min(UV,1.-UV)*vec2(1.516,3.032);
		float bezel = (1.-smoothstep(.002,.029+px,min(edge.x,edge.y)))*detail;
		// A static backlit sheet behind satin glass. The gasket blocks
		// spill along its perimeter, leaving the ink legible from afar.
		float scratch=texture(hairlines,UV*vec2(1.86,3.72)).r*detail;
		float film=texture(metal,UV*vec2(1.87,1.26)+UV2).r;
		float angle=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
		float soil=.32*scratch+.27*bezel+.18*smoothstep(.52,.9,1.-film);
		light = print_color*(1.19-.37*angle)*(1.-soil);
		ink = mix(print_color*.28,vec3(.078,.065,.052),soil);
		rough = .249+.131*grain+.24*soil;
	} else if(finish == 3){
		vec2 page=(UV / UV2 + 1.0) * 0.5;
		vec2 chart=page * vec2(3.0,12.0);
		vec2 cell=fract(chart);
		float extent=fract(sin(dot(floor(chart),vec2(2.27,68.43))) * 421.3);
		float bar=step(0.28,cell.y)*step(cell.y,0.57)*step(0.09,cell.x)*step(cell.x,0.28+0.66*extent);
		float header=step(0.88,page.y);
		float active = 1.0-smoothstep(0.0,0.12,abs(page.y-fract(TIME*0.22)));
		light*=0.035+0.67*bar+active*0.09+0.44*header;
		if(abs(UV2.x-.2635)<.001){
			// The reception panels have real lettering. Transmission drops
			// around the gasket, independent of the LCD's printed header.
			float border=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
			float seal=smoothstep(.001,.018+px,border);
			float line=1.-smoothstep(.0005,.0015+px,abs(UV.y-.098));
			light=paint*seal*(.039+.041*step(.098,UV.y)+.19*line+.016*active);
			rough=.239+.175*grain+.19*(1.-seal);
		}
		// A thumb-width patch on the lower pad scatters the backlight.
		float touch=1.-smoothstep(.006,.048,length(UV-vec2(.041,-.069)));
		float smear=texture(metal,UV*vec2(4.1,7.4)+lot).r*touch*detail;
		rough+=smear*.26;
		light*=1.-.27*smear;
		ink*=0.081;
	} else if(finish == 26 || finish == 27){
		bool seat = finish==26;
		float plank = seat ? floor(p.z/.146+3.) : 0.;
		float at = p.z - (seat ? (plank-2.5)*.146 : 0.);
		float h = p.y - (seat ? .498 : 0.);
		float end = (seat ? 1.548 : 1.873)-abs(p.x);
		float side = (seat ? .067 : .049)-abs(at);
		float offset = fract(.7185*plank+lot);
		// Follow each plank across the bullnose. Saw marks and growth
		// rings are only exposed where the cut crosses the grain.
		vec2 uv = vec2(p.x*.56+offset, at*1.36+plank*.39+lot);
		if(n.z>n.y) uv.y+=h*1.36;
		if(n.x>.72) uv.x+=h*1.79;
		vec3 patina=texture(walnut,uv).rgb;
		float old=texture(walnut_r,uv).r;
		vec2 relief=texture(walnut_n,uv).rg*2.-1.;
		float score=texture(hairlines,uv*vec2(1.19,2.31)).r;
		float speck=texture(metal,uv*vec2(3.6,5.9)).r;
		float rubbed=smoothstep(.28,.73,.27+2.75*(old-.63)+.28*speck);
		float crown=1.-smoothstep(.002,.033,min(side,end));
		float chipped=crown*smoothstep(.56,.89,speck+.25*score)*detail;
		float handling=smoothstep(.016,.048,h)*(seat ? .64+.28*sin(p.x*5.+offset) : 1.);
		ink *= vec3(.33,.34,.30)+patina*vec3(5.4,6.7,7.8);
		ink *= .89+.24*rubbed+.22*handling+.14*crown;
		float cuts=length(vec2(at-.013,h+.067+offset*.078));
		float rings=1.-smoothstep(.0022,.0052,fwidth(cuts));
		if(n.x>.72) ink *= (.64+.09*rings*sin(cuts*701.+relief.x*1.3));
		if(seat){
			float hole=length(vec2(abs(p.x)-1.43,at));
			float dark=1.-smoothstep(.015,.038+px,hole+.008*grain);
			ink*=1.-.72*dark;
			// Old spilled drink and a broken condensation print. Fixed in
			// seat space, narrow enough to bridge two slats and their gap.
			vec2 spot=p.xz-vec2(-.84+lot*.48,.093+.105*fract(2.9*lot));
			float ring=abs(length(spot)-.051+.002*grain);
			float tea=(1.-smoothstep(.001,.004+px,ring))*smoothstep(.17,.72,speck)*detail;
			tea*=smoothstep(.22,.5,lot)*max(0.,face.y);
			ink*=1.-tea*.53;
			rough+=tea*.12;
			// Bind to the occupied seat only. The voids between planks
			// remain transparent because shading lives on the wood itself.
			if(travel_kit>.5 && face.y>.38){
				vec2 q=p.xz-vec2(.28,-.086);
				vec2 book=vec2(dot(q,vec2(.94275,-.33349)),dot(q,vec2(.33349,.94275)));
				q=p.xz-vec2(.71,.018);
				vec2 body=vec2(dot(q,vec2(.85252,.52269)),dot(q,vec2(-.52269,.85252)));
				float runners=contact_distance(vec2(abs(body.x)-.126,body.y+.01),vec2(.033,.091));
				float camera=contact_distance(body,vec2(.149,.078));
				float mug=length(p.xz-vec2(.09,.076))-.054;
				float support=min(mug,min(runners,contact_distance(book,vec2(.064,.143))));
				blocked=max(support_shade(support,.051,px),.62*support_shade(camera,.118,px));
				blocked*=1.-smoothstep(10.,13.,length(VERTEX));
			}
		}
		float exposed=clamp(.30*chipped+detail*score*(.36+.38*crown),0.,.68);
		ink=mix(ink,vec3(.51,.298,.154),exposed);
		rough+=.46*(old-.55)-.124*handling-.042*crown+.24*exposed;
		NORMAL=fibre_normal(NORMAL,dx,dy,uv,relief*.43*detail);
	} else if(finish == 23){
		// Top and fronts of the angled worktop use the same board space.
		// The vertical ribs by the doors each come from a different cut.
		if(p.x>3. && p.z<0.){
			vec2 q=p.xz-vec2(5.89,-5.42);
			vec2 desk=vec2(dot(q,vec2(.771246,.636537)),dot(q,vec2(-.636537,.771246)));
			vec2 uv=vec2(desk.x,desk.y+min(0.,p.y-1.059))*.85;
			ink *= .5+texture(walnut,uv).rgb*vec3(6.,7.,8.);
			float edge=smoothstep(.33,.52,desk.y)*clamp(.74+grain,.0,1.);
			float ring=abs(length(desk-vec2(1.263,.282))-.045);
			float stain=(1.-smoothstep(.001,.004+px,ring))*clamp(.6-grain,.1,.9)*detail;
			float contact=texture(hairlines,uv*1.5).r*(.29+.63*edge)*detail;
			rough += .23*stain-.12*edge+.12*grain+.31*contact;
			ink *= 1.+.36*edge-.48*stain;
			ink=mix(ink,vec3(.51,.263,.116),contact);
			if(face.y>.5){
				vec2 pair=vec2(abs(desk.x),desk.y);
				float lamp=length(pair-vec2(1.73,-.165))-.123;
				float screen=contact_distance(pair-vec2(.76,-.147),vec2(.147,.0785));
				float papers=contact_distance(desk-vec2(-1.352,.116),vec2(.179,.118));
				float pad=contact_distance(desk-vec2(.157,.262),vec2(.193,.128));
				float cups=min(length(desk-vec2(-.275,-.142)),length(desk-vec2(1.447,.188)))-.042;
				blocked=max(support_shade(min(screen,lamp),.141,px),
						support_shade(min(min(papers,pad),cups),.051,px));
				// The bronze foot reflects the table lamp across the varnish.
				light+=ink*vec3(.23,.14,.062)*(1.-smoothstep(.03,.38,lamp));
			}
			NORMAL=fibre_normal(NORMAL,dx,dy,uv,(texture(walnut_n,uv).rg-.5)*.64*detail);
		} else {
			vec2 uv=vec2(metres.x*1.69+lot,p.y*.42+floor(abs(p.x)*4.59)*.295);
			ink *= .39 + texture(timber,uv).rgb * 2.15;
			ink *= .67+.33*smoothstep(.35,.82,p.y+.1*grain);
			rough+=.16*grain;
		}
	} else if(finish == 29){
		// Chipped enamel reveals cold steel at the rolled seams. Repeated
		// handling buffs a shallow oval beside the card reader. Reserve
		// heavy brass abrasion for the actual kick guards below.
		vec2 uv=metres*vec2(1.83,1.12)+vec2(lot,-lot);
		float dull=texture(metal,uv).r;
		float score=texture(hairlines,uv*1.74).r;
		float edge=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
		float lip=1.-smoothstep(.002,.013+px,edge);
		float touch=1.-smoothstep(.025,.19,length((p.xy-vec2(1.59,1.41))*vec2(1.,.62)));
		float exposed=detail*score*(.039+.42*lip+.114*touch);
		ink*=.61+.74*dull+.21*grain;
		ink=mix(ink,vec3(.46,.43,.36),exposed);
		metallic+=exposed*.36;
		rough+=.18*grain+.13*(dull-.5)-.12*touch-.07*lip;
	} else if(finish == 28){
		// Luggage strikes the bottom of the patinated brass guards.
		vec2 uv=metres*vec2(2.4,3.8)+vec2(lot,-lot);
		float score=texture(hairlines,uv).r;
		float dull=texture(metal,uv*.41).r;
		float hit=clamp(2.25*score+.37*smoothstep(.73,.89,dull),0.,1.)*detail;
		float dirt=1.-smoothstep(.01,.16,p.y+.058*grain);
		ink=mix(ink*(.44+.91*dull)*(1.-.61*dirt),vec3(.81,.618,.311),hit);
		metallic+=.25*hit;
		rough+=.19*dirt+.12*grain-.17*hit;
	} else if(finish == 24){
		vec3 hide=texture(vinyl,metres*.87+lot).rgb;
		vec3 creases=clamp(hide/vec3(.015,.048,.053),vec3(.31),vec3(2.1));
		ink *= (.79+.49*texture(fabric,metres*1.9).r)*creases;
		rough += clamp(.15*(1.-creases.g),-.13,.13);
	} else if(finish == 25){
		// Real leaf charts follow the curled halves of each broadleaf.
		vec3 scan=texture(planter,UV2).rgb;
		float mask=texture(planter_a,UV2).r;
		if(mask<.34) discard;
		float rib=1.-smoothstep(.014,.071+fwidth(UV.x),abs(UV.x));
		ink=mix(scan*vec3(1.32,1.44,1.17),ink*(.34+3.7*scan.g),.49);
		ink*=.69+.32*UV.y+.18*rib;
		NORMAL=fibre_normal(NORMAL,dx,dy,UV2,(texture(planter_n,UV2).rg-.5)*.88*detail);
		rough=.42+.09*rib;
		light+=ink*.091;
	} else if(finish == 11){
		// Frosted decorative fittings retain a soft edge in bright interiors.
		light *= .63+.047*grain*detail;
		rough = max(rough,.31);
	} else if(finish == 0 || finish == 6){
		if(metallic>.25){
			vec3 alloy=texture(satin,metres*.57+lot).rgb;
			ink*=clamp(alloy/vec3(.366,.28,.166),vec3(.4),vec3(1.75));
			rough+=.46*(.28-alloy.g);
		}
		float edge = min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
		float polish = (1.0 - smoothstep(0.0,0.009+px,edge)) * (1.0-smoothstep(0.01,0.07,px));
		polish*=clamp(.54+grain,0.,1.);
		ink *= 1.0 + grain * 0.41;
		ink += vec3(.071,.052,.031)*polish*metallic;
		rough += grain*0.19-polish*0.18;
		light += vec3(0.012,0.021,0.026) * metallic;
		if(finish == 6) {
			float rim = 1.0 - max(0.0, dot(NORMAL,VIEW));
			light += vec3(0.042,0.095,0.15)*pow(rim,2.0);
		}
	}
	ALBEDO = ink*(1.-blocked);
	ROUGHNESS = clamp(rough+.19*blocked,0.09,1.0);
	METALLIC = metallic;
	light+=nearby_strips(VERTEX,VIEW,NORMAL,INV_VIEW_MATRIX,ALBEDO,ROUGHNESS,METALLIC);
	EMISSION = light*(1.-blocked);
}
