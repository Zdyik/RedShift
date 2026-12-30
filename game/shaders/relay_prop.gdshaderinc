// Shared surface for everything relay_forge.gd builds. Paint is per vertex; this adds what use does to it:
// worn edges, grime in the low spots, uneven gloss. Also the working parts: lamps, screens, goods, art,
// cranes and fans, so none of them needs a script. Kinds match the enum in relay_forge.gd.
uniform sampler2D art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
#ifdef STATION_FITTINGS
#include "res://shaders/relay_street_print.gdshaderinc"
uniform bool photo_signs=false;
#endif
uniform float wear = .6;
uniform float retract = 0.;
uniform float grime = .5;
uniform float door = 0.;                 // how far the doors of this group stand open
uniform float gain = 1.;                 // dims or lifts every lamp in the group
varying vec3 at;                         // model space, for the noise
varying vec3 paint_;
varying vec3 pay;                        // rough, metal, glow
varying flat int kind;
varying flat float seed;
vec3 spin(vec3 v, vec2 c, float a, int axis){
	float s=sin(a), k=cos(a);
	if(axis==1){ v.xz-=c; v.xz=vec2(v.x*k+v.z*s,v.z*k-v.x*s); v.xz+=c; }
	else if(axis==2){ v.xy-=c; v.xy=vec2(v.x*k-v.y*s,v.x*s+v.y*k); v.xy+=c; }
	else { v.yz-=c; v.yz=vec2(v.y*k-v.z*s,v.y*s+v.z*k); v.yz+=c; }
	return v;
}
float ease(float a, float b, float x){ return smoothstep(a,b,x); }
#define PROP_PAINT(ID) paint_=COLOR.rgb; pay=CUSTOM0.xyz; kind=int(CUSTOM0.w*32.+.5); seed=ID; at=VERTEX
void prop_motion(int job, float pace, inout vec3 v, inout vec3 n, vec2 uv2, float id){
	float rate=1.5+pace*22.;
	if(job==7){ float a=TIME*rate+id*6.; v=spin(v,uv2,a,1); n=spin(n,vec2(0.),a,1); }
	else if(job==8){ float a=TIME*rate+id*6.; v=spin(v,uv2,a,2); n=spin(n,vec2(0.),a,2); }
	else if(job==9){ float a=TIME*rate+id*6.; v=spin(v,uv2,a,3); n=spin(n,vec2(0.),a,3); }
	else if(job==10){ float a=sin(TIME*1.1+v.x*1.7+v.z*1.3+id*9.)*.5+sin(TIME*2.7+v.y*3.+id*5.)*.2; v.xz+=vec2(a,a*.6)*.06; }
	else if(job==16){ float a=sin(TIME*rate*.35+id*6.)*.55; v=spin(v,uv2,a,2); n=spin(n,vec2(0.),a,2); }
	else if(job==23){ float a=sin(TIME*.23+id*6.)*.5+sin(TIME*.61+id*3.)*.22; v=spin(v,uv2,a,1); n=spin(n,vec2(0.),a,1); }
	else if(job==29) v.x+=uv2.x*door;
	else if(job>=17 && job<=19){
		// One crane cycle: lower, take, lift, cross, lower, let go, lift, return empty.
		float c=fract(TIME/26.+id*3.7);
		float cross_=ease(.22,.45,c)-ease(.72,.95,c);
		float down=ease(0.,.10,c)-ease(.12,.22,c)+ease(.45,.55,c)-ease(.62,.72,c);
		v.x+=uv2.x*cross_;
		if(job>17) v.y-=uv2.y*down*(1.-retract);
		if(job==19 && (c<.10 || c>.58)) v=vec3(0.,-1e4,0.);
	}
	else if(job>=20 && job<=22){
		float c=fract(TIME/max(uv2.y,.1)+id*2.9);
		float s=uv2.x*(ease(.05,.42,c)-ease(.55,.92,c));
		if(job==20) v.x+=s; else if(job==21) v.y+=s; else v.z+=s;
	}
}
struct Finish { vec3 albedo; float rough; float metal; vec3 glow; float ao; };
Finish prop_finish(vec2 uv, vec2 half_, float ndv, vec3 tint, float tinted){
	Finish f;
	int k=kind;
	if(k>=7 && k<=10 || k>=16 && k!=30 && k!=32) half_=vec2(1e3);
	vec3 raw=pow(max(paint_,vec3(0.)),vec3(2.2));
	vec3 c=raw;
	if((k==14 || (k>=25 && k<=28 && min(paint_.r,min(paint_.g,paint_.b))>.97)) && tinted>0.) c*=pow(tint,vec3(2.2))*1.6;
	float px=max(length(fwidth(at)),1e-4);
	float near=1.-smoothstep(.02,.35,px);
	float metal=pay.y;
	float big=vnoise3(at*.55+seed*17.);
	float mid=near>0.?vnoise3(at*3.7+seed*9.):.5;
	float fine=near>0.?mix(vnoise3(at*vec3(27.,19.,23.)),.5,smoothstep(.012,.052,px)):.5;
	// Edges: paint rubs through to metal, and dirt gathers just inside.
	vec2 e2=half_-abs(uv);
	float e=min(e2.x,e2.y);
	float size=min(half_.x,half_.y);
	float has=step(size,500.);
	float lip=min(.03,size*.22);
	float edge=(1.-smoothstep(lip*.3,lip+px,e))*has*lip/max(lip+px*.33,1e-4);
	float rub=edge*smoothstep(.45,.62,mid+.25*fine-.1)*wear*near*step(pay.x,.69);   // cloth and skin have no paint to lose
#ifdef STATION_FITTINGS
	// Low authored metalness denotes an intact coating. Wear exposes
	// conductive metal only on fittings that actually have a metal core.
	if(k==0 || k==14){
		metal=smoothstep(.36,.59,pay.y)*.956;
		rub*=smoothstep(.10,.26,pay.y)*smoothstep(.32,.64,fine+.22*(mid-.5));
	}else if(k==32 || k==12 || k==31){
		rub=0.;
		metal=0.;
	}
#endif
	float inner=exp(-max(e,0.)*9.)*has*near;
	float dirt=grime*(.35*smoothstep(.45,.85,big)+.30*smoothstep(.55,.9,mid)*near+.25*inner);
	c*=1.-dirt*.75;
	c=mix(c,vec3(.42,.41,.39),rub*.75);
	f.metal=mix(metal,.9,rub);
	f.rough=clamp(pay.x+.20*(mid-.5)*near+.10*(fine-.5)*near+dirt*.22-rub*.22,.06,1.);
	f.glow=vec3(0.);
	f.ao=1.-.35*exp(-max(e,0.)*14.)*has*near;
	float glow=pay.z*12.*gain;
	if(k==1) f.glow=raw*glow;
	else if(k==2){ float b=fract(TIME*.55+seed*7.3+floor(at.x*.7+at.z*.3)*.37); f.glow=raw*glow*(smoothstep(.0,.03,b)*smoothstep(.18,.08,b)+.04); }
	else if(k==3){
		// A working display: header, rows that refresh, a trace.
		vec2 q=(uv+half_)/(2.*half_);
		vec2 g=q*vec2(max(3.,half_.x*2./.09),max(3.,half_.y*2./.075));
		float row=floor(g.y);
		float beat=floor(TIME*.7+hash11(row+floor(seed*31.))*9.);
		float len=hash12(vec2(row,beat+floor(seed*13.)))*.7+.15;
		float bar=step(.25,fract(g.y))*step(fract(g.y),.72)*step(.06,q.x)*step(q.x,.06+len*.6)*step(.12,hash12(vec2(floor(g.x),row+beat)));
		float tr=exp(-abs(q.y-.22-.12*sin(q.x*17.+TIME*2.)*vnoise2(vec2(q.x*6.-TIME,seed*9.)))*70.);
		float head=step(.86,q.y)*step(.05,q.x)*step(q.x,.5);
		float frame=1.-smoothstep(.0,.03,min(min(q.x,1.-q.x),min(q.y,1.-q.y)));
		float shape=mix(.35,bar*.8*step(.36,q.y)*step(q.y,.84)+tr*.9+head,near);
		f.glow=raw*glow*(shape+.10+.35*frame);
		c=vec3(.006,.009,.014); f.rough=.12; f.metal=0.;
	}
	else if(k==4){ float b=step(.45,vnoise2(vec2(TIME*23.,seed*50.)))*step(.35,vnoise2(vec2(TIME*.8,seed*20.))); f.glow=raw*glow*b*(.5+hash11(floor(TIME*40.))); }
	else if(k==5){ float b=fract(uv.x*.5-TIME*.8); f.glow=raw*glow*(.12+pow(b,5.)); }
	else if(k==6){ f.rough=.06; f.metal=.1; c=c*.5; f.glow=raw*.05*pow(clamp(1.-ndv,0.,1.),3.); }
	else if(k==11){ f.glow=raw*glow*(.55+.45*sin(TIME*1.6+seed*20.)); }
	else if(k==12){
		// Goods on a lit shelf: packets, tins and bottles, no two shelves alike.
		vec2 q=uv+half_;
		float sh=.42;
		vec2 g=vec2(q.x/.20,q.y/sh);
		vec2 id=floor(g);
		vec2 r=vec2((fract(g.x)-.5)*.20,fract(g.y)*sh);
		float s0=floor(seed*41.);
		float h=hash12(id+s0);
		float hh=.14+.20*hash12(id*1.7+3.);
		float w=.055+.035*hash12(id+9.);
		float neck=h>.66?smoothstep(hh*.62,hh*.70,r.y)*.6:0.;
		float item=step(abs(r.x),w*(1.-neck))*step(.03,r.y)*step(r.y,hh)*step(.10,h);
		vec3 hue=.5+.5*cos(6.283*(hash12(floor(id/3.)+21.+s0)*.9+vec3(.0,.33,.67)));
		vec3 pack=mix(vec3(.55),hue,.62)*(.35+.4*hash12(id+2.));
		pack=mix(pack,vec3(.75),step(abs(r.y-hh*.45),hh*.16)*step(abs(r.x),w*.8)*.6);
		vec3 wall=vec3(.10,.095,.09)*(.6+1.3*smoothstep(0.,sh,r.y));
		vec3 all=mix(mix(wall,pack,item),vec3(.05),step(r.y,.03));
		all=mix(all,vec3(.17,.155,.14),1.-near);
		c=all*.35; f.glow=all*raw*glow*(.45+.75*smoothstep(0.,sh,r.y));
		f.rough=mix(.78,h>.66?.21:(h>.42?.35:.69),item);
		f.metal=item*step(.42,h)*(1.-step(.66,h))*.78;
	}
	else if(k==13){
		vec3 image_rgb;
#ifdef STATION_FITTINGS
		vec2 cell_uv=uv*vec2(4.,8.);
		int photo_id=photo_signs?street_tile(int(floor(cell_uv.y))*4+int(floor(cell_uv.x))):-1;
		if(photo_id>=0){
			image_rgb=street_picture(photo_id,fract(cell_uv),dFdx(cell_uv),dFdy(cell_uv));
		}else{
			image_rgb=texture(art,uv).rgb;
		}
#else
		image_rgb=texture(art,uv).rgb;
#endif
		f.glow=image_rgb*glow; c=image_rgb*.10; f.rough=.62; f.metal=0.; f.ao=1.;
	}
	else if(k==30){
		// A window with rounded corners and somebody's evening behind it: lamp, curtain, a head now and then.
		vec2 r=abs(uv)-half_+.26*size*2.;
		float sd=length(max(r,0.))+min(max(r.x,r.y),0.)-.26*size*2.;
		float in_=1.-smoothstep(-px,px,sd+.02);
		vec2 q=uv/half_;
		float id=floor(at.x*3.1)+floor(at.y*1.7)*7.+floor(at.z*2.3)*13.+floor(seed*50.);
		float h=hash11(id);
		float drape=smoothstep(.0,.08,abs(q.x)-mix(.25,.95,hash11(id+3.)))*step(h,.6);
		float fold=.6+.4*sin(uv.x*60.);
		float head=step(.62,hash11(id+9.))*(1.-smoothstep(.0,.04,length((uv-vec2(sin(TIME*.13+h*20.)*half_.x*.4,-half_.y*.30))*vec2(1.,.8))-.17));
		head=max(head,step(.62,hash11(id+9.))*(1.-smoothstep(0.,.05,length((uv-vec2(sin(TIME*.13+h*20.)*half_.x*.4,-half_.y*1.05))*vec2(.8,.7))-.30)));
		float lamp=exp(-length(q-vec2(.4-h*.8,.75))*1.1)*1.5+.28;
		vec3 room=raw*glow*(lamp*mix(1.,.32*fold,drape))*(1.-.86*head);
		f.glow=room*in_;
		c=mix(vec3(.035,.038,.045),vec3(.01),in_); f.rough=mix(.45,.10,in_); f.metal=0.;
	}
	else if(k==24){
		// Falling water with a light behind it: ropes that break up on the way down.
		float x=uv.x*2.6;
		float rope=vnoise2(vec2(x*2.1,uv.y*.22+TIME*1.9))*.6+vnoise2(vec2(x*7.,uv.y*.55+TIME*3.1))*.4;
		float bead=smoothstep(.62,.86,vnoise2(vec2(x*9.,uv.y*2.1+TIME*7.)));
		float fall=smoothstep(.36,.72,rope);
		f.glow=raw*glow*(.10+.55*fall+.9*bead*fall); c=raw*.12; f.rough=.10; f.metal=0.;
	}
	else if(k==15){
		// Cabin windows in rows: warm and cool rooms, some dark, a few that change through the shift.
		vec2 g=uv/vec2(2.2,3.);
		vec2 id=floor(g);
		vec2 r=fract(g)-.5;
		float h=hash12(id+floor(seed*97.));
		float turn=sin(TIME*.05*(.4+h)+h*40.);
		float on=smoothstep(-.25,.05,turn+h-.45);
		float pane=smoothstep(.36,.30,abs(r.x))*smoothstep(.30,.24,abs(r.y));
		float far=smoothstep(.5,2.5,px);
		vec3 room=mix(vec3(1.,.62,.32),vec3(.55,.78,1.),step(.74,hash12(id+5.)));
		f.glow=room*glow*mix(pane*on*(.4+h),.16,far);
		c=mix(c,vec3(.01),pane*(1.-far)); f.rough=mix(f.rough,.12,pane*(1.-far));
	}
	f.albedo=c;
	return f;
}
