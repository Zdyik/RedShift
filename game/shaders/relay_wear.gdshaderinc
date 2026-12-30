// Lengths are in metres. The case and fittings are batched in their own
// frames. No noise source depends on the camera, TIME or world coordinates.
uniform sampler2D worn_oak : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D worn_oak_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D worn_oak_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D hide_colour : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D hide_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D hide_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D hairlines : repeat_enable, filter_linear_mipmap_anisotropic;
uniform bool patina_maps=false;

// The macro footprint limits contrast before an isolated scratch becomes
// smaller than one pixel. The opacity texture is data in linear space.
float hairline_mask(vec2 q,float px){
	float score=texture(hairlines,q).r;
	return smoothstep(.035,.43,score)*(1.-smoothstep(.0016,.009,px));
}

// Local chart on a frame-and-panel door. The stock's X coordinate runs
// across the grain even on the horizontal rails. Only the meeting stile
// carries a handprint. The sill receives the kicks, not the centre panel.
void aged_stock(vec2 uv,vec2 half_size,vec3 point,vec2 stock,vec3 n,
		inout vec3 c,inout float rough,inout float ao,inout float bump,
		inout vec2 chart,inout vec2 slopes,inout float pores){
	float seed=stock.x;
	float px=max(.00006,length(fwidth(uv)));
	vec2 lip=max(vec2(0.),half_size-abs(uv));
	float edge=min(lip.x,lip.y);
	bool field=stock.y<.6;
	bool handle=stock.y>.76;
	vec2 cut=vec2(seed,fract(seed*2.6));
	chart=uv*vec2(.866,-1.16)+cut;
	vec3 wood=texture(worn_oak,chart).rgb;
	slopes=texture(worn_oak_n,chart).rg;
	float tooth=texture(worn_oak_r,chart).r;
	pores=(tooth-.776)*.64;
	float patch=vnoise2(uv*vec2(38.,11.)+cut*36.);
	float grain=clamp(wood.r*7.4+wood.g*6.,.2,2.);
	float score=hairline_mask(uv*vec2(1.31,1.02)+cut,px);
	float fleck=vnoise2(uv*vec2(243.,105.)+cut*7.);
	float ragged=.34*patch+.41*fleck+.25*min(grain,1.);
	// Offset from the foot of the leather handle, not a door-wide gradient.
	vec2 touch=uv-vec2((stock.y>.89?1.:-1.)*.0345,.188);
	float palm=handle ? (1.-smoothstep(.36,1.1,length(touch*vec2(13.5,7.2)))) : 0.;
	float mounting=handle ? 1.-smoothstep(.022,.032,length(vec2(touch.x,abs(touch.y)-.0595))) : 0.;
	float scuff=(1.-smoothstep(.12,.292,point.y))*(.4+.6*patch);
	float foot=scuff*(1.-smoothstep(.005,.038,edge));
	float exposed=1.-smoothstep(.0004,.002+.008*patch+.005*foot+px,edge);
	float raised=exposed*smoothstep(.38,.69,ragged);
	float loss=clamp(raised*(.46+.43*seed)+score*(.12+.58*palm+.6*foot)+
		palm*smoothstep(.57,.84,ragged)*.71,0.,1.);
	// A darker retained varnish in the pores, and warm pale fibres where
	// the finish has lifted. Preserve the deck's own timber stain.
	c*=vec3(.53,.47,.39)*(.855+.26*seed)*(.51+.49*grain);
	c*=mix(vec3(1.),vec3(.71,.78,.88),.67*scuff);
	c=mix(c,vec3(.47,.267,.105)*(.62+.44*grain),loss*.68);
	c*=1.-.28*mounting-.12*palm;
	float rebate=field ? 1.-smoothstep(.022,.045,edge) : 0.;
	ao=1.-.42*rebate-.31*mounting;
	c*=1.-.33*rebate;
	rough=.46+.15*scuff+.045*seed-.17*palm+.20*loss+.09*mounting;
	bump=.00022*(grain-1.)-.00047*loss-.00017*score+.00013*(fleck-.5);
	if(abs(n.z)<.5)c*=.78;
}

// Warm bare metal beside an oxidised seam. Broad polished areas and fine
// cuts affect specular width and the exposed substrate independently.
void handled_metal(vec2 chart,vec3 point,float edge,float exposure,float bare,
		inout vec3 c,inout float rough,inout float metal,inout float bump){
	float px=length(fwidth(chart));
	float fine=1.-smoothstep(.002,.012,px);
	float score=hairline_mask(chart*vec2(2.16,1.53),px);
	float cloudy=vnoise2(chart*47.);
	float break_up=vnoise2(chart*238.)*.41+cloudy*.59;
	float raised=(1.-smoothstep(.0005,.0049,edge))*fine;
	float reveal=clamp((raised+exposure*.72)*smoothstep(.36,.73,break_up)+.79*score,0.,1.);
	float tarnish=smoothstep(.5,.77,break_up)*(1.-exposure*.87)*(1.-raised);
	float brass=smoothstep(.01,.098,c.r-c.b);
	vec3 substrate=mix(vec3(.414,.404,.38),vec3(.726,.43,.176),brass);
	float spots=brass*tarnish*smoothstep(.54,.78,vnoise2(point.xy*116.));
	c=mix(c,c*vec3(.43,.53,.56),tarnish*.62);
	c=mix(c,vec3(.058,.117,.095),spots*.46);
	c=mix(c,substrate,reveal*(.34+.35*bare));
	metal=mix(metal,.84,reveal)*(.99-.26*tarnish);
	rough=clamp(rough+.17*tarnish-.086*exposure-.051*raised+.145*score,.21,.81);
	bump-=.00014*score+.00011*spots;
}

float cup_foot(vec2 q,float radius,float phase,float px){
	// Broken capillary line, mostly visible in the clearcoat.
	float wobble=(vnoise2(q*93.+phase)-.5)*.0022;
	float d=abs(length(q)-radius+wobble);
	float edge=1.-smoothstep(.00065,.0024+px,d);
	return edge*smoothstep(.19,.61,vnoise2(q*49.+phase))*.004/(.004+px);
}
