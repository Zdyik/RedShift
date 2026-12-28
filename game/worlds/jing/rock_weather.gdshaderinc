// Both the wall mesh and the scanned pieces use the same district coordinates.
// The lower frequency map sets the stone colour. Freshly split faces expose
// the smaller grain underneath. Project each normal back into its own plane.
uniform sampler2D cliff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D vein : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D burr : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D mineral_r : repeat_enable, filter_linear_mipmap;

vec3 stone_color(sampler2D tex, vec3 p, vec3 w) {
	return texture(tex,p.zy).rgb*w.x + texture(tex,p.xz).rgb*w.y + texture(tex,p.xy).rgb*w.z;
}

vec3 stone_grain(sampler2D tex, vec3 p, vec3 w) {
	vec2 x = texture(tex,p.zy).rg*2.-1.;
	vec2 y = texture(tex,p.xz).rg*2.-1.;
	vec2 z = texture(tex,p.xy).rg*2.-1.;
	// With V = -height the OpenGL green axis points up the wall.
	// The horizontal chart uses V = +Z, so its green axis points to -Z.
	return vec3(0.,x.y,x.x)*w.x + vec3(y.x,0.,-y.y)*w.y + vec3(z.x,z.y,0.)*w.z;
}

// Projection coordinates in metres, with +Y up. Keep the projected tangent
// normals and the coarser derivative relief separate to avoid sparkling pores.
void rock_weather(vec3 p, vec3 n, float distance_m, float crown, float earth, float small,
		out vec3 albedo, out vec3 slope, out float height, out float occlusion, out float rough) {
	vec3 w = tri_w(n,4.);
	vec3 s = p * mix(1.,3.9,small);
	float fold = vnoise3(s*vec3(.048,.031,.045));
	float wash = vnoise2(s.xz*.32+s.y*vec2(.012,-.009));
	float flow = vnoise2(s.xz*1.34+s.y*vec2(.021,-.03));
	vec3 q = s + vec3(.82*fold, (.08*s.x-.112*s.z)+fold*2.3+.26*wash, -.54*fold);
	vec3 face = vec3(q.x,-q.y,q.z)*.098;
	vec3 grain = vec3(s.x,-s.y,s.z)*.41 + vec3(.27*fold,.12*wash,.184*fold);
	vec3 matrix = stone_color(cliff,face,w);
	// Fade out the sub-metre maps before dropping their nine projected
	// samples. Keep the larger strata and relief in the flight view.
	float detail = 1.-smoothstep(68.,166.,distance_m);
	vec3 grit = vec3(.16,.15,.105);
	vec3 pores = vec3(0.);
	float pores_r = .78;
	if(detail>0.){
		grit = mix(grit,stone_color(vein,grain,w),detail);
		pores = stone_grain(burr,grain,w)*detail;
		pores_r = mix(pores_r,texture(mineral_r,face.zy).r*w.x + texture(mineral_r,face.xz).r*w.y +
				texture(mineral_r,face.xy).r*w.z,detail);
	}
	float ledge = smoothstep(.17,.88,n.y);
	float coarse = dot(matrix,vec3(.41,.46,.13));
	float porous = dot(grit,vec3(.26,.55,.19));
	// Intersect a gently dipping bed and a steep joint set. Beds terminate
	// independently as the rock type changes along the wall.
	float bed = vnoise3(q*vec3(.039,.115,.034)+vec3(11.6,-25.4,7.1))-.48;
	float fault = vnoise2(vec2(dot(s.xz,vec2(.15,-.094))+.009*s.y,
			dot(s.xz,vec2(.027,.06))+.036*s.y)+.31*fold)-.51;
	float edge = (coarse-.1)*.237+(porous-.15)*.12;
	float fracture = vnoise3(q*vec3(.29,.138,.275)+vec3(17.,-6.,7.))+.36*edge;
	// Within the near ring a broken, centimetre-scale edge sits on only
	// one side of the flake. Filter it out at subpixel widths in flight.
	float trace = fracture+.09*fault+.025*flow-.524;
	float footprint = fwidth(trace);
	float scar = (1.-smoothstep(.003,.013+footprint,abs(trace)))*(1.-smoothstep(.01,.041,footprint));
	scar *= (1.-smoothstep(32.,86.,distance_m))*(1.-small)*smoothstep(.27,.63,fold+.27*flow);
	float flake = smoothstep(.407,.57,fracture);
	float rind = smoothstep(.42,.516,fracture)*(1.-smoothstep(.52,.615,fracture));
	edge += .086*(flake-.5)+.018*flow;
	bed += edge;
	fault += edge*.72;
	float exposure = smoothstep(.28,.65,wash*.78+fold*.42);
	float cleft = (1.-smoothstep(.002,.042,abs(bed)))*exposure;
	float crack = (1.-smoothstep(.001,.042,abs(fault)))*smoothstep(.3,.79,flow+.25*fold);
	float lip = (1.-smoothstep(.013,.092,abs(bed-.098)))*exposure;
	float damp = smoothstep(.43,.96,wash*.69+flow*.34+.3*cleft+.21*earth-.18*ledge);
	float under = smoothstep(.08,.72,-n.y);
	float split = min(1.,cleft+.82*crack);
	float moss = smoothstep(.65,1.08,.39*wash+.29*flow+.28*fold+.55*ledge+
			.36*crown+.44*earth+.35*porous-.34*under);
	// Desaturate iron-rich faces. The neutral mineral and the finer green
	// stone still show through each other on opposite sides of a seam.
	vec3 oxide = mix(vec3(coarse),matrix*vec3(.79,1.06,1.42),.41);
	vec3 shale = mix(vec3(.68,.73,.76),vec3(1.21,1.12,.96),smoothstep(.2,.8,fold));
	albedo = (.024+oxide*.86)*shale*(.58+2.72*grit);
	albedo *= .78+.22*lip+.21*flow+.23*flake+.21*rind;
	albedo = mix(albedo,vec3(.056,.079,.029)*(.28+grit*4.4)*(.55+wash),moss*.88);
	albedo *= (1.-.34*damp-.14*earth)*(1.-.32*split);
	if(small<.5){
		// Carbonate runoff stains the rock in narrow vertical paths. Two
		// dipping layers have different colours and erosion thresholds.
		float stream = vnoise2(vec2(dot(s.xz,vec2(.81,.52))*.83 + .014*s.y+.23*wash,
				s.y*.052+fault*.31))*.68 + wash*.32;
		float seep = smoothstep(.34,.79,stream+.13*split+.094*flow)
				*smoothstep(.04,.31,1.-abs(n.y));
		float bed_tone = smoothstep(-.15,.12,bed +.062*flow-.07*wash);
		float deposits = smoothstep(.29,.67,coarse*1.42+flow*.52+.21*lip-.23*split);
		vec3 mineral = mix(vec3(.73,.81,.92),vec3(1.1,1.01,.89),bed_tone);
		mineral *= mix(vec3(1.03),vec3(.37,.46,.52),seep);
		albedo *= mineral*(.86+.29*deposits)*(1.-.39*scar);
		albedo += vec3(.051,.049,.037)*deposits*(.58*lip+.42*rind)*(1.-seep);
		damp = min(1.,damp+.29*seep);
	}
	slope = stone_grain(relief,face,w)*(.88+.61*rind) + pores*.65;
	height = (.13*fold+.046*wash+.025*flow-.056*cleft-.052*crack+.061*lip+.116*flake-.017*scar)*mix(1.,.19,small);
	occlusion = clamp(1.-.26*split-.22*under-.19*earth,.39,1.);
	rough = clamp(.45+.52*pores_r+.09*moss-.23*damp,.45,.98);
}
