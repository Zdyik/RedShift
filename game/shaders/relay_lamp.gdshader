// Light fittings. A strip is a metal channel with a recessed diffuser, clipped joints and end caps.
// Round fittings are a lens in a bezel. Lanterns are paper over ribs. Sizes are true metres.
shader_type spatial;
uniform vec3 tint : source_color = vec3(1.,.8,.55);
uniform float power = 2.;
uniform int form = 0;            // 0 strip, 1 round lens, 2 paper lantern
uniform bool baked = false;      // merged street meshes carry metres in UV and face size in UV2
uniform float hot = .35;         // how far the middle of the diffuser burns toward white
uniform float hold = 0.;         // round lenses only: least size as a share of distance
varying vec2 q;
varying vec2 span;
varying float cap;
varying float r;
void vertex(){
	if(baked){ q=UV; span=abs(UV2); cap=step(UV2.x,0.); r=0.; }
	else {
		vec3 m=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
		if(form==1 && hold>0.){
			float d=distance(CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz);
			VERTEX.xz*=max(1.,d*hold/m.x);
		}
		vec3 p=VERTEX*m;
		vec3 a=abs(NORMAL);
		float depth;
		if(a.z>.5){q=p.xy;span=m.xy;depth=m.z;}
		else if(a.x>.5){q=p.zy;span=m.zy;depth=m.x;}
		else{q=p.xz;span=m.xz;depth=m.y;}
		cap=step(max(span.x,span.y),depth-.0001);
		r=length(VERTEX.xz)/max(.5,1e-3);
		if(form==1){ q=VERTEX.xz; cap=step(.5,1.-a.y); }
		if(form==2){ q=vec2(atan(VERTEX.x,VERTEX.z),VERTEX.y); cap=step(.5,a.y); }
	}
}
void fragment(){
	vec3 metal=vec3(.25,.27,.29);
	float lens;
	float glow;
	float core;
	if(form==1){
		float d=length(q)*2.;
		float w=max(fwidth(d),.001);
		lens=(1.-smoothstep(.8-w,.8+w,d))*(1.-cap);
		float rings=.86+.14*cos(d*44.)*(1.-smoothstep(.04,.14,w));
		core=1.-smoothstep(0.,.62,d);
		glow=(.55+.75*core)*rings;
		lens=mix(lens,.75*(1.-cap),smoothstep(.4,1.2,w));
	} else if(form==2){
		float ribs=.84+.16*smoothstep(.06,.2,abs(fract(q.y*9.)-.5));
		lens=1.-cap;
		core=1.-smoothstep(.0,.5,abs(q.y+.08));
		glow=(.42+.5*core)*ribs;
	} else {
		vec2 p=q;
		vec2 s=span;
		if(s.y>s.x){p=p.yx;s=s.yx;}
		float h=s.y*.5;
		float unit=clamp(s.y*16.,.6,14.);
		float n=max(1.,round(s.x/unit));
		float len=s.x/n;
		float along=(fract(p.x/len+.5*n)-.5)*len;        // metres from the middle of this fitting
		vec2 w=max(fwidth(p),vec2(1e-5));
		float lip=h*.6;                                  // diffuser half height, rest is channel
		float clip=len*.5-max(s.y*.32,.012);
		float ey=1.-smoothstep(lip-w.y*.7,lip+w.y*.7,abs(p.y));
		float ex=1.-smoothstep(clip-w.x*.7,clip+w.x*.7,abs(along));
		lens=ey*ex*(1.-cap);
		float v=clamp(abs(p.y)/lip,0.,1.);
		core=1.-v*v;
		glow=(.4+.7*core*core)*(1.-.3*pow(clamp(abs(along)/clip,0.,1.),8.));
		// Light caught by the channel lips.
		float spill=(1.-cap)*(1.-lens)*.07;
		EMISSION=tint*power*spill;
		float far=smoothstep(.5,2.,w.y/lip);
		lens=mix(lens,.56*(1.-cap),far);
		glow=mix(glow,.75,far);
		core=mix(core,.4,far);
	}
	ALBEDO=mix(metal,tint*tint*.2+.015,lens);   // a tinted lens stays its colour in sunlight
	METALLIC=mix(.75,0.,lens);
	ROUGHNESS=mix(.42,.5,lens);
	EMISSION+=mix(tint,vec3(1.),hot*core)*tint*power*glow*lens+tint*power*glow*lens*.2;
}
