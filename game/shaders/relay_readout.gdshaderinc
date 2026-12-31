// panel_faces stores 16 instruments. Derivatives refer to the unwrapped
// screen coordinates, including when several displays share a glass cover.
uniform sampler2D panel_faces : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
vec3 relay_readout(vec2 cell, vec2 q, vec2 dx, vec2 dy, float ndv, float phase){
	vec2 size=abs(dx)+abs(dy);
	vec2 guard=clamp(size*1.44,vec2(.007),vec2(.172));
	vec2 atlas=(cell+clamp(q,guard,1.-guard))*.25;
	float limit=.25/max(1.,max(length(dx),length(dy))*12.);
	vec3 face=textureGrad(panel_faces,atlas,dx*limit,dy*limit).rgb;
	vec2 edge=min(q,1.-q);
	float e=min(edge.x,edge.y);
	float rim=1.-smoothstep(.002,.058,e);
	float rows=cos(q.y*741.)*(1.-smoothstep(.001,.0041,size.y));
	float band=abs(q.x-.077-.452*fract(TIME*.29+phase));
	float beam=(1.-smoothstep(.0,.012+size.x,band))*step(.284,q.y)*step(q.y,.784);
	float trans=(1.-.52*rim)*(1.-.33*pow(1.-ndv,3.));
	return ((1.+.091*rows)*face+vec3(.042,.112,.101)*beam)*trans;
}
