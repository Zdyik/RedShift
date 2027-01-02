// Upland material in immutable atlas coordinates. The world-space warp
// follows the regional strike of atlas.gd. Its vertical component keeps
// the floor texture and the line of crowns from streaking down cliffs.
uniform sampler2D relief_heights : repeat_enable,filter_linear;
uniform vec2 relief_grid=vec2(12288.,16.);

// Trace from the terrain receiver toward the actual directional light,
// following the loaded landscape. All coordinates are absolute atlas metres.
// R is direct-sun cover, G is shelter from the surrounding valley walls.
vec2 jing_horizon(vec3 pos,vec3 sun_dir,float range_m){
	vec2 uv=(pos.xz+.5*relief_grid.y)/relief_grid.x;
	float delta=max(.0,textureLod(relief_heights,uv,0.).r-pos.y);
	float obstruction=.0;
	float hill=.0;
	float reach=26.;
	vec2 step_uv=sun_dir.xz/relief_grid.x;
	// A growing footprint below the horizon also hides the last coarse
	// shadow samples before the edge of the active terrain ring.
	float max_reach=clamp(4320.-range_m,0.,1110.);
	for(int k=0;k<18;k++){
		float depth=textureLod(relief_heights,uv+step_uv*reach,0.).r;
		float ray=pos.y+reach*sun_dir.y;
		float bias=2.5+delta*(1.-smoothstep(28.,82.,reach));
		float rim=smoothstep(-2.,9.+reach*.057,depth-ray-bias);
		obstruction=max(obstruction,rim*smoothstep(.0,85.,max_reach-reach));
		reach=reach*1.153+11.;
		if(obstruction>.997 || reach>=max_reach)break;
	}
	// The opposing horizons darken passes but leave exposed ledges bright.
	for(int k=0;k<4;k++){
		vec2 axis=k==0?vec2(43.,29.):k==1?vec2(-29.,43.):k==2?vec2(-43.,-29.):vec2(29.,-43.);
		float wall_near=textureLod(relief_heights,uv+axis/relief_grid.x,0.).r;
		float wall_far=textureLod(relief_heights,uv+axis*2.93/relief_grid.x,0.).r;
		float rise=max((wall_near-pos.y)*.0193,(wall_far-pos.y)*.0066);
		hill+=smoothstep(.01,1.17,rise);
	}
	return vec2(obstruction,hill*.25)*(1.-smoothstep(3730.,4160.,range_m));
}

vec3 jing_strike(vec3 q){
	return vec3(dot(q.xz,vec2(.86,.51)),q.y,dot(q.xz,vec2(-.51,.86)));
}
// Exposure between two natural joint sets. Distances are continuous at
// cell boundaries. A warped face keeps long cross-fractures irregular.
vec3 jing_crack(vec2 uv,float span){
	vec3 cell=voronoi2(uv);
	float gap=cell.y-cell.x;
	float north=1.-smoothstep(.009,.078+span,gap);
	float cut=1.-smoothstep(.034,.254+span,gap);
	float scale=1.-smoothstep(.057,.283,span);
	float shoulder=smoothstep(.0,.29,gap);
	return vec3((.61*north+.39*cut)*scale,shoulder*(cell.z-.5)*scale,
			((.81-.47*cell.x)*shoulder+.66*gap)*scale);
}

float jing_outcrop(vec3 pos,vec3 n,vec3 dx,vec3 dy,vec3 habitat,float pixel,
		out vec3 colour,out vec3 bump,out float shelter_ao,out float profile){
	vec3 q=jing_strike(pos);
	vec3 normal=jing_strike(n);
	vec3 gx=jing_strike(dx);
	vec3 gy=jing_strike(dy);
	float slope=clamp(n.y,.0,1.);
	float face=smoothstep(.09,.88,abs(normal.x)/max(.001,abs(normal.x)+abs(normal.z)));

	// A disordered stand of trees replaces the foreground tuft pattern
	// past its draw ring. Resolve individual crowns only when a pixel
	// is substantially smaller than a crown. Keep the shelter at all scales.
	float mass=vnoise3(q*vec3(.0076,.0123,.0098));
	float fold=vnoise3(q*vec3(.029,.022,.035)+mass*1.27);
	vec3 offset=q+vec3(fold*8.3,mass*13.4+fold*4.7,mass*15.3);
	float shards=vnoise3(offset*vec3(.058,.071,.041));
	float sapling=mix(vnoise3(offset*.231+shards),.51,smoothstep(1.3,5.1,pixel));
	float hollow=smoothstep(.43,.86,habitat.b);
	float north=clamp(.51+.22*n.z-.14*n.x+.23*(fold-.5)+.19*hollow,.0,1.);
	float rise=pos.y+78.*(mass-.51)+43.*(fold-.49)-36.*north;
	float forest=1.-smoothstep(437.,556.,rise);
	float depth=clamp(.47*habitat.r+.21*mass+.19*north+.18*fold,.04,1.);
	float hood=smoothstep(.321,.674,depth+.14*(shards-.47))*forest;
	vec3 grass=mix(vec3(.091,.105,.042),vec3(.043,.076,.031),north);
	vec3 woods=mix(vec3(.038,.074,.026),vec3(.011,.037,.024),north);
	woods=mix(woods,vec3(.078,.048,.022),habitat.g*.24*(1.-north));
	vec3 humus=mix(grass,woods,hood);
	// Irregular interlocking crowns hold shadows between real tree stems.
	// Recede into the stand colour before the lobes approach one pixel.
	vec2 crown_uv=offset.xz+vec2(.12,-.54)*q.y+vec2(shards,fold)*4.1;
	float grove=smoothstep(.29,.71,.31*shards+.56*fold+.27*mass);
	crown_uv+=vec2(1.8,-1.3)*(sapling-.51);
	vec3 crowns=voronoi2(crown_uv*.123);
	float contact=1.-smoothstep(.023,.44,crowns.y-crowns.x);
	float tuft=1.-smoothstep(.12,.69,crowns.x);
	float tree_mass=smoothstep(24.,93.,pos.y)*forest*(1.-smoothstep(.85,3.6,pixel));
	float crown=(.32*tuft-.18*contact+.45*(crowns.z-.5))*tree_mass;
	humus*=clamp(.065+.38*shards+.91*sapling+.18*fold+.76*crown,.21,1.64);
	humus*=mix(vec3(.72,.836,.839),vec3(1.23,1.156,1.034),grove);

	// Project the broad eroded faces independently of horizontal cover.
	// The second scan breaks up the granite tiles and crosses the first
	// at a different dip. Gradients are from the pre-branch world span.
	vec2 strata=vec2(.131,-.073);
	float vertical=offset.y+dot(q.xz,strata);
	vec2 xz=vec2(offset.x,-vertical)*vec2(.0143,.0131);
	vec2 zz=vec2(offset.z,-vertical)*vec2(.0143,.0131)+vec2(.317,.091);
	vec2 dx_x=vec2(gx.x,-gx.y-dot(gx.xz,strata))*vec2(.0143,.0131);
	vec2 dx_z=vec2(gx.z*.0143,dx_x.y);
	vec2 dy_x=vec2(gy.x,-gy.y-dot(gy.xz,strata))*vec2(.0143,.0131);
	vec2 dy_z=vec2(gy.z*.0143,dy_x.y);
	vec3 block=mix(textureGrad(wall,xz,dx_x,dy_x).rgb,textureGrad(wall,zz,dx_z,dy_z).rgb,face);
	vec2 ax=textureGrad(wall_n,xz,dx_x,dy_x).rg*2.-1.;
	vec2 az=textureGrad(wall_n,zz,dx_z,dy_z).rg*2.-1.;
	// The pale scan is a height and pigment source, never a green
	// wall tint. Distinct scales of cuts cross the strata and joints.
	float patina=mix(textureGrad(cliff,xz*.538,dx_x*.538,dy_x*.538).g,
		textureGrad(cliff,zz*.538,dx_z*.538,dy_z*.538).g,face);
	float gouge=vnoise3(offset*vec3(.068,.023,.059)+shards*.48);
	float wet=smoothstep(.36,.84,.56*fold+.27*mass+.21*shards+.22*hollow);
	float joint=1.-smoothstep(.015,.126,abs(gouge-.415+.144*(shards-.5)));
	float split=smoothstep(.47,.71,patina*1.68+.37*gouge+.21*shards);
	// The split face is resolved on both upright charts. At the crossing
	// of the faults collect debris and favour small trees in the crack.
	vec2 weathering=vec2(shards-.5,patina-.15)*vec2(.18,.34);
	vec3 cuts=mix(jing_crack(xz*vec2(3.98,1.67)+weathering,pixel*.057),
			jing_crack(zz*vec2(3.76,1.59)+weathering,pixel*.054),face);
	float mass_mix=smoothstep(.17,.71,.61*fold+.73*shards-.12);
	float fissure=cuts.x*(.21+.79*mass_mix);
	float lamina=vnoise3(q*vec3(.032,.152,.017)+vec3(.0,fold*3.42+shards,shards*.17));
	float split_edge=smoothstep(.12,.39,abs(lamina-.512))*(1.-smoothstep(.63,2.9,pixel));
	float hollowing=clamp(.38*joint+.39*wet+.35*hollow+.61*fissure,.0,1.);
	// Broad columns weather along their flanks. Thin cross-joints, iron
	// streaks and water tracks follow the dip of the exposed granite.
	float shaft=vnoise3(offset*vec3(.114,.0097,.105)+vec3(.0,.0,.5*shards));
	float notch=1.-smoothstep(.018,.144,abs(shaft-.415));
	float apron=smoothstep(.29,.71,shaft+.22*(fold-.5));
	// Beds run down-dip then peter out across a vertical joint. One
	// bench must not draw a horizontal line through the entire valley.
	float bench=fract((pos.y+dot(q.xz,vec2(.127,-.088))+fold*9.7+shards*3.7+mass*43.2)/17.8);
	float bedcut=(1.-smoothstep(.021,.106,abs(bench-.37)))*(1.-smoothstep(.32,2.65,pixel));
	bedcut*=smoothstep(.21,.71,.59*fold+.41*gouge);
	// A split granite face is warmer than sheltered runoff channels.
	// Sparse oxidised seams follow the rock's vertical grain, hidden in
	// pockets of lichen. Their world scale survives the final texture mip.
	float dry_rib=smoothstep(.27,.78,.48*mass+.32*fold+.51*apron-.27*wet);
	float oxide=smoothstep(.58,.78,.38*shards+.29*split+.45*shaft);
	float lime=clamp(dot(block,vec3(.23,.64,.13))*.99+.072+.088*split+.051*shards,.052,.367);
	vec3 granite=mix(vec3(1.21,1.063,.924),vec3(.612,.676,.733),wet)*lime;
	granite*=mix(vec3(.97,1.,1.),vec3(1.35,1.12,.89),oxide*dry_rib);
	// Narrow rain flutes have their own finer, steeply oriented mineral
	// pass. Derivative-aware reads suppress sparkling in a wide shot.
	vec2 runoff=vec2(4.29,1.35);
	float rock_x=textureGrad(wall,xz*runoff,dx_x*runoff,dy_x*runoff).g;
	float rock_z=textureGrad(wall,zz*runoff,dx_z*runoff,dy_z*runoff).g;
	float mineral=mix(rock_x,rock_z,face);
	granite*=.797+.24*dry_rib+.77*mineral;
	granite*=mix(vec3(.62,.713,.704),vec3(1.06,1.04,.981),
			smoothstep(.27,.76,.84*shaft+.22*shards));
	granite*=clamp(.825+.32*fold+.18*(mass-.51)-.68*hollowing+.47*cuts.y-.21*split_edge,.215,1.39);
	granite*=clamp(.93+.35*apron-.48*notch-.37*bedcut,.32,1.45);
	float rootline=slope+.227*(fold-.5)+.24*(sapling-.5)+.127*wet-.099*(1.-forest);
	rootline+=.24*hollow+.138*fissure+.127*(shards-.57);
	// Take the tree mat off upright faces. Patches of scrub survive
	// wherever the ledge is broad enough for roots to gain purchase.
	float scarp=smoothstep(58.,215.,pos.y);
	float wall_part=1.-smoothstep(.344,.683,rootline-.155*scarp+.081*crown);
	float moss=smoothstep(.09,.38,slope)*forest*smoothstep(.31,.79,wet*.59+shards*.63+.236*joint);
	granite=mix(granite,woods*(.44+1.06*sapling),moss*(.83-.37*scarp));
	vec3 floor_tone=mix(humus,granite,.36*(1.-forest));
	colour=mix(floor_tone,granite,wall_part);
	// Tangent vectors use the same rotated basis as the colour charts.
	// Limit both the perturbation and the cavity darkening on distant
	// slopes. A dark fissure never drives the entire vertical normal.
	vec3 tangent=mix(vec3(ax.x,ax.y,.0),vec3(.0,az.y,az.x),face);
	vec3 normal_delta=vec3(.86*tangent.x-.51*tangent.z,tangent.y,.51*tangent.x+.86*tangent.z);
	bump=(normal_delta-n*dot(n,normal_delta))*wall_part*.82;
	profile=mix(.87*sapling+.34*shards+1.22*crown,
			1.7*cuts.z+1.43*cuts.y-1.63*fissure+2.62*gouge-1.29*joint
			+1.98*shards+.93*lamina+.31*split_edge+1.85*apron-1.43*notch-.48*bedcut,wall_part);
	shelter_ao=1.-mix(.16*hood+.12*hollow,.31*hollowing,wall_part);
	return wall_part;
}
