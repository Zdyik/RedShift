// The hangar floor. Steel plate that has had ships dragged over it for eighty years: scratches in every
// direction, rubber where the tugs turn, oil under every pad, paint renewed only where somebody might die.
// Positions are station-local. rough, grime and groove are the names ch01_light.gd turns for the reflections.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
uniform vec3 origin = vec3(0.);          // where this plate's middle is, station-local
uniform float rough = .42;
uniform float grime = .55;
uniform float groove = 1.6;
uniform float pad = 0.;                  // 1 on the round landing plates
varying vec3 q;
void vertex(){ q=VERTEX+origin; }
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
	vec2 sock=(fract(p/3.)-.5)*3.;
	float ring=cover(length(sock)-.115,.018,px)*mid;
	float hole=(1.-smoothstep(.085,.085+px,length(sock)))*mid;
	vec3 c=mix(vec3(.062,.066,.072),vec3(.094,.097,.101),tone);
	c*=.86+.28*fbm2(p*.07,3);
	float r=rough+.14*(tone-.5)+.16*(fbm2(p*.31+7.,3)-.5);
	float m=.62;
	// Scratches: three layers of fine lines, each cell dragged its own way.
	float cut=0.;
	if(near>0.) for(int k=0;k<3;k++){
		float s=k==0?2.3:(k==1?1.1:.47);
		vec2 u=p/s+float(k)*5.7;
		vec2 ci=floor(u);
		float a=hash12(ci+float(k)*3.)*6.283;
		vec2 d=vec2(cos(a),sin(a));
		vec2 w=fract(u)-.5;
		float along=dot(w,d);
		float off=dot(w,vec2(-d.y,d.x))-(hash12(ci+9.)-.5)*.5+.05*sin(along*5.);
		cut+=(1.-smoothstep(.0,.006/s+px/s,abs(off)))*smoothstep(.46,.2,abs(along))*step(.35,hash12(ci+17.))*min(1.,.012/px+.1);
	}
	cut*=near;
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
		rub+=(1.-smoothstep(.10,.32,abs(abs(d-w)-1.1)))*on*(.5+.5*vnoise2(vec2(a*60.,d*3.)))*.8;
		float t2=length(p-cc-vec2(i<3?30.:-30.,24.));
		rub+=(1.-smoothstep(.08,.28,abs(abs(t2-19.)-1.)))*smoothstep(.45,.75,vnoise2(vec2(atan(p.y-cc.y-24.,p.x-cc.x)*2.3,float(i))))*.6;
	}
	rub=clamp(rub,0.,1.)*mid;
	// Oil and coolant: heavy under the pads, a drip trail along the tow routes, odd spots anywhere.
	float under=0.;
	for(int i=0;i<6;i++){ vec2 cc=vec2(i<3?-88.:88.,290.+120.*float(i%3)); under=max(under,1.-smoothstep(5.,27.,length((p-cc)*vec2(1.25,.8)))); }
	float blot=fbm2(p*.23+3.,4);
	float oil=smoothstep(.62-.16*under,.80-.16*under,blot)*(.35+.65*under);
	vec2 dc=floor(p/.9);
	vec2 dw=fract(p/.9)-.5-(hash22(dc)-.5)*.6;
	float drip=(1.-smoothstep(.03+.09*hash12(dc+2.),.05+.09*hash12(dc+2.)+px,length(dw)*.9))*step(.80-.25*under,hash12(dc+31.))*mid*(.35+.65*max(under,1.-smoothstep(1.,4.,lanes)));
	oil=clamp(max(oil,drip),0.,1.);
	// Paint. Hatching round each pad, a white edge to the vehicle lanes, and the walk to the concourse.
	float worn=smoothstep(.22,.62,fbm2(p*.9+11.,3)+.25*(1.-rub));
	float chip=mix(1.,smoothstep(.30,.42,vnoise2(p*7.3)),near*.7);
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
	paint*=worn*chip;
	c=mix(c,ink,paint*.85*(1.-pad));
	float white=max(rim*1.,edge_lane)*worn*chip+walk_in*.16*chip;
	c=mix(c,vec3(.44,.47,.48),clamp(white,0.,1.)*.8*(1.-pad));
	r=mix(r,.62,max(paint,white)*.7*(1.-pad));
	m=mix(m,.05,max(paint,white)*.8*(1.-pad));
	// Dirt settles in the seams; feet and wheels keep the open plate clean.
	float dirt=grime*(.45*smoothstep(.4,.75,fbm2(p*.13+31.,4))+.4*exp(-edge*7.)*near);
	c*=1.-dirt*.7;
	c*=1.-.62*seam*min(groove*.6,1.);
	c=mix(c,vec3(.16,.165,.17),clamp(cut,0.,1.)*.55);
	r-=.10*clamp(cut,0.,1.);
	c=mix(c,vec3(.016),rub*.72);
	r=mix(r,.74,rub*.6);
	c=mix(c,c*.30+vec3(.004,.003,.002),oil);
	r=mix(r,.10+.10*blot,oil*.92);
	m=mix(m,.10,oil);
	c=mix(c,vec3(.20,.205,.21),ring*.6);
	c*=1.-hole*.8;
	ALBEDO=c;
	METALLIC=m;
	ROUGHNESS=clamp(r+dirt*.12,.08,.95);
	SPECULAR=.5;
	AO=1.-.5*seam-.6*hole;
	AO_LIGHT_AFFECT=.3;
	float h=-seam*1.2*groove*.6-hole*2.+ring*.8-clamp(cut,0.,1.)*.25;
	NORMAL=bump_dd(VERTEX,NORMAL,h*near,.012);

	vec2 scan_uv=p/vec2(4.,6.);
	float response=clamp((1.-.8*oil)*(1.-.54*rub),0.,1.)*(1.-smoothstep(.026,.16,length(fwidth(scan_uv))));
	float variation=texture(metal_plate_02_d,scan_uv).g-0.064;
	ALBEDO*=1.+response*clamp(variation*6.7,-.57,.56);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,texture(metal_plate_02_n,scan_uv).rg,response*.48);
	float micro_r=texture(metal_plate_02_r,scan_uv).r-0.661;
	ROUGHNESS=filtered_roughness(ROUGHNESS+response*.62*micro_r,NORMAL);
}
