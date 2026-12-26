// Buildings, trains and street furniture of the trade canyon, modelled by art/town/mason.py. A corner carries
// its paint (COLOR, with the finish in alpha), the light that reaches it from every sign and lamp of its own
// building (CUSTOM0, worked out once by art/town/lumen.cpp) and gloss, metal, glow and tone (CUSTOM1).
// UV is metres along the face, so courses, joints and planks keep their real size whatever they are laid on.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
uniform float air = 1.;                  // 1 out in the canyon, 0 under a roof
uniform float glow_gain = 1.;
uniform float light_gain = .62;
uniform vec3 fill : source_color = vec3(.30,.36,.46);        // what the sky and the far cliffs give an open face
varying flat int finish;
varying vec4 light;
varying vec4 pay;
varying vec3 paint_;
varying float up_;
void vertex(){
	finish=int(COLOR.a*32.+.5); paint_=COLOR.rgb; light=CUSTOM0; pay=CUSTOM1;
	up_=normalize(mat3(MODEL_MATRIX)*NORMAL).y;
}
// Units laid in courses: x how much of this point is joint, y the unit's own number, zw the slope of its rim.
vec4 coursed(vec2 p, vec2 size, float joint, float stagger, float roll, float px, out float fade){
	float row=floor(p.y/size.y);
	p.x+=stagger*size.x*mod(row,2.);
	vec2 id=vec2(floor(p.x/size.x),row);
	vec2 q=(fract(p/size)-.5)*size;
	vec2 e=size*.5-abs(q);
	float d=min(e.x,e.y);
	float w=max(px*.7,.0002);
	fade=1.-smoothstep(.22,.55,px/min(size.x,size.y));
	float j=1.-smoothstep(joint*.5-w,joint*.5+w,d);
	j=mix(joint*(1./size.x+1./size.y),j,fade);
	float rim=(1.-smoothstep(joint*.5,joint*.5+roll,d))*fade*(1.-smoothstep(roll*.6,roll*1.6,px));
	vec2 s=e.x<e.y?vec2(-sign(q.x),0.):vec2(0.,-sign(q.y));      // the face falls away toward its joints
	return vec4(j,hash12(id+31.7),s*rim);
}
void fragment(){
	vec2 uv=UV;
	vec2 cx=dFdx(uv);
	vec2 cy=dFdy(uv);
	float px=max(length(cx),length(cy));
	vec3 along;
	vec3 up;
	relief_frame(VERTEX,NORMAL,cx,cy,along,up);
	vec3 base=pow(max(paint_,vec3(0.)),vec3(2.2));
	float rough=pay.x;
	float metal=pay.y;
	float glow=pay.z*12.*glow_gain;
	vec2 slope=vec2(0.);
	float mul=1.;
	float ao=1.;
	float fade;
	float near=1.-smoothstep(.004,.014,px);
	int grain=-1;
	float grain_k=1.;
	bool lit=glow>0.;
	if(lit) grain=-1;
	else if(finish==0) grain=metal>.4?BLASTED:PEEL;
	else if(finish==1){ grain=BRUSHED; grain_k=.40; }
	else if(finish==2){          // glazed mosaic, 45 by 95
		vec4 c=coursed(uv,vec2(.100,.050),.006,.5,.0035,px,fade);
		vec2 lean=(hash22(vec2(c.y*91.,c.y*37.))-.5)*.05*fade;
		slope=c.zw*.55+lean; mul=mix(1.,.80+.42*c.y,.35+.65*fade)*mix(1.,.50,c.x); rough=mix(rough+.10*(c.y-.5)*fade,.9,c.x); ao=1.-.35*c.x;
	}
	else if(finish==3){          // panels, 1.2 by .6, on hidden rails
		vec4 c=coursed(uv,vec2(1.2,.6),.008,0.,.004,px,fade);
		vec2 lean=(hash22(vec2(c.y*91.,c.y*37.))-.5)*.010;
		slope=c.zw*.7+lean; mul=(.94+.11*c.y)*mix(1.,.22,c.x); rough=mix(rough+.05*(c.y-.5),.85,c.x); ao=1.-.6*c.x; grain=metal>.4?BRUSHED:PEEL; grain_k=.6;
	}
	else if(finish==4){          // cast in boards, tie holes at the thirds
		vec4 c=coursed(uv,vec2(1.8,.9),.005,0.,.006,px,fade);
		vec2 t=(fract(uv/vec2(.6,.45)+vec2(.5))-.5)*vec2(.6,.45);
		float hole=(1.-smoothstep(.011,.011+max(px,.001),length(t)))*(1.-smoothstep(.004,.012,px));
		slope=c.zw*.30; mul=(.92+.10*c.y+.10*(vnoise2(uv*vec2(2.1,.7))-.5))*mix(1.,.62,c.x)*(1.-.7*hole); ao=1.-.3*c.x-.5*hole; grain=GRAIN;
	}
	else if(finish==5){          // planks
		vec4 c=coursed(uv.yx,vec2(2.4,.115),.004,.37,.004,px,fade);
		slope=c.wz*.6; mul=(.82+.34*c.y)*mix(1.,.30,c.x); ao=1.-.5*c.x; grain=WOOD; grain_k=1.2;
	}
	else if(finish==6) grain=RUBBER;
	else if(finish==7) grain=WEAVE;
	else if(finish==8){          // punched sheet
		vec2 g=uv/.022; g.x+=.5*mod(floor(g.y),2.);
		float d=length(fract(g)-.5);
		float f=1.-smoothstep(.10,.32,px/.022);
		float hole=mix(.38,1.-smoothstep(.34-px/.022,.34+px/.022,d),f);
		mul=1.-.88*hole; metal*=1.-hole; ao=1.-.6*hole; grain=BRUSHED; grain_k=.4;
	}
	else if(finish==9){          // terrazzo in 600 squares
		vec4 c=coursed(uv,vec2(.6),.004,0.,.003,px,fade);
		vec3 v=voronoi2(uv*46.); float chip=smoothstep(.10,.24,v.y-v.x)*(1.-smoothstep(.004,.014,px));
		mul=mix(1.,.62+.85*fract(v.z*7.3),chip*.7)*mix(1.,.45,c.x)*(.95+.1*c.y); rough=mix(rough,.7,c.x); slope=c.zw*.3;
	}
	else if(finish==10){         // brick, 215 by 65
		vec4 c=coursed(uv,vec2(.225,.075),.010,.5,.006,px,fade);
		slope=c.zw*.9+(vec2(vnoise2(uv*61.),vnoise2(uv*61.+9.))-.5)*.35*near; mul=(.72+.55*c.y)*mix(1.,1.25,c.x); base=mix(base,vec3(.30,.285,.26),c.x*.8); ao=1.-.45*c.x; grain=GRAIN;
	}
	else if(finish==11){         // corrugated sheet, 76 mm
		float w=uv.x/.076; float f=1.-smoothstep(.18,.5,px/.076);
		slope.x=cos(w*6.2832)*.85*f; ao=mix(.86,.72+.28*(.5+.5*sin(w*6.2832)),f); mul=ao; grain=BLASTED;
		float lap=1.-smoothstep(.002,.002+px,abs(fract(uv.y/2.4+.13)-.5)*2.4); mul*=1.-.4*lap;
	}
	else if(finish==12){         // standing seams, 400 apart
		float w=(fract(uv.x/.4)-.5)*.4; float r=1.-smoothstep(.010,.014+px,abs(w));
		slope.x=sign(w)*-r*1.2*(1.-smoothstep(.006,.02,px)); ao=1.-.35*(1.-smoothstep(.014,.05,abs(w)))*(1.-r); mul=ao; grain=PEEL;
	}
	else if(finish==13){         // louvres, 38 mm
		float w=fract(uv.y/.038); float f=1.-smoothstep(.16,.5,px/.038);
		slope.y=mix(0.,-.7,f); float dark=mix(.45,smoothstep(.30,.0,w)+smoothstep(.96,1.,w),f); mul=mix(1.,.16,dark); ao=1.-.7*dark; metal*=1.-dark;
	}
	else if(finish==14){         // glazed squares, 100 mm
		vec4 c=coursed(uv,vec2(.10),.005,0.,.004,px,fade);
		slope=c.zw*.55+(hash22(vec2(c.y*91.,c.y*37.))-.5)*.05*fade; mul=mix(1.,.74+.52*c.y,.3+.7*fade)*mix(1.,.8,c.x); base=mix(base,vec3(.42),c.x*.7); rough=mix(rough+.08*(c.y-.5)*fade,.85,c.x); ao=1.-.3*c.x;
	}
	else if(finish==15){         // a stocked shelf: packets, tins and bottles, faced up
		float h=.30; float row=floor(uv.y/h); float y=uv.y-row*h; float k=floor(uv.x/.9)+row*7.; float w=mix(.075,.14,hash11(k*3.1)); float id=floor(uv.x/w); float x=(uv.x/w-id-.5)*w; float s=hash12(vec2(id*.37+k,row));
		float run=hash11(floor(id/3.)+k*5.3); float tall=mix(.13,.25,run); float neck=run>.70?smoothstep(tall*.62,tall*.72,y)*.55:0.;
		float box=step(abs(x),w*.44*(1.-neck))*step(y,tall)*step(.05,s); float f=1.-smoothstep(.02,.06,px);
		vec3 hue=.5+.5*cos(6.283*(run*3.7+vec3(0.,.33,.67))); vec3 pack=mix(vec3(.50,.46,.38),hue*hue,.42)*(.55+.6*hash11(run*91.)); pack=mix(pack,vec3(.85,.83,.78),step(abs(y-tall*.45),tall*.15)*step(abs(x),w*.30));
		base=mix(vec3(.10,.085,.07),mix(vec3(.035,.03,.028),pack,box)*mix(1.,.75,abs(x)/w*2.*box),f); ao=mix(.7,mix(.55,1.,box),f); rough=mix(.8,.35,box); slope.x=x/w*1.2*box*step(.70,run)*f;
	}
	else if(finish==16){ base*=.65+.75*hash12(floor(uv*24.)); mul=1.; }
	else if(finish==17){         // paving for people who read it with their feet
		vec2 g=(fract(uv/.06)-.5)*.06; float d=length(g); float f=1.-smoothstep(.02,.05,px);
		slope=-g/max(d,1e-4)*smoothstep(.020,.012,d)*smoothstep(.006,.012,d)*1.1*f; vec4 c=coursed(uv,vec2(.3),.004,0.,.002,px,fade); mul=mix(1.,.55,c.x)*(.93+.1*c.y)*mix(1.,.90+.16*step(d,.013),f); grain=GRAIN;
	}
	else if(finish==18){         // granite kerbs, metre lengths
		vec4 c=coursed(uv,vec2(1.,.30),.006,.5,.006,px,fade);
		mul=(.86+.22*c.y+.35*(vnoise2(uv*170.)-.5)*near)*mix(1.,.45,c.x); slope=c.zw*.5; ao=1.-.4*c.x; grain=GRAIN;
	}
	else if(finish==20){         // heat tiles: hexagons a hand across, each fired a little differently
		vec2 g=uv/.17; vec2 a=mod(g,vec2(1.,1.7320508))-vec2(.5,.8660254); vec2 b=mod(g-vec2(.5,.8660254),vec2(1.,1.7320508))-vec2(.5,.8660254);
		vec2 h=dot(a,a)<dot(b,b)?a:b; vec2 id=g-h; vec2 ah=abs(h); vec2 side=ah.x>dot(ah,vec2(.5,.8660254))?vec2(1.,0.):vec2(.5,.8660254); float d=(.5-dot(ah,side))*.17;
		float f=1.-smoothstep(.030,.085,px); float j=mix(.045,1.-smoothstep(.0020-px*.7,.0020+px*.7,d),f); float n=hash12(round(id*vec2(2.,1.1547005))+3.);
		slope=side*-sign(h)*(1.-smoothstep(.002,.009,d))*.8*f*(1.-smoothstep(.004,.011,px))+(hash22(vec2(n*91.,n*37.))-.5)*.022*f; mul=(.90+.20*n)*mix(1.,.30,j); rough=mix(rough+.10*(n-.5),.8,j); ao=1.-.5*j; grain=PEEL; grain_k=.5;
	}
	else if(finish==21){         // hull plate: a shadow gap every 3.8, a hairline halfway, screws along the gap
		vec4 c=coursed(uv,vec2(3.8),.010,0.,.007,px,fade); vec4 h=coursed(uv,vec2(1.9),.0035,0.,.002,px,fade); float fine=1.-smoothstep(.004,.014,px);
		vec2 e=(fract(uv/3.8)-.5)*3.8; vec2 in_=vec2(1.9)-abs(e);
		vec2 lean=(hash22(vec2(h.y*91.,h.y*37.))-.5)*.006; slope=c.zw*.8+h.zw*.25*fine+lean; mul=(.955+.09*h.y)*mix(1.,.16,c.x)*mix(1.,.55,h.x*fine); rough=mix(rough+.05*(h.y-.5),.85,c.x); ao=1.-.7*c.x; grain=PEEL; grain_k=.5;
		float close=1.-smoothstep(.003,.010,px);
		if(close>0.){
			vec2 s=vec2(mod(abs(e.x)+.15,.30)-.15,in_.y-.035); vec2 s2=vec2(in_.x-.035,mod(abs(e.y)+.15,.30)-.15); float k=min(length(s),length(s2));
			float head=1.-smoothstep(.0085,.0085+px,k); float rim=(1.-smoothstep(.0015,.0025+px,abs(k-.0095))); mul*=mix(1.,.74,head*close)*mix(1.,.40,rim*close); metal=mix(metal,.8,head*close); rough=mix(rough,.34,head*close);
		}
	}
	else if(finish==22){         // crinkled insulation foil
		vec2 v=vec2(vnoise2(uv*23.),vnoise2(uv*23.+31.))+.5*vec2(vnoise2(uv*61.+7.),vnoise2(uv*61.+17.)); slope=(v-.75)*1.5*(1.-smoothstep(.006,.03,px)); vec4 c=coursed(uv,vec2(.42,.42),.010,.5,.02,px,fade); slope+=c.zw*.6; mul=mix(1.,.6,c.x);
	}
	if(grain>=0 && px<.012){
		Relief g=relief_grain(grain,uv+pay.w*vec2(3.7,9.1),grain==WOOD || grain==BRUSHED,relief_stuff_pitch(grain),cx,cy);
		float k=relief_stuff_gain(grain)*(1.-smoothstep(.004,.012,px))*grain_k;
		slope+=g.slope*k; rough+=g.rough*k; if(grain==WOOD) mul*=1.-k*g.rough*2.1;
	}
	if(length(slope)>0.) NORMAL=relief_tilt(NORMAL,along,up,slope);
	rough=filtered_roughness(clamp(rough,.05,1.),NORMAL);
	vec3 c=base*mul;
	float open_=light.a;
	float facing=clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 ray=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float f=mix(.04,1.,pow(1.-facing,5.));
	vec3 mirror=skylight(ray,1.2+rough*4.2)*open_*(.35+.65*ao);
	vec3 there=light.rgb*light_gain;
	vec3 e=c*(1.-metal*.45)*there*ao;
	// Metal and glaze also show what lights them, blurred by how rough they are.
	e+=(there*.55*(1.-rough*.6)+mirror*.9)*mix(vec3(f*(1.-rough*.7)),c,metal);
	e+=(c+.004)*mix(vec3(.30,.13,.30),vec3(.13,.20,.38),clamp(up_*.5+.5,0.,1.))*.16*open_*ao*air;
	if(lit){
		// A lit face is a sheet of opal over its lamps: brighter square on, a shade darker toward its rim.
		e=base*glow*(finish==7?mix(.30,1.15,facing*facing):mix(.72,1.,facing)); e/=1.+.030*max(e.r,max(e.g,e.b));
		c=base*.1; metal=0.; rough=.35;
	}
	ALBEDO=c*.6; METALLIC=metal; ROUGHNESS=rough; SPECULAR=.45; AO=open_*ao; AO_LIGHT_AFFECT=.35;
	vec3 w=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	float thick=air_thick(length(VERTEX))*air;
	EMISSION=mix(e,air_tint(8.,w.x),thick);
	ALBEDO*=1.-thick;
}
