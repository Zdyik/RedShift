shader_type spatial;
render_mode unshaded;

// Each atlas cell stores three separate masks for phosphor, white
// lettering and the lit diffuser behind the letters. Signs read from
// either side. Project from the box itself to avoid its six-face UV net.
uniform sampler2D type_mask : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D posters : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec2 face;
varying flat float panel;

void vertex() {
	face = vec2(VERTEX.x * sign(NORMAL.z), -VERTEX.y) + .5;
	panel = abs(NORMAL.z);
}

void fragment() {
	float page = floor(COLOR.a * 128.);
	vec2 sheet = page >= 32. ? vec2(face.y, 1. - face.x) : face;
	vec2 tile = vec2(mod(page, 4.), floor(page * .25));
	vec2 pixels = fwidth(sheet) * vec2(512., 128.);
	float pitch = max(pixels.x, pixels.y);
	vec2 margin = clamp(fwidth(sheet) * .8, vec2(.004, .016), vec2(.08, .22));
	vec2 uv = (tile + clamp(sheet, margin, 1. - margin)) / vec2(4., 16.);
	vec3 glyph = textureGrad(type_mask, uv, dFdx(uv), dFdy(uv)).rgb;
	vec3 ice = mix(vec3(1., .92, .78), COLOR.rgb, .17);
	vec3 letters = COLOR.rgb * (glyph.r * 3.1 + glyph.b * .51) + ice * glyph.g * 2.1;
	float resolved = 1. - smoothstep(.6, 2., pitch);
	float grid = 1. + .11 * resolved * cos(sheet.y * 402.);
	float scan = 1. - smoothstep(.0, .08, fract(face.y * .79 - TIME * .19 + page * .37));
	vec3 lamp = vec3(.006, .01, .016) + panel * (COLOR.rgb * .028 + letters * grid * (1. + scan * .16));
	if (page == 90.) {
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
	} else if (page == 91.) {
		// Satin lettering backplates keep the words legible when an
		// advancing headlamp or nearby billboard would reflect off metal.
		lamp = COLOR.rgb * (.52 + .28 * panel * (1. - face.y));
	} else if (page == 92.) {
		vec2 q = (face - .5) * vec2(1.23, 1.);
		float aa = length(fwidth(q));
		float arcs = abs(fract(length(q + vec2(.13, 0.)) * 8.) - .5);
		float signal = (1. - smoothstep(.08, .21 + aa, arcs)) * step(abs(q.y), q.x * .75)
				* step(length(q + vec2(.13, 0.)), .49);
		float chip = 1. - smoothstep(.015, .029 + aa, abs(max(abs(q.x + .285) - .104, abs(q.y) - .224)));
		lamp = vec3(.004, .012, .021) + panel * COLOR.rgb * (.05 + chip + signal * (1.2 + .33 * sin(TIME * 3.)));
	} else if (page >= 88.) {
		float rib = 1. - smoothstep(.0, .16, abs(fract(face.y * 12.) - .5));
		lamp = mix(COLOR.rgb, vec3(1., .3, .04), 1. - abs(face.y - .5) * 2.) * (3.6 - 1.8 * rib);
	} else if (page >= 64.) {
		float id = mod(page - 64., 12.);
		vec2 copy = (vec2(mod(id, 3.), floor(id / 3.)) + clamp(face, vec2(.009), vec2(.991))) / vec2(3., 4.);
		lamp = texture(posters, copy).rgb * panel * (page >= 76. ? .49 : 1.23 * grid);
	}
	ALBEDO = lamp;
}
