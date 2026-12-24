// The air in the trade canyon: neon caught in the damp. Rose at street level, violet, then teal under the vault.
// h is metres above the street. thick is the share of the view it fills.
vec3 air_tint(float h, float along){
	float s=.5+.5*sin(along*.011+1.3);
	vec3 low=mix(vec3(.27,.022,.165),vec3(.165,.030,.26),s);
	vec3 mid=vec3(.055,.032,.185);
	vec3 top=mix(vec3(.006,.085,.150),vec3(.018,.052,.165),s);
	vec3 c=h<70.?mix(low,mid,smoothstep(-5.,70.,h)):mix(mid,top,smoothstep(70.,190.,h));
	return mix(vec3(dot(c,vec3(.3,.5,.2))),c,.70);
}
float air_thick(float dist){ return .66*(1.-exp(-max(dist-40.,0.)/760.)); }
