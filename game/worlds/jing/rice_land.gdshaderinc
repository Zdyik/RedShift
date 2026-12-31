// p is absolute, so fields keep the same harvest state after a world rebase.
// Each parcel follows a terrace, but a meandering side bank divides it into
// smaller holdings. Match the colour changes and cuts to rice.gd.
vec3 rice_colour(vec2 p, float level, float swaths, float breakup, float wind, float far,
		vec2 field_dx, vec2 field_dy, vec2 level_span, out float water, out float edge) {
	float strip = floor(level);
	float plot = (p.x*.81+p.y*.58+4.7*sin(p.x*.076-p.y*.033))/34.+.47*sin(strip*1.79);
	float index = floor(plot);
	float age = .5+.26*sin(strip*2.7+.4)+.25*sin(3.81*index+strip*1.21);
	float wet = clamp(.46+.31*cos(index*2.34+strip*4.)+.54*(swaths-.5),0.,1.);
	float seed = smoothstep(.03,.87,age+.22*(swaths-.5));
	vec3 ears = mix(vec3(.057,.099,.028),vec3(.315,.193,.041),seed);
	ears *= .66+.28*swaths+.19*breakup+.1*(wind-.5);
	float spacing = abs(fract(plot+.0018*(breakup-.86)+.5)-.5);
	float bank = 1.-smoothstep(.011,.036,spacing);
	float lip = fract(level);
	float boundary = .691+.089*(swaths-.5)+.038*(breakup-.8);
	float rim = smoothstep(boundary-.064,boundary+.006,lip);
	float furrow = min(abs(lip-boundary+.048),spacing*3.);
	float shallow = (1.-smoothstep(.017,.043,furrow))*smoothstep(.1,.73,wet);
	float resolved = 1.-smoothstep(1.05,3.14,length(level_span)*98.);
	float grooves = .5+.5*sin(level*98.+2.4*swaths+wind)*resolved;
	// Downed patches, damp soil and lanes remain readable even where
	// the individual panicles have already been culled.
	vec2 direction = vec2(cos(strip*2.72),sin(strip*2.72));
	// Different terraces rotate their rows independently. Rotate the pixel
	// footprint with the row rather than differentiating a discontinuity
	// at each parcel boundary or forcing a fixed mip at altitude.
	mat2 chart = mat2(vec2(direction.x,-direction.y),direction.yx);
	vec2 swath_uv = chart*p;
	vec2 pitch = swath_uv*vec2(.044,.148);
	vec2 row_dx = chart*field_dx, row_dy = chart*field_dy;
	float straw = textureGrad(mulch,pitch,row_dx*vec2(.044,.148),row_dy*vec2(.044,.148)).g;
	float across = length(vec2(row_dx.x,row_dy.x));
	float striping = .5+.5*cos(swath_uv.x*4.2+breakup*1.91)*(1.-smoothstep(1.05,3.14,across*4.2));
	float beaten = smoothstep(.43,.78,.68*swaths+.38*noise2d(p*.107)-.06*age);
	vec3 crop = ears * (.58+.12*grooves+.136*striping+1.17*straw+.085*(1.-far)*grooves);
	crop = mix(crop,crop*vec3(.69,.72,.51),beaten*wet);
	float seep = smoothstep(.48,.79,lip)*wet;
	crop *= 1.-.3*seep;
	vec3 sod = mix(vec3(.091,.062,.024),vec3(.071,.104,.032),smoothstep(.31,.81,swaths));
	sod *= .5+.37*breakup+.21*swaths+.74*straw;
	// A few recently cut holdings remain inundated. The same hash keeps
	// upright sheaves off these parcels when viewed from walking height.
	float flooded = step(.68,.46+.31*cos(index*2.34+strip*4.))*step(age,.41);
	water = max(shallow,flooded*(1.-smoothstep(.45,.61,lip)))*(1.-bank);
	crop = mix(crop,vec3(.044,.061,.054)*(.64+.71*straw+.31*wind),water);
	vec2 face_uv = vec2(dot(p,vec2(.63,.77)),level*1.19);
	vec3 stones = texture(cliff,face_uv*.42).rgb;
	float facing_stones = smoothstep(.69,.78,lip)*(1.-smoothstep(.94,1.,lip));
	sod = mix(sod,stones*vec3(.59,.54,.4),facing_stones*(.38+.46*swaths));
	edge = max(bank,rim);
	return mix(crop,sod,edge)*(1.-.39*(1.-smoothstep(.018,.132,lip)));
}
