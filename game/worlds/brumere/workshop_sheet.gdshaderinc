// A photograph covers one square of the caller's metric chart. Pick three
// overlapping cuts inside the original photograph so its outer edges never
// meet. Offsets are in part space, stable across rebasing and sector LOD.
vec2 paper_cut(vec2 cell) {
	vec3 v = fract(cell.xyx*vec3(.1091,.1073,.0973));
	v += dot(v,v.yzx+31.19);
	return .302+.396*fract((v.xx+v.yz)*v.zy);
}
vec3 workshop_sheet(sampler2D plate,vec2 chart,vec2 key) {
	vec2 dx=dFdx(chart),dy=dFdy(chart);
	vec2 xy=chart/.30;
	vec2 corner=floor(xy);
	vec2 q=fract(xy);
	vec2 b=corner+vec2(1.,0.);
	vec2 c=corner+vec2(0.,1.);
	if(q.x+q.y>1.){
		corner+=1.;
		q=q.yx;
		q=1.-q;
	}
	vec3 w=vec3(1.-q.x-q.y,q.x,q.y);
	w=w*w*(3.-2.*w);
	w/=max(.001,w.x+w.y+w.z);
	vec3 scan=textureGrad(plate,paper_cut(corner+key)+(xy-corner)*.30,dx,dy).rgb*w.x;
	scan+=textureGrad(plate,paper_cut(b+key)+(xy-b)*.30,dx,dy).rgb*w.y;
	scan+=textureGrad(plate,paper_cut(c+key)+(xy-c)*.30,dx,dy).rgb*w.z;
	// Retain the five towns' original mineral and pigment palettes. Use
	// the measured page average to separate exposure from local staining.
	vec3 average=textureLod(plate,vec2(.5),10.).rgb;
	return clamp((scan+.009)/(average+.009),vec3(.24),vec3(2.67));
}
