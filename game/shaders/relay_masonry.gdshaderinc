// Running bond with separately weathered stretchers, mineral mortar,
// sawn ashlar and fluted cast-stone piers. All dimensions are metres.
vec4 masonry(vec2 p,vec3 pigment,bool brick,bool flute){
	vec2 pitch=brick?vec2(.254,.095):vec2(1.36,.63333);
	float px=max(.0001,length(fwidth(p)));
	float close=1.-smoothstep(.019,.21,px);
	vec2 q=(p+vec2(.113,0.))/pitch;
	float course=floor(q.y);
	q.x+=brick?.5*mod(course,2.):0.;
	vec2 cell=floor(q);
	vec2 d=min(fract(q),1.-fract(q))*pitch;
	float cell_tone=hash12(cell+22.);
	float cracks=vnoise2(p*88.)-.5;
	float micro=(vnoise2(p*212.)-.5)*close;
	float edge=min(d.x,d.y)+.004*cracks;
	float mortar=(1.-smoothstep(.002,.006+px*.57,edge))*.012/(.012+px);
	float bevel=(1.-smoothstep(.003,.011+px*.51,edge))*.018/(.018+px);
	float streak=vnoise2(p*vec2(8.1,.61));
	float shade=fbm2(p*vec2(1.1,2.92),3);
	float tone=(cell_tone-.5)*mix(.19,1.,close);
	vec3 body=pigment*(.56+.34*streak+shade*.41+tone*(brick?.698:.278)+micro*.38+cracks*.24*close);
	if(brick)body*=vec3(1.+tone*.19,1.-tone*.21,1.-tone*.23);
	body*=1.-.31*bevel;
	vec3 grout=brick?vec3(.156,.133,.111):pigment*.24;
	body=mix(body,grout,mortar*.79);
	float h=.0009*micro+.00062*cracks*close-.0055*bevel;
	if(flute){
		float groove=smoothstep(.18,.48,abs(fract(p.x/.097)-.5))*close;
		body*=1.-groove*.48;
		h-=groove*.008;
	}
	return vec4(body,h);
}
