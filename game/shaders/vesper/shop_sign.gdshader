shader_type spatial;
// A shop owns a landscape fascia and a separate upright product photograph.
// The same two-sided fitting is also used for the city's paper and LCD inserts.
uniform sampler2D fascia : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fins : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D wall : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D paper_prints : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D posters : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D weathering : filter_linear_mipmap, repeat_enable;
uniform sampler2D scuffs : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pulp : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sorts : filter_linear_mipmap_anisotropic, repeat_disable;
instance uniform vec3 address = vec3(-1.);
varying vec2 face;
varying flat float panel;
varying flat float direction;
varying flat vec2 dimensions;
varying flat vec3 tangent;
varying flat vec3 vertical;
varying flat float driver;
varying float mount_height;
varying vec2 casing;

void vertex() {
	face = vec2(VERTEX.x * sign(NORMAL.z), -VERTEX.y) + .5;
	panel = abs(NORMAL.z);
	direction = NORMAL.z;
	tangent = sign(NORMAL.z)*normalize(MODELVIEW_MATRIX[0].xyz);
	vertical = normalize(MODELVIEW_MATRIX[1].xyz);
	dimensions = vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	vec3 scale = vec3(dimensions,length(MODEL_MATRIX[2].xyz));
	vec3 m = VERTEX*scale;
	mount_height = MODEL_MATRIX[3].y + m.y;
	casing = abs(NORMAL.y)>.5 ? m.xz : m.zy;
	// Integral block sizes keep this variation stable across origin shifts.
	driver = fract(dot(MODEL_MATRIX[3].xz,vec2(.375,.1875)));
}

// Limit the footprint before clamping the centre. Even steep oblique views
// must not pull the neighbouring advertisement into the lit edge of a box.
vec3 print_at(sampler2D art, float id, vec2 layout, vec2 uv, vec2 dx, vec2 dy) {
	vec2 px = vec2(textureSize(art,0))/layout;
	float radius = max(length(dx*px),length(dy*px));
	float keep = min(1.,min(px.x,px.y)*.09375/max(.001,radius));
	vec2 margin = (1.5+1.35*radius*keep)/px;
	vec2 cell = vec2(mod(id,layout.x),floor(id/layout.x));
	return textureGrad(art,(cell+clamp(uv,margin,1.-margin))/layout,dx*keep/layout,dy*keep/layout).rgb;
}

// A filtered glyph cut directly into each plate. The nineteenth cell
// is a space. Preserve the gradient before stepping between atlas cells.
float civic_mark(vec2 m, bool open) {
	vec2 pitch = open ? vec2(.314,.552) : vec2(.146,.301);
	float span = open ? 4. : 9.;
	vec2 pos = (m-vec2(open ? .058 : .0,.0))/pitch+vec2(span*.5,.5);
	// The glyph cells include guard space for the mip chain. Keep that
	// padding out of the visual tracking, particularly beside the suffix.
	vec2 a=dFdx(pos)*vec2(.65,1.), b=dFdy(pos)*vec2(.65,1.);
	if(!open) pos.x+=pos.x<7.45 ? -.25 : .25;
	float pixel=max(length(a),length(b));
	float index=floor(pos.x);
	float glyph=15.+index;
	if(!open){
		float block=index>3. ? address.y : address.x;
		float power=2.-mod(index,4.);
		glyph=mod(floor(block/pow(10.,power)+.0001),10.);
		if(index==3.) glyph=14.;
		if(index==7.) glyph=19.;
		if(index==8.) glyph=10.+address.z;
	}
	vec2 limit=vec2(5.,4.);
	vec2 cell=vec2(mod(glyph,5.),floor(glyph/5.));
	vec2 point=vec2((fract(pos.x)-.5)*.65+.5,pos.y);
	float keep=min(1.,.082/max(.0001,pixel));
	vec2 inset=vec2(.013+1.35*pixel*keep);
	float value=textureGrad(sorts,(cell+clamp(point,inset,1.-inset))/limit,a*keep/limit,b*keep/limit).a;
	return (pos.x>=0. && pos.x<span && point.y>=0. && point.y<1.) ? value : .0;
}

void fragment() {
	float page = address.x>=0. ? 94. : floor(COLOR.a * 128.);
	vec2 dx = dFdx(face), dy = dFdy(face);
	bool print_face = page < 88. || page >= 96.;
	bool paper = page >= 76. && page < 88.;
	bool enamel = page==91. || page==93. || page==94.;
	float print_mask = .0;
	vec3 mark_light = vec3(.0);
	vec3 lamp = vec3(.006, .01, .016);
	float haze = .0;
	float abrasion_gain = 0.;
	float wet = 0.;
	float enamel_return = 1.;
	if (print_face && panel > .5) {
		if (page < 32.) {
			lamp = print_at(fascia,page,vec2(4.,8.),face,dx,dy)*1.87;
		} else if (page < 64.) {
			// Municipal pylons are wider. Take a central crop from the
			// text-free product shot rather than stretching the subject.
			vec2 crop = vec2(1.,min(1.,dimensions.y/(4.*dimensions.x)));
			lamp = print_at(fins,page-32.,vec2(8.,4.),(face-.5)*crop+.5,dx*crop,dy*crop)*1.68;
		} else if (page < 76.) {
			lamp = print_at(posters,page-64.,vec2(3.,4.),face,dx,dy)*1.23;
		} else if (paper) {
			lamp = print_at(paper_prints,page-76.,vec2(3.,4.),face,dx,dy);
		} else {
			lamp = print_at(wall,page-96.,vec2(6.,4.),face,dx,dy)*1.29;
		}
		if (!paper) {
			// A slightly yellowed diffuser with fluorescent tubes behind
			// it. The ink carries its own colour, independent of the awning.
			float age = fract(driver*.89+page*.387);
			float short_m = min(dimensions.x,dimensions.y);
			float run = (dimensions.x>dimensions.y ? face.y : face.x)*short_m;
			float tubes = cos(run*18.6+driver*3.)*(1.-smoothstep(.032,.22,fwidth(run)));
			lamp *= vec3(1.,1.-.076*age,1.-.17*age)*(1.+.049*tubes);
			lamp += (.007+.014*COLOR.rgb)*(.81+.19*tubes);
		}
	} else if (page == 90.) {
		// A public vestibule can be identified from either sidewalk.
		vec2 q = vec2(abs(face.x - .5), face.y);
		float aa = max(.004, max(fwidth(q.x), fwidth(q.y)));
		float lip = min(.47 - q.x, min(q.y - .024, .976 - q.y));
		float bezel = 1. - smoothstep(.008, .008 + aa, abs(lip));
		vec2 arch = vec2(q.x - .178, abs(q.y - .296) - .128);
		float door = 1. - smoothstep(.014, .014 + aa, abs(max(arch.x, arch.y)));
		float handle = 1. - smoothstep(.014, .014 + aa, length(vec2(q.x - .055, (q.y - .296) * 1.74)));
		door += handle + (1. - smoothstep(.012, .012 + aa, q.x)) * step(abs(q.y - .296), .128);
		float angles = q.y + .32 * q.x - .16;
		float arrows = (1. - smoothstep(.025, .025 + aa, abs(mod(angles + .07, .14) - .07)))
				* step(.34, angles) * step(angles, .78) * (1. - smoothstep(.27, .27 + aa, q.x));
		float wave = .76 + .24 * cos(TIME * 3.2 - angles * 9.);
		lamp = vec3(.004, .019, .024) + panel * COLOR.rgb * (.046 + .87 * bezel + 2.4 * wave * arrows + door);
	} else if (enamel) {
		// The lettering has its own light source. The folded steel housing
		// must still receive the same shadows as the canopy above it.
		vec3 base = page==94. ? vec3(.023,.042,.063) : COLOR.rgb;
		lamp = base * (.86 + .26 * panel * (1. - face.y));
	} else if (page == 92.) {
		vec2 q = (face - .5) * vec2(1.23, 1.);
		float aa = length(fwidth(q));
		float arcs = abs(fract(length(q + vec2(.13, 0.)) * 8.) - .5);
		float signal = (1. - smoothstep(.08, .21 + aa, arcs)) * step(abs(q.y), q.x * .75)
				* step(length(q + vec2(.13, 0.)), .49);
		float chip = 1. - smoothstep(.015, .029 + aa, abs(max(abs(q.x + .285) - .104, abs(q.y) - .224)));
		lamp = vec3(.004, .012, .021) + panel * COLOR.rgb * (.05 + chip + signal * (1.2 + .33 * sin(TIME * 3.)));
	} else if (page >= 88. && page < 90.) {
		float rib = 1. - smoothstep(.0, .16, abs(fract(face.y * 12.) - .5));
		lamp = mix(COLOR.rgb, vec3(1., .3, .04), 1. - abs(face.y - .5) * 2.) * (3.6 - 1.8 * rib);
	}
	if ((print_face || enamel) && panel > .5) {
		// Black gasket, anodised lip and dark corners on the real box.
		vec2 edge = min(face,1.-face)*dimensions;
		float inset = min(edge.x,edge.y);
		float aa = max(.0006,fwidth(inset));
		float rim = min(.038,.032*min(dimensions.x,dimensions.y));
		float trim = 1.-smoothstep(.001,.003+aa,abs(inset-rim*.52));
		float bezel = smoothstep(.0,rim+aa,inset);
		float falloff = .85+.16*smoothstep(0.,.19,inset);
		float angle = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		float far = smoothstep(21.,99.,length(VERTEX));
		lamp *= falloff*(.77+.29*driver)*(1.-.37*far-.19*angle);
		vec2 local = face*dimensions;
		float dirt = texture(weathering,local*vec2(.76,.53)+driver).r;
		float streak = texture(weathering,local*vec2(2.58,.31)+driver).r;
		float abrasion = 1.-smoothstep(.16,.63,dirt+.12*driver);
		float close = 1.-smoothstep(.016,.065,aa);
		float rain = smoothstep(.38,.8,1.-streak+.29*abrasion);
		float sediment = 1.-smoothstep(.008,.204,edge.y);
		// Resolve the paper fibres and impact marks in metres. This chart
		// crosses the photograph, lettering and unprinted margins together.
		float pitch = max(length(dx*dimensions),length(dy*dimensions));
		float fine = 1.-smoothstep(.005,.035,pitch);
		abrasion_gain = texture(scuffs,local*1.15+driver).r*fine;
		wet = rain*close;
		haze = clamp(.18*rain+.34*sediment+.37*abrasion+.48*(1.-bezel),0.,.8);
		lamp *= 1.-close*(.14+.72*sediment)*rain;
		if(enamel) {
			// The enamel backplate is folded around a separate insert.
			// Keep the title clear; rolled seams run only along the margins.
			float side = 1.-smoothstep(.027,.097+aa,edge.y);
			float sweep = texture(weathering,local*vec2(.43,3.15)+driver).r;
			float seat = 1.-smoothstep(.003,.011+aa,abs(edge.y-.073));
			float return_lip = 1.-smoothstep(.004,.013+aa,abs(edge.y-.055));
			float bay_count = max(2.,round(dimensions.x/1.17));
			float joint = abs(fract(face.x*bay_count+.5)-.5)*dimensions.x/bay_count;
			float split = 1.-smoothstep(.002,.009+aa,joint);
			float relief = return_lip*(.036+.054*sweep)+.019*side*sweep;
			lamp += close*relief*vec3(.71,.88,.91);
			lamp *= 1.-close*(.59*seat+.63*split*side-.45*side*(sweep-.5));
			if(page>=93. && direction>.5){
				vec2 p=local-dimensions*.5;
				bool open = page==93.;
				float film = .39*rain+.25*sediment+.36*abrasion;
				float pits = smoothstep(.38,.85,.68*abrasion_gain+.72*abrasion)*fine;
				float coverage=civic_mark(p,open);
				print_mask=coverage*(1.-.72*pits-.39*abrasion_gain);
				vec3 dye = open ? vec3(.094,.91,.652) : vec3(.61,.761,.79);
				if(open){
					vec2 diode=p/.009;
					float dot_mask=1.-smoothstep(.28,.52,length(fract(diode)-.5));
					float grid=mix(1.,.37+1.29*dot_mask,1.-smoothstep(.003,.008,pitch));
					lamp+=vec3(.003,.018,.014)*grid;
					mark_light=dye*grid*(.90+.18*sweep);
				} else {
					// A light box makes a second pass through the same aged
					// transfer. Pinholes expose the steel below the coating.
					lamp+=vec3(.013,.021,.023)*(.57+.38*sweep);
					mark_light=dye*(.32+.23*sweep);
				}
				lamp=mix(lamp,dye*(open ? .14 : .51),print_mask);
				mark_light*=print_mask*(1.-angle*.66)*(1.-.36*film);
			}
		}
		if(paper) {
			// Torn, unlit paper over the loading-bay metal. Old paste
			// remains on the backing where the corners have detached.
			float broken = 1.-smoothstep(.001,.013+aa,.009+inset-.086*abrasion);
			vec2 fibres = texture(pulp,local*2.73+driver).rg-.5;
			// The folded sheet was creased before it was pasted up.
			float fold = (face.x-.5)*dimensions.x+.004*(streak-.5);
			float ridge = (1.-smoothstep(.001,.012+pitch,abs(fold)))*fine;
			float soak = wet*(.14+.41*sediment+.32*broken);
			lamp *= (.75+.33*dirt)*(1.-.42*soak);
			lamp = mix(lamp,vec3(.49,.447,.345),.38*abrasion_gain+.105*ridge);
			lamp = mix(lamp,vec3(.117,.091,.064)*(.42+streak),broken);
			NORMAL = normalize(NORMAL+fine*(tangent*fibres.x+vertical*fibres.y)*.53+tangent*sign(fold)*ridge*.18);
		} else {
			vec2 shell = texture(grain,local*vec2(.57,.83)+driver).rg-.5;
			float thickness = enamel ? .25 : .084;
			NORMAL = normalize(NORMAL+(tangent*shell.x+vertical*shell.y)*fine*thickness);
			lamp *= 1.-.44*abrasion_gain-.09*wet;
			// Light is intercepted by the bezel and screw heads, even
			// when the underlying printed artwork is entirely white.
			// Rolled lacquered rim, dark seal, recessed corner screws.
			vec3 aluminum = mix(vec3(.023,.028,.031),vec3(.105,.091,.067),abrasion);
			lamp = mix(aluminum,lamp,bezel)+vec3(.081,.105,.12)*trim*(.34+dirt);
			float size = min(.015,rim*.49);
			float d = length(edge-rim*1.51);
			float bolt = (1.-smoothstep(size,size*1.37+aa*.47,d))*close;
			vec3 cap = mix(vec3(.147,.126,.096),vec3(.005),smoothstep(.41,.85,d/size));
			lamp = mix(lamp,cap,bolt);
			enamel_return = bezel*(1.-bolt);
		}
	} else if(panel<.5 && (print_face || enamel)) {
		float chip = texture(weathering,casing*vec2(1.6,.46)+driver).r;
		lamp = mix(vec3(.006,.008,.012),vec3(.044,.04,.031),
			1.-smoothstep(.072,.49,chip));
	}
	// Integrate the strip just above the service noticeboard as baked
	// incident light. The posters share its falloff across all three sheets.
	// Keeping it local saves four more light sources on every service road.
	bool housing = (print_face || enamel) && panel<.5;
	float inside = enamel ? .035 : enamel_return;
	ALBEDO = housing || paper || enamel ? lamp : (print_face ? lamp*(1.-.869*inside) : vec3(.0));
	ALBEDO += vec3(.106,.095,.081)*abrasion_gain;
	EMISSION = housing || paper ? vec3(.0) : lamp*inside+mark_light;
	if(paper && !housing) {
		float depth = 2.58-mount_height;
		vec3 spill = mix(vec3(.88,.93,1.),COLOR.rgb,.39);
		EMISSION = lamp*spill*(.234/(1.+depth*depth*1.84));
	}
	ROUGHNESS = paper ? .86-.19*wet : (housing ? .51 : (enamel ? .313 : .238)+.43*haze-.074*wet+.1*abrasion_gain);
	METALLIC = housing ? .52 : (enamel ? .28*(1.-print_mask) : .0);
	SPECULAR = paper ? .19 : ((print_face || enamel) ? .37 : .18);
}
