// Cabin trim, upholstery, pressure liners (7) and fabricated box sections (8).
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relay_mill.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"
uniform sampler2D service_manual : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D wool_boucle_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wool_boucle_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D fabric_leather_01_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D fabric_leather_01_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D fabric_leather_01_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
uniform int kind = 0;
uniform vec3 col : source_color = vec3(0.05, 0.052, 0.056);
uniform vec3 col2 : source_color = vec3(0.6, 0.6, 0.6);
uniform float rough = 0.6;
uniform float wear = 0.4;
uniform float dust = 0.3;
uniform float scale = 1.0;
uniform float alloy = 0.;
uniform bool flight_trim = false;
uniform bool milled = false;
uniform bool keycap = false;
uniform vec4 fitting_uv = vec4(0.);
uniform sampler2D fitting_ao : hint_default_black, repeat_disable, filter_linear_mipmap;
uniform float turned_radius = 0.;
// Optional half dimensions of a pattern-cut pad in metres. The XZ
// chart is used for the pan and XY for a back, headrest or wrist pad.
uniform vec2 pad = vec2(0.);
uniform bool pan = false;
varying vec3 P; varying vec3 local_n;
varying flat vec3 stock;
void vertex() {
	stock=vec3(1.);
	if(kind==8) stock=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	local_n=NORMAL;
	// The same die serves narrow rails and long columns. Rebuild the roll
	// in metres so a 10 m member never stretches its corners lengthwise.
	if(kind==8 && UV2.x < -42.5){
		vec3 dims=max(stock,vec3(.0001));
		float radius=min(.11,min(dims.x,min(dims.y,dims.z))*.165);
		vec3 radial=normalize(NORMAL);
		VERTEX=sign(VERTEX)*(.5-radius/dims)+radial*radius/dims;
		NORMAL=normalize(radial*dims);
	}
	P=VERTEX*scale*stock;
}
float press(float d,float radius,float pixel) {
	return (1.-smoothstep(radius-.48*pixel,radius+.48*pixel,abs(d)))*min(1.,2.*radius/pixel);
}
void fragment() {
	vec2 uv = local_chart(P,local_n);
	float px = max(.0001,length(fwidth(P)));
	float grain_pitch=kind==8 ? 1.35 : 6.;
	float n1 = mix(vnoise3(P*grain_pitch),.5,smoothstep(.24,.86,px*grain_pitch));
	float near_ = 1.-smoothstep(.005,.024,px);
	float n2 = kind==8 ? .5 : mix(.5,vnoise2(uv*59.),near_);
	float smudge = kind==8 ? 0. : smoothstep(.51,.79,vnoise2(uv * 3.0 + 7.0));
	vec3 c = col; float r = rough; float m = 0.0; float H = 0.0;
	float spec=.45;
	float occlusion=1.;
	bool diagram=kind==7 && abs(UV2.x-982.)<.125;
	if (kind == 0) {          // soft-touch polymer
		c *= .89 + .22*n1; r = rough+.12*(n2-.5)-.118*smudge; H = n2*.31;
		spec=.33;
	} else if (kind == 1) {   // painted metal
		c *= .91+.18*n1; r=rough+.093*(n2-.5)-.075*smudge;
		// Chips concentrate on chamfers where a tool can reach bare metal.
		vec3 a = abs(normalize(local_n));
		float edge_wear = 1.-smoothstep(.78,.998,max(a.x,max(a.y,a.z)));
		// A full sloping instrument panel is also off-axis. Only pick
		// out its bevel where the surface normal actually changes.
		if (flight_trim) edge_wear *= smoothstep(.028,.35,length(fwidth(local_n)));
		float chip = near_*wear*smoothstep(.54,.81,n2)*edge_wear;
		c=mix(c,vec3(.36,.355,.33),chip); m=.91*chip; r=mix(r,.32,chip);
		H=-chip*.34+n2*.13;
	} else if (kind == 2) {   // brushed metal
		float br = flight_trim ? .5 : mix(.5,vnoise2(uv*vec2(5.,460.)),1.-smoothstep(.0008,.004,px));
		c = col2 * (.87+.26*br); m=.94; r=rough+.21*(br-.5)+.058*smudge; H=br*.16;
	} else if (kind == 3) {   // woven cabin upholstery
		r=max(.69,rough)+.09*(n1-.5); spec=.24;
		c*=.87+.24*n2+.08*n1;
	} else if (kind == 5) {   // quilted seat hide
		vec2 q = uv * 11.8;
		vec2 d = vec2(q.x + q.y,q.x - q.y)*.7071;
		vec2 f = abs(fract(d) - .5);
		float edge = .5-max(f.x,f.y);
		float seam = (1.-smoothstep(.01,.075+px*4.,edge))*near_;
		float puff = smoothstep(.008,.34,edge)*near_;
		float stitches = abs(fract((f.x>f.y ? d.y : d.x)*11.)-.5);
		float thread = (1.-smoothstep(.17,.36,stitches))*seam*(1.-smoothstep(.001,.005,px));
		c *= .91+.2*n2-.53*seam+.07*puff;
		c = mix(c,vec3(.108,.082,.057),thread*.53);
		r=rough-.064*puff-.063*smudge+.17*seam;
		H=puff*3.72-seam*1.4+.49*thread;
		occlusion=1.-.51*seam;
		spec=.36;
	} else if (kind == 9) {   // stitched flight cushions
		vec2 p = pan ? P.xz : P.xy;
		float front = pan ? abs(local_n.y) : abs(local_n.z);
		float face = smoothstep(.52,.95,front);
		float skin = min(.036,.33*pad.x);
		vec2 q = abs(p)-pad+skin;
		float edge = skin-length(max(q,vec2(0.)))-min(max(q.x,q.y),0.);
		float welt = min(.042,pad.x*.41);
		float border = edge-welt;
		float seam = press(border,.00195,px);
		float line = press(abs(border)-.0043,.00066,px);
		vec2 run = abs(p)-pad;
		float stitch = fract((run.x>run.y ? p.y : p.x)*137.);
		float thread = line*(1.-smoothstep(.22,.42,abs(stitch-.5)))*face;
		float insert = smoothstep(-.004,.006,border)*face;
		// Roll the foam under the cover, then compress the sewn joints.
		float channel = abs(fract((p.y+.018)/.084)-.5)*.084;
		float rib = insert*(1.-smoothstep(.003,.025,channel))*step(.19,pad.x);
		float cord = press(channel,.0018,px)*insert;
		float crown = smoothstep(.0,.014,abs(border));
		float punch = length(fract(p*vec2(184.,166.))-.5);
		float vent = (1.-smoothstep(.065,.185,punch))*(1.-smoothstep(.0008,.0032,px))*insert;
		c *= mix(vec3(.32,.42,.49),vec3(1.13,1.14,1.14),insert);
		c *= 1.+.14*(n2-.5)-.19*rib-.44*cord-.48*vent;
		c = mix(c,vec3(.54,.306,.117),thread*.84);
		r = rough+.07*insert-.06*crown+.105*rib-.045*smudge;
		H = (crown*2.12-seam*1.44-3.5*rib-.85*cord+.61*thread-.55*vent)*face*near_;
		occlusion = 1.-.56*face*seam-.20*rib;
		spec = .35;
	} else if (kind == 6) {   // hand-polished wrap on the throttle and stick
		r=rough-.128*smudge+.095*(n1-.5);
		spec=.39;
	} else if(diagram) {
		// Vitreous transfer on a separate plate, under the clear finish.
		// Its UVs belong to the ship; neither the flux nor the view drives them.
		float texel=max(length(dFdx(UV)),length(dFdy(UV)));
		vec3 art=patina_face(service_manual,UV2.y,UV,texel);
		vec2 rim=min(UV,1.-UV);
		float return_edge=1.-smoothstep(.0,.021+texel,min(rim.x,rim.y));
		float tone=dot(art,vec3(.24,.65,.11));
		c=art*(.89+.15*n1)*(1.-.32*return_edge)+vec3(.003,.004,.005);
		r=.43+.086*smudge+.09*(n2-.5)-.105*tone;
		m=.046;
		H=.082*tone-.38*return_edge;
		occlusion=1.-.22*return_edge;
	} else if(kind==7) {
		// The flat of each bent sheet has its actual dimensions in UV2.
		// Echo the physical catch and screw centres on the recessed return.
		c=pow(max(COLOR.rgb,vec3(0.)),vec3(2.2))*(.89+.145*n1);
		r=rough+.106*(n1-.5)-.084*smudge;
		spec=.41;
		float fold=0.;
		float bolt=0.;
		float face=max(UV2.x,UV2.y)<4. ? 1. : 0.;
		vec2 edge=UV2-abs(UV);
		float lip=min(edge.x,edge.y);
		float rim=face*press(lip-.018,.0031,px);
		float grain_fade=1.-smoothstep(.014,.068,px);
		if(UV2.y>.6 && UV2.y<1. && UV2.x>.82) {
			float width=(UV2.x+.096)*2.;
			vec2 from_lid=abs(UV-vec2(0.,.084))-vec2(.402*width,.468);
			float lid=max(max(from_lid.x,from_lid.y),dot(from_lid,vec2(.7071))+.025);
			fold=press(lid,.0054,px);
			float flange=press(lid+.026,.006,px);
			float dust_line=(1.-smoothstep(.0,.052,abs(lid)))*grain_fade;
			float inset=1.-smoothstep(-.022,.022,lid);
			vec2 catch_pos=UV-vec2(sign(P.x)*width*.327,-.017);
			vec2 bevel=abs(catch_pos)-vec2(.12,.227);
			float frame=max(max(bevel.x,bevel.y),dot(bevel,vec2(.7071))+.034);
			float latch=1.-smoothstep(-.004,.008+px,frame);
			// A paired compression rib crosses the lower flange above the scuff strip.
			float rib=press(abs(UV.y+.462)-.028,.006,px)*(1.-smoothstep(.31,.345,abs(UV.x)/width));
			float wash=smoothstep(.21,.32,-UV.y)*(1.-smoothstep(.42,.62,-UV.y));
			// The vent and release housing sit proud of the pressure liner.
			// A deep seat at the gasket, softened enamel around the handle,
			// and streaks directly below the slats follow the real fittings.
			float grille=max(abs(UV.x)-width*.295,abs(UV.y-.48)-.16);
			float seat=max(1.-smoothstep(-.008,.094,grille),1.-smoothstep(-.014,.067,frame));
			float rolloff=1.-smoothstep(.002,.161,lip);
			float handled=(1.-smoothstep(.013,.164,frame))*(.52+.48*smudge);
			float vent=smoothstep(.045,.318,UV.y)*(1.-smoothstep(.315,.336,UV.y))
				*(1.-smoothstep(.25,.31,abs(UV.x)/width));
			float exhaust=vent*mix(.5,vnoise2(vec2(P.z*46.,P.y*3.9)),grain_fade);
			// One tone per sheet. Its centre is recovered in ship space, so
			// the two sides of the aisle do not share a grunge pattern.
			float batch=hash12(vec2(floor((P.z-sign(P.x)*UV.x)*4.+.5),sign(P.x)));
			// Blue-grey service replacements have the same contact shadows
			// as the original ivory enamel, with fewer deposits and wipes.
			float age=mix(.18,1.,smoothstep(.60,.74,COLOR.r));
			float soot=.17*rolloff+.37*seat+age*(.37*exhaust+.145*wash*(.45+n1));
			c*=mix(vec3(.78,.753,.697),vec3(.992,1.,1.034),batch);
			c*=1.-.076*inset-.19*dust_line-.28*latch-.079*handled;
			// Pulls are repeatedly wiped above the striker. On the lower
			// return, water and dust follow the two pressed corners.
			vec2 wipe=catch_pos*vec2(1.,.62);
			float rubbed=(1.-smoothstep(.13,.30,length(wipe)))*grain_fade*age;
			float swath=vnoise2(vec2(wipe.x*23.,length(wipe+vec2(.16,.01))*86.));
			float washline=age*press(abs(catch_pos.x+.002*(swath-.5))-.138,.006,px)
				*smoothstep(.14,.22,-catch_pos.y)*(1.-smoothstep(.23,.41,-catch_pos.y));
			c*=1.-.13*rubbed*swath-.21*washline*n1;
			r+=rubbed*(swath*.22-.19)+washline*.09;
			c*=1.-vec3(.95,1.,1.04)*soot;
			c+=vec3(.063,.06,.055)*(flange+rib);
			fold=max(fold,press(frame,.005,px));
			H+=2.6*flange+2.7*rib-3.4*inset-2.1*latch;
			occlusion=1.-.50*seat-.22*rolloff;
			r+=.107*dust_line-.087*flange+.042*inset+.22*soot-.174*handled;
		} else if(face>.5 && UV2.x>.1 && UV2.y>.04) {
			// Riveted enamel badges, with a worn top edge on the rub rail.
			vec2 pin=edge-vec2(.032,.022);
			bolt=press(length(pin),.009,px);
			if(UV2.x>.73) {
				fold=press(lip-.012,.002,px);
				float drag=1.-smoothstep(.002,.022+px,abs(UV.y-.038+.016*(n1-.5)));
				float worn=drag*smoothstep(.47,.76,n1+.19*(n2-.5))*grain_fade;
				c*=.74+.28*smoothstep(-.05,.06,UV.y);
				c=mix(c,vec3(.19,.18,.15),.8*worn);
				r+=.087*smudge-.164*worn;
			}
		}
		float chip=(1.-smoothstep(.001,.016,lip))*face*smoothstep(.46,.8,n2)*near_;
		float cut=max(fold,.72*rim);
		c=mix(c,vec3(.182,.194,.207),max(bolt,.63*chip));
		c*=1.-.69*cut;
		m=mix(.025,.77,max(chip,bolt));
		r+=.142*cut-.086*bolt;
		H+=.16*n2-6.2*cut+2.2*bolt;
		occlusion*=1.-.42*cut;
	} else if(kind==8) {
		// Scaled BoxMesh instances carry no metre UVs. Work in the beam's
		// local section so joints meet at both ends of an inclined brace.
		vec2 size=local_chart(stock,local_n);
		vec2 p=size.x>size.y ? uv.yx : uv;
		vec2 dims=vec2(min(size.x,size.y),max(size.x,size.y));
		vec2 rim=dims*.5-abs(p);
		float broad=smoothstep(.42,1.16,dims.x);
		float step_y=dims.y/max(1.,round(dims.y/4.3));
		float station=(p.y+dims.y*.5)/step_y;
		float joint=(.5-abs(fract(station)-.5))*step_y;
		float offset=min(.174,dims.x*.148);
		float recess=press(joint,.029,px)*broad;
		float collar=press(joint,.165,px)*broad;
		float lip=press(rim.x-offset,.023,px)*broad;
		float channel=press(rim.x-offset-.064,.012,px)*broad;
		vec2 centre=vec2(rim.x-offset-.133,joint-.1);
		float stud=press(length(centre),.043,px)*broad;
		float socket=press(length(centre),.019,px)*broad;
		float patina=1.-smoothstep(.0,.26,min(joint,rim.x));
		float nick=smoothstep(.41,.79,n1)*press(rim.x,.033,px);
		float section=hash12(vec2(floor(station),dims.y));
		c*=.888+.143*section+.077*n1;
		c*=1.-.116*patina-.132*collar-.48*lip-.204*channel;
		c=mix(c,vec3(.252,.258,.249),max(.68*nick,stud));
		c*=1.-.68*max(recess,socket);
		float metal_edge=max(stud,nick);
		m=mix(alloy,.87,metal_edge);
		r=rough+.119*patina+.122*recess-.137*metal_edge;
		H=14.*collar-13.*recess-16.*lip-6.*channel+15.*stud-9.*socket;
		occlusion=1.-.42*max(recess,lip);
	} else {                  // carbon weave
		vec2 q = uv * 120.0; vec2 cc = floor(q);
		float w = mod(cc.x + cc.y, 2.0);
		float s = (w > 0.5) ? fract(q.x) : fract(q.y);
		c = col * (0.7 + 0.6 * sin(s * 3.14159)); r = 0.25; H = sin(s * 3.14159) * 0.3;
	}
	// Each liner and structural member takes a different cut. Keep the
	// sampling in hardware space as the airframe rolls or the gate moves.
	if(!diagram && (kind==0 || kind==1 || kind==2 || kind==7 || kind==8)){
		vec2 chart=uv*(kind==0 ? vec2(1.84) : (kind==2 ? vec2(.39,1.47) : vec2(.58)));
		vec2 phase=vec2(.17,.49);
		if(kind==7){
			chart=UV*vec2(.58,.73);
			float centre_z=P.z-UV.x*sign(P.x);
			phase=hash22(vec2(sign(P.x),floor(centre_z*2.+.5)));
		}
		if(kind==8){
			vec2 span=local_chart(stock,local_n);
			chart=(span.x>span.y ? uv : uv.yx)*vec2(.236,.61);
			phase=hash22(span+.137);
		}
		vec3 rolled=mill_cut(chart,phase);
		float response=(kind==8 ? .86 : .73)*(1.-smoothstep(.019,.18,length(fwidth(chart))));
		H+=.23*mill_finish(rolled,response,c,r);
	}
	float up = smoothstep(0.4, 0.9, local_n.y);
	// The finish follows the part through instancing, including the rotary
	// cap. Tool marks disappear when the pixel covers their full pitch.
	if (flight_trim) {
		float resolve=1.-smoothstep(.0018,.006,px);
		float fine=1.-smoothstep(.00065,.0021,px);
		float brush=(vnoise2(uv*vec2(24.,1380.))-.5)*fine;
		brush*=1.-smoothstep(.00053,.00102,fwidth(uv.y));
		float pass_line=(vnoise2(uv*vec2(5.,169.)+8.3)-.5)*resolve;
		float bead=kind==2 || milled ? 0. : (vnoise2(uv*735.)-.5)*fine;
		if(kind==2) {
			// Drawn titanium and steel, satin across the grain.
			float lay=brush+.32*pass_line;
			m=.89;
			c=col2*(.84+.41*lay+.08*(n1-.5));
			r=rough+.052+.29*lay+.049*smudge;
			H=.176*lay;
			if(turned_radius>0.){
				// Screws and the switch boss are turned around local Y.
				vec2 face_uv=P.xz/turned_radius;
				float rad=length(face_uv);
				float aa=px/turned_radius;
				float cap=smoothstep(.80,.95,abs(local_n.y));
				float dial=step(.01,turned_radius);
				float chamfer=smoothstep(.77-aa*.4,.994+aa*.4,rad)*cap;
				float groove=press(rad-mix(.728,.784,dial),.044,aa)*cap;
				vec2 u=abs(face_uv);
				float hex=max(u.y,dot(u,vec2(.866025,.5)));
				float socket=(1.-smoothstep(.348-aa*.47,.40+aa*.47,hex))*(1.-dial)*cap;
				float tool=sin(rad*124.)*(1.-smoothstep(.013,.049,aa))*cap;
				float ring=press(rad-.524,.021,aa)*dial*cap;
				float groove_mask=max(groove,ring);
				float edge=1.-smoothstep(.22,.90,aa);
				float score=edge*(groove_mask*.75+socket);
				// The oxidised driver recess must stay dark in direct light.
				c=col2*mix(.36,.72,dial)*(1.+.12*tool-.91*score+.25*chamfer);
				m=mix(.86,.11,socket);
				spec=.31-.26*socket;
				r=mix(.49,.358,dial)+.069*tool+.24*score-.076*chamfer;
				H=(.021*tool-.54*groove_mask-1.68*socket-.56*chamfer)*edge;
				occlusion=1.-.76*socket-.12*groove_mask;
			}
		} else if(kind==1) {
			// Dark insert is milled aluminium. The surround is powder
			// coated, with only the crest of the bevel polished by use.
			float bevel=1.-smoothstep(.72,.994,max(max(abs(local_n.x),abs(local_n.y)),abs(local_n.z)));
			float bright=bevel*near_*smoothstep(.27,.74,n2);
			float lay=.74*brush+.19*pass_line;
			float base=milled ? .324 : .07;
			c*=milled ? vec3(.79,.87,.94)*(1.+.39*lay) : (1.+.145*bead+.074*pass_line)*vec3(.81,.866,.902);
			c=mix(c,vec3(.156,.156,.146),bright*wear*.85);
			m=mix(base,.82,max(bright*.52,m));
			r=rough+(milled ? .175*lay+.003 : .083*bead+.023)-.035*smudge-.067*bright;
			H+=milled ? .074*lay : .067*bead;
			spec=milled ? .458 : .356;
		} else {
			// Finger-polish stays on the raised face of the moulded key.
			float face=keycap ? smoothstep(.74,.97,local_n.z) : 0.;
			float thumb=(1.-smoothstep(.004,.016,length(P.xy)))*face;
			float edge=keycap ? 1.-smoothstep(.49,.98,abs(local_n.z)) : 0.;
			c*=1.+.29*bead+.085*(n2-.5)+.25*edge;
			r=rough+.145*bead+.084-.132*thumb;
			H=.153*bead+.044*n2;
			spec=keycap ? .32 : .202;
		}
	}
	// The plate samples its surrounding static hardware in its own plane.
	// The dial's stationary bed faces up in cylinder space, the other
	// panels face forward. Never attenuate the separate emissive meshes.
	float fitting=0.;
	if(fitting_uv.z>0.){
		vec2 plane=kind==2 ? P.xz : P.xy;
		float front=kind==2 ? local_n.y : local_n.z;
		vec2 st=plane*fitting_uv.zw+fitting_uv.xy;
		fitting=texture(fitting_ao,st).r*smoothstep(.28,.82,front);
		fitting*=1.-smoothstep(.0028,.009,px);
		occlusion*=1.-.9*fitting;
		c*=1.-.55*fitting;
	}
	float deposit=up*dust*smoothstep(.4,.74,n1);
	c=mix(c,vec3(.105,.093,.081),.086*deposit);
	ALBEDO=c; ROUGHNESS=clamp(r+.076*deposit,.04,1.); METALLIC=m; SPECULAR=spec;
	AO=occlusion; AO_LIGHT_AFFECT=.52+.46*fitting;
	NORMAL = bump_dd(VERTEX, NORMAL, H * 0.0006, 1.0);

	// Turned caps already have a lathe profile, skip the plate texture.
	if(!diagram && turned_radius==0. && (kind==1 || kind==2 || kind==7 || kind==8)){
		// Map only the grain in the centre of a plate. The original scan's
		// welded seams would be out of scale on a small instrument bezel.
		vec2 chart=uv*(kind==2 ? vec2(.095,.68) : vec2(.174,.205))+vec2(.62,.299);
		if(kind==7){
			// Sample a single unwelded patch of the scan on each enamel
			// face. The long side follows the rolling direction.
			vec2 flip=step(vec2(.5),hash22(vec2(floor(COLOR.r*255.+.5),sign(P.x))))*2.-1.;
			chart=UV*flip*vec2(.058,.155)+vec2(.426,.299);
		}
		if(kind==8) chart=uv*vec2(.091,.124)+vec2(.316,.561);
		float response=kind==8 ? 1.-smoothstep(.19,.79,px) : 1.-smoothstep(.011,.07,px);
		if(flight_trim) response*=kind==2 ? .19 : .076;
		float surface=texture(metal_plate_02_d,chart).g-.067;
		float scatter=texture(metal_plate_02_r,chart).r-.659;
		float grain=clamp(surface*(kind==8 ? 6.4 : 4.87),-.251,.25);
		ALBEDO*=1.+response*grain;
		ROUGHNESS+=response*clamp(scatter*.59,-.161,.185);
		NORMAL=relief_normal(VERTEX,NORMAL,chart,texture(metal_plate_02_n,chart).rg,response*(kind==7 ? .38 : .58));
	}else if(kind==3){
		vec2 scan_uv=uv*1.48;
		float response=.84*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
		NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(wool_boucle_n,scan_uv).rg,response*.84);
		ROUGHNESS+=response*.5*(texture(wool_boucle_r,scan_uv).r-.656);
	}else if(kind==5 || kind==6 || kind==0 || kind==9){
		// Centre the pattern between the scan's seams. Its neutral XY
		// channels measure 113/255, so remove their tilt before scaling.
		vec2 chart=uv*(kind==0 ? 2.16 : 1.29)+vec2(.722,.49);
		float response=(kind==0 ? .42 : 1.)*(1.-smoothstep(.012,.061,px));
		if(flight_trim) response *= .27;
		vec2 xy=texture(fabric_leather_01_n,chart).rg+vec2(.058);
		float grain=texture(fabric_leather_01_d,chart).g-.091;
		ALBEDO*=1.+response*clamp(grain*6.1,-.37,.41);
		ROUGHNESS+=response*.56*(texture(fabric_leather_01_r,chart).r-.643);
		NORMAL=relief_normal(VERTEX,NORMAL,chart,xy,response*.87);
	}
	ROUGHNESS=filtered_roughness(ROUGHNESS,NORMAL);
}
