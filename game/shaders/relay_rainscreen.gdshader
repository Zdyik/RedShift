// The long walls of the city blocks, either side of the modelled bays (art/town/blocks.py): a shell of hull plate
// with ports in it, one make for each kind of block. The ports are holes: what shows in them is the building behind,
// and the throat of the shell is worked out along the line of sight, so the wall has its real thickness.
shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
varying flat vec3 pigment;
varying flat int style;
varying flat int part;
varying flat float floors;
varying vec3 local;
varying vec3 side;
void vertex(){
	pigment=pow(INSTANCE_CUSTOM.rgb,vec3(2.2));
	style=int(mod(INSTANCE_CUSTOM.a,8.)+.01);
	floors=floor(INSTANCE_CUSTOM.a/8.);
	local=VERTEX*vec3(1.,3.8*floors,1.);
	side=NORMAL;
	part=int(CUSTOM0.w*32.+.5);
}
float round_(vec2 q, vec2 h, float r){ vec2 d=abs(q)-h+r; return length(max(d,vec2(0.)))+min(max(d.x,d.y),0.)-r; }
// Metres outside the nearest port, negative inside it. q.x from the middle of the bay, q.y up from the floor.
float port_(vec2 q, float bay, bool ground){
	if(ground) return round_(q-vec2(0.,1.66),vec2(bay-.32,1.20),.30);
	if(style==0) return round_(q-vec2(0.,1.77),vec2(bay-.34,1.25),.42);
	if(style==1) return length(q-vec2(0.,1.86))-min(.86,bay-.42);
	if(style==2) return round_(vec2(abs(q.x)-bay*.48,q.y-1.72),vec2(bay*.48-.22,1.42),.24);
	if(style==3) return round_(q-vec2(0.,1.69),vec2(bay-.12,1.53),.20);
	if(style==4) return round_(vec2(abs(q.x)-bay*.45,q.y-1.78),vec2(.44,1.32),.439);
	return round_(q-vec2(0.,1.66),vec2(bay-.32,1.04),.62);
}
void fragment(){
	vec3 n=normalize(side);
	vec2 p=abs(n.y)>.6?local.xz:vec2(abs(n.x)>.6?local.z:local.x,local.y);
	float level=floor(local.y/3.8);
	float y=mod(local.y,3.8);
	bool ground=level<1.;
	float px=max(length(fwidth(p)),.0006);
	float far_=smoothstep(27.,165.,length(VERTEX));
	float fine=1.-smoothstep(.006,.030,px);
	vec3 along; vec3 up;
	vec2 chart=vec2(part==1?UV.x:p.x,local.y);
	relief_frame(VERTEX,NORMAL,dFdx(chart),dFdy(chart),along,up);
	vec3 bezel=style==0 || style==5?vec3(.020,.024,.030):vec3(.60,.61,.58);
	vec3 accent=style==0?vec3(.25,.070,.030):(style==1?vec3(.62,.115,.024):(style==2?vec3(.26,.145,.060):(style==5?vec3(.38,.125,.050):vec3(.16,.18,.20))));
	vec3 lamp=style==0?vec3(1.,.33,.06):(style==1 || style==3?vec3(.08,.66,1.):(style==5?vec3(.10,1.,.48):vec3(1.,.70,.40)));
	vec3 base=pigment;
	float rough=.31; float metal=0.; float ao=1.; vec3 led=vec3(0.); vec2 slope=vec2(0.);
	// plates: seams every storey-width with a hairline between them, never quite the same tone twice
	vec2 q=p/vec2(3.8,3.8); vec2 e=(.5-abs(fract(q)-.5))*3.8; vec2 e2=(.5-abs(fract(p/1.9)-.5))*1.9;
	float seam=(1.-smoothstep(.004,.005+px,min(e.x,e.y)))*.010/(.010+px*.5); float hair=(1.-smoothstep(.0015,.002+px,min(e2.x,e2.y)))*fine;
	base*=(.94+.12*hash12(floor(p/1.9)+float(style)*7.))*(1.-.80*seam)*(1.-.45*hair);
	if(part==1){
		vec2 at=vec2(UV.x,y); float d=port_(at,UV2.x,ground);
		bool band=y>3.42;
		if(!band && d<0.){
			vec2 see=vec2(dot(-VIEW,along),dot(-VIEW,up))/max(abs(dot(VIEW,NORMAL)),.10);
			float deep=.30; vec2 q2=at+see*deep; float d2=port_(q2,UV2.x,ground);
			if(d2<0.) discard;
			// the wall of the throat: where the line of sight meets it
			float a=0.; float b=1.; for(int i=0;i<5;i++){ float m=(a+b)*.5; if(port_(at+see*deep*m,UV2.x,ground)<0.) a=m; else b=m; }
			base=vec3(.012,.013,.015); rough=.55; ao=1.-.55*a; led+=lamp*(1.-smoothstep(.006,.010+px*.6,abs(a*deep-.040)))*.9*min(1.,.010/px+.12);
		}else if(!band){
			float ring_=1.-smoothstep(.108-px,.108+px,d); float lip=(1.-smoothstep(.002,.004+px,abs(d-.110)))*fine;
			base=mix(base,bezel,ring_); base*=1.-.75*lip; rough=mix(rough,.24,ring_);
			vec2 g=vec2(port_(at+vec2(.01,0.),UV2.x,ground)-d,port_(at+vec2(0.,.01),UV2.x,ground)-d)*100.;
			slope+=g*ring_*(smoothstep(.03,.0,d)*-.9+smoothstep(.075,.108,d)*.9)*(1.-smoothstep(.01,.05,px));
			ao*=mix(1.,.82,(1.-smoothstep(.10,.34,d))*(1.-ring_));
			slope.y+=(smoothstep(3.30,3.42,y)-smoothstep(.14,.02,y))*.9*(1.-smoothstep(.02,.10,px));
		}else{
			// the recess between storeys, with its main and its line of light
			float t=(y-3.60)/.075; float pipe=1.-smoothstep(.92,1.+px*12.,abs(t)); base=mix(vec3(.013,.015,.018),accent,pipe); slope.y+=pipe*clamp(t,-1.,1.)*.95; ao=mix(.55,.9,pipe); rough=mix(.7,.34,pipe); metal=pipe*.4;
			float clamp_=(1.-smoothstep(.028,.030+px,abs(fract(p.x/1.7)-.5)*1.7))*step(abs(y-3.60),.14); base=mix(base,vec3(.30,.31,.32),clamp_); metal=mix(metal,.8,clamp_);
			led+=lamp*(1.-smoothstep(.008,.010+px*.8,abs(y-3.765)))*1.6*min(1.,.02/px);
		}
	}else if(part==2){ base=mix(pigment,bezel,style==1 || style==4?.0:.35)*(.96+.06*hash12(vec2(level,3.)))*(1.-.8*seam); if(y>3.42){ base*=.35; } }
	else{ base=bezel; rough=.24; if(style!=3) led+=lamp*(1.-smoothstep(.010,.012+px,abs(UV.x)))*.9*step(.5,abs(n.z)+abs(n.x))*min(1.,.024/px); }
	if(length(slope)>0.) NORMAL=relief_tilt(NORMAL,along,up,slope);
	if(!FRONT_FACING) base*=.25;
	rough=filtered_roughness(rough,NORMAL);
	vec3 ray=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float f=mix(.04,1.,pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),5.));
	// The street's own light on it, as art/town/lumen.cpp gives the modelled bays beside it.
	float lift=dot(NORMAL,up)*.5+.5;
	vec3 street=mix(vec3(.30,.225,.195),vec3(.10,.105,.13),lift);
	vec3 glow=base*street*ao+skylight(ray,1.2+rough*4.2)*.9*mix(vec3(f*(1.-rough*.7)),base,metal)*(.35+.65*ao);
	ALBEDO=base*.6;
	METALLIC=metal; ROUGHNESS=rough; SPECULAR=.45; AO=ao; AO_LIGHT_AFFECT=.35;
	EMISSION=glow+led*(1.+.5*far_);
}
