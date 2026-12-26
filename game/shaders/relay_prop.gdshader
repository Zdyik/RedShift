shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/relay_prop.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
#include "res://shaders/lens.gdshaderinc"
uniform float fittings = 0.;             // how much of a metal face is dressed with louvres, hatches and ribs
uniform float air = 0.;                  // 1 on the trade canyon's street
uniform vec4 lamps[8];                   // the group's own lamps: place in the model, reach in metres
uniform vec3 lamp_c[8];                  // and colour times strength
uniform int lamp_n = 0;
uniform float lamp_soft = .10;           // how quickly a lamp falls off: small for floodlights
varying vec3 facing;
varying flat vec4 mine;                  // per instance: tint, and whether to use it
varying vec3 local;
varying float world_y;
varying float level;
varying flat float face;                    // from relay_forge.gd: 0 curved, .04 round cap, above that a rectangle and its own number
void vertex(){
	face=COLOR.a;
	mine=INSTANCE_CUSTOM;
	PROP_PAINT(fract(sin(dot(MODEL_MATRIX[3].xyz,vec3(1.7,9.2,3.1)))*43.7));
	prop_motion(kind,CUSTOM0.z,VERTEX,NORMAL,UV2,seed);
	local=VERTEX;
	facing=NORMAL;
	world_y=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
	level=normalize(mat3(MODEL_MATRIX)*NORMAL).y;
}
void fragment(){
	bool cap=face>.02 && face<=.06;
	Finish f=prop_finish(cap?vec2(length(UV),0.):UV,cap?vec2(UV2.x*.99,1e3):UV2,clamp(dot(NORMAL,VIEW),0.,1.),mine.rgb,mine.a);
	// Rims, screws, louvres and grain, fitted to the face.
	Relief r=relief_flat();
	vec2 cx=dFdx(UV);
	vec2 cy=dFdy(UV);
	float px=max(length(cx),length(cy));
	vec3 along;
	vec3 up;
	relief_frame(VERTEX,NORMAL,cx,cy,along,up);
	bool still=kind==0 || kind==14 || kind==29 || (kind>=17 && kind<=23);
	bool flat_=face>.06 && (kind==0 || kind==14 || kind==3 || kind==6);
	if(relief_detail>.5 && still){
		float metal=pay.y;
		float own=fract(face*37.3+seed*3.1);
		float hard=smoothstep(.10,.30,metal)*(1.-smoothstep(.66,.76,pay.x));
		float narrow=min(UV2.x,UV2.y)*2.;
		if(flat_ && hard>0. && narrow>.15 && px<narrow*.10){
			vec2 run=vec2(dot(VIEW,along),dot(VIEW,up))/max(dot(VIEW,NORMAL),.18);
			// Vents and hatches belong on the upright faces of machines, not on lids or pale lining.
			float calm=max(1.-fittings,max(step(.6,abs(level)),smoothstep(.56,.68,dot(paint_,vec3(.3,.6,.1)))));
			relief_add(r,relief_face(UV,UV2,own,calm,cx,cy,run,px,relief_dither(FRAGCOORD.xy,TIME)),hard*(1.-smoothstep(.05,.10,px/narrow)));
		}
		if(px<.012){
			int stuff=relief_stuff(pow(max(paint_,vec3(0.)),vec3(2.2)),pay.x,metal,fract(own*5.7));
			bool turn=flat_ && UV2.y>UV2.x*1.1 && (stuff==WOOD || stuff==BRUSHED);
			float k=relief_stuff_gain(stuff)*(1.-smoothstep(.005,.012,px));
			Relief grain=relief_grain(stuff,UV+own*vec2(3.7,9.1),turn,relief_stuff_pitch(stuff),cx,cy);
			relief_add(r,grain,k);
			if(stuff==WOOD) f.albedo*=1.-k*grain.rough*2.1;
		}
	}
	if((kind==1 || kind==11) && face>.06){
		// Every strip light is a fitting: housing, end caps, diffuser.
		float housing;
		f.glow*=lamp_lens(UV,UV2,px,.045,housing)*mix(.62,1.,sqrt(clamp(dot(NORMAL,VIEW),0.,1.)));
		f.glow*=1.-housing;
		f.albedo=mix(f.albedo,vec3(.09,.095,.10),housing);
		f.metal=mix(f.metal,.7,housing);
		f.rough=mix(f.rough,.38,housing);
	}
	if(flat_) r.slope+=relief_round(UV,UV2,clamp(min(UV2.x,UV2.y)*.17,.0015,.020),px);
	else if(cap){
		float out_=length(UV);
		r.slope+=UV/max(out_,1e-4)*relief_round(vec2(out_,0.),vec2(UV2.x*.99,1e3),clamp(UV2.x*.12,.0015,.020),px).x;
	}
	NORMAL=relief_tilt(NORMAL,along,up,r.slope);
	// Dirt keeps to the recesses and paint goes first from the lips.
	float bare=r.edge*wear*step(pay.x,.69)*smoothstep(.10,.30,pay.y);
	f.albedo*=mix(1.,r.ao,.62);
	f.albedo=mix(f.albedo,vec3(.42,.41,.39),bare*.42*(1.-f.metal*.5));
	f.metal=mix(f.metal,.85,bare*.4);
	f.rough=clamp(f.rough+r.rough-bare*.10+(1.-r.ao)*.10,.055,1.);
	f.ao*=r.ao;
	f.albedo*=1.+(r.part-.5)*.05;
	f.rough+=(r.part-.5)*.05;
	ALBEDO=f.albedo;
	ROUGHNESS=f.rough;
	METALLIC=f.metal;
	AO=f.ao;
	AO_LIGHT_AFFECT=.55;
	SPECULAR=.45;
	// A shop's own lamps light it here, pixel by pixel, so the renderer never has to carry them.
	vec3 lit=vec3(0.);
	vec3 n=normalize(facing);
	if(lamp_n>0){
		// The same tilt, in the space the lamps are placed in.
		vec3 la;
		vec3 lu;
		relief_frame(local,n,cx,cy,la,lu);
		n=relief_tilt(n,la,lu,r.slope);
	}
	for(int i=0;i<lamp_n;i++){
		vec3 d=lamps[i].xyz-local;
		float gap=length(d);
		float fall=clamp(1.-gap/lamps[i].w,0.,1.);
		lit+=lamp_c[i]*fall*fall/(1.+gap*gap*lamp_soft)*(.18+.82*clamp(dot(n,d/max(gap,.01)),0.,1.));
	}
	EMISSION=f.glow/(1.+.056*f.glow)+f.albedo*(1.-f.metal*.6)*lit*f.ao*.86;
	// The canyon's own glow, off the cliffs and the wet deck. Keeps the backs of buildings from going to black.
	if(air>0.) EMISSION+=(f.albedo+.012)*mix(vec3(.30,.13,.30),vec3(.13,.20,.38),clamp(n.y*.5+.5+local.y*.012,0.,1.))*.62*f.ao*air;
	if(air>0.){
		vec3 w=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float thick=air_thick(length(VERTEX))*air;
		EMISSION=mix(EMISSION,air_tint(8.,w.x),thick);
		ALBEDO*=1.-thick;
	}

	ROUGHNESS=relief_rough(filtered_roughness(ROUGHNESS,NORMAL),r);
}
