// Distances are chart metres from an actual outer boundary. Call only on
// solid stock. Never interpret atlases, animation pivots or curved UVs as
// rectangular edges. Keep discontinuous branches free of derivatives.
// Returns a local height delta. The caller still does a single bump_dd.
const int CUT_WOOD=1;
const int CUT_STONE=2;
const int CUT_ALLOY=3;
const int CUT_RESIN=4;
float edge_finish(vec3 pos,vec2 margins,vec2 extent,float px,int stock_type,
		float exposure,inout vec3 base,inout float gloss_width){
	float span=min(extent.x,extent.y);
	float d=min(margins.x,margins.y);
	if(span<.004 || max(extent.x,extent.y)>160. || d<-.0002 || exposure<=.0)return .0;
	bool timber=stock_type==CUT_WOOD;
	bool stone=stock_type==CUT_STONE;
	bool alloy=stock_type==CUT_ALLOY;
	float edge_span=min(span*.32,stone?.035:(timber?.022:(alloy?.012:.006)));
	if(d>edge_span*1.7 || px>edge_span*1.36)return .0;
	// Carry the same impact around the two faces, independently of UV
	// orientation. Preserve the paint on most of a machined edge.
	float resolved=1.-smoothstep(.26,1.36,px/edge_span);
	// A fixed oblique projection crosses all three stock axes. No
	// chart switch, additional sampler, or camera-space swimming.
	vec2 plane=pos.xy+pos.z*vec2(.738,-.656);
	float hit=vnoise2(plane*(stone?7.3:(timber?12.7:21.8)));
	float tooth=vnoise2(plane*(stone?54.:117.));
	tooth=mix(tooth,.5,smoothstep(.001,.009,px));
	float end=1.-smoothstep(.0,3.8*edge_span,max(margins.x,margins.y));
	float fracture=smoothstep(.48,.81,.76*hit+.24*tooth+.10*end);
	float width=edge_span*(.17+.29*tooth+1.17*fracture);
	float broken=(1.-smoothstep(.0,width,d))*fracture*resolved*exposure;
	float polished=(1.-smoothstep(.0,.51*edge_span,d))*(1.-fracture)*resolved*exposure;
	if(timber){
		// Old oil darkens the rim, open straw-coloured fibres scatter.
		base=mix(base,base*vec3(1.23,1.13,.98)+vec3(.132,.072,.025)*(.39+tooth),broken*.78);
		gloss_width+=broken*.164-polished*.081;
	}else if(stone){
		base*=1.+broken*(.85*tooth-.51)-polished*.052;
		gloss_width+=broken*.118;
	}else{
		// Pigment and polish only. Conductivity is set by the coating,
		// not by this mask (an enamel chip is not necessarily metal).
		base=mix(base,base*1.18+vec3(.069,.062,.053),broken*(alloy?.68:.29));
		gloss_width+=broken*.087-polished*(alloy?.103:.052);
	}
	return -edge_span*(stone?.17:(timber?.126:.068))*broken;
}
