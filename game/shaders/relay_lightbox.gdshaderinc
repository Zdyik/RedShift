// LED modules sit behind a recessed face. Work in one 2:1 poster's
// coordinates, so a curved marquee made of nine meshes stays continuous.
// x = light transmitted, y = painted rim, z = brushed inner reveal.
vec3 lightbox_finish(vec2 poster, float pitch, float facing) {
	vec2 canvas=poster*vec2(2.,1.);
	vec2 margin=min(canvas,vec2(2.,1.)-canvas);
	float edge=min(margin.x,margin.y);
	float aa=max(.0005,pitch/384.);
	float rim=1.-smoothstep(.010-aa,.010+aa,edge);
	float reveal=(1.-smoothstep(.002,.004+aa,abs(edge-.013)))*min(1.,.005/aa);
	vec2 join=abs(fract(canvas*4.+.5)-.5)*.25;
	float gasket=(1.-smoothstep(.0006,.0018+aa,min(join.x,join.y)))*min(1.,.0019/aa);
	// Let the pixel grid integrate into the diffuser before it aliases.
	float resolved=1.-smoothstep(.23,.76,pitch);
	vec2 emitter=cos(canvas*1608.495);
	float grid=1.-(.088*emitter.x+.129*emitter.y)*resolved;
	float diffusion=.71+.29*smoothstep(.008,.078,edge);
	float shade=.96+.075*poster.y-.08*(1.-facing);
	return vec3(grid*diffusion*shade*(1.-gasket*.45)*(1.-rim*.94),rim,reveal);
}
