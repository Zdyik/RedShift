// Impact marks, muzzle plumes and ground effects share a unit quad.
// Instance: custom = birth, life, kind, seed. Colour alpha packs the deep colour as a hue. basis x and y give the half size.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
#include "res://shaders/arsenal_fx.gdshaderinc"
uniform sampler2D jet : filter_linear_mipmap, repeat_disable;
uniform sampler2D branches : filter_linear_mipmap, repeat_disable;
uniform sampler2D receiver_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float optic = 0.;
varying flat vec4 info;
varying flat vec3 body;
varying flat vec3 deep;
varying float age;
vec3 unhue(float h) { vec3 k = abs(fract(vec3(h) + vec3(0., .6667, .3333)) * 6. - 3.) - 1.; return clamp(k, 0., 1.); }
// Relative radiant intensity, in linear space. Keep the round's own amber
// between dark oxidised fuel and the very short, near-white flash.
vec3 combustion(float heat, vec3 dye) {
	vec3 colour = mix(vec3(.044,.022,.009), vec3(.76,.073,.008), smoothstep(.02,.38,heat));
	colour = mix(colour, mix(vec3(1.86,.37,.042),dye,.23), smoothstep(.30,.69,heat));
	colour = mix(colour, vec3(3.03,1.14,.18), smoothstep(.61,.92,heat));
	return mix(colour, vec3(4.85,3.34,1.18), smoothstep(.89,1.18,heat));
}
void vertex() {
	info = INSTANCE_CUSTOM;
	age = (now - info.x) / max(abs(info.y), .001);
	body = COLOR.rgb;
	deep = unhue(fract(COLOR.a)) * floor(COLOR.a) * .1;
	vec3 o = MODEL_MATRIX[3].xyz;
	vec2 size = vec2(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz));
	if (age < 0. || age >= 1.) size = vec2(0.);
	vec3 p;
	if (info.z == 15.) {                       // Plume starts at the crown, along the actual bore.
		vec3 bore = MODEL_MATRIX[0].xyz;
		vec3 side = cross(bore, o - INV_VIEW_MATRIX[3].xyz);
		side = length(side) > .00001 ? normalize(side) : INV_VIEW_MATRIX[0].xyz;
		p = (VIEW_MATRIX * vec4(o + bore * UV.x * step(.0001, size.x) + side * VERTEX.y * size.y, 1.)).xyz;
	} else if (info.z == 9. || info.z == 17.) {
		// Basis Y carries the local buoyancy direction. Project it once per
		// vertex so rolling the camera never changes which way the fire rises.
		vec3 rise = mat3(VIEW_MATRIX) * MODEL_MATRIX[1].xyz;
		vec2 axis = length(rise.xy) > .00001 ? normalize(rise.xy) : vec2(0.,1.);
		vec2 side = vec2(axis.y,-axis.x);
		p = (VIEW_MATRIX * vec4(o,1.)).xyz;
		if (info.z == 9.) {
			float height = mix(.35 * size.y, length(rise.xy), .85) * step(.0001,size.y);
			p.xy += side * VERTEX.x * size.x + axis * ((VERTEX.y + .89) * height);
			p.z += max(rise.z,0.) * (VERTEX.y + 1.) * .57 * step(.0001,size.y);
		} else {
			float life = clamp(age,0.,1.);
			float expand = .26 + .74 * ease_out(min(1.,life * 2.64));
			p += rise * life * (.41 + .26 * info.w);
			p.xy += (side * VERTEX.x * size.x + axis * VERTEX.y * size.y) * expand;
			p.z += size.x * .16;
		}
	} else if (info.y > 0.) {                         // faces the camera
		float a = info.w * 6.2832;
		if (info.z == 6.) a = 0.;
		if (info.z == 10.) a = info.w;
		vec2 q = VERTEX.xy * size;
		q = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
		p = (VIEW_MATRIX * vec4(o, 1.)).xyz;
		p.xy += q;
		p += normalize(-p) * min(size.x * .25, length(p) * .3);
	} else p = (VIEW_MATRIX * MODEL_MATRIX * vec4(VERTEX.xy * step(.0001, size), 0., 1.)).xyz;
	VERTEX = p;
	NORMAL = vec3(0., 0., 1.);
}
void fragment() {
	vec2 p = UV * 2. - 1.;
	p.y = -p.y;
	float r = length(p), th = atan(p.y, p.x), t = clamp(age, 0., 1.), s = info.w;
	int kind = int(info.z + .5);
	float k = 0.;                              // heat: 0 nothing, 1 white heart
	float dark = 0.;
	float gain = 1.;
	vec3 tone = body, shadow_tone = deep;
	if (kind == 0) {                           // star: uneven points that stretch, then thin out
		float n = 4. + floor(s * 4.);
		float w = fract(th / 6.2832 * n + s * 7.);
		float id = floor(th / 6.2832 * n + s * 7.);
		float len = mix(.50, 1., hash11(mod(id, n) + s * 31.)) * ease_out(min(1., t * 2.6 + .35));
		float tri = 1. - abs(w - .5) * 2.;
		float edge = mix(.16, len, pow(tri, 2.4 + t * 5.)) * (1. - t * t * .5);
		float feather = texture(branches,UV).a;
		float streak = exp(-4.8*r*r/(edge*edge));
		float burn = exp(-61.*r*r);
		float dust = exp(-6.*r*r)*(1.-smoothstep(.6,.96,r));
		float peak = max(body.r,max(body.g,body.b));
		float alive = 1.-smoothstep(.02,1.,t);
		ALBEDO = (body*(.32*streak+.54*feather* dust+.089*dust)+mix(body,vec3(peak),.55)*burn*1.6)*alive;
		ALPHA = 0.;
		k = -1.;
	} else if (kind == 1) {                    // A thin, broken wave. All noise is continuous across the polar seam.
		vec2 dir = p / max(r, .001);
		float roll = vnoise2(dir * 4. + t * 1.8 + s * 52.);
		float grain = vnoise2(dir * 19. + r * 5. + s * 13.);
		float R = mix(.15, .88, ease_out(t)) + (roll - .5) * .09 + (grain - .5) * .034;
		float gap = r - R;
		float breakup = smoothstep(t * .64, .54 + t * .46, roll * .72 + grain * .28);
		float line = cut(abs(gap), .022 * (1. - t) + .003) * .54;
		float wisp = exp(-abs(gap + .049 + .14 * (1. - roll)) * 34.) * grain;
		float strength = breakup * (line + wisp * .62 + exp(-abs(gap) * 19.) * .35) * (1. - t);
		ALBEDO = tone * strength;
		ALPHA = strength * .29;
		k = -1.;
	} else if (kind == 2) {                    // soft bloom
		float g = exp(-r * r * 5.) * (1. - t) * (1. - t) * (1.-smoothstep(.75,1.,r));
		ALBEDO = soft(tone, 1.1) * g; ALPHA = 0.;
		k = -1.;
	} else if (kind == 3) {                    // shards thrown outwards
		float n = 9.;
		float q = th / 6.2832 * n + s * 9.;
		float id = floor(q);
		float h = hash11(mod(id, n) * 3.1 + s * 53.);
		float R = mix(.12, .50 + .45 * h, ease_out(t));
		vec2 l = vec2(r - R, (fract(q) - .5) * r * 6.2832 / n);
		float sz = (.10 + .15 * h) * (1. - t);
		k = clamp(1. - (abs(l.x) / (sz * 1.9) + abs(l.y) / (sz * .55)), 0., 1.) * 1.3;
		k = max(k, spot(r, .26 * (1. - t * 1.6)));
	} else if (kind == 4) {                    // squares that flicker out of order
		float n = 9. - floor(t * 4.);
		vec2 c = floor(p * n * .5 + .5);
		vec2 f = abs(fract(p * n * .5 + .5) - .5);
		float h = hash12(c + floor(t * 9.) * 3.7 + s * 71.);
		float reach = length(c) / n * 2.;
		float on = step(h, .60 - reach * .42 - t * .30) * step(reach, .24 + t * 1.2);
		k = on * step(max(f.x, f.y), .42) * mix(.46, .30, step(.25, h));
		tone = mix(body, deep * max(body.r, max(body.g, body.b)), step(.5, fract(h * 13.)));
		k = max(k, spot(max(abs(p.x), abs(p.y)), .17 * (1. - t * 1.5)));
	} else if (kind == 5) {                    // sun: broad torn petals and a few long needles, never evenly spaced
		float n = 6.;
		float q0 = th / 6.2832 * n + s * 5. + (vnoise2(vec2(th * 1.3 + s * 40., 1.)) - .5) * .5;
		float id = mod(floor(q0), n);
		float q = abs(fract(q0) - .5) * 2.;
		float h = hash11(id * 3.7 + s * 47.);
		float R = (.24 + (.34 + .36 * h) * pow(1. - q, 1.25)) * ease_out(min(1., t * 3. + .35)) * (1. - t * .30);
		k = clamp((R - r) / R * 1.5, 0., 1.) * (1. - smoothstep(.35, .95, t) * step(.40, vnoise2(p * 7. + s * 9.)));
		float m = 11.;
		float z0 = th / 6.2832 * m + s * 3.;
		float zi = mod(floor(z0), m);
		float hz = hash11(zi * 5.1 + s * 23.);
		float reach = (.42 + .58 * hz) * ease_out(min(1., t * 2.2 + .45));
		float w = abs(fract(z0) - .5) * 6.2832 / m * r;
		k = max(k, clamp(1. - w / max(.026 * (1. - r / reach) * (1. - t), .0005), 0., 1.) * step(r, reach) * step(.18, r) * step(.35, hz) * .8);
	} else if (kind == 6) {                    // Radial brake ports, cooler than the forward jet.
		float x = abs(p.x);
		float noise_ = vnoise2(vec2(x * 6. - t * 5., p.y * 3. + s * 13.));
		float y = p.y - x * (.42 * noise_ - .13);
		float gas = exp(-abs(y) * (6. + t * 8.)) * (1. - smoothstep(.21, .94, x));
		ALBEDO = body * gas * (.35 + noise_) * (1. - t);
		ALPHA = gas * .22;
		k = -1.;
	} else if (kind == 7) {                    // arcs crawling out of a point
		float f = floor(t * 7.);
		for (int i = 0; i < 5; i++) {
			float a = float(i) * 1.2566 + s * 6. + hash11(float(i) + f * 3. + s) * .9;
			vec2 d = vec2(cos(a), sin(a));
			float u = dot(p, d), v = dot(p, vec2(-d.y, d.x));
			float jag = (vnoise2(vec2(u * 7. + f * 5., float(i) * 9. + s * 30.)) - .5) * .42 * u + (vnoise2(vec2(u * 21. + f * 5., float(i) * 9.)) - .5) * .10;
			float len = .55 + .45 * hash11(float(i) * 7. + f);
			k = max(k, clamp(1. - abs(v - jag) / (.045 * (1.2 - u) * (1. - t * .6)), 0., 1.) * step(0., u) * step(u, len));
		}
		k = max(k, spot(r, .22 * (1. - t)));
	} else if (kind == 8) {                    // void: falls inwards, then opens as a dark flower
		float R = t < .32 ? mix(.95, .16, ease_out(t / .32)) : mix(.16, .78, ease_out((t - .32) / .68));
		float w = t < .32 ? .07 : .13 * (1. - t);
		float wob = (vnoise2(vec2(th * 3., t * 9. + s * 20.)) - .5) * .16;
		k = clamp(1. - abs(r - R - wob) / w, 0., 1.) * .85;
		dark = t < .32 ? 0. : cut(r, R + wob) * (1. - smoothstep(.45, 1., t)) * .9;
	} else if (kind == 9) {                    // attached flame, torn sheets and lifted wisps
		float y = .5 + .5*p.y;
		float travel = t*(1.47+.53*s);
		float bend = vnoise2(vec2(2.4*p.x+23.*s,3.7*(y-travel))) - .5;
		float x = p.x + bend*(.18+.89*y) + .14*y*sin(9.*y-12.*travel+s*31.);
		vec2 drift = vec2(x,y-travel);
		float roll = vnoise2(drift*vec2(4.1,3.8) + vec2(32.*s,bend*1.4)) - .5;
		vec2 fold = drift + vec2(roll*.21,bend*.15);
		float split = vnoise2(fold*vec2(9.3,6.2) + s*51.) - .5;
		float grain = vnoise2(fold*vec2(22.,16.) - vec2(1.6*split,travel)) - .5;
		float fine = vnoise2(drift*vec2(43.,24.)+vec2(3.*grain,-travel))-.5;
		float fuel = .655 - abs(x)*(.87+.21*y) - .81*y - .56*t*t;
		fuel += (roll*.58 + split*.48 + grain*.26 + fine*.093)*(.67+.82*y);
		// A finite pulse travels away from the fuel. Break the attachment
		// before the tip fades so it cannot retract into the impact point.
		float root = y - (.52-.43*roll-.28*split)*pow(t,4.) + .045*grain;
		fuel -= max(0.,y-.13-travel*1.6)*2.9 + max(0.,.117-root)*2.8;
		float aa = clamp(fwidth(fuel)*.6,.014,.11);
		float alive = smoothstep(-.014,.07,root) * (1.-smoothstep(.73,1.,t));
		alive *= 1.-smoothstep(.82,.995,max(abs(p.x),y));
		float opacity = smoothstep(-.055-aa,.092+aa,fuel) * alive;
		float heat = .28+fuel*.93+split*.42+grain*.30+fine*.18+.21*(1.-smoothstep(.04,.3,t))-.29*t;
		ALBEDO = combustion(heat,body)*opacity;
		ALPHA = opacity * .89;
		k = -1.;
	} else if (kind == 10) {                   // The cut opens along the swing, splits and cools.
		float u = p.x / (.40 + .60 * ease_out(min(1., t * 3.)));
		float w = max(0., 1. - u * u) * (1. - t);
		float y = p.y - .023 * u * u;
		float cut_at = (.015 + .055 * t) * w;
		float front = cut(abs(y), .024 * w) * w;
		float echo = cut(abs(y + cut_at * 2.8), .007 * w) * w * smoothstep(-.2, .5, u + t);
		float slit = exp(-abs(y - cut_at) * 37.) * w;
		ALBEDO = body * (front * .5 + echo * .6 + slit * .22) + vec3(1.7 * front * (1. - t));
		ALPHA = cut(abs(y + cut_at), cut_at) * w * .68;
		k = -1.;
	} else if (kind == 11) {                   // four thin points for a critical hit
		float a = clamp(1. - abs(p.y) / (.050 * (1. - abs(p.x)) * (1. - t) + .001), 0., 1.) * step(abs(p.x), 1.);
		float b = clamp(1. - abs(p.x) / (.050 * (1. - abs(p.y)) * (1. - t) + .001), 0., 1.) * step(abs(p.y), 1.);
		k = max(max(a, b), spot(r, .20 * (1. - t)));
	} else if (kind == 12) {                   // prism: three offset rings
		for (int i = 0; i < 3; i++) {
			vec2 c = vec2(cos(float(i) * 2.0944 + s * 6.), sin(float(i) * 2.0944 + s * 6.)) * .10 * t;
			float R = mix(.18, .80, ease_out(t)), w = .10 * (1. - t);
			float v = clamp(1. - abs(length(p - c) - R) / w, 0., 1.);
			vec3 h = i == 0 ? vec3(.18, .85, 1.) : (i == 1 ? vec3(.62, .38, 1.) : vec3(1., .34, .60));
			tone = v > k ? h * max(body.r, max(body.g, body.b)) : tone;
			k = max(k, v * .5);
		}
		k = max(k, spot(r, .24 * (1. - t * 1.4)));
	} else if (kind == 13) {                   // wind: arcs turning round the bore
		float q = th + r * 3.2 - t * 9. + s * 6.;
		float arm = pow(abs(cos(q * 1.5)), 10.);
		k = arm * step(.16, r) * step(r, ease_out(min(1., t * 2.4 + .25))) * (1. - t) * .75;
		k = max(k, spot(r, .24 * (1. - t)));
	} else if (kind == 15) {                   // Expanding gas, with hot filaments peeled off the sides.
		float x = UV.x;
		float shear = vnoise2(vec2(x * 5. - t * 5., p.y * 3. + s * 54.));
		float eddy = vnoise2(vec2(x * 10. - t * 7., p.y * 9. + s * 13.));
		float jet_length = min(1., .58 + t * 2.) * (1. - t * t * .74);
		float h = x / jet_length;
		float w = (.15 + (.56 + .25 * shear) * sin(3.14 * sqrt(min(1., h)))) * (1. - t * .55);
		float dist = abs(p.y + (shear - .5) * .46 * x) / w;
		float fuel = 1. - h - dist * .72 + (eddy - .5) * (.24 + h * .48);
		float tongue = smoothstep(-.25, .64, fuel) * (1. - smoothstep(.72, 1., h));
		float stream = exp(-abs(dist - .83) * 11.) * smoothstep(.33, .77, eddy) * (1. - x);
		float life = (1. - t) * (1. - t);
		ALBEDO = (mix(deep * .65, body, tongue) * (tongue + stream) + vec3(1.7) * smoothstep(.54, .93, fuel)) * life;
		ALPHA = tongue * life * .38;
		k = -1.;
	} else if (kind == 16) {                   // A cold shear folds back on itself at contact.
		float radius = .28 - .20 * smoothstep(.04, .34, t) + .60 * smoothstep(.34, 1., t);
		float spin = th * 2. + r * 10. + t * 7.;
		float w = .035 + .024 * cos(spin);
		float edge = abs(radius + w * cos(spin) - r);
		float curl = exp(-edge * 32.) * (.62 + .38 * sin(spin * 2.));
		float needle = exp(-abs(p.y + p.x * .56) * 75.) * (1. - smoothstep(.1, .83, r));
		float fade = 1. - smoothstep(.25, .95, t);
		ALBEDO = (body * (curl + .6 * needle) + vec3(1.4 * needle)) * fade;
		ALPHA = cut(r, radius) * fade * .87;
		k = -1.;
	} else if (kind == 14) {                   // Split pressure front and radial jets of ground debris.
		float R = .06 + .83 * ease_out(t);
		vec2 dir = p / max(r, .001);
		float rough = vnoise2(dir * 9. + s * 19.) - .5;
		float grit = vnoise2(dir * 19. + p * 7. - t * 5.);
		float rock = vnoise2(p * 21. + s * 18.);
		float gap = R * (1. + rough * .29 + grit * .06) - r + (rock - .5)*.065;
		float breaker = exp(-abs(gap) * 58.) * (.22 + grit);
		float wake = exp(-abs(gap - .09 - rough * .22) * 26.) * smoothstep(.4, .9, grit);
		float jets = smoothstep(.54, .85, grit) * (1. - smoothstep(.0, .13, abs(gap - .11)));
		float fade = (1. - t) * smoothstep(0., .16, r) * smoothstep(.22, .73, rock*.73 + grit*.27);
		ALBEDO = body * (breaker * .62 + wake * .4 + jets * .26) * fade;
		ALPHA = clamp((wake + breaker + jets) * fade, 0., .7);
		k = -1.;
	} else if (kind == 18) {                   // gravity well, rings drawn to the middle
		float R = fract(r * 2.6 + t * 2.2 + s);
		k = clamp(1. - abs(R - .5) / .16, 0., 1.) * (1. - r) * (1. - t) * smoothstep(0., .2, r);
		k = max(k, spot(r, .20 * (1. - t)));
	} else if (kind == 19) {                   // rail coils: opposed arcs and falling sparks
		float spin = th - s * (1.8 + 3.5 * s);
		float band = abs(r - (.63 - .22 * s));
		float aa = max(fwidth(r), .006);
		float pair = smoothstep(.32, .95, abs(cos(spin)));
		float arc = (1. - smoothstep(.008, .034 + aa, band)) * pair;
		float lane = (th + 3.14159) * 1.90986;
		float h = hash11(floor(lane) + 11.);
		float fall = fract(h + s * (1.2 + 1.6 * h));
		float x = (fract(lane) - .5) * r;
		float y = r - (.94 - .80 * fall);
		float spark = max(0., 1. - length(vec2(x * 33., y * 7.))) * sin(fall * 3.14159);
		k = max(arc * .62, spark * 1.45);
		k = max(k, spot(r, .055 + s * s * .13));
		gain = smoothstep(.0, .18, s) * (.58 + .54 * s);
	} else if (kind == 20) {                   // perfect deflection: two opposed crescents peel apart
		float open = ease_out(t);
		float sweep = sin(th - 1.55 * open);
		float band = abs(r - (.24 + .61 * open) + .11 * abs(sweep));
		float w = (.02 + .087 * abs(sweep)) * (1. - t);
		k = (1. - smoothstep(.0, w + fwidth(r), band)) * smoothstep(.20, .80, abs(sweep));
		if (sweep < 0.) { tone = vec3(.26, 1.86, 2.86); shadow_tone = vec3(.02,.28,.93); }
		gain = 1. - smoothstep(.4, 1., t);
	} else if (kind == 21) {                   // a broken pressure front skimming the deck
		float a = (th + 3.14159) * 2.22817;
		float h = hash11(floor(a) + floor(s * 71.));
		float front = ease_out(min(1., t * 1.8)) * (.74 + .23 * h);
		float edge = front - r - .06 * abs(fract(a) - .5);
		float aa = max(fwidth(r), .003);
		float blade = (1. - smoothstep(.0, .014 + aa, abs(edge))) * smoothstep(.05, .38, fract(a));
		float line = abs(fract(a) - .5 + .25 * sin(r * 6. + h * 5.));
		float fan = spot(line * r, .029) * smoothstep(.0, .10, edge) * (1. - smoothstep(.10, .53, edge));
		k = max(blade * .72, fan * .55) * smoothstep(.02,.15,r);
		gain = 1. - smoothstep(.15, .92, t);
	} else if (kind == 22) {                   // charge rings locked around the hammer
		float phase = fract(th / 6.283185 * 3. + s * .33);
		float aa = max(fwidth(r), .006);
		float ring = 1. - smoothstep(.012, .041 + aa, abs(r - .84));
		float trim = 1. - smoothstep(.004, .016 + aa, abs(r - .68));
		k = max(ring * (.36 + .56 * phase) * step(.16,phase), trim * step(.66,phase) * .52);
		gain = .80 + .19 * sin(now * 12. + s);
	} else if (kind == 23) {                  // maul jets
		float y = p.y * .5 + .5;
		float jet_x = p.x + sin(now * 47. - y * 8.) * .08 * y;
		float heat = texture(jet, vec2(jet_x * .5 + .5, 1. - y)).a;
		k = max(heat, spot(abs(jet_x), (1. - y) * .65) * (1. - y)) * smoothstep(.04,.18,y);
		gain = s;
	} else {                                   // expanding fronts roll over cooler, sooty pockets
		float lift = t*(.84+s*.37);
		vec2 q = p + vec2(36.*s,-lift);
		float roll = vnoise2(q*2.34)-.5;
		float bend = vnoise2(q*2.93+vec2(roll*1.7,12.2))-.5;
		q += vec2(bend,-roll)*.23;
		float fold = vnoise2(q*5.3 + p*t*.91)-.5;
		q += vec2(fold,bend)*.089;
		float grain = vnoise2(q*13.4 - lift*2.7)-.5;
		float tendril = vnoise2((q+p*.36)*27.+grain*1.38)-.5;
		float density = .73 - r + roll*.47 + fold*.35 + grain*.21 + tendril*.12;
		float front = 1.-smoothstep(.012,.18,abs(fold + .38*grain + .16*tendril));
		float heat = .47 + density*.74 + bend*.85 + grain*.56 + tendril*.42;
		heat += .29*front - t*1.05 - .33*smoothstep(.42,.78,t);
		// Overlapping delayed lobes must not each re-ignite the white core.
		// Compress just their hottest knots, keeping detail below the knee.
		float excess = max(0.,heat-.68);
		heat = min(.68,heat)+excess/(1.+2.43*excess);
		heat += .17*(1.-smoothstep(.012,.13,t));
		float smoke = smoothstep(-.025,.14,density)*(1.-smoothstep(.54,1.,t));
		smoke *= 1.-smoothstep(.84,.998,max(abs(p.x),abs(p.y)));
		float z = textureLod(receiver_depth,SCREEN_UV,0.).r;
		vec4 hit = INV_PROJECTION_MATRIX * vec4(SCREEN_UV*2.-1.,z,1.);
		float gap = -hit.z/max(.00001,hit.w)+VERTEX.z;
		smoke *= smoothstep(0.,.31+.19*roll,gap);
		vec3 soot = vec3(.063,.053,.048)*(.84+fold*.69+grain*.47);
		float burning = smoothstep(-.08,.27,heat);
		float alpha = smoke*mix(.53,.94,burning);
		ALBEDO = mix(soot,combustion(heat,body),burning)*alpha;
		ALPHA = alpha;
		k = -1.;
	}
	if (k >= 0.) {
		float on = smoothstep(.02, .10, k);
		ALBEDO = soft(hot(tone, shadow_tone * max(tone.r, max(tone.g, tone.b)) * .55, k), 2.1) * on * gain;
		ALPHA = clamp(max(dark, on * .35), 0., 1.);
	}
	if (optic > .0) {
		float radius = length((SCREEN_UV - .5) * VIEWPORT_SIZE) / VIEWPORT_SIZE.y;
		float lens = smoothstep(.012, .065, radius);
		float transmission = 1. - optic * (1. - lens) * (-VERTEX.z < 1. ? .94 : .68);
		ALBEDO *= transmission;
		ALPHA *= transmission;
	}
}
