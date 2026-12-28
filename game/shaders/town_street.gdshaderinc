// The deck of the trade canyon, laid out in metres: q.x along the ring from the lift, q.y station z.
// Between the two rows of shops lies the guideway: composite plates on gaskets, comb joints where the ring is let
// breathe, the coils that carry Line 3, two trays that steer whatever hovers. A metal trim with a thread of light
// ends it on both sides. Beyond are ceramic planks along the shopfronts and hexagon pavers on the promenades, and
// the pavers go on across the guideway wherever people cross.
struct Street { vec3 base; vec3 glow; float joint; float tone; float road; float rough; float metal; float low; float mark; vec2 slope; };
const float ROAD_A=411.7;
const float ROAD_B=441.9;
const float CROSS_AT[7]=float[7](-3.,49.4,-50.6,-95.,95.,157.,-186.);
const float CROSS_HALF[7]=float[7](10.5,2.8,2.8,2.8,2.8,2.8,2.8);
void street_frame(vec3 position, vec3 n, vec2 q, out vec3 t, out vec3 b){
	vec3 dx=dFdx(position); vec3 dy=dFdy(position); vec2 cx=dFdx(q); vec2 cy=dFdy(q);
	vec3 r1=cross(dy,n); vec3 r2=cross(n,dx); float det=dot(dx,r1); float k=abs(det)>1e-14?1./det:0.;
	t=(r1*cx.x+r2*cy.x)*k; b=(r1*cx.y+r2*cy.y)*k;
	float worst=max(dot(t,t),dot(b,b)); if(worst>9.){ float w=3./sqrt(worst); t*=w; b*=w; }
}
float band_(float x, float a, float b, float w){ return smoothstep(a-w,a+w,x)*(1.-smoothstep(b-w,b+w,x)); }
// A line 'h' to each side of nought: thinner than a pixel it gets fainter, not wider.
float line_(float d, float h, float px){ float w=max(px*.6,.0008); return (1.-smoothstep(h-w,h+w,abs(d)))*min(1.,h/w+.12); }
float inside_(float d, float px){ float w=max(px*.6,.0008); return 1.-smoothstep(-w,w,d); }
float plate_(vec2 at_, vec2 h, float r){ vec2 d=abs(at_)-h+r; return length(max(d,vec2(0.)))+min(max(d.x,d.y),0.)-r; }
// Slabs in courses: joint, number, slope of the rim, all fading before they can shimmer.
vec4 laid(vec2 q, vec2 size, float gap, float stagger, float roll, vec2 px){
	float row=floor(q.y/size.y); q.x+=stagger*size.x*mod(row,2.); vec2 id=vec2(floor(q.x/size.x),row);
	vec2 f=(fract(q/size)-.5)*size; vec2 e=size*.5-abs(f); vec2 fade=1.-smoothstep(vec2(.18),vec2(.50),px/size);
	vec2 w=max(px*.7,vec2(.0004)); vec2 j=(1.-smoothstep(vec2(gap*.5)-w,vec2(gap*.5)+w,e)); j=mix(gap/size,j,fade);
	vec2 rim=(1.-smoothstep(vec2(gap*.5),vec2(gap*.5+roll),e))*fade*(1.-smoothstep(roll*.6,roll*1.8,max(px.x,px.y)));
	return vec4(max(j.x,j.y),hash12(id+17.3),-sign(f)*rim);
}
Street street_face(vec2 q, vec2 px, float time){
	Street o; o.metal=0.; o.low=0.; o.mark=0.; o.glow=vec3(0.);
	float pw=max(px.x,px.y); float az=abs(q.y-430.); float near=1.-smoothstep(.006,.022,pw);
	float w=max(px.y*.6,.002); float wx=max(px.x*.6,.002);
	float deck=band_(q.y,ROAD_A,ROAD_B,w);
	// ---- where people cross
	float cross_=0.; float wide_=99.; float side_x=0.; float hold=1.;
	for(int i=0;i<7;i++){
		float d=abs(q.x-CROSS_AT[i])-CROSS_HALF[i];
		if(d<wide_){ wide_=d; side_x=q.x-CROSS_AT[i]; }
	}
	cross_=inside_(wide_,px.x)*deck; hold=smoothstep(.55,.56+px.x,wide_);
	// ---- hexagon pavers, half a metre across, and planks a metre and a half long by the shops
	float shops=(1.-smoothstep(47.2,47.3,az))*(1.-deck);
	vec4 plank=laid(q,vec2(1.5,.30),.005,.37,.005,px);
	vec2 g=q/.50; vec2 a=mod(g,vec2(1.,1.7320508))-vec2(.5,.8660254); vec2 b=mod(g-vec2(.5,.8660254),vec2(1.,1.7320508))-vec2(.5,.8660254);
	vec2 h=dot(a,a)<dot(b,b)?a:b; vec2 id=g-h; vec2 ah=abs(h); vec2 side=ah.x>dot(ah,vec2(.5,.8660254))?vec2(1.,0.):vec2(.5,.8660254);
	float e=(.5-dot(ah,side))*.50; float hf=1.-smoothstep(.09,.25,pw); float hj=mix(.030,1.-smoothstep(.0035-pw*.7,.0035+pw*.7,e),hf);
	vec2 hs=-side*sign(h)*(1.-smoothstep(.004,.012,e))*hf*(1.-smoothstep(.006,.016,pw)); float ht=hash12(round(id*vec2(2.,1.1547005)));
	vec3 pale=mix(vec3(.112,.115,.121),vec3(.130,.128,.124),step(.72,ht)); pale=mix(pale,vec3(.205,.208,.212),cross_);
	vec3 long_=plank.y<.45?vec3(.128,.130,.135):(plank.y<.80?vec3(.106,.110,.118):vec3(.148,.144,.137));
	vec3 walk=mix(pale*(.90+.20*ht)*(1.-.62*hj),long_*(.90+.20*fract(plank.y*7.))*(1.-.62*plank.x),shops);
	vec2 ws=mix(hs,plank.zw,shops); float wt=mix(ht,plank.y,shops); o.joint=mix(hj,plank.x,shops);
	float rough=mix(.56,.44,shops)+.14*(wt-.5); float metal=0.;
	// every nine metres two threads of brass and a dark course between them tie the walk together
	float m9=mod(q.x+.25,9.)-.25; float tie=band_(m9,-.10,.10,wx)*(1.-shops)*(1.-deck); float brass=max(line_(abs(m9)-.112,.010,px.x)*(1.-shops),line_(mod(q.x+.75,6.)-.75,.005,px.x)*shops)*(1.-deck);
	walk=mix(walk,vec3(.050,.054,.060),tie); ws*=1.-tie; walk=mix(walk,vec3(.42,.29,.13),brass); metal=brass*.9; rough=mix(rough,.34,max(brass,tie));
	// ---- the guideway: plates four by two, each on its own gasket, some ribbed for grip
	vec2 size=vec2(4.,2.01333); vec2 dq=vec2(q.x,q.y-ROAD_A); vec4 pl=laid(dq,size,.012,.5,.012,px);
	vec2 pq=dq; pq.x+=.5*size.x*mod(floor(pq.y/size.y),2.); vec2 pf=(fract(pq/size)-.5)*size;
	vec3 tar=vec3(.056,.061,.069)*(.86+.28*pl.y)*(1.-.80*pl.x); vec2 ts=pl.zw*.9+(hash22(vec2(pl.y*91.,pl.y*37.))-.5)*.004; float tr=.50+.10*(fract(pl.y*13.)-.5); float tm=0.;
	float field=inside_(plate_(pf,size*.5-.16,.10),pw)*step(.46,pl.y); float rib=fract(q.x/.036)-.5; float rf=1.-smoothstep(.008,.020,px.x); float crest=mix(.5,smoothstep(.10,.16,abs(rib)),rf);
	tar*=1.-field*(1.-crest)*.55; ts.x+=field*sign(rib)*band_(abs(rib),.10,.18,.02)*.55*rf*step(px.x,.016); tr=mix(tr,.60,field);
	vec2 sc=abs(pf)-size*.5+vec2(.075); float screw=length(sc); tar=mix(tar,vec3(.30,.31,.32)*(1.-.75*line_(screw-.022,.003,pw)),inside_(screw-.024,pw)*near); tm=inside_(screw-.022,pw)*near*.85;
	// comb joints: two steel edges with their fingers in each other, and the dark between
	float cj=mod(q.x+8.,16.)-8.; float tooth=abs(fract(q.y/.16)-.5)*2.; float zig=(smoothstep(.36,.64,tooth)-.5)*.13; float comb=band_(cj,-.17,.17,wx); float gapc=line_(cj-zig,.007,px.x)*comb;
	tar=mix(tar,vec3(.20,.205,.21)*(1.-.92*mix(.08,gapc,1.-smoothstep(.02,.06,pw))),comb); ts=mix(ts,vec2(0.),comb); tr=mix(tr,.40,comb); tm=mix(tm,.85*(1.-gapc),comb);
	// what carries Line 3 overhead: a coil every three metres, potted under a flush glazed cap
	vec2 cc=vec2(mod(q.x,3.)-1.5,q.y-430.); float cr=length(cc); float cap=inside_(cr-.92,pw)*hold; float turns=line_(fract((cr-.30)/.075)-.5,.13,pw/.075)*band_(cr,.30,.76,pw)*(1.-smoothstep(.02,.05,pw));
	vec3 pot=mix(vec3(.020,.024,.030),vec3(.40,.20,.09),turns*.85); pot=mix(pot,vec3(.22,.225,.23),line_(cr-.86,.055,pw)); pot*=1.-.8*line_(cr-.925,.006,pw);
	tar=mix(tar,pot,cap); ts*=1.-cap; tr=mix(tr,mix(.16,.38,line_(cr-.86,.055,pw)),cap); tm=mix(tm,max(turns*.7,line_(cr-.86,.055,pw)*.9),cap);
	vec3 ice=vec3(.36,.84,1.); o.glow+=ice*line_(cr-.80,.008,pw)*hold*(.55+.9*pow(.5+.5*sin(time*1.6-q.x*.12),6.));
	// the two trays that steer: steel lips, a black floor, light running through
	for(int k=0;k<2;k++){
		float way=k==0?-1.:1.; float d=q.y-(k==0?ROAD_A+1.62:ROAD_B-1.62); float tray=band_(d,-.115,.115,w)*(1.-cross_); float lips=max(line_(d-.105,.012,px.y),line_(d+.105,.012,px.y));
		tar=mix(tar,mix(vec3(.012,.014,.017),vec3(.34,.35,.36),lips),tray); ts=mix(ts,vec2(0.,lips*sign(d)*.4*near),tray); tr=mix(tr,.36,tray); tm=mix(tm,lips*.9,tray);
		float run=fract(q.x/48.*way-time*.42); float pulse=pow(run,9.)*smoothstep(1.,.965,run); float seg=band_(mod(q.x,2.),.03,1.97,wx);
		o.glow+=tray*(vec3(.30,.72,1.)*line_(d,.013,px.y)*seg*(1.0+5.*pulse)+vec3(.10,.42,.80)*exp(-abs(d)*26.)*(.05+.35*pulse));
	}
	// ---- the walk carried over: pale pavers between two pairs of lit lines, a slow wave toward the far side
	vec3 c=mix(walk,tar,deck*(1.-cross_)); float r=mix(rough,tr,deck*(1.-cross_)); vec2 sl=mix(ws*.75,ts,deck*(1.-cross_)); metal=mix(metal,tm,deck*(1.-cross_));
	float edge=max(line_(wide_+.06,.075,px.x),0.)*deck; c=mix(c,vec3(.17,.175,.18),edge); metal=mix(metal,.85,edge); r=mix(r,.36,edge);
	float wave=pow(.5+.5*sin((q.y-ROAD_A)*.42*sign(side_x)-time*1.5),4.); o.glow+=deck*vec3(.62,.90,1.)*(line_(wide_+.06,.016,px.x)*(1.5+2.*wave)+line_(wide_+.42,.007,px.x)*(.5+.8*wave))+deck*vec3(.20,.50,.75)*exp(-abs(wide_+.06)*7.)*(.035+.05*wave);
	// ---- the trim on both sides, with its own light, and a grated drain behind it
	float kd=q.y<430.?ROAD_A-q.y:q.y-ROAD_B; float trim=band_(kd,0.,.30,w); vec4 ks=laid(vec2(q.x,kd),vec2(2.,40.),.006,0.,.006,px);
	c=mix(c,vec3(.31,.245,.17)*(1.-.7*ks.x)*(.94+.12*ks.y),trim); sl=mix(sl,vec2(ks.z,0.),trim); r=mix(r,.36,trim); metal=mix(metal,.85,trim); float slot=line_(kd-.10,.014,px.y); c=mix(c,vec3(.02),slot); o.glow+=vec3(1.,.80,.55)*slot*1.7+vec3(1.,.66,.36)*exp(-abs(kd-.10)*9.)*.030*step(-.6,kd);
	float drain=band_(kd,.17,.27,w); float bars=mix(.5,step(.42,fract(q.x/.028)),1.-smoothstep(.006,.016,px.x)); c=mix(c,mix(vec3(.010),vec3(.20,.17,.13),bars),drain); metal=mix(metal,bars*.8,drain);
	// ---- steel studs that can be felt through a boot, wherever the walk meets the guideway
	float studs=band_(kd,.42,1.02,w)*inside_(wide_,px.x); float path_=band_(q.y,443.05,443.35,w)+band_(q.y,387.8,388.1,w)+band_(q.y,480.3,480.6,w); path_=min(path_,1.);
	vec2 sg=vec2(q.x+.030*mod(floor(q.y/.052),2.),q.y); vec2 dg=(fract(sg/vec2(.060,.052))-.5)*vec2(.060,.052); float dd=length(dg); float df=1.-smoothstep(.012,.032,pw); float dome=mix(.42,inside_(dd-.0145,pw),df);
	float bed=max(studs,path_); c=mix(c,mix(vec3(.050,.054,.060),vec3(.55,.56,.57),dome),bed); metal=mix(metal,dome*.9,bed); r=mix(r,.36,bed); sl=mix(sl,-dg/max(dd,1e-4)*band_(dd,.004,.0145,.003)*.9*df*(1.-smoothstep(.004,.012,pw)),bed);
	// ---- service hatches: rounded, flush, with a frame, two latches and a name plate
	float flip=mod(floor((q.x+7.3)/31.),2.); vec2 hp=vec2(mod(q.x+7.3,31.)-15.5,q.y-(flip>.5?418.8:436.0)); float flip2=mod(floor((q.x+3.1)/23.),2.); vec2 hw=vec2(mod(q.x+3.1,23.)-11.5,q.y-(flip2>.5?445.3:386.2)); vec2 hh=deck>.5?hp:hw; float hd=plate_(hh,vec2(.78,.46),.14); float lid=inside_(hd,pw)*(deck>.5?hold:1.);
	float frame=line_(hd+.045,.040,pw); vec2 lq=vec2(abs(hh.x)-.52,hh.y); float latch=inside_(length(lq)-.055,pw); float key=line_(lq.x+lq.y,.006,pw)*inside_(length(lq)-.040,pw); float tread=mix(.5,step(.5,fract((hh.x+hh.y)*12.))*step(.5,fract((hh.x-hh.y)*12.)),1.-smoothstep(.008,.03,pw));
	vec3 lc=mix(vec3(.085,.092,.102)*(.85+.5*tread),vec3(.26,.265,.27),max(frame,latch)); lc=mix(lc,vec3(.60,.26,.09),key); lc*=1.-.9*line_(hd,.006,pw); c=mix(c,lc,lid); metal=mix(metal,max(frame,latch)*.85,lid); r=mix(r,.42,lid); sl*=1.-lid;
	o.base=c; o.rough=r; o.slope=sl; o.metal=metal; o.road=deck*(1.-cross_); o.tone=wt; o.mark=max(max(bed,trim),max(lid,cross_*.0));
	o.low=deck*max(exp(-(q.y-ROAD_A)*2.4),exp(-(ROAD_B-q.y)*2.4))*.55;
	return o;
}
