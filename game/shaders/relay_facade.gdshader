// The cliffs of the trade canyon: swept ceramic with ribbons of glass let into it. Glass comes in capsules one to
// four bays long, with a traced room behind each. UV is metres along the ring and up the section.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_pod.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/relay_enamel.gdshaderinc"
uniform float axis_y = 3760.;
uniform float ratio = .95;               // true radius over the 4000 m that UV.x is measured at
uniform bool baked = false;               // merged boxes on the flat decks, not a swept wall
uniform float floor_r = 3570.;
uniform float air = 1.;
uniform float storey = 4.6;
uniform float bay = 12.;
uniform float lit = .62;
uniform vec3 hull : source_color = vec3(.215,.235,.27);
uniform vec3 energy : source_color = vec3(.10,.56,1.);
varying vec3 p;
varying vec3 n;
varying vec3 eye;
void vertex(){ p=VERTEX; n=NORMAL; eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz; }
vec3 hue(float h){
	// Mostly lamplight, warm or cool. Now and then a floor in a colour of its own.
	return h<.42?vec3(1.,.66,.40):(h<.70?vec3(.46,.74,1.):(h<.87?vec3(1.,.30,.58):vec3(.52,.40,1.)));
}
float broken(float id, float row){ return step(hash12(vec2(id,row*3.7+1.)),.5); }
void fragment(){
	vec2 off=vec2(p.x,axis_y-p.y);
	vec3 up=vec3(-off.x,off.y,0.)/max(length(off),1.);
	vec3 along=vec3(up.y,-up.x,0.);
	vec3 e=normalize(p-eye);
	vec3 nn=normalize(n);
	vec3 across=normalize(cross(nn,along));
	if(dot(across,up)<0.) across=-across;
	vec3 ray=vec3(dot(e,along),dot(e,across),max(-dot(e,nn),.03));
	float u=UV.x*ratio;
	float rows=max(1.,floor(UV2.x/storey));
	float tall=UV2.x/rows;
	float v=UV.y/tall;
	float front=1.;
	if(baked){
		const float step_rad=.0261799388;
		float angle=atan(off.x,off.y);
		float k=round(angle/step_rad);
		float turn=k*step_rad;
		up=vec3(-sin(turn),cos(turn),0.);
		along=vec3(cos(turn),sin(turn),0.);
		bool axial=abs(n.z)>.6;
		front=1.-step(.65,abs(dot(nn,up)));
		u=axial?length(off)*sin(angle-turn)+k*99.75:p.z;
		tall=storey;
		rows=7.;
		v=(floor_r-length(off)*cos(angle-turn))/tall;
		ray=vec3(dot(e,axial?along:vec3(0.,0.,1.)),dot(e,up),max(-dot(e,nn),.03));
	}
	float row=floor(v);
	float y=(fract(v)-.5)*tall;
	vec2 px=max(baked?vec2(fwidth(u),fwidth(v*tall)):vec2(fwidth(UV.x)*ratio,fwidth(UV.y)),vec2(1e-3));
	// Which bays are joined: walk out to the nearest break each side.
	float x=u/bay+row*.37;
	float id=floor(x);
	float f=fract(x)*bay;
	float left=f;
	float right=bay-f;
	float first=id;
	if(broken(id,row)<.5){ left+=bay; first=id-1.; if(broken(id-1.,row)<.5){ left+=bay; first=id-2.; } }
	if(broken(id+1.,row)<.5){ right+=bay; if(broken(id+2.,row)<.5) right+=bay; }
	// The cliff went up a plot at a time. Each plot has its own builder: cladding, window line, how many are home.
	float plot=1.;
	float pid=0.;
	float edge=1e3;
	if(!baked){
		float long=74.+30.*hash11(rows*1.7+floor(UV2.x));
		float pu=u/long+hash11(rows*5.3)*7.;
		pid=floor(pu)+rows*31.;
		edge=min(fract(pu),1.-fract(pu))*long;
	} else plot=0.;
	float kind=plot*hash11(pid*1.31+.7);
	float half_h=tall*mix(.34,mix(.24,.41,hash11(pid*2.7)),plot);
	vec2 q=vec2(max(half_h+.55-min(left,right),0.),abs(y));
	float sd=length(q)-half_h;
	float w=max(px.x,px.y);
	float glass=(1.-smoothstep(-w*.6,w*.6,sd))*front;
	float rim=(1.-smoothstep(.032,.064+w*.53,abs(sd-.10)))*front*min(1.,.125/w);
	float seed=hash12(vec2(first,row+rows*3.))*97.;
	float use=step(hash11(seed+3.),lit*mix(1.,.30+.95*hash11(pid*3.9),plot));
	vec3 tint=hue(hash12(vec2(floor(first/5.),floor(row/2.)+rows)));
	// Near: traced rooms one bay wide. Far: a ribbon of its own colour, then the average of the wall.
	float far=smoothstep(.11,.64,w);
	vec3 room=vec3(0.);
	if(glass>.01 && far<.99 && use>.5) room=pod_view(vec2(f,y+half_h),vec3(bay,half_h*2.,7.),ray,seed+id,tint,0)*1.1;
	// Far off the rooms become their lamps: a bright line at the ceiling, a glow under it, gaps between people.
	float bits=mix(.55+.9*hash12(vec2(floor(u/2.1),row*5.)),1.,smoothstep(.8,2.4,px.x));
	float under=smoothstep(-half_h,half_h,y);
	float lamp=mix(smoothstep(.55,.95,under)*1.6,.45,smoothstep(.4,1.2,px.y));
	vec3 flat_glow=tint*(.03+.12*hash12(vec2(id,row+9.)))*bits*(.35+lamp);
	flat_glow=mix(flat_glow,tint*vec3(.075),smoothstep(1.2,3.6,w));
	vec3 seen=mix(room,flat_glow,far)*use;
	// Gaskets sit where the fabricated panes meet. The ceramic cap
	// occludes the upper edge of the room, leaving the sill brighter.
	float gasket=1.-smoothstep(.012,.031+.52*px.x,min(f,bay-f));
	gasket*=min(1.,.052/px.x);
	float recess=smoothstep(.0,.17+.17*under,-sd);
	float grazing=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 vault=vec3(.009,.018,.034)*(.5+under)*(1.+2.*grazing*grazing);
	seen=mix(seen,(seen+vault)*(.42+.58*recess)*(1.-.85*gasket),1.-far);
	// Ceramic between the ribbons, a light line under every third storey.
	float third=step(.5,mod(row,3.))<.5?1.:0.;
	float d=abs(y+tall*.47);
	float core=(1.-smoothstep(.03,.03+px.y,d))*min(1.,.06/px.y);
	float run=fract(u/420.-TIME*.35-row*.31);
	float comet=pow(run,8.)*(1.-smoothstep(.98,1.,run));
	float seam=max((1.-smoothstep(.02,.02+px.x,abs(fract(u/6.)-.5)*6.)),0.)*min(1.,.05/px.x);
	float tone=.88+.2*hash12(vec2(floor(u/6.),row));
	vec3 skin=hull;
	if(plot>0.){
		skin=kind<.22?vec3(.115,.120,.135):(kind<.42?vec3(.245,.160,.115):(kind<.60?vec3(.340,.325,.300):(kind<.78?vec3(.095,.165,.160):hull)));
		// Cladding: ribs on some, tiles on others, plain ceramic on the rest.
		float style=hash11(pid*7.7);
		if(style<.36) tone*=1.-.45*smoothstep(.25,.5,abs(fract(u/.62)-.5))*(1.-smoothstep(.12,.45,px.x));
		else if(style<.62){ vec2 g=abs(fract(vec2(u/1.8,v*tall/.9))-.5); tone*=1.-.5*max(smoothstep(.46,.5,g.x),smoothstep(.44,.5,g.y))*(1.-smoothstep(.2,.7,w)); tone*=.86+.28*mix(hash12(floor(vec2(u/1.8,v*tall/.9))),.5,smoothstep(.4,1.6,w)); }
		// Rain has been running down it since the day it was finished.
		tone*=.72+.42*vnoise2(vec2(u*.55,v*tall*.045+pid));
		// Party walls: a dark joint and a pair of risers between one plot and the next.
		float party=1.-smoothstep(.9,1.1+px.x,edge);
		glass*=1.-party;
		rim*=1.-party;
		tone*=1.-.7*party;
	}
	vec3 enamel=skin*tone*(1.-.5*seam);
	float r=clamp(.74-.29*tone,.33,.65);
	sheet_finish(vec2(u,v*tall),(1.-glass)*(1.-far),max(seam,1.-smoothstep(.04,.28,abs(sd))),VERTEX,enamel,NORMAL,r);
	ALBEDO=mix(enamel,vec3(.008,.011,.016),glass);
	ALBEDO=mix(ALBEDO,vec3(.40,.38,.35),rim*(1.-far));
	METALLIC=mix(.16,.035,glass);
	ROUGHNESS=mix(r,.147+.144*far+.23*gasket,glass);
	SPECULAR=.4;
	third*=front*air*mix(1.,step(.45,hash11(pid*9.1)),plot);
	vec3 distant=mix(vec3(.075,.054,.048),energy*.071,.22)*lit*.47;
	EMISSION=mix(seen*glass,distant*front,smoothstep(1.6,4.5,w))+skin*vec3(.05,.07,.10)*(1.-glass)
		+third*(mix(energy,vec3(.75,.93,1.),.4)*core*(.8+4.*comet)+energy*exp(-d*3.2)*(.07+.6*comet))*(1.-glass)*(1.-smoothstep(.6,2.4,px.y))
		+tint*rim*use*.10;
	float h=3810.-length(off);
	float thick=air_thick(distance(p,eye))*air;
	EMISSION=mix(EMISSION,air_tint(h,UV.x),thick);
	ALBEDO*=1.-thick;
	SPECULAR*=1.-thick;
}
