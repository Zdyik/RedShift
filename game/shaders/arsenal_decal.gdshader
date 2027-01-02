// What a hit leaves behind. The rim starts at the colour of the round and cools.
shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never;
#include "res://shaders/arsenal_fx.gdshaderinc"
uniform sampler2D scorch : filter_linear_mipmap, repeat_disable;
varying flat vec4 info;
varying flat vec4 tint;
varying float age;
// The pavement is a few centimetres above its collision shell in some
// streets. Reconstruct the struck surface and reject gaps and risers.
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying flat vec3 origin;
varying flat vec3 axis_x;
varying flat vec3 axis_y;
varying flat vec3 axis_n;

// Distance to a hammered bevel with a clipped corner, in impact coordinates.
float face_distance(vec2 p) {
	vec2 v=abs(p);
	return max(max(v.x-.21,v.y-.16),dot(v,vec2(.7071))-.224);
}

// Nearest two aggregate faces define the broken seam. A small second
// field eats through a few of the faces, letting branches stop inside
// the pavement without ending them all on one circumference.
vec4 fracture(vec2 p, float s, float load_, vec3 dust, out float height) {
	vec2 id = vec2(61.*s,11.*s);
	float coarse = vnoise2(p*8.4+id);
	float fine = vnoise2(p*34.+id);
	float grit = vnoise2(p*119.+id);
	float noise = (coarse-.5)*.076 + (fine-.5)*.029 + (grit-.5)*.009;
	vec2 split = p+vec2(noise,.023*(fine-.5)+.013*(grit-.5));
	vec3 stones = voronoi2(split*4.75+id);
	vec3 chips = voronoi2(split*14.7-id);
	float r = length(p)+.125*(coarse-.5);
	float dist = face_distance(p*(1.+.14*load_)) + noise + (chips.z-.5)*.068;
	float bowl = 1.-smoothstep(-.16,.071,dist);
	float crush = 1.-smoothstep(-.04,.076,dist);
	float broken = (1.-smoothstep(.02,.19,dist))*(.28+.72*chips.z);
	float gap = stones.y-stones.x;
	float line = chips.y-chips.x;
	float field = 1.-smoothstep(.31,.85+.11*load_,r+.20*(stones.z-.46)+.31*(coarse-.5));
	float seam = cut(gap,.020+.036*field)*field;
	float branch = cut(line,.074)*(1.-smoothstep(.19,.59,r+.26*(chips.z-.52)))*smoothstep(.19,.66,coarse);
	float cracks = max(seam,branch*.88);
	float edge = (1.-smoothstep(.035,.17,gap))*field*(1.-seam);
	float chipside = smoothstep(-.057,.013,dist)*(1.-smoothstep(.013,.095,dist))*(.45+.55*chips.z);
	float powder = smoothstep(.45,.76,grit*.51+fine*.49)*field;
	float light = .34+.34*chips.z+.27*(grit-.5);
	vec3 stone = dust*light;
	vec3 base = mix(stone*.49,stone*.095,bowl);
	base += stone*(.20*chipside+.215*edge+.14*powder);
	base = mix(base,vec3(.007,.006,.005),cracks*.96);
	height = -.034*bowl-.006*cracks+.006*chipside+.005*broken*(chips.z-.5)+.0014*edge+.00082*grit;
	float cover = max(max(.91*crush,.67*broken),max(cracks,.52*edge));
	cover = max(cover,powder*.25);
	return vec4(base,cover);
}

vec4 pressed(vec2 p, float s, vec3 dust, bool plate, out float height) {
	vec2 id = vec2(29.,43.)*s;
	float grain = vnoise2(p*52.+id);
	float rough = vnoise2(p*12.+id);
	float grit = vnoise2(p*132.+id);
	float d = face_distance(p*.71)+(.028*grain+.064*rough-.046)*(plate?.43:1.5);
	float well = 1.-smoothstep(-.17,.078,d);
	float lip = smoothstep(-.094,.012,d)*(1.-smoothstep(.012,.093,d));
	float dirt = smoothstep(.37,.89,grain*.66+grit*.34);
	float wear = vnoise2(vec2(p.x*92.,p.y*4.)+id);
	float cuts = smoothstep(.54,.83,wear)*smoothstep(-.45,.06,p.y)*(1.-smoothstep(.17,.63,p.y));
	cuts *= 1.-smoothstep(.1,.31,abs(p.x+.053*rough));
	float rim = lip*(.32+rough*.65+grain*.29);
	if (plate) {
		height = -.042*well+.008*rim-.002*cuts;
		vec3 colour = dust*(.19+.86*rim+cuts*.82+.12*grit);
		return vec4(colour,max(max(.69*well,.89*rim),.76*cuts));
	}
	height = -.046*well+.017*rim+.004*grain+.002*grit;
	vec3 colour = dust*(.39+.52*rim+.35*grain-.23*well);
	return vec4(colour,max(.61*well,.78*rim)*(.58+.42*dirt));
}

void vertex() {
	info = INSTANCE_CUSTOM;
	tint = COLOR;
	age = now - info.x;
	// Only hammer imprints project onto the depth buffer. The beam pit uses the hit plane.
	if (info.z > 5.5 && info.z < 8.5) {
		origin = MODELVIEW_MATRIX[3].xyz;
		axis_x = MODELVIEW_MATRIX[0].xyz;
		axis_y = MODELVIEW_MATRIX[1].xyz;
		axis_x /= max(.0001,dot(axis_x,axis_x));
		axis_y /= max(.0001,dot(axis_y,axis_y));
		axis_n = normalize(MODELVIEW_MATRIX[2].xyz);
		VERTEX.xy *= 1.33;
		VERTEX.z = .132;
	}
	if (age < 0. || age > info.y) VERTEX = vec3(0.);
}
void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p), th = atan(p.y, p.x), s = info.w;
	float left = clamp((info.y - age) / 1.5, 0., 1.);
	int kind = int(info.z + .5);
	float warm = exp(-age * (kind == 1 || kind == 4 ? 1.1 : 2.6));
	float a = 0., lit = 0.;
	vec3 base = vec3(.018, .019, .021);
	vec3 tint_heat = vec3(0.);
	float roughness = .82;
	SPECULAR = kind==6 || kind==8 ? .14 : .5;
	float metallic = 0.;
	float edge = (vnoise2(vec2(th * 3. + s * 50., s * 9.)) - .5);
	if (kind == 0) {                            // bullet hole with a spalled lip
		float R = .20 + edge * .06;
		float core = cut(r, R);
		float lip = clamp(1. - abs(r - R - .07) / .09, 0., 1.);
		float crack = pow(abs(cos(th * 3.5 + s * 20. + edge * 3.)), 30.) * smoothstep(.95, .25, r);
		a = max(core, max(lip * .75, max(crack * .7, exp(-r * r * 7.) * .55))) * smoothstep(1., .85, r);
		base = mix(base, vec3(.42, .43, .44), lip * .55);
		lit = clamp(1. - abs(r - R) / .13, 0., 1.) * warm + core * warm * .5;
	} else if (kind == 1) {                     // blast scorch
		float ray = texture(scorch, UV).a;
		a = max(ray * .92, exp(-r * r * 6.) * .68);
		float coal = vnoise2(p * 9. + s * 9.)*.67 + vnoise2(p * 38. - s * 24.)*.33;
		float bed = 1.-smoothstep(.15,.75,r+.29*(coal-.5));
		lit = bed * warm * (.26 + 1.8*smoothstep(.39,.82,coal-.092*age));
		roughness = mix(.91,.53,bed*coal*warm);
	} else if (kind == 2) {                     // blade score
		float w = .075 * (1. - p.x * p.x) + edge * .01;
		a = cut(abs(p.y), w) * step(abs(p.x), .97);
		lit = clamp(1. - abs(p.y) / (w * 1.3), 0., 1.) * warm * 1.4;
	} else if (kind == 3) {                     // crater with radiating cracks
		float v = 1.;
		for (int i = 0; i < 7; i++) {
			float q = (float(i) + hash11(float(i) + s * 30.)) * .8976;
			vec2 d = vec2(cos(q), sin(q));
			float u = dot(p, d), n = dot(p, vec2(-d.y, d.x)) + (vnoise2(vec2(u * 6. + s * 20., float(i) * 5.)) - .5) * .30 * u;
			v = min(v, abs(n) / max(.030 * (1.05 - u), .0008) + step(u, .04) * 9. + step(.62 + .36 * hash11(float(i) * 3. + s), u) * 9.);
		}
		float crack = clamp(1.3 - v, 0., 1.);
		float grit = vnoise2(p * 13. + s * 7.);
		float dent = 1. - smoothstep(.12, .42, r + edge * .21 + (grit - .5) * .24);
		crack *= (1. - smoothstep(.86, .99, r)) * (.53 + .47 * grit);
		float front = ease_out(min(age * 4.8, 1.)) * 1.08;
		float crushed = texture(scorch, UV).a;
		a = max(crack, max(dent * .68, crushed * .81)) * (1. - smoothstep(front, front + .10, r));
		float heat = exp(-max(0., front - r) * 5.) + .53 * exp(-age * 2.4);
		lit = max(crack, crushed * .36) * heat * exp(-age * .87);
	} else if (kind == 4) {                     // molten splash
		float n = vnoise2(p * 3.4 + s * 40.) * .6 + vnoise2(p * 8. + s * 17.) * .4;
		float grit = vnoise2(p*26.+s*9.);
		float dist = r-(n-.5)*.57-(grit-.5)*.115;
		float blob = 1.-smoothstep(.32,.48,dist);
		float lip = 1.-smoothstep(.012,.106,abs(dist-.39));
		float slag = smoothstep(.38,.65,n*.58+grit*.42-.083*age);
		float soot = (1.-smoothstep(.39,.83,dist))*(.16+.56*grit);
		a = max(soot,max(.96*blob,.8*lip))*(1.-smoothstep(.87,.99,r));
		base = mix(vec3(.022,.017,.016),vec3(.22,.187,.16),lip*(.23+.72*grit));
		lit = blob * warm * (.11+.72*n)*(.5+.72*grit)+lip*slag*exp(-age*.78)*.97;
		tint_heat = vec3(2.86,1.54,.46)*blob*exp(-age*8.)*grit;
		roughness = mix(.86,.28,lip*.74+blob*warm*.26);
		metallic = lip*.57;
	} else if (kind == 9) {                        // beam cut in a solid surface
		float grit=vnoise2(p*12.3+s*5.1);
		float dist=r+.059*(grit-.5)+.056*edge;
		float pit=1.-smoothstep(.056,.145,dist);
		float rim=exp2(-pow(abs(dist-.169)*12.,2.));
		float slag=texture(scorch,UV).a;
		float temper=(.4+.6*grit)*exp2(-6.5*r*r);
		a=max(pit,max(.95*rim,max(.81*slag,.71*temper)));
		base=mix(vec3(.011,.013,.016),vec3(.183,.133,.094),rim*grit);
		lit=(pit*3.7+rim*1.43)*exp2(-age*19.);
		tint_heat=vec3(3.7,1.24,.23)*exp2(-age*5.3)*(rim*.78+temper*.39);
	} else if (kind == 5) {                     // squares that switch off
		vec2 c = floor(p * 5.);
		float h = hash12(c + s * 60.);
		float on = step(h, .85 - length(c + .5) * .17) * step(age, .3 + h * 1.9);
		a = on * .75 + exp(-r * r * 9.) * .5 * smoothstep(1., .8, r);
		lit = on * (.55 + .45 * step(.5, fract(h * 9. + age * 6.)));
	} else {
		float z = texture(scene_depth,SCREEN_UV).r;
		vec4 scene = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
		vec3 receiver = scene.xyz / max(scene.w,.00001);
		vec3 q = receiver - origin;
		vec2 uv = vec2(dot(q,axis_x),dot(q,axis_y));
		float gap = dot(q,axis_n);
		float mask = smoothstep(-.041,-.012,gap)*(1.-smoothstep(.104,.127,gap));
		vec3 surface = cross(dFdx(receiver),dFdy(receiver));
		mask *= smoothstep(.62,.93,abs(dot(surface,axis_n))/max(length(surface),.0000001));
		float height;
		vec4 imprint;
		if (kind == 6) {
			imprint = fracture(uv,s,tint.a,tint.rgb,height);
		} else {
			imprint = pressed(uv,s,tint.rgb,kind==7,height);
			if (kind == 7) { metallic=.64; roughness=.39; }
		}
		float falloff = 1.-smoothstep(.81,.996,length(uv));
		base = imprint.rgb;
		a = imprint.a * mask * falloff;
		NORMAL = bump_dd(VERTEX,axis_n,height,.63);
	}
	ALBEDO = base;
	METALLIC = metallic;
	ROUGHNESS = roughness;
	EMISSION = tint.rgb * lit * 2.2 + tint_heat;
	ALPHA = clamp(a * left, 0., 1.);
}
