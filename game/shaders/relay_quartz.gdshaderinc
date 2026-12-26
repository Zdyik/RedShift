// Honed quartzite with calcite inclusions. p, joint and vein widths are
// in metres. Both fine veins and brushed inlays fade below a pixel.
struct Mineral {
	vec3 base;
	float relief;
	float polish;
	float metal;
};
Mineral stone_face(vec2 p,vec2 slab,vec3 body,float strength){
	vec2 tile=floor(p/slab);
	vec2 f=fract(p/slab);
	vec2 edge=min(f,1.-f)*slab;
	float pitch=max(length(fwidth(p)),.0001);
	float near_=1.-smoothstep(.033,.23,pitch);
	float seed=hash12(tile);
	float split=min(edge.x,edge.y);
	float joint=(1.-smoothstep(.0015,.0035+pitch,split))*.007/(.007+pitch);
	// Rotate individual cuts on the same bed. Avoid repeated chevrons
	// along the floor and keep veins at physical scale on wall panels.
	vec2 stone=f*slab+hash22(tile+17.)*58.;
	float a=.34+.72*hash12(tile+5.1);
	vec2 dir=vec2(cos(a),sin(a));
	vec2 q=vec2(dot(stone,dir),dot(stone,vec2(-dir.y,dir.x)));
	float cloud=fbm2(q*vec2(.48,1.51),3);
	float bend=fbm2(q*vec2(1.54,2.29)+cloud,4);
	float fine=vnoise2(q*31.4);
	float body_var=.87+.21*cloud+.046*seed+.111*(bend-.5);
	float fold=q.y*.41+cloud*.67+(bend-.5)*.47+.021*fine;
	float v=abs(fract(fold+.076)-.5);
	float pressure=smoothstep(.24,.67,fbm2(q*.95+7.,2));
	// Cap line energy where a sloping cut crosses a grazing pixel. The
	// hairline dissolves before the host band, without hot white contours.
	float aa=max(pitch*.37,min(.088,fwidth(fold)*.57));
	float vein=(1.-smoothstep(.003,.017+aa,v))*near_*pressure*.024/(.024+aa);
	float seam=(1.-smoothstep(.001,.004+aa,abs(v-.043+.043*fine)))*near_*pressure*.009/(.009+aa);
	float wide=(1.-smoothstep(.016,.169,v))*pressure;
	float pepper=(vnoise2(p*143.)-.5)*(1.-smoothstep(.002,.012,pitch));
	float grey=dot(body,vec3(.2126,.7152,.0722));
	vec3 inclusion=(grey>.18)?vec3(.062,.078,.082):vec3(.21,.232,.238);
	vec3 rock=mix(body*body_var,inclusion,clamp(strength*(wide*.195+vein*.39+seam*.41)*(.48+.8*bend),0.,.59));
	rock+=body*pepper*.097;
	rock=mix(rock,vec3(.018,.026,.032),joint*.84);
	Mineral m;
	m.base=rock;
	// Honing leaves a satin surface. Calcite and worn high spots catch a
	// tighter highlight, and recessed joints keep their rough surface.
	float crystal=clamp(.52*wide+vein+.6*seam,0.,1.);
	m.relief=.00031*pepper-.0028*joint-.00029*vein+.00067*cloud;
	m.polish=clamp(.49+.12*(seed-.5)+.29*(bend-.5)+.106*pepper-.13*crystal+.34*joint,.29,.91);
	m.metal=0.;
	return m;
}
