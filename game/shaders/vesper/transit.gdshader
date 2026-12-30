shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
uniform sampler2D patina : filter_linear_mipmap, repeat_enable;
uniform sampler2D brushing : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D roof_ink : filter_linear_mipmap_anisotropic, repeat_disable;

// Vehicle paint is stored in sRGB. The forge packs roughness, metal,
// emission / 12 and the surface family into one additional vertex channel.
varying vec3 paint;
varying vec3 finish;
varying vec3 local;
varying vec3 axis;
varying vec3 eye;
varying flat int family;
varying flat float carriage;

void vertex() {
	family = int(CUSTOM0.w * 32.0 + 0.5);
	paint = pow(family == 14 ? INSTANCE_CUSTOM.rgb : COLOR.rgb, vec3(2.2));
	finish = CUSTOM0.xyz;
	local = VERTEX;
	axis = NORMAL;
	eye = transpose(mat3(MODELVIEW_MATRIX)) * -(MODELVIEW_MATRIX * vec4(VERTEX,1.)).xyz;
	carriage = INSTANCE_CUSTOM.a;
}

// Distances on the saloon interior are in metres. The far wall, riders
// and overhead grips each sit at a different depth behind the glazing.
float stroke(vec2 p, vec2 a, vec2 b, float radius) {
	vec2 u = b-a;
	return length(p-a-u*clamp(dot(p-a,u)/dot(u,u),0.,1.))-radius;
}

vec3 saloon(vec2 p, vec2 slope, float blur, vec3 light) {
	vec2 far_side = p-slope*1.57;
	vec2 aperture = vec2((fract(far_side.x*.47)-.5)*2.128,far_side.y-.579);
	float reveal = length(max(abs(aperture)-vec2(.804,.379),0.))-.137;
	float far_glass = 1.-smoothstep(-.014,.024+blur,reveal);
	float ceiling = smoothstep(1.11,1.47,far_side.y);
	float cove = abs(p.y - .72*slope.y - 1.335);
	vec3 room = light * mix(.72,.31,ceiling);
	room *= mix(vec3(1.),vec3(.172,.29,.424),far_glass);
	room += vec3(.052,.21,.37)*far_glass*exp(-abs(aperture.y-.24)*36.);
	room += light * (.58*exp(-cove*9.)+.81*(1.-smoothstep(.033,.042+blur,cove)));

	// Stagger profiles, stance and bags so that the view never repeats
	// across a window seam. An occasional commuter holds the overhead rail.
	vec2 q = p-slope*.554;
	float row = q.x*1.286+carriage;
	vec3 seeds = fract(sin(floor(row)*vec3(39.511,5.376,18.473)+carriage*6.21)*vec3(951.2,591.7,378.2));
	float face = sign(seeds.x-.5);
	float standing = step(.48,seeds.y);
	q.x = (fract(row)-.5)/1.286 + (seeds.z-.5)*.143;
	q.x *= face;
	float height = .337+standing*.466+seeds.z*.162;
	q.y -= height;
	float lean = .013+.047*seeds.x;
	vec2 head = q-vec2(lean,0.);
	float skull = length(head*vec2(1.04,.787))-.101;
	float nose = stroke(head,vec2(.068,.026),vec2(.105,-.025),.014);
	float hair = length((head+vec2(.021,-.036))*vec2(.943,.922))-.096-seeds.x*.015;
	hair = min(hair,stroke(head,vec2(-.085,.029),vec2(-.099,-.045-seeds.x*.216),.044*seeds.x));
	float neck = stroke(q,vec2(lean,-.058),vec2(.004,-.17),.062);
	float coat = length(vec2(q.x-.01*q.y,max(0.,q.y+.294)*1.492))-.186-.043*seeds.z;
	float bag = stroke(q,vec2(-.135,-.272),vec2(-.197,-.53),.084*step(.45,seeds.x));
	float reaching = step(.767,seeds.y);
	float texting = step(.512,seeds.z)*(1.-reaching);
	vec2 elbow = vec2(.167+.063*reaching,mix(-.49,-.012,reaching));
	vec2 hand = mix(vec2(.151,-.708),vec2(.274,-.227),texting);
	hand = mix(hand,vec2(.254,1.221-height),reaching);
	float arm = min(stroke(q,vec2(.125,-.24),elbow,.073),stroke(q,elbow,hand,.054));
	float phone = stroke(q,vec2(.275,-.241),vec2(.296,-.109),.015);
	arm = min(arm,phone+1.-texting);
	float upper = min(neck,min(nose,min(hair,skull)));
	float body = min(min(coat,bag),arm);
	float shape = min(upper,body);
	float shade = (1.-smoothstep(-.009,.006+blur,shape))*step(.225,seeds.x);
	vec3 fabric = mix(vec3(.018,.026,.041),vec3(.097,.143,.194),seeds.y);
	fabric = mix(fabric,vec3(.147,.087,.061),step(skull,min(hair,min(neck,body))));
	fabric += light*(.026+.16*exp(-abs(shape)*51.));
	fabric += vec3(.03,.22,.41)*texting*exp(-abs(phone)*57.);
	room = mix(room,fabric,shade);

	vec2 pole = p-slope*.286;
	float tube = abs(fract(pole.x*.616)-.5)*1.623;
	float bar = min(tube,abs(pole.y-1.219));
	vec2 handle = vec2((fract(pole.x*1.848)-.5)*.541,pole.y-1.018);
	float loop = min(abs(length(handle)-.068),stroke(handle,vec2(0.,.071),vec2(0.,.201),.002));
	float strap = 1.-smoothstep(.009,.014+blur,loop);
	room = mix(room,vec3(.33,.128,.03),.94*strap);
	float rail = 1.-smoothstep(.013,.021+blur,bar);
	room = mix(room,vec3(.046,.088,.133)+vec3(.369,.285,.176)*exp(-tube*93.),rail);
	float bench = p.y-slope.y*.179+pow(abs(fract(p.x*1.286)-.5),4.);
	return mix(vec3(.037,.057,.096),room,smoothstep(.086,.135+blur,bench));
}

void fragment() {
	vec3 glow = paint * finish.b * 12.0;
	float coast = min(1.0, fwidth(local.x) + fwidth(local.y) + fwidth(local.z));
	float edge = min(UV2.x - abs(UV.x), UV2.y - abs(UV.y));
	float bevel = 1.0 - smoothstep(0.0, 0.018 + coast * 0.4, edge);
	vec3 spec = vec3(0.0);
	float fine = 1.0-smoothstep(.016,.127,coast);
	vec2 chart = local_chart(local,axis)*.66;
	float grain = texture(patina,chart).r-.66;
	float metal = finish.g;
	float rough = finish.r;
	bool glazing = family == 6 || family == 15;
	if (glazing || family == 14 || finish.g > 0.2) {
		float weight = (glazing ? .025 : .213)*fine;
		NORMAL = relief_normal(VERTEX,NORMAL,chart,texture(brushing,chart).xy,weight);
		rough += weight*grain;
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
		vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float fresnel = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.8);
		vec3 city = night_reflection(ray,world,rough);
		spec = city * (.147 + .48*fresnel + .061*bevel*fine) * (glazing ? 1.0 : metal);
	}
	if (family == 15) {
		vec2 slope = clamp(eye.xy / max(.1,abs(eye.z)),vec2(-1.26,-.92),vec2(1.26,.92));
		vec2 p = vec2(local.x,UV.y+UV2.y);
		// A simpler far shell takes over once riders are smaller than a pixel.
		glow = mix(saloon(p,slope,coast*.42,glow),glow*.46,smoothstep(.12,.32,coast));
		glow = mix(glow,vec3(.029,.068,.102),.092+bevel*.58);
	}
	if (family == 2) glow *= mix(0.16, 1.0, step(0.80, fract(TIME * 1.55 + carriage)));
	ALBEDO = family==15 ? vec3(.012,.027,.051) : paint*(1.+fine*grain*.31);
	ROUGHNESS = filtered_roughness(rough,NORMAL);
	METALLIC = metal;
	CLEARCOAT = .41*metal;
	CLEARCOAT_ROUGHNESS = .14;
	if (family == 3) {
		vec2 page = UV/UV2*vec2(.5,-.5)+.5;
		float wear = texture(patina,local.xy*vec2(4.,1.3)+carriage).r;
		float loss = smoothstep(.41,.87,1.-wear)*fine;
		float mask = texture(roof_ink,page).a*(1.-loss*.21);
		float fresnel = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
		ALBEDO = mix(ALBEDO*.43,vec3(.016,.012,.01),mask);
		ROUGHNESS = .271+loss*.3+fine*grain*.16;
		CLEARCOAT = .37;
		glow *= (1.-mask*.978)*(1.-.42*bevel-.14*loss)*(1.-.53*fresnel);
	}
	if (family == 12) {
		// Flush induction pad. A dark, soft footprint anchors the idle taxi.
		vec2 p = abs(local.xz);
		float stripe = 1.0 - smoothstep(0.105, 0.15, abs(fract((local.x + local.z) * 2.8) - 0.5));
		float safety = stripe * smoothstep(1.22, 1.26, p.x) * (1.0 - smoothstep(1.41, 1.44, p.x));
		float rail = 1.0 - smoothstep(0.019, 0.035, abs(p.x - 1.173));
		float shell = 1.0 - smoothstep(0.012, 0.038, abs(abs(UV.y) - 3.25));
		float seams = 1.0 - smoothstep(0.008, 0.016, abs(fract(local.z * 1.8) - 0.5));
		float shade = smoothstep(0.77, 1.24, max(p.x * 0.86, p.y * 0.415));
		ALBEDO = mix(vec3(0.019, 0.039, 0.051), vec3(0.81, 0.39, 0.039), max(safety, shell));
		ALBEDO *= (0.17 + 0.83 * shade) * (1.0 - 0.73 * seams) * (.91 + .65*grain);
		NORMAL = relief_normal(VERTEX,NORMAL,chart,texture(brushing,chart).xy,.39);
		ROUGHNESS = clamp(.32 + .47*grain + .11*seams,.17,.83);
		glow = vec3(0.07, 0.61, 0.79) * rail * (1.0 - smoothstep(2.57, 2.61, p.y));
		glow += vec3(0.17, 0.022, 0.004) * exp(-5.8 * abs(local.z - 2.44) - 0.72 * p.x);
		glow += vec3(0.092, 0.044, 0.002) * max(safety, shell);
	}
	EMISSION = glow + spec + paint * 0.045;
}
