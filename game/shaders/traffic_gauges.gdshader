shader_type spatial;
render_mode unshaded;
uniform float speed=0.;
uniform float hull=1.;
uniform int drive_mode=0;
uniform vec2 trajectory=vec2(0.);
uniform vec3 accent : source_color = vec3(.39,.86,.93);
varying flat int panel;
void vertex(){panel=int(CUSTOM0.w*32.+.5);}
float line(vec2 q,vec2 h){
	vec2 d=abs(q)-h;
	float aa=max(.004,length(fwidth(q))*.42);
	return 1.-smoothstep(-aa,aa,length(max(d,vec2(0.)))+min(max(d.x,d.y),0.)-.014);
}
float numeral(vec2 p,int val) {
	const int bits[10]=int[10](63,6,91,79,102,109,125,7,127,111);
	int b=bits[val];
	float x=0.;
	for(int i=0;i<7;i++){
		if((b & (1<<i))==0)continue;
		bool bar=i==0||i==3||i==6;
		float u=bar?0.:(i<3?.184:-.184);
		float v=i==0?.38:(i==3?-.38:(i==6?0.:(i==1||i==5?.19:-.19)));
		x=max(x,line(p-vec2(u,v),bar?vec2(.137,.017):vec2(.02,.132)));
	}
	return x;
}
void fragment(){
	vec2 q=UV/UV2;
	vec3 ink=vec3(.001,.003,.006)+vec3(.008,.019,.031)*(.5+.5*q.y);
	// Shallow reflections in the cover glass follow the eye.
	vec3 ray=reflect(-VIEW,NORMAL);
	ink+=vec3(.025,.038,.049)*pow(max(0.,1.-abs(ray.y+.19*q.y+.08*q.x-.43)),14.);
	float level=clamp(speed/220.,0.,1.);
	vec3 gold=vec3(1.,.37,.056);
	vec3 status=hull>.32?accent:vec3(1.,.073,.019);
	if(panel==1){
		int k=clamp(int(speed+.5),0,999);
		vec2 pos=q*vec2(3.16,.989)-vec2(0.,.112);
		pos.x+=k<10?.522:(k<100?.261:0.);
		float v=numeral(pos-vec2(.522,0.),k%10);
		if(k>=10)v+=numeral(pos,(k/10)%10);
		if(k>=100)v+=numeral(pos+vec2(.522,0.),k/100);
		ink+=vec3(.72,.91,1.)*v;
		vec2 r=vec2((q.x-sign(q.x)*.641)*2.936,q.y*.95+.063);
		float radius=length(r);
		float a=atan(r.x,r.y+.00001);
		float t=clamp((a+2.35)/4.7,0.,1.);
		float progress=q.x>0.?hull:level;
		vec3 c=q.x<0.?(t>.82?gold:accent):status;
		float arc=1.-smoothstep(2.33,2.37,abs(a));
		float tick=abs(fract(t*30.+.5)-.5);
		float major=abs(fract(t*6.+.5)-.5);
		ink+=c*arc*(.106+.89*step(t,progress))*line(vec2(radius-.695,0.),vec2(.029,.2));
		ink+=vec3(.77,.92,1.)*arc*line(vec2(radius-.567,tick),vec2(.031,.065))*.51;
		ink+=vec3(.8,.9,1.)*arc*line(vec2(radius-.537,major),vec2(.064,.008))*.72;
		float needle=4.7*progress-2.35;
		vec2 n=vec2(sin(needle),cos(needle));
		vec2 hand=vec2(dot(r,n)-.362,dot(r,vec2(n.y,-n.x)));
		ink+=gold*line(hand,vec2(.274,.007))*1.56;
		ink+=c*.72*line(vec2(radius-.085,0.),vec2(.016,.15));
		ink+=accent*.68*line(vec2(q.x,q.y+.706),vec2(.188,.009));
		ink+=accent*.19*line(q-vec2(-.305,.085),vec2(.044,.145));
	}else if(panel==3){
		// The selector cap shares the instrumental material and the
		// same P/R/D state as the driver's gear readout.
		ink=vec3(.002,.004,.006);
		float glyph=line(q-vec2(-.31,0.),vec2(.045,.514));
		if(drive_mode==2){
			float arc=length(vec2(q.x,q.y*.69));
			glyph=max(glyph,line(vec2(arc-.342,0.),vec2(.033,.07))*step(.0,q.x));
			glyph=max(glyph,line(vec2(q.x+.148,abs(q.y)-.503),vec2(.167,.045)));
		}else{
			glyph=max(glyph,line(vec2(q.x+.028,abs(q.y-.262)-.252),vec2(.262,.045)));
			glyph=max(glyph,line(q-vec2(.261,.262),vec2(.045,.224)));
			if(drive_mode==1){
				glyph=max(glyph,line(vec2(q.x+q.y*.76+.045,q.y+.257),vec2(.069,.216)));
			}
		}
		ink+=accent*glyph*1.18;
	}else{
		// A steering cue, not a world map. Dashed lines advance with
		// distance travelled so they stay still when the car stops.
		float turn=trajectory.x;
		float y=clamp((q.y+.716)*.694,0.,1.);
		float x=q.x+.475+turn*y*y*.299;
		float depth=.35+.65*(1.-y);
		float mask=line(q-vec2(-.475,-.061),vec2(.45,.675));
		ink+=vec3(.038,.115,.16)*mask*(1.-smoothstep(.23,.25,abs(x/depth)));
		ink+=accent*.92*mask*line(vec2(abs(x)-depth*.233,q.y),vec2(.002,.79));
		ink+=accent*.32*mask*line(vec2(abs(x)-depth*.31,q.y),vec2(.002,.79));
		float dash=fract(y*3.34/depth+trajectory.y);
		ink+=vec3(.72,.87,1.)*.78*mask*line(vec2(x,dash-.5),vec2(.001,.195));
		ink+=gold*1.37*line(vec2(abs(q.x+.475)+.4*(q.y+.463),q.y+.463),vec2(.029,.119));
		ink+=vec3(.087,.169,.206)*line(vec2(q.x-.063,q.y+.064),vec2(.001,.712));
		ink+=accent*.38*line(vec2(q.x,q.y-.661),vec2(.919,.001));
		for(int i=0;i<3;i++){
			float w=i==0?hull:(i==1?level:abs(turn)/.86);
			float h=.284-float(i)*.48;
			float seg=.69+.31*step(.16,fract((q.x-.213)*15.));
			ink+=accent*.163*line(q-vec2(.558,h),vec2(.345,.032));
			if(w>.001){
				float u=i==2?.1725:.345;
				float mid=i==2?.558-.1725*w*sign(turn):.213+u*w;
				ink+=(i==0?status:accent)*seg*line(q-vec2(mid,h),vec2(w*u,.032));
			}
			if(i==2)ink+=gold*line(q-vec2(.558,h),vec2(.002,.06));
		}
	}
	ALBEDO=ink;
}
