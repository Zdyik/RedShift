// Homes on the garden terrace. Plaster, clay, slatted timber; a planter on most sills; lamplight behind
// curtains. Baked boxes: UV is metres from the middle of a face and UV2 the size of it.
shader_type spatial;
#include "res://shaders/relay_precast.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
uniform float storey = 3.4;
uniform float bay = 4.6;
uniform float lit = .36;
varying vec3 p;
varying vec3 n;
void vertex(){ p=VERTEX; n=NORMAL; }
void fragment(){
	vec2 size=abs(UV2);
	vec2 px=max(fwidth(UV),vec2(.002));
	float w=max(px.x,px.y);
	float far=smoothstep(.35,1.6,w);
	vec3 up=normalize(vec3(-p.x,3760.-p.y,0.));
	float flat_=step(.7,abs(dot(normalize(n),up)));
	// Whose house: the boxes are 20 to 33 m wide, so their size tells them apart.
	float who=fract(sin(dot(floor(size*7.),vec2(12.99,78.23)))*4375.5);
	vec3 plaster=mix(vec3(.50,.455,.385),vec3(.40,.375,.335),hash11(who*31.));
	vec3 clay=vec3(.330,.170,.105);
	vec3 timber=vec3(.215,.130,.072);
	vec3 sage=vec3(.215,.250,.185);
	vec3 wall=who<.38?plaster:(who<.58?clay:(who<.80?plaster*vec3(.98,.90,.80):sage));
	vec2 m=UV+size*.5;
	float cols=max(1.,floor(size.x/bay));
	float bw=size.x/cols;
	vec2 g=vec2(m.x/bw,m.y/storey);
	vec2 id=floor(g);
	vec2 f=(fract(g)-.5)*vec2(bw,storey);
	float h=hash12(id+who*77.);
	float kind=hash12(id*vec2(1.,.37)+who*19.+3.);
	// Wall finish.
	float grain=mix(.5,fbm2(m*vec2(1.7,1.3)+who*9.,3),1.-far);
	vec3 c=wall*(.82+.36*grain);
	float slat=smoothstep(.36,.5,abs(fract(m.x/.22)-.5))*(1.-smoothstep(.05,.18,px.x));
	float wood=step(.70,kind);
	c=mix(c,timber*(.75+.5*hash12(vec2(floor(m.x/.22),id.y)))*(1.-.6*slat),wood);
	float rough=mix(.86,.62,wood);
	// Floor bands.
	float band=(1.-smoothstep(.10,.10+px.y,storey*.5-abs(f.y)));
	c=mix(c,wall*.62,band);
	// Openings: tall doors onto a loggia, or a round-cornered window.
	float loggia=step(.46,kind)*step(kind,.86);
	vec2 half_=loggia>.5?vec2(bw*.40,1.32):vec2(min(1.35,bw*.32),.86);
	vec2 at=f-vec2(0.,loggia>.5?-.18:.05);
	float rad=loggia>.5?.10:.42;
	vec2 r=abs(at)-half_+rad;
	float sd=length(max(r,0.))+min(max(r.x,r.y),0.)-rad;
	float in_=(1.-smoothstep(-w,w,sd));
	float frame=(1.-smoothstep(.07,.07+w,abs(sd+.04)));
	float on=step(h,lit*(.7+.6*hash11(floor(TIME*.02+h*40.)+h)));
	vec3 lamp=mix(vec3(1.,.60,.28),vec3(1.,.76,.50),hash12(id+5.));
	float curtain=smoothstep(.0,.08,abs(at.x)-half_.x*mix(.35,.85,hash12(id+9.)));
	float glow=exp(-length((at-vec2((h-.5)*half_.x,half_.y*.5))/half_)*1.3);
	vec3 room=lamp*(.10+.75*glow)*mix(1.,.45+.25*sin(m.x*34.),curtain*(1.-far));
	vec3 dark=vec3(.018,.022,.028);
	c=mix(c,wall*.42,frame*(1.-in_*.5));
	c=mix(c,dark,in_);
	rough=mix(rough,.14,in_);
	// Loggias: shade at the head, a rail, and what they grow along it.
	float shade_=loggia*in_*smoothstep(.1,1.3,at.y);
	float rail=loggia*in_*max(1.-smoothstep(.025,.025+px.y,abs(at.y+.42)),step(at.y,-.42)*(1.-smoothstep(.012,.012+px.x,abs(fract(m.x/.18)-.5)*.18))*(1.-far));
	float leafy=step(.35,hash12(id+21.));
	float hedge=leafy*smoothstep(.0,.16,.34+.30*vnoise2(vec2(m.x*3.1,id.y*7.))+.16*vnoise2(vec2(m.x*13.,m.y*9.))-(at.y+half_.y))*step(abs(at.x),half_.x+.12);
	// Climbers, let down from the roof on one house in three.
	float vine=step(.62,hash11(who*53.))*smoothstep(.02,.20,vnoise2(vec2(m.x*.5,who*31.))*.9+.28*vnoise2(m*2.3)-(size.y-m.y)/size.y*1.15-.18);
	vec3 green=mix(vec3(.038,.082,.026),vec3(.105,.150,.045),vnoise2(m*vec2(9.,7.)));
	c=mix(c,vec3(.12,.11,.10),rail*.8);
	float plant=max(hedge,vine*(1.-in_*.6));
	c=mix(c,green,plant);
	rough=mix(rough,.85,plant);
	vec3 e=room*in_*on*(1.-shade_*.5)*(1.-rail*.7)*(1.-plant);
	// Roofs: sedum and gravel, a parapet round the edge.
	if(flat_>.5){
		float edge=min(size.x*.5-abs(UV.x),size.y*.5-abs(UV.y));
		float patch_=smoothstep(.42,.56,fbm2(p.xz*.21+who*5.,3));
		c=mix(vec3(.17,.155,.135),mix(vec3(.055,.085,.030),vec3(.140,.115,.050),vnoise2(p.xz*1.7)),patch_);
		c=mix(wall*.8,c,smoothstep(.5,.6,edge));
		e=vec3(0.);
		rough=.92;
	}
	float solid=mix((1.-in_)*(1.-wood*.78)*(1.-plant),.59,flat_);
	precast(m,solid,VERTEX,c,NORMAL,rough);
	ALBEDO=c;
	EMISSION=e*mix(1.25,.7,far);
	ROUGHNESS=rough;
	SPECULAR=.35;
	AO=1.-.35*band;
}
