shader_type spatial;
render_mode unshaded;
uniform float speed=0.;
uniform float hull=1.;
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
	vec3 ink=vec3(.002,.007,.012)+vec3(.006,.015,.024)*(.5+.5*q.y);
	float level=clamp(speed/220.,0.,1.);
	vec3 gold=vec3(1.,.37,.056);
	vec3 status=hull>.32?accent:vec3(1.,.073,.019);
	if(panel==1){
		int k=clamp(int(speed+.5),0,999);
		vec2 pos=q*vec2(3.16,.92)-vec2(0.,.061);
		float v=numeral(pos-vec2(.522,0.),k%10);
		if(k>=10)v+=numeral(pos,(k/10)%10);
		if(k>=100)v+=numeral(pos+vec2(.522,0.),k/100);
		ink+=vec3(.72,.91,1.)*v;
		vec2 r=vec2((abs(q.x)-.641)*2.83,q.y*.95+.063);
		float radius=length(r);
		float a=atan(r.x,r.y);
		float t=clamp((a+2.35)/4.7,0.,1.);
		float progress=q.x>0.?hull:level;
		vec3 c=q.x<0.?(t>.82?gold:accent):status;
		if(abs(a)<2.35){
			ink+=c*(.13+.87*step(t,progress))*line(vec2(radius-.692,0.),vec2(.024,.2));
			ink+=c*line(vec2(radius-.568,fract(t*31.)-.5),vec2(.041,.06))*.73;
			ink+=gold*line(vec2(radius-.579,t-progress),vec2(.117,.001));
		}
		ink+=c*.8*line(vec2(r.x,r.y),vec2(.123,.026));
		ink+=accent*.68*line(vec2(q.x,q.y+.646),vec2(.19,.009));
	}else{
		// Scrolling road schematic and live vehicle systems meter.
		vec2 grid=q*vec2(6.,4.)+vec2(0.,TIME*level*3.);
		float fine=step(.946,max(fract(grid.x),fract(grid.y)));
		ink+=fine*vec3(.022,.055,.069);
		float x=q.x+.304-.116*sin(q.y*2.+.59);
		ink+=accent*.86*line(vec2(abs(x)-.19,q.y),vec2(.002,.78));
		ink+=gold*line(vec2(x,q.y+.26),vec2(.034,.135));
		for(int i=0;i<5;i++){
			float w=i==0?hull:(i==1?level:.5+.34*sin(float(i)*8.));
			float h=.577-float(i)*.266;
			ink+=accent*.15*line(q-vec2(.56,h),vec2(.334,.033));
			ink+=status*.69*line(q-vec2(.226+.334*w,h),vec2(w*.334,.033));
		}
	}
	ALBEDO=ink;
}
