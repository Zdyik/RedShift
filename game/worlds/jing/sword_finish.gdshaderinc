// The inlaid wire turns back on itself. Work in normalised blade widths
// so both branches close cleanly at the tip of the ornamental border.
float wire_segment(vec2 q,vec2 a,vec2 b) {
	vec2 e=b-a;
	return length(q-a-e*clamp(dot(q-a,e)/dot(e,e),0.,1.));
}

float cloud_wire(vec2 q) {
	float d=wire_segment(q,vec2(.21,.0),vec2(.21,.81));
	d=min(d,wire_segment(q,vec2(.21,.81),vec2(.345,.965)));
	d=min(d,wire_segment(q,vec2(.345,.965),vec2(.51,.965)));
	d=min(d,wire_segment(q,vec2(.51,.965),vec2(.567,1.034)));
	d=min(d,wire_segment(q,vec2(.567,1.034),vec2(.567,1.411)));
	d=min(d,wire_segment(q,vec2(.567,1.411),vec2(.479,1.492)));
	d=min(d,wire_segment(q,vec2(.479,1.492),vec2(.352,1.492)));
	d=min(d,wire_segment(q,vec2(.352,1.492),vec2(.352,1.272)));
	d=min(d,wire_segment(q,vec2(.352,1.272),vec2(.443,1.272)));
	d=min(d,wire_segment(q,vec2(.443,1.272),vec2(.443,1.363)));
	d=min(d,wire_segment(q,vec2(.21,.81),vec2(.21,1.613)));
	d=min(d,wire_segment(q,vec2(.21,1.613),vec2(.32,1.734)));
	d=min(d,wire_segment(q,vec2(.32,1.734),vec2(.459,1.734)));
	d=min(d,wire_segment(q,vec2(.459,1.734),vec2(.523,1.836)));
	d=min(d,wire_segment(q,vec2(.523,1.836),vec2(.523,2.33)));
	d=min(d,wire_segment(q,vec2(.523,2.33),vec2(.433,2.437)));
	return d;
}

// The chased line splits into opposing hooked points at the foot of each
// panel. The long middle portion of the blade is left almost entirely bare.
float jian_trace(vec2 q){
	float t=wire_segment(q,vec2(.254,.14),vec2(.434,.283));
	t=min(t,wire_segment(q,vec2(.434,.283),vec2(.421,.598)));
	t=min(t,wire_segment(q,vec2(.421,.598),vec2(.334,.518)));
	t=min(t,wire_segment(q,vec2(.334,.518),vec2(.327,.388)));
	t=min(t,wire_segment(q,vec2(.252,.606),vec2(.354,.754)));
	t=min(t,wire_segment(q,vec2(.354,.754),vec2(.272,1.172)));
	t=min(t,wire_segment(q,vec2(.454,.731),vec2(.515,.411)));
	t=min(t,wire_segment(q,vec2(.515,.411),vec2(.464,.133)));
	return t;
}

float folded_steel(vec2 uv,vec3 pos,inout vec3 albedo,inout float roughness,inout float metallic) {
	float width=abs(uv.x);
	vec2 chart=vec2(uv.x*6.,uv.y);
	float folds=vnoise3(pos*vec3(.92,.19,.92));
	float grind=texture(grain,chart*vec2(1.27,.063)).g;
	float pits=texture(grain,chart*.95).r;
	float scratch=texture(grain,chart*vec2(6.1,.27)).b;
	float edge=smoothstep(.804,.86,width);
	float contact=1.-smoothstep(1.94,3.56,abs(uv.y-54.));
	float cloud=vnoise3(pos*.37+folds*.71);
	float quench=1.-smoothstep(.008,.076,abs(width-(.713+.137*cloud+.049*grind)));
	float drag=clamp(1.-4.2*scratch,0.,1.);
	albedo*=(.64+.26*folds+.64*grind+.31*pits)*(1.-.52*contact);
	float wash=smoothstep(.41,.83,cloud+.19*grind+.16*folds);
	albedo+=vec3(.041,.053,.061)*quench+vec3(.015,.023,.03)*drag;
	albedo+=vec3(.021,.027,.043)*wash*(.54+grind)*(1.-edge);
	roughness=clamp(.355+.119*folds-.16*grind-.142*edge+.166*contact+.085*drag+.06*pits,.155,.59);
	metallic=mix(.77,.9,edge)-.11*contact;
	// Finer parallel wire chased along the fuller. Fade its area instead
	// of turning a subpixel line into a full-bright ribbon at a distance.
	float y=min(abs(uv.y-54.)-1.55,min(82.-uv.y,uv.y-4.));
	vec2 panel=vec2(width,y*.14);
	float aa=max(.002,.48*length(fwidth(panel)));
	float scroll=jian_trace(panel);
	float inset=abs(width-.251);
	float wear=smoothstep(.26,.73,folds+.54*grind+.39*pits);
	float d=min(scroll,inset+.003)+.005*(drag-.5);
	float line=(1.-smoothstep(.01-aa,.01+aa,d))*min(1.,.016/aa);
	line*=smoothstep(-.06,.13,y)*(.47+.53*wear);
	float groove=(1.-smoothstep(.019-aa,.019+aa,d))*min(1.,.031/aa);
	albedo*=1.-.41*groove;
	albedo=mix(albedo,vec3(.75,.483,.221)*(.53+.76*grind+.32*wear),line);
	roughness=mix(roughness,.28+.18*drag,line);
	metallic=mix(metallic,.72,line);
	return .013*grind+.009*pits+.004*scratch+.007*quench+.009*line-.017*groove;
}

// Twill follows the two actual helical ribbons. The weave is filtered
// separately from the creased selvedge when it falls below pixel size.
float sword_wrap(vec2 uv,inout vec3 albedo,inout float roughness) {
	float lint=texture(grain,uv*vec2(.29,.54)).g;
	float edge=smoothstep(.72,1.03,abs(uv.y));
	vec2 weave=vec2(uv.x*4.+uv.y*4.4,uv.x*7.-uv.y*5.);
	vec2 fade=1.-smoothstep(vec2(.12),vec2(.49),fwidth(weave));
	float twill=dot(sin(TAU*weave)*fade,vec2(.35,.15));
	albedo*=(.65+1.2*lint+.44*twill)*(1.-.49*edge);
	roughness=clamp(.62-.27*lint+.13*edge-.12*twill,.37,.84);
	return .021*lint+.012*twill;
}

float sect_cast(int part,vec2 uv,vec3 pos,inout vec3 albedo,inout float roughness,inout float metallic) {
	vec2 st=vec2(pos.x+.417*pos.z,pos.y-.37*pos.z)*.27;
	float pits=texture(grain,st*1.8).g;
	float scuff=texture(grain,st*4.49).b;
	float spot=vnoise3(pos*vec3(.94,.56,1.27));
	float high=0.,well=0.;
	if(part==17) {
		vec4 seal=texture(mould,uv);
		high=seal.a;
		well=clamp(.5-seal.b,0.,.5)*2.;
		albedo*=.53+1.39*high+.37*(seal.b-.5);
	} else if(part==19) {
		// The original casting still shows in the recesses of the black
		// bronze. Use the same worn mould as the plinth, along each wing.
		vec2 relief_uv=vec2(uv.x*.143,uv.y*.281+.54);
		vec2 face_uv=abs(fract(relief_uv*.5)*2.-1.);
		vec4 strike=textureGrad(mould,face_uv,dFdx(relief_uv),dFdy(relief_uv));
		high=.36*strike.a;
		well=.68*max(.0,.54-strike.b);
		albedo*=.66+.87*high+.25*scuff;
	}
	float rub=clamp(.24+albedo.r+.48*high-.38*well,.02,1.);
	float patina=smoothstep(.64,1.09,spot+pits*.83+well*.24-.24*rub);
	float height=0.;
	bronze_skin(st,rub,.81,albedo,roughness,metallic,height);
	albedo*=(.74+.38*spot+.84*scuff)*(1.-.72*well);
	albedo=mix(albedo,vec3(.036,.088,.071)*(.71+.93*scuff),patina*.7);
	roughness=clamp(roughness+.23*patina+.085-.24*pits+.11*well-.13*high,.21,.87);
	metallic*=1.-.57*patina;
	// Crust gives way to a polished lip. Limit the scan's sub-centimetre
	// grain on the altar so it does not shimmer on the walk past it.
	float relief_scale=part==17 ? .43 : 1.;
	return .011*pits+.003*scuff+height+relief_scale*(.029*high-.065*well);
}

float sanctuary_stone(int part,vec3 pos,vec3 axis,inout vec3 albedo,inout float roughness,inout float metallic) {
	vec3 weight=tri_w(axis,4.);
	vec3 matrix=stone_color(cliff,pos*.197,weight);
	float dust=stone_color(grain,pos*.96,weight).g;
	float pore=stone_color(grain,pos*3.77,weight).b;
	float runoff=vnoise3(pos*vec3(2.17,.31,1.92));
	float stain=vnoise3(pos*.44);
	float shade=.0;
	float inlay=.0;
	float chip=.0;
	if(part==15) {
		vec2 q=pos.xz-vec2(714.,227.);
		vec2 pitch=vec2(1.82,.97);
		vec2 cell=q/pitch;
		cell.x+=.5*mod(floor(cell.y),2.);
		vec2 edge=(.5-abs(fract(cell)-.5))*pitch;
		vec2 pixel=fwidth(q);
		float aa=max(.001,.39*length(pixel));
		float joint=min(edge.x,edge.y)+.028*(pore-.22)+.009*(runoff-.55);
		shade=(1.-smoothstep(.011-aa,.011+aa,joint))*min(1.,.022/aa);
		chip=(1.-smoothstep(.013,.059+aa,joint))*min(1.,.081/aa);
		albedo*=.58+.39*hash12(floor(cell))+.21*runoff-.19*stain;
		float lane=abs(q.x);
		float strip=1.-smoothstep(.41-aa,.41+aa,abs(lane-3.38));
		float processional=step(.5,axis.y)*step(10.,q.y);
		albedo*=1.-.49*strip*processional;
		float key=min(abs(abs(lane-3.38)-.319),abs(abs(lane-3.38)-.393));
		inlay=(1.-smoothstep(.021-aa,.021+aa,key))*min(1.,.049/aa)*processional*(1.-shade);
	} else {
		float foot=1.-smoothstep(.06,1.2,pos.y-84.);
		float throat=1.-smoothstep(.0,.31,min(abs(pos.y-87.21),abs(pos.y-84.93)));
		shade=clamp(.77*throat+.72*foot+.13*runoff,0.,1.);
	}
	float moss=smoothstep(.78,1.18,.51*runoff+.39*stain+.42*shade+.61*matrix.g+.38*dust);
	albedo*=.27+.44*stain+1.12*matrix+.49*vec3(dust)+.32*vec3(pore);
	albedo=mix(albedo,vec3(.061,.079,.032)*(.41+2.*matrix),moss*.91);
	albedo*=1.-.68*shade-.17*chip;
	albedo=mix(albedo,vec3(.39,.23,.083)*(.55+1.31*dust),inlay);
	metallic=.54*inlay;
	roughness=clamp(.69+.18*stain-.24*dust-.27*inlay+.19*shade,.37,.93);
	return .023*matrix.g+.008*dust+.002*pore-.018*chip-.009*shade+.005*inlay;
}
