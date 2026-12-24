// Interiors for the new street: lounges and showrooms traced behind a pane.
// at: metres from the lower left corner. size: width, height, depth. ray: x along, y up, z inward.
// kind 0 is a room people sit in, kind 1 a shop with its goods in lit niches.
float pod_box(vec2 p, vec2 h, float r){ vec2 q=abs(p)-h+r; return length(max(q,0.))+min(max(q.x,q.y),0.)-r; }
vec3 pod_view(vec2 at, vec3 size, vec3 ray, float seed, vec3 tint, int kind){
	vec3 inv=1./max(abs(ray),vec3(1e-4));
	float tx=(ray.x>0.?size.x-at.x:at.x)*inv.x;
	float ty=(ray.y>0.?size.y-at.y:at.y)*inv.y;
	float tz=size.z*inv.z;
	float t=min(tz,min(tx,ty));
	vec3 hit=vec3(at,0.)+ray*t;
	vec3 white=mix(vec3(1.,.82,.62),vec3(.84,.93,1.),step(.62,hash11(seed+1.)));
	white=mix(white,tint,kind==0?.62:.30);
	vec3 c;
	float line1=abs(abs(hit.x-size.x*.5)-size.x*.27);
	if(t==ty && ray.y>0.){
		// Ceiling: two light lines run its depth.
		c=vec3(.035,.040,.050)+white*(smoothstep(.075,.035,line1)*2.6+exp(-line1*2.6)*.12);
	} else if(t==ty){
		// The floor is polished: the lines and the back wall show in it.
		c=vec3(.022,.024,.030)+white*exp(-line1*2.2)*.16+(white*.10+tint*.05)*exp(-(size.z-hit.z)*.45);
		c*=.75+.25*step(.025,fract(hit.z/1.6))*step(.02,fract(hit.x/1.6));
	} else {
		bool back=t==tz;
		float x=back?hit.x:hit.z;
		float wash=exp(-(size.y-hit.y)*.75);
		c=vec3(.040,.045,.056)+white*(.04+.13*wash);
		float joint=smoothstep(.0,.03,abs(fract(x/1.5)-.5)-.47);
		c*=1.-.5*joint;
		if(kind==1){
			// Niches, each lit from behind, with something in most of them.
			vec2 g=vec2(x/1.42,(hit.y-.55)/.98);
			vec2 id=floor(g);
			vec2 q=(fract(g)-.5)*vec2(1.42,.98);
			float rows=step(0.,id.y)*step(id.y,floor((min(size.y,4.6)-1.1)/.98));
			float d=pod_box(q,vec2(.60,.37),.15);
			float open=(1.-smoothstep(0.,.03,d))*rows;
			float h=hash12(id+floor(seed)*3.1);
			float h2=hash12(id*1.7+floor(seed)*5.3);
			vec3 lamp=mix(white,tint,.45)*(.10+.42*smoothstep(.34,-.36,q.y))*(.45+.8*h2);
			float item=h<.30?pod_box(q+vec2(0.,.08),vec2(.24,.26),.09):(h<.55?length((q+vec2(0.,.12))*vec2(1.,1.1))-.21:(h<.78?min(min(pod_box(q+vec2(.26,.16),vec2(.08,.19),.04),pod_box(q-vec2(.0,-.12),vec2(.07,.23),.04)),length(q-vec2(.27,-.20))-.14):1.));
			vec3 goods=mix(mix(vec3(.05,.055,.07),tint*.30,step(.55,h2)),vec3(.42,.40,.37),step(.8,h2));
			lamp=mix(lamp,goods,1.-smoothstep(0.,.02,item));
			c=mix(c,lamp,open);
			c+=mix(tint,white,.3)*exp(-abs(d)*42.)*.35*rows;
			// Over the niches, one long moving picture in the shop's colours.
			float high=size.y-1.25;
			float e=pod_box(vec2(x-(back?size.x:size.z)*.5,hit.y-high),vec2((back?size.x:size.z)*.44,.72),.3);
			float flow=vnoise2(vec2(x*.55+TIME*.16,hit.y*1.7+seed));
			float ribbon=exp(-abs(hit.y-high-.42*sin(x*.8+TIME*.25+seed))*7.);
			vec3 pic=tint*(.10+.34*flow*flow)+mix(tint,white,.5)*ribbon*.55;
			c=mix(c,pic,(1.-smoothstep(0.,.03,e))*step(6.,size.y));
			c+=tint*exp(-abs(e)*24.)*.22*step(6.,size.y);
		} else if(back){
			// A long picture wall: slow bands of colour, low light.
			float d=pod_box(vec2(x-size.x*.5,hit.y-size.y*.56),vec2(size.x*.34,size.y*.20),.25);
			float flow=vnoise2(vec2(x*.7+TIME*.12,hit.y*2.2+seed));
			c=mix(c,mix(tint*.30,white*.42,flow)*(.35+.65*flow),(1.-smoothstep(0.,.04,d))*step(.35,hash11(seed+8.)));
			c+=tint*exp(-abs(hit.y-.12)*18.)*.35;
		}
	}
	// Half way in: a counter with a lit edge or low seats, things afloat over it, people.
	float dz=size.z*.44;
	vec2 m=at+ray.xy*(dz*inv.z);
	if(dz*inv.z<t){
		float n=m.x/1.7;
		float id=floor(n);
		float x=(fract(n)-.5)*1.7;
		float h=hash12(vec2(id,seed+31.));
		float run=step(h,.62);
		float deskh=kind==1?.95:.52;
		float desk=step(m.y,deskh)*step(.06,m.y)*run*step(abs(x),.80);
		c=mix(c,vec3(.030,.034,.044)+white*.05*smoothstep(0.,deskh,m.y),desk);
		c+=mix(tint,white,.4)*exp(-abs(m.y-deskh)*60.)*run*step(abs(x),.80)*.9;
		if(kind==1){
			vec2 q=vec2(x,m.y-1.34-.04*sin(TIME*1.2+id*2.));
			float form=hash12(vec2(id,seed+7.));
			float body=form<.4?length(q)-.15:(form<.7?pod_box(q,vec2(.09,.20),.05):abs(length(q)-.17)-.025);
			float show=run*step(.25,form);
			c=mix(c,mix(tint,white,.55)*(.55+.5*q.y*3.),(1.-smoothstep(0.,.02,body))*show);
			c+=mix(tint,white,.3)*exp(-max(body,0.)*13.)*.16*show;
		}
		// People: shoulders and heads against the light, coats that differ.
		float px=x+(hash12(vec2(id,seed+3.))-.5)*.5;
		float who=step(.50,hash12(vec2(id,seed+17.)))*step(hash12(vec2(id,seed+17.)),.76);
		float low=kind==0?.38:0.;
		float y=m.y+low;
		float torso=pod_box(vec2(px,y-1.18),vec2(.19-.05*smoothstep(1.2,1.5,y),.33),.10);
		float legs=pod_box(vec2(px,y-.45),vec2(.13,.46),.05);
		float head=length(vec2(px,(y-1.66)*.86))-.105;
		float man=min(min(torso,legs),head);
		vec3 coat=mix(vec3(.035,.040,.055),mix(vec3(.16,.07,.05),vec3(.07,.11,.13),hash12(vec2(id,seed+5.))),step(.4,hash12(vec2(id,seed+6.))));
		c=mix(c,coat*(1.+.8*smoothstep(.12,.19,abs(px))),(1.-smoothstep(0.,.015,man))*who);
	}
	return c*exp(-hit.z*.03);
}
