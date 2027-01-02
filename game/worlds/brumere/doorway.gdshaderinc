// In the doorway's local coordinates +Y runs into the room. Each pair
// gives the free edge of a leaf. A ray to a patch of sky must miss BOTH
// edges, even in the first few degrees when a single leaf starts to lift.
instance uniform vec4 leaf_edges=vec4(0.);
vec2 threshold_light(vec2 p,float radius,float wear){
	vec2 v=p/radius;
	vec2 rim=v.x<0.?leaf_edges.xy:leaf_edges.zw;
	vec2 tip=vec2(rim.x-1.,rim.y);
	vec2 a=vec2(abs(v.x)-1.,v.y);
	float u=clamp(dot(a,tip)/max(.001,dot(tip,tip)),0.,1.);
	float under=length(a-tip*u);
	float shade=.64*exp(-11.*under)+.25*exp(-3.7*under);
	float cut=1.+(rim.x-1.)*clamp(v.y/max(.001,rim.y),0.,1.);
	float distance_past=max(0.,v.y-rim.y);
	float beam=cut*(1.+distance_past/(1.26+rim.y));
	float penumbra=.024+.115*distance_past+.025*wear;
	float area=smoothstep(.0,.34,leaf_edges.x+leaf_edges.z);
	float open=1.-smoothstep(-penumbra,penumbra,abs(v.x)-beam);
	float end=1.-smoothstep(.26,3.68,v.y);
	return vec2(area*open*end*(.69+.31*wear)*(1.-shade),shade);
}
