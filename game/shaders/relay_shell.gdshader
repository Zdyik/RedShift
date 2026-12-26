// The ring's skin: swept ceramic plating with a belt of dark glass let into it, and the city moving behind the
// glass. UV is metres (x along the ring, y across the plate). UV2 is the width in metres and 0..1 across it.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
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
	CLEARCOAT=.2*(1.-glass);
	CLEARCOAT_ROUGHNESS=.42;
	SPECULAR=.32;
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
		core+=thin(d,rail,px.y)*mix(1.,carry,smoothstep(.5,8.,px.y));
		halo+=exp(-abs(d)/(rail*6.));
	}
	EMISSION=mix(energy,vec3(.75,.93,1.),.4)*core*(1.1*drive+6.*comet)
		+energy*halo*(.10*drive+1.6*comet)
		+inside*glass*(1.-max(trim,brace*.85))
		+port*glow*1.1*(1.-glass);
	if(haze>0.){
		float thick=air_thick(distance(p,eye))*haze*(1.-.5*clamp(core,0.,1.));
		EMISSION=mix(EMISSION,air_tint(3810.-length(off),UV.x),thick);
		ALBEDO*=1.-thick;
	}

	// The scales are armour: raked strakes, ribs and long hatches at the size of the plate, and sheets of a
	// dozen metres inside them once you are close enough to tell.
	Relief r=relief_flat();
	if(relief_detail>.5 && glass<.5){
		vec3 along_;
		vec3 up_;
		vec2 chart=vec2(UV.x,v*UV2.x);
		vec2 cx=dFdx(chart);
		vec2 cy=dFdy(chart);
		relief_frame(VERTEX,NORMAL,cx,cy,along_,up_);
		float foot=max(length(cx),length(cy));
		vec2 run=vec2(dot(VIEW,along_),dot(VIEW,up_))/max(dot(VIEW,NORMAL),.18);
		Module m;
		m.size=vec2(plate,UV2.x/rows);
		m.q=vec2(fract(x),1.-fract(v*rows))*m.size;
		m.id=tone;
		float wide=min(m.size.x,m.size.y);
		float far_=1.-smoothstep(.05,.10,foot/wide);
		if(far_>0.) relief_add(r,relief_show(m,tone<.5?ARMOUR:relief_dress(vec2(2.),fract(tone*7.7),.42),cx,cy,run,foot,.5),far_*.8*(1.-glass));
		Module s=relief_sheets(m,9.);
		wide=min(s.size.x,s.size.y);
		float near_=1.-smoothstep(.05,.10,foot/wide);
		if(near_>0.) relief_add(r,relief_show(s,s.id<.22?ARMOUR:relief_dress(vec2(2.),fract(s.id*7.7),.66),cx,cy,run,foot,.5),near_*.7*(1.-glass));
		NORMAL=relief_tilt(NORMAL,along_,up_,r.slope);
	}
	ALBEDO*=mix(1.,r.ao,.7);
	AO=r.ao;
	AO_LIGHT_AFFECT=.5;
	ROUGHNESS=relief_rough(filtered_roughness(clamp(ROUGHNESS+r.rough,.05,1.),NORMAL),r);
}
