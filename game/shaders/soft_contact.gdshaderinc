// Loaded seating and quilt detail are in suite metres. Displace the
// companion fabric at the same position as the underlying cushion.
uniform float seat_force=0.;
uniform float foot_load=0.;
uniform vec4 feet_xz=vec4(0.);
float sofa_deflection(vec2 p){
	vec2 q=(p-vec2(.326*sign(seat_force),-.509))/vec2(.295,.194);
	float r=length(q);
	float dip=1.-smoothstep(.39,1.21,r);
	float rim=1.-smoothstep(.04,.41,abs(r-1.2));
	return abs(seat_force)*(-.074*dip+.011*rim)*(1.-smoothstep(.318,.45,p.y+.75));
}
float quilt_deflection(vec2 p){
	vec2 a=p-feet_xz.xy;
	vec2 b=p-feet_xz.zw;
	float d=min(length(a*vec2(1.19,.9)),length(b*vec2(1.19,.9)));
	float crease=1.-smoothstep(.0,.108,abs(d-.275));
	float dip=1.-smoothstep(.071,.291,d);
	float slack=sin(p.x*61.+2.*sin(19.*p.y))*sin(p.y*33.+p.x*14.);
	float bounds=(1.-smoothstep(.919,1.077,abs(p.x)))*smoothstep(-1.431,-1.284,p.y);
	return foot_load*bounds*(-.056*dip+(.009+.005*slack)*crease);
}
void soft_contact(inout vec3 pos,inout vec3 normal,float cloth,int room){
	bool sofa=room==2 && abs(seat_force)>.0001 && pos.z<-.28 && pos.z> -1.08 && pos.y>.425 && pos.y<.98;
	bool quilt=room==0 && foot_load>.0001 && pos.y>.604 && (abs(cloth-.8)<.004 || abs(cloth-.61)<.004);
	if(!sofa && !quilt)return;
	vec2 q=pos.xz;
	vec2 h=vec2(.011,0.);
	float dy;
	float dx;
	float dz;
	if(sofa){
		float weight=1.-smoothstep(.55,.81,pos.y);
		dy=sofa_deflection(q)*weight;
		dx=(sofa_deflection(q+h)-sofa_deflection(q-h))*weight;
		dz=(sofa_deflection(q+h.yx)-sofa_deflection(q-h.yx))*weight;
	}else{
		dy=quilt_deflection(q);
		dx=quilt_deflection(q+h)-quilt_deflection(q-h);
		dz=quilt_deflection(q+h.yx)-quilt_deflection(q-h.yx);
	}
	pos.y+=dy;
	normal=normalize(normal-normal.y*vec3(dx,0.,dz)/.022);
}
