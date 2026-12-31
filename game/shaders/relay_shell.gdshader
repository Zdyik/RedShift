// The ring's skin: swept ceramic plating with a belt of dark glass let into it, and the city moving behind the
// glass. UV is metres (x along the ring, y across the plate). UV2 is the width in metres and 0..1 across it.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/orbital_surface.gdshaderinc"
#include "res://shaders/relay_diode.gdshaderinc"
uniform sampler2D yard_city : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
uniform vec2 belt = vec2(.3,.7);         // glass, as a share of the width. Equal values for none
uniform vec2 rails = vec2(-1.);          // energy lines, same units
uniform float drive = .6;
uniform float axis_y = 3760.;
uniform float plate = 62.;               // plate length in metres
uniform vec3 hull : source_color = vec3(.235,.285,.37);
uniform vec3 energy : source_color = vec3(.10,.56,1.);
uniform vec3 glow : source_color = vec3(1.,.66,.34);     // the light of the decks inside
uniform vec3 neon : source_color = vec3(1.,.16,.42);     // the big rooms
uniform vec3 glow_b : source_color = vec3(1.,.66,.34);   // and further along the ring
uniform float haze = 0.;                 // 1 inside the trade canyon
uniform float life = 1.;
uniform float deck = 17.;                // storey pitch behind the glass
uniform float flow = 620.;               // energy, metres per second
uniform float rail = .75;                // half width of an energy line, metres
uniform float carry = 5.;                // how much a line gains when it is too far off to resolve
uniform bool passenger_guides=false;     // Only Line 3 uses enclosed replaceable lamps.
varying vec3 p;
varying vec3 eye;
varying vec3 n;
void vertex(){ p=VERTEX; n=NORMAL; eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz; }
float line(float d, float w){
	float a=max(fwidth(d),1e-5);
	return (1.-smoothstep(w-a*.5,w+a*.5,abs(d)))*min(1.,w*2./a+.08);
}
// A line of half width w metres at distance d, with the filter width given, so it can be used on traced depths.
float thin(float d, float w, float a){ return (1.-smoothstep(w,w+a,abs(d)))*min(1.,w*2./a+.05); }
vec3 city(vec2 uv, vec3 ray, vec2 px){
	vec3 c=vec3(0.);
	vec3 lamps=mix(glow,glow_b,smoothstep(.35,.65,vnoise2(vec2(uv.x/780.,3.3))));
	for(int k=0;k<3;k++){
		float fk=float(k);
		float z=k==0?9.:(k==1?42.:120.);
		vec2 q=uv+ray.xy/max(ray.z,.2)*z;
		float dim=k==0?1.:(k==1?.42:.2);
		float row=q.y/deck;
		float id=floor(row)+fk*17.;
		float h=fract(row)*deck;
		// Decks: a run of ceiling light with its glow on the floor below, broken where the rooms are dark.
		// Three shifts share the wheel, so some quarter of it is always going to bed.
		float on=smoothstep(.40,.62,vnoise2(vec2(q.x/210.,id*7.3))+.13*sin(TIME*.021+uv.x/1330.+id*.6));
		float bay=mix(.35+.65*step(.22,fract(q.x/13.+hash11(id))),.75,smoothstep(2.,8.,px.x));
		c+=lamps*on*dim*(thin(h-deck+1.2,.45,px.y)*1.9*bay+exp(-(deck-h)*.32)*.10+exp(-h*.8)*.05);
		// Great rooms: haze through several storeys, a different colour in each.
		if(k==1){
			float hall=smoothstep(.50,.92,vnoise2(vec2(q.x/330.,2.7)))*(.35+.65*vnoise2(vec2(q.x/41.,q.y/27.)));
			c+=mix(neon,energy,smoothstep(.3,.7,vnoise2(vec2(q.x/900.,7.1))))*hall*hall*.24;
		}
		// Lift shafts: a bead of light climbing a faint line.
		float sx=q.x/174.+fk*.31;
		float sid=floor(sx);
		float shaft=thin((fract(sx)-.5)*174.,.35,px.x)*step(.45,hash11(sid+fk*11.));
		float bead=pow(fract(q.y/170.-TIME*(.10+.12*hash11(sid*3.1))),18.);
		c+=vec3(.75,.93,1.)*shaft*(.10+3.*bead)*dim;
		// Traffic between the decks: white coming, red going.
		float lane=floor(row*2.+.25);
		float way=hash11(lane+fk*9.)>.5?1.:-1.;
		float gate=step(k==0?.62:.8,hash11(lane*1.7+fk*5.));
		float cx=q.x/64.+TIME*way*(.55+.8*hash11(lane+3.));
		float head=way>0.?1.-fract(cx):fract(cx);
		float body=pow(head,8.)*step(.3,hash11(floor(cx)+lane*7.));
		body=mix(body,.08,smoothstep(12.,40.,px.x));
		c+=(way>0.?vec3(.8,.92,1.):vec3(1.,.18,.09))*body*gate*thin((fract(row*2.+.25)-.5)*deck*.5,.42,px.y)*3.2*dim;
	}
	return c*life;
}
void fragment(){
	vec2 off=vec2(p.x,axis_y-p.y);
	vec3 up=vec3(-off.x,off.y,0.)/max(length(off),1.);
	vec3 along=vec3(up.y,-up.x,0.);
	vec3 e=normalize(p-eye);
	vec3 nn=normalize(n);
	vec3 across=normalize(cross(nn,along));
	if(dot(across,up)<-.02) across=-across;
	vec3 ray=vec3(dot(e,along),dot(e,across),-dot(e,nn));
	vec2 px=max(fwidth(UV),vec2(1e-3));
	float v=UV2.y;
	float w=max(fwidth(v),1e-5);
	float glass=belt.y>belt.x?smoothstep(belt.x-w,belt.x+w,v)*(1.-smoothstep(belt.y-w,belt.y+w,v)):0.;
	float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);
	// Plating: long scales, offset row by row, with finer service seams up close.
	float rows=max(2.,floor(UV2.x/16.));
	float row=floor(v*rows);
	float x=UV.x/plate+row*.37;
	float seam=max(line((fract(x+.5)-.5)*plate,.2),line((fract(v*rows+.5)-.5)/rows*UV2.x,.14));
	float small=max(line((fract(x*5.+.5)-.5)*plate/5.,.06),line((fract(v*rows*5.+.5)-.5)/rows/5.*UV2.x,.05))*(1.-smoothstep(.05,.3,px.x));
	float tone=hash12(vec2(floor(x),row));
	vec3 skin=mix(hull,vec3(.30,.46,.78),rim)*(.84+.26*mix(tone,.5,smoothstep(8.,30.,px.x)));
	// Clamp rails and grouped inspection covers use the same staggered
	// coordinates as the armour. Fade the hardware before the large joint.
	vec2 edge=(.5-abs(fract(vec2(x,v*rows))-.5))*vec2(plate,UV2.x/rows);
	float detail=1.-smoothstep(.21,1.14,max(px.x,px.y));
	float rail_edge=thin(edge.y-.68,.102,px.y)*detail;
	vec2 hatch=abs(edge-vec2(2.25,2.18))-vec2(1.22,.61);
	float cover=max(max(hatch.x,hatch.y),dot(hatch,vec2(.7071))+.18);
	float lid=(1.-smoothstep(-.06,.1+px.x,cover))*step(.63,tone)*detail;
	float lock=thin(cover,.09,max(px.x,px.y))*step(.63,tone)*detail;
	skin*=1.+.23*rail_edge-.238*lid-.46*lock;
	float trim=belt.y>belt.x?max(line((v-belt.x)*UV2.x,.9),line((v-belt.y)*UV2.x,.9)):0.;
	// Ports in the plating: small, lit, sparse. They give it its size.
	vec2 h=vec2(UV.x/27.,v*UV2.x/9.);
	float port=step(.95,hash12(floor(h)+5.))*(1.-smoothstep(.0,.03+px.x/27.,max(abs(fract(h.x)-.5)-.10,abs(fract(h.y)-.5)-.07)))*(1.-smoothstep(3.,14.,px.x));
	vec3 inside=glass>0.01?city(UV,ray,px):vec3(0.);
	// Glazing bars every 60 m, swept with the ring.
	float brace=line((fract((UV.x+v*UV2.x*.55)/61.)-.5)*61.,.38);
	ALBEDO=mix(mix(skin*(1.-.55*max(seam,small*.7)),vec3(.46,.42,.36),trim),mix(vec3(.006,.010,.018),vec3(.05,.06,.075),brace),glass*(1.-trim));
	METALLIC=mix(.25,.7,max(trim,glass*.4*brace));
	ROUGHNESS=mix(.5+.1*seam,.3,glass*(1.-brace));
	ROUGHNESS+=(.122*lock+.055*lid-.105*rail_edge)*(1.-glass);
	CLEARCOAT=.2*(1.-glass);
	CLEARCOAT_ROUGHNESS=.42;
	SPECULAR=.32;
	// Use the same metre chart on the broad swept surfaces and port fairing.
	// The intermediate tier remains resolved when rivets are subpixel.
	float structural_depth=0.;
	float shields=1.;
	if(orbital_finish){
		vec2 metres=vec2(UV.x,v*UV2.x);
		float footprint=max(px.x,px.y);
		vec2 grid=metres/vec2(42.,26.);
		vec2 tile=floor(grid);
		float stamp=hash12(tile+63.);
		vec2 lips=.5-abs(fract(grid)-.5);
		float edge_dist=min(lips.x*42.,lips.y*26.);
		float active=1.-smoothstep(5.,22.,footprint);
		float joint=(1.-smoothstep(.14,.61+.52*footprint,edge_dist))*active;
		float ports=step(.66,stamp)*(1.-joint);
		float carbon=exp(-edge_dist*.57)*(.31+.68*vnoise2(metres*vec2(.076,.20)));
		vec4 finish=yard_coating(metres,grid,vec2(0.),joint,ports,step(stamp,.24),carbon);
		vec3 cast=finish.rgb*mix(.21,.51,stamp)*vec3(.79,.91,1.);
		float stack=vnoise2(metres/vec2(183.,44.));
		vec2 rack=.5-abs(fract(metres/vec2(186.,78.))-.5);
		float pier=(1.-smoothstep(.028,.061+footprint/290.,rack.x));
		float slab=max(pier,1.-smoothstep(.024,.054+footprint/135.,rack.y));
		float shade=smoothstep(.64,.69,stack)*.83;
		float service=max(slab,shade)*(1.-smoothstep(12.,29.,footprint));
		float opaque=max(service,1.-glass);
		vec3 ducts=texture(yard_orbital,metres/vec2(31.,38.)).rgb;
		cast=mix(cast,ducts*vec3(.44,.52,.60),slab*.92);
		cast*=1.-.62*carbon-.16*lock;
		ALBEDO=mix(ALBEDO,cast,opaque*(1.-.64*trim)*.89);
		METALLIC=mix(METALLIC,.31+.34*ports,opaque);
		ROUGHNESS=mix(ROUGHNESS,.41+.17*stamp+.13*carbon,opaque);
		AO=1.-.49*joint*opaque-.26*carbon;
		structural_depth=opaque*(finish.a-.27*joint+.42*slab-.12*ports)*active;
		// The light boxes sit behind the pressure glass. Crop on whole floors
		// and window axes, holding the structural posts on the outer plane.
		vec2 rear=(UV+ray.xy/max(.29,ray.z)*5.8)/vec2(deck*5.3,-deck*4.2);
		vec2 section=floor(rear);
		vec2 offset=floor(hash22(section+95.)*vec2(12.,6.))/vec2(12.,6.);
		vec3 rooms=textureGrad(yard_city,rear+offset,dFdx(rear),dFdy(rear)).rgb;
		float awake=.42+.84*vnoise2(vec2(metres.x*.021,floor(metres.y/deck)));
		vec3 ambient=mix(vec3(.79,.92,1.12),vec3(1.16,.87,.60),stack);
		inside=mix(inside*(.21+.35*stack),inside*.44,smoothstep(1.,6.,footprint))
				+rooms*ambient*life*awake*1.73;
		inside*=1.-.97*service;
		brace*=.73;
		shields=(.83-.58*slab)*(.75+.25*stamp);
	}
	// Energy lines: a hot core, a halo on the plating, and comets chasing round the ring.
	float run=fract(UV.x/2094.4-TIME*flow/2094.4);
	if(flow<0.) run=1.-run;
	float comet=pow(run,7.)*smoothstep(1.,.985,run);
	float core=0.;
	float halo=0.;
	for(int i=0;i<2;i++){
		float at=i==0?rails.x:rails.y;
		if(at<0.) continue;
		float d=(v-at)*UV2.x;
		float line_core=thin(d,rail,px.y)*mix(1.,carry,smoothstep(.5,8.,px.y));
		float spill=exp(-abs(d)/(rail*6.));
		if(passenger_guides && abs(d)<.86 && px.y<.21){
			// The measured section is independent of the large hull plating.
			// Lens position moves behind the retainer. The clips do not.
			float bay=UV.x/2.4;
			float q=(fract(bay)-.5)*2.4;
			float edge_distance=abs(d);
			float reach=1.-smoothstep(.043,.21,px.y);
			float recess=thin(d,.104,px.y)*reach;
			float lip=thin(edge_distance-.094,.009,px.y)*reach;
			float clip=thin(1.2-abs(q),.043,px.x)*reach;
			vec2 lens=relay_lens_plane(vec2(q,d),vec2(1.2,rail),px,clamp(ray.z,0.,1.),-ray.xy);
			float module=hash11(floor(bay)+at*23.);
			float stop=1.-.94*clip;
			line_core*=lens.x*stop*mix(1.,.81+.36*module,reach);
			spill*=mix(1.,(.71+.35*module)*(.84+.77*recess+.69*lip)*(.52+.48*stop),reach);
			ALBEDO=mix(ALBEDO,vec3(.014,.021,.028),recess*.86);
			ALBEDO+=vec3(.19,.214,.237)*(lip+clip*recess*.43);
			ROUGHNESS=mix(ROUGHNESS,.33+.13*clip,recess);
			structural_depth+=recess*(.013*clip-.006)+.008*lip;
		}
		core+=line_core;
		halo+=spill;
	}
	core*=shields;
	halo*=shields;
	EMISSION=mix(energy,vec3(.75,.93,1.),.4)*core*(1.1*drive+6.*comet)
		+energy*halo*(.10*drive+1.6*comet)
		+inside*glass*(1.-max(trim,brace*.85))
		+port*glow*1.1*(1.-glass);
	if(haze>0.){
		float thick=air_thick(distance(p,eye))*haze*(1.-.5*clamp(core,0.,1.));
		EMISSION=mix(EMISSION,air_tint(3810.-length(off),UV.x),thick);
		ALBEDO*=1.-thick;
	}

	vec2 scan_uv=vec2(UV.x,v*UV2.x)*.041;
	float response=clamp(1.-glass,0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(metal_plate_02_d,scan_uv).g-0.064;
	float depth=(.047*rail_edge-.086*lock-.041*lid-.057*small)*(1.-glass);
	NORMAL=bump_dd(VERTEX,NORMAL,depth+structural_depth,1.);
	ALBEDO*=1.+response*clamp(variation*4.7,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(metal_plate_02_n,scan_uv).rg,response*.37);
	float micro_r=texture(metal_plate_02_r,scan_uv).r-0.661;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*.58*micro_r,NORMAL);
}
