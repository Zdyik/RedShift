// Quantised impact centre (0.25 m) and work band. The shell and the
// glazing use the same displacement field. Floor contacts stay fixed.
vec4 damage_patch(float code){
	float slot=abs(code)-1.;
	vec2 centre=(vec2(mod(slot,9.),mod(floor(slot/9.),23.))-vec2(4.,11.))*.25;
	return vec4(centre,(1.+floor(slot/207.))/7.,sign(code));
}

float fold_panel(inout vec3 p,vec4 impact){
	vec2 n=impact.w<0.?vec2(sign(impact.x),0.):vec2(0.,sign(impact.y));
	vec2 offset=p.xz-impact.xy;
	float along=dot(n,offset);
	float across=dot(vec2(-n.y,n.x),offset);
	float arc=across*across*.76+along*along*1.78;
	float fold=exp2(-arc/(.49+.64*impact.z))*smoothstep(.07,.29,p.y)
		*(1.-smoothstep(.76,1.63,p.y));
	float ridge=cos(along*13.+p.y*8.+across*2.6);
	float dent=impact.z*fold;
	p.xz-=n*dent*(.224+.031*ridge);
	p.y+=dent*(.066*ridge+.049*sin(7.*across));
	return dent;
}
