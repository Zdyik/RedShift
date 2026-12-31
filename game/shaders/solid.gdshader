// Parts that are one paint or one metal all over: frames, brackets, counters, cases, pipes.
// A flat face of known size gets rims and fittings that suit it. Everything gets the grain of its material.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
#include "res://shaders/task_lighting.gdshaderinc"
uniform vec3 colour : source_color = vec3(.5);
uniform float rough = .5;
uniform float metal = 0.;
uniform float fittings = 0.;             // share of the metal faces that carry more than a plain plate
uniform float wear = .45;
uniform float grime = .35;
uniform int stuff_ = -1;                 // the grain to use, where colour and gloss would mislead (relief.gdshaderinc)
uniform float ribs = 0.;                 // pitch of the ribs in sheeting whose wall looks along its own z, metres
uniform bool unit = false;               // a one metre box scaled into place by its transform
varying vec3 p;
varying vec3 n;
varying vec3 ax;
varying vec3 ay;
varying vec3 az;
varying vec2 on_face;
varying vec2 half_;
varying flat float own;
varying float world_y;
varying float level;
void vertex(){
	if(!(dot(NORMAL,NORMAL)>.2)) NORMAL=vec3(0.,1.,0.);        // a sliver of a face can arrive without one
	vec3 m=max(vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz)),vec3(1e-5));
	mat4 mv=VIEW_MATRIX*MODEL_MATRIX;
	if(ribs>0.){
		// Ribs a few pixels wide beat against the pixels, so far off the sheet closes up into one flat face.
		float step_=length((mv*vec4(VERTEX,1.)).xyz)*2./(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y);
		float far=smoothstep(.20,.42,step_/ribs);
		VERTEX.z=mix(VERTEX.z,ribs*.17,far);
		NORMAL=normalize(mix(NORMAL,vec3(0.,0.,1.),far));
		COLOR.rg=mix(COLOR.rg,vec2(.88,1.),far);
	}
	p=VERTEX*m;
	n=normalize(NORMAL/m);
	ax=mv[0].xyz/m.x;
	ay=mv[1].xyz/m.y;
	az=mv[2].xyz/m.z;
	world_y=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
	level=normalize((MODEL_MATRIX*vec4(NORMAL/(m*m),0.)).xyz).y;
	own=relief_hash(floor(MODEL_MATRIX[3].xz*7.)+floor(MODEL_MATRIX[3].y*5.));
	on_face=vec2(0.);
	half_=vec2(0.);
	if(unit){
		vec3 a=abs(NORMAL);
		if(a.y>.5){ on_face=vec2(p.x,-p.z); half_=m.xz*.5; }
		else if(a.x>.5){ on_face=p.zy; half_=m.zy*.5; }
		else { on_face=p.xy; half_=m.xy*.5; }
	} else if(UV2.y>0. && abs(m.x-m.y)+abs(m.x-m.z)<.01*m.x){
		on_face=vec2(UV.x,-UV.y)*m.x;    // Geo.rbox: metres from the middle of the face
		half_=UV2*m.x;
	}
}
void fragment(){
	vec2 chart;
	vec2 cx;
	vec2 cy;
	vec3 along;
	vec3 up;
	bool flat_=half_.y>0.;
	if(flat_){
		chart=on_face;
		cx=dFdx(on_face);
		cy=dFdy(on_face);
		relief_frame(VERTEX,NORMAL,cx,cy,along,up);
	} else relief_project(p,n,mat3(ax,ay,az),NORMAL,VERTEX,chart,cx,cy,along,up);
	float px=max(length(cx),length(cy));
	vec2 size=abs(half_);
	Relief r=relief_flat();
	float figure=1.;
	if(relief_detail>.5){
		float glassy=step(rough,.12);
		float hard=smoothstep(.10,.30,metal)*(1.-smoothstep(.66,.76,rough))*(1.-glassy);
		float narrow=min(size.x,size.y)*2.;
		float seed=fract(own+relief_hash(floor(size*61.))*.37);
		if(flat_ && hard>0. && narrow>.15 && px<narrow*.10){
			vec2 run=vec2(dot(VIEW,along),dot(VIEW,up))/max(dot(VIEW,NORMAL),.18);
			// Vents and hatches belong on the upright faces of machines, not on lids or pale lining.
			float calm=max(1.-fittings,max(step(.6,abs(level)),smoothstep(.30,.42,dot(colour,vec3(.3,.6,.1)))));
			relief_add(r,relief_face(on_face,size,seed,calm,cx,cy,run,px,relief_dither(FRAGCOORD.xy,TIME)),hard*(1.-smoothstep(.05,.10,px/narrow)));
		}
		if(px<.012){
			int stuff=stuff_>=0?stuff_:relief_stuff(colour,rough,metal,fract(own*5.7));
			bool turn=flat_ && size.y>size.x*1.1 && (stuff==WOOD || stuff==BRUSHED);
			float k=relief_stuff_gain(stuff)*(1.-smoothstep(.005,.012,px))*(1.-.8*glassy);
			Relief grain=relief_grain(stuff,chart+own*vec2(3.7,9.1),turn,relief_stuff_pitch(stuff),cx,cy);
			relief_add(r,grain,k);
			if(stuff==WOOD) figure=1.-k*grain.rough*2.1;
		}
	}
	// Boxes without a bevel of their own mark it with a negative width.
	if(flat_ && (unit || half_.x<0.)) r.slope+=relief_round(on_face,size,clamp(min(size.x,size.y)*.17,.0015,.022),px);
	NORMAL=relief_tilt(NORMAL,along,up,r.slope);
	float melt=0.;
	if(ribs>0.){
		// Ribs a few pixels wide beat against the pixels. Before that happens they flatten into the wall they are part of.
		vec3 wall=normalize(az);
		float step_=-VERTEX.z*2./(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y)/max(abs(dot(VIEW,wall)),.03);
		melt=smoothstep(.20,.45,step_/ribs);
		NORMAL=normalize(mix(NORMAL,wall,melt));
	}
	float near=1.-smoothstep(.02,.3,px);
	float big=vnoise3(p*.55+own*17.);
	float mid=near>0.?mix(.5,vnoise3(p*3.7+own*9.),near):.5;
	// Paint is one even colour: dirt lies in the corners (below), not in clouds across the face.
	float dirt=0.;
	// Baked into the models by art/smith.py: how open a corner is to the room, and how much its edge is rubbed.
	float open_=mix(COLOR.r,.88,melt);
	float close_=smoothstep(.75,.25,open_);
	dirt+=grime*close_*.6;
	vec3 c=colour*figure*(1.-dirt*.6)*mix(1.,r.ao,.62);
	float bare=r.edge*wear*smoothstep(.10,.30,metal)*step(rough,.69);
	c=mix(c,max(c,vec3(.42,.41,.39)),bare*.4*(1.-metal*.6));
	float rub=(1.-COLOR.g)*wear*2.2;
	if(rub>.25 && rough<.70){
		// Paint goes from corners first, in patches, down to primer and then bright metal.
		float patch_=near>0.?vnoise3(p*19.+own*31.)*.62+vnoise3(p*61.)*.38:.5;
		float gone=smoothstep(.50,.64,rub*.55+patch_-.30+.18*(big-.5));
		vec3 under=mix(vec3(.30,.295,.285),vec3(.50,.49,.475),smoothstep(.62,.80,rub*.55+patch_-.30));
		c=mix(c,metal>.6?c*1.25:max(under,c*.8),gone);
		bare=max(bare,gone*1.5*step(metal,.6));
	}
	METALLIC=mix(metal,max(metal,.85),min(bare*.5,1.));
	c*=mix(1.,open_,.30);
	// Sheets from different coils are not quite one grey. Closed up, a ribbed wall is as dark as its ribs were on average.
	c*=(mix(.95,.84,melt)+mix(.05,.16,melt)*COLOR.b)*mix(1.,.80,melt);
	AO=r.ao*open_;
	AO_LIGHT_AFFECT=.55;
	float rgh=clamp(rough+r.rough+dirt*.10+(1.-r.ao)*.10-bare*.10+(r.part-.5)*.05,.05,1.);
	c*=1.+(r.part-.5)*.05;
	ALBEDO=c;
	ROUGHNESS=rgh;
	ROUGHNESS=relief_rough(filtered_roughness(ROUGHNESS,NORMAL),r);
	SPECULAR=.5;
	if(beam_count>0){
		vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		mat3 frame=mat3(INV_VIEW_MATRIX);
		EMISSION=local_return(world,frame*NORMAL,frame*VIEW,ALBEDO,METALLIC,ROUGHNESS,AO).rgb;
	}
}
