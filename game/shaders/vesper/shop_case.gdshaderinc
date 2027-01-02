// The same tenant and crop are visible on the hood, in the opposite
// shop glass and on the road. Reserve the full wordmark for a few chains.
bool shop_case(float page){
	return page>=0. && page<32. && page!=4.
		&& page!=16. && page!=18. && page!=26.;
}

// Put a single, text-free product study in a recessed opening. The
// surrounding brushed metal is a receiver, not a luminous transparency.
vec2 case_aperture(float page){
	float mount=mod(page,3.);
	return mount<1.?vec2(.5,.256):(mount<2.?vec2(.329,.219):vec2(.671,.219));
}

// Signed extent of the text-free photograph on each original print.
// Positive from the left edge, negative from the right. Both kitchen
// prints show the dish itself on the canopy and on the till.
const float SHOP_PLATES[32]=float[32](
	-.508,.424,-.487,.47,  .0,-.485,.548,-.493,
	-.531,.472,-.558,.443,-.478,.462,-.469,.482,
	.0,.618,.0,.648,       -.517,.54,-.619,.521,
	-.543,.38,.0,.577,     .48,-.504,-.49,.525
);
vec3 case_image(sampler2D photos,float page,vec2 uv,float mip){
	vec2 cut=case_aperture(page);
	vec2 p=vec2((uv.x-cut.x)/cut.y,(uv.y-.5)/.439);
	float lod=clamp(mip,.0,5.);
	vec2 guard=(1.+exp2(lod)*1.12)/vec2(1024.,256.);
	vec2 cell=vec2(mod(page,4.),floor(page*.25));
	float span=SHOP_PLATES[int(clamp(page,.0,31.))];
	vec2 centre=vec2(step(span,.0)+span*.5,.5);
	vec2 crop=vec2(cut.y,.439)*min(1.,.481*abs(span)/cut.y);
	vec2 bounds=max(vec2(.0),vec2(.5*abs(span),.5)-guard);
	vec2 q=centre+clamp(p*crop,-bounds,bounds);
	vec3 stock=textureLod(photos,(cell+q)/vec2(4.,8.),lod).rgb;
	float edge=max(abs(p.x),abs(p.y));
	float lamp=1.-smoothstep(.914,1.,edge);
	float frame=smoothstep(.972,1.07,edge);
	vec3 phosphor=stock*vec3(1.08,1.,.912)*(.71+.33*lamp);
	vec3 backing=vec3(.003,.005,.006)+stock*(.036*exp2(-abs(edge-1.)*5.));
	return mix(phosphor,backing,frame);
}
