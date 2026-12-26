// The hangar floor: steel plate under one even coat of light grey, swept and washed like any floor that people
// work on engines over. A loose bolt or a drop of oil has to show here. The only marks are rubber, faint, where
// the tugs drive and turn.
// Positions are station-local. rough, grime and groove are the names ch01_light.gd turns for the reflections.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
uniform vec3 origin = vec3(0.);          // where this plate's middle is, station-local
uniform float rough = .42;
uniform float grime = .55;
uniform float groove = 1.6;
uniform float pad = 0.;                  // 1 on the round landing plates
varying vec3 q;
varying vec3 side;
varying vec3 ax;
varying vec3 ay;
varying vec3 az;
void vertex(){
	q=VERTEX+origin;
	side=NORMAL;
	mat4 mv=VIEW_MATRIX*MODEL_MATRIX;
	ax=normalize(mv[0].xyz);
	ay=normalize(mv[1].xyz);
	az=normalize(mv[2].xyz);
}
float cover(float d, float w, float a){ return (1.-smoothstep(w,w+a,abs(d)))*min(1.,2.*w/a+.05); }
float seg(vec2 p, vec2 a, vec2 b, float w, float aa){
	vec2 d=b-a;
	float t=clamp(dot(p-a,d)/dot(d,d),0.,1.);
	return 1.-smoothstep(w,w+aa,length(p-a-d*t));
}
void fragment(){
	vec2 p=q.xz;
	float px=max(length(fwidth(p)),.001);
	float near=1.-smoothstep(.03,.30,px);
	float mid=1.-smoothstep(.25,1.6,px);
	// Plates 6 m by 4, laid in a stretcher bond, with bolts and tie-down sockets.
	vec2 g=vec2(p.x/4.+.5*mod(floor(p.y/6.),2.),p.y/6.);
	vec2 id=floor(g);
	vec2 f=abs(fract(g)-.5);
	vec2 e=(.5-f)*vec2(4.,6.);
	float edge=min(e.x,e.y);
	float seam=(1.-smoothstep(.012,.012+px,edge))*min(1.,.024/px+.10);
	float tone=hash12(id);
	vec2 sock=(fract(p/12.)-.5)*12.;                 // a tie-down every twelve metres
	float ring=cover(length(sock)-.115,.018,px)*mid;
	float hole=(1.-smoothstep(.085,.085+px,length(sock)))*mid;
	vec3 c=mix(vec3(.121,.123,.126),vec3(.129,.131,.133),tone);
	float r=rough+.03*(tone-.5);
	float m=.34;                                     // steel under a grey coat
	// Rubber. Straight runs up the vehicle lanes, and arcs where tugs swing round the pads.
	float rub=0.;
	float gap=.35+.65*vnoise2(vec2(p.x*1.7,p.y*.09));
	float fine=.55+.45*vnoise2(p*vec2(9.,.7));
	float lanes=min(abs(abs(p.x+44.)-1.15),min(abs(abs(p.x+52.)-1.15),abs(abs(p.x-44.)-1.2)));
	rub+=(1.-smoothstep(.10,.34,lanes))*gap*fine*.75;
	for(int i=0;i<6;i++){
		vec2 cc=vec2(i<3?-88.:88.,290.+120.*float(i%3));
		float d=length(p-cc);
		float a=atan(p.y-cc.y,p.x-cc.x);
		float w=34.6+1.6*sin(a*2.+float(i)*2.1)+.8*sin(a*5.+float(i));
		float on=smoothstep(.35,.7,vnoise2(vec2(a*1.9+float(i)*7.,1.3)));
		rub+=(1.-smoothstep(.10,.32,abs(abs(d-w)-1.1)))*on*(.5+.5*vnoise2(vec2(a*60.,d*3.)))*.6;
		float t2=length(p-cc-vec2(i<3?30.:-30.,24.));
		rub+=(1.-smoothstep(.08,.28,abs(abs(t2-19.)-1.)))*smoothstep(.45,.75,vnoise2(vec2(atan(p.y-cc.y-24.,p.x-cc.x)*2.3,float(i))))*.6;
	}
	rub=clamp(rub,0.,1.)*mid*.20;
	// Paint. Hatching round each pad, a white edge to the vehicle lanes, and the walk to the concourse.
	float paint=0.;
	vec3 ink=vec3(.52,.36,.05);
	for(int i=0;i<6;i++){
		vec2 d=p-vec2(i<3?-88.:88.,290.+120.*float(i%3));
		float l=length(d);
		float band=(1.-smoothstep(.75,.75+px,abs(l-31.6)));
		float hatch=smoothstep(.5-px*.5,.5+px*.5,abs(fract((atan(d.y,d.x)*31.6+l*1.)/2.4)-.5)*2.);
		paint=max(paint,band*hatch);
	}
	float walk=min(1.,seg(p,vec2(60.,383.),vec2(22.,316.),1.7,px)+seg(p,vec2(22.,316.),vec2(3.,262.),1.7,px)+seg(p,vec2(3.,262.),vec2(0.,217.),1.7,px));
	float walk_in=min(1.,seg(p,vec2(60.,383.),vec2(22.,316.),1.45,px)+seg(p,vec2(22.,316.),vec2(3.,262.),1.45,px)+seg(p,vec2(3.,262.),vec2(0.,217.),1.45,px));
	float rim=walk-walk_in;
	float edge_lane=max(cover(p.x+40.6,.10,px),cover(p.x+55.6,.10,px))*step(228.,p.y)*step(p.y,640.);
	c=mix(c,ink,paint*.92*(1.-pad));
	float white=max(rim*1.,edge_lane)+walk_in*.16;
	c=mix(c,vec3(.44,.47,.48),clamp(white,0.,1.)*.8*(1.-pad));
	r=mix(r,.62,max(paint,white)*.7*(1.-pad));
	m=mix(m,.05,max(paint,white)*.8*(1.-pad));
	c*=1.-.62*seam*min(groove*.6,1.);
	c=mix(c,vec3(.016),rub);
	r=mix(r,.60,rub);
	c=mix(c,vec3(.20,.205,.21),ring*.6);
	c*=1.-hole*.8;
	ALBEDO=c;
	METALLIC=m;
	ROUGHNESS=clamp(r,.08,.95);
	SPECULAR=.5;
	AO=1.-.5*seam-.6*hole;
	AO_LIGHT_AFFECT=.3;

	// Each plate is two sheets by three, screwed down. Half of them are chequer.
	vec2 chart;
	vec2 cx;
	vec2 cy;
	vec3 along;
	vec3 up;
	relief_project(q,side,mat3(ax,ay,az),NORMAL,VERTEX,chart,cx,cy,along,up);
	Relief rl=relief_flat();
	Module plate;
	plate.size=vec2(4.,6.);
	plate.q=vec2(fract(g.x),fract(g.y))*plate.size;
	plate.id=tone;
	Module sheet=relief_sheets(plate,2.1);
	vec2 lip=min(plate.q,plate.size-plate.q);
	if(relief_detail>.5 && side.y>.5){
		float show=1.-smoothstep(.07,.17,px);
		if(show>0.) relief_add(rl,relief_show(sheet,PLATE,cx,cy,vec2(0.),px,0.),show*.9*(1.-pad*.4));
		float grip=step(.52,hash11(tone*7.7))*(1.-pad)*(1.-.75*rub)*(1.-.8*max(paint,white));
		vec2 rim=min(sheet.q,sheet.size-sheet.q);
		grip*=smoothstep(.20,.215,min(rim.x,rim.y));
		if(px<.026 && grip>.01) relief_add(rl,relief_grain(TREAD,chart,false,1.05,cx,cy),grip*(1.-smoothstep(.010,.026,px)));
		if(px<.014 && grip<.99) relief_add(rl,relief_grain(BLASTED,chart,false,.9,cx,cy),(1.-grip)*.34*(1.-smoothstep(.006,.014,px)));
		// The joint between plates is a real gap, and the tie-down sockets are holes with a collar.
		float w=.014*min(groove,1.8);
		float e2=min(lip.x,lip.y);
		vec2 way=lip.x<lip.y?vec2(plate.q.x<2.?1.:-1.,0.):vec2(0.,plate.q.y<3.?-1.:1.);
		rl.slope+=way*smoothstep(w*2.2,w*1.2,e2)*smoothstep(w*.3,w*.8,e2)*clamp(w*1.5/px,0.,1.)*1.1;
		float out_=length(sock);
		vec2 away=vec2(sock.x,-sock.y)/max(out_,.001);
		rl.slope+=away*(smoothstep(.074,.080,out_)*smoothstep(.092,.086,out_)*1.4-smoothstep(.128,.133,out_)*smoothstep(.146,.140,out_)*.8)*clamp(.012/px,0.,1.);
		rl.ao*=1.-.4*seam;
	}
	// Laid by hand on a frame that has settled: no two plates lie in one plane, and each is a little dished.
	rl.slope+=((vec2(tone,fract(tone*7.7))-.5)*.022+(.5-plate.q/plate.size)*vec2(1.,-1.)*.012)*(1.-pad*.5);
	NORMAL=relief_tilt(NORMAL,along,up,rl.slope);
	ALBEDO*=mix(1.,rl.ao,.55);
	ALBEDO=mix(ALBEDO,vec3(.30,.305,.31),rl.edge*.16*(1.-rub));
	AO*=rl.ao;
	AO_LIGHT_AFFECT=.5;
	ROUGHNESS=clamp(ROUGHNESS+rl.rough-rl.edge*.10,.07,1.);
	ROUGHNESS=relief_rough(filtered_roughness(ROUGHNESS,NORMAL),rl);
}
