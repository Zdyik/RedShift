shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Shared topcoat for the swept planes, shell and drive housings.
// 0 nacre, 1 smoked canopy, 2 titanium, 3 recessed trim.
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
uniform int finish = 0;
uniform bool hull = false;
uniform bool foil = false;
uniform sampler2D insignia : source_color, filter_linear_mipmap, repeat_disable;
// Positions in metres in the stationary dock. One transform for every
// coating, including the rotating blades, set once when the ship spawns.
uniform mat4 world_to_bay = mat4(1.0);
uniform bool relay = false;
uniform bool bay_coat = false;
varying vec3 object_axis;
varying vec3 local_pos;
varying vec3 bay_pos;
varying vec3 ax;
varying vec3 ay;
varying vec3 az;

void vertex() {
	local_pos = VERTEX;
	object_axis = NORMAL;
	bay_pos = (world_to_bay * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	mat4 mv = VIEW_MATRIX * MODEL_MATRIX;
	ax = normalize(mv[0].xyz);
	ay = normalize(mv[1].xyz);
	az = normalize(mv[2].xyz);
}

float inlay(float d, float width) {
	float aa = max(fwidth(d), 0.001);
	return 1.0 - smoothstep(width - 0.5*aa, width + 0.5*aa, abs(d));
}

// Analytic highlights from the gantries, ceiling panels and pad markings.
// Distances use the relay's own panel pitch. Broaden the source for brushed metal.
vec3 bay_light(vec3 p, vec3 r, float blur) {
	float tunnel = smoothstep(626.0, 678.0, p.z);
	float ht = mix(-76., -111., tunnel);
	vec3 top = p + r * ((ht - p.y) / max(r.y, .05));
	vec2 grid = abs(mod(top.xz - vec2(0., 215.), vec2(70., 40.)) - vec2(35., 20.));
	float width = 1.8 + blur * 7.;
	float panel = (1. - smoothstep(25. - width, 25. + width, grid.x)) *
			(1. - smoothstep(10. - width, 10. + width, grid.y));
	float lamp = 1. - smoothstep(1.0, 3.5 + blur * 3., abs(mod(top.z - 847., 12.) - 6.));
	float ceiling = smoothstep(0.1, .58, r.y) * (1. - smoothstep(135., 161., abs(top.x)));
	ceiling *= smoothstep(185., 250., top.z) * (1. - smoothstep(820., 885., top.z));
	float wall = mix(148., 60., tunnel);
	vec3 side = p + r * ((wall - sign(r.x) * p.x) / max(abs(r.x), .06));
	float span = smoothstep(.14, .62, abs(r.x)) * smoothstep(200., 242., side.z) * (1. - smoothstep(840., 885., side.z));
	float rail = exp(-abs(side.y + 159.) / (1.5 + 2.8 * blur)) + exp(-abs(side.y + 113.) / (1.8 + blur));
	float post = exp(-abs(mod(side.z - 195., 40.) - 20.) / (1.4 + blur)) * smoothstep(-191., -128., side.y);
	vec3 deck = p + r * ((p.y + 204.8) / max(-r.y, .06));
	float arc = exp(-abs(length(deck.xz - vec2(88., 410.)) - 27.5) / (1.45 + blur)) * smoothstep(.02,.41,-r.y);
	vec3 ice = vec3(.55, .83, 1.0);
	vec3 gold = vec3(1., .44, .135);
	vec3 light = vec3(.017,.028,.045) + vec3(.035,.070,.115) * smoothstep(-.2, .8, r.y);
	light += mix(vec3(.84,.91,1.) * panel, ice * lamp, tunnel) * ceiling * (1.36 - .78 * blur);
	light += ice * span * (rail + .38 * post) * (1.2 - .76 * blur);
	light += gold * (.91 * arc + span * exp(-abs(side.y + 195.) * .27));
	return light;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 r = normalize(mat3(INV_VIEW_MATRIX) * reflect(-VIEW, n));
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.5);
	// Broad reflected skylight and a narrow horizon below the clearcoat.
	float sky = smoothstep(-0.18, 0.74, r.y);
	float horizon = exp(-abs(r.y - 0.09) * 24.0);
	float softbox = pow(max(0., dot(r, normalize(vec3(0.37,0.82,-0.45)))), 12.0);
	vec3 ambient = mix(vec3(0.038,0.044,0.064),vec3(0.31,0.43,0.61),sky);
	ambient += vec3(0.59,0.7,0.83) * horizon + vec3(0.94,0.89,0.76) * softbox;
	float coat = 0.;
	vec3 varnish = vec3(0.);
	if (relay && bay_pos.z < 910. && bay_pos.z > 200. && abs(bay_pos.x) < 160. && abs(bay_pos.y + 140.) < 80.) {
		float inside = 1. - smoothstep(824., 908., bay_pos.z);
		vec3 ray = mat3(world_to_bay) * r;
		vec3 reflected = bay_light(bay_pos, ray, finish == 1 ? .08 : .72);
		ambient = mix(ambient, reflected, inside);
		if (bay_coat && finish == 0) {
			// A sharper layer over the broad pearl lobe. Keep the original glass response.
			coat = inside * smoothstep(205.,245.,bay_pos.z);
			varnish = bay_light(bay_pos,ray,.21);
			vec3 deck = bay_pos + ray * ((bay_pos.y+204.8)/max(-ray.y,.05));
			float radial = length(deck.xz-vec2(88.,410.));
			float gap = min(abs(radial-16.),abs(radial-24.));
			varnish += vec3(.92,.49,.16) * exp(-gap*.72)*smoothstep(.05,.48,-ray.y);
		}
	}
	if (finish == 0) {
		ALBEDO = mix(vec3(0.79,0.787,0.741), vec3(0.62,0.731,0.865), rim);
		METALLIC = 0.16;
		ROUGHNESS = 0.275;
		CLEARCOAT = 0.52;
		CLEARCOAT_ROUGHNESS = 0.19;
		EMISSION = vec3(0.019,0.022,0.029) + ambient * (0.073 + 0.22*rim);
		float grazing = pow(1.-clamp(dot(n,VIEW),0.,1.),2.);
		ALBEDO *= mix(vec3(1.),mix(vec3(.93,.915,.89),vec3(.75,.88,1.0),grazing),coat);
		ROUGHNESS -= .036*coat;
		CLEARCOAT += .20*coat;
		CLEARCOAT_ROUGHNESS -= .048*coat;
		EMISSION += varnish*coat*(.104+.27*grazing);
	} else if (finish == 1) {
		ALBEDO = vec3(0.006,0.023,0.034);
		METALLIC = 0.39;
		ROUGHNESS = 0.115;
		CLEARCOAT = 0.83;
		CLEARCOAT_ROUGHNESS = 0.1;
		EMISSION = ambient * vec3(0.56,0.82,1.) * (0.194 + 0.63*rim);
	} else if (finish == 2) {
		ALBEDO = vec3(0.49,0.448,0.388);
		METALLIC = 0.83;
		ROUGHNESS = 0.245;
		EMISSION = ambient * vec3(1.0,0.94,0.81) * (0.38+0.24*rim);
	} else {
		ALBEDO = vec3(0.044,0.058,0.078);
		METALLIC = 0.47;
		ROUGHNESS = 0.33;
		EMISSION = ambient * (0.075+0.24*rim);
	}
	if (hull) {
		float z = local_pos.z;
		float y = local_pos.y;
		float x = abs(local_pos.x);
		if (finish == 0) {
			// Flush service joints, a slender swept spine and a projected maker's mark.
			float station = z + 0.54*(y-8.0);
			float joints = min(abs(station+21.8), min(abs(station-3.4),abs(station-12.6)));
			float edge = x - 3.85*smoothstep(-33.0, -3.0, z);
			float ridge = smoothstep(-29., -19., z)*(1.0-smoothstep(15., 23., z))*step(9.,y);
			float seam = max(inlay(joints, 0.021),inlay(edge,0.026)*ridge);
			float line = inlay(edge-0.19,0.038)*ridge;
			vec2 logo = vec2(0.5 - sign(local_pos.x)*(z+11.0)/12.4, 0.5-(y-9.14)/1.53);
			float ink = smoothstep(.045,.60,texture(insignia,logo).a)*step(6.,x);
			ALBEDO *= 1.0 - 0.50*seam;
			ALBEDO = mix(ALBEDO, vec3(.33,.31,.28),line);
			ALBEDO = mix(ALBEDO,vec3(.028,.057,.078),ink);
			EMISSION *= 1.0-ink;
			ROUGHNESS += 0.17*seam;
			METALLIC += .49*line;
		} else if (finish == 1) {
			float stile = inlay(min(abs(z+32.8-0.45*(y-6.0)),abs(z+23.0-0.53*(y-6.0))),0.066);
			EMISSION *= 1.0-0.49*stile;
			ROUGHNESS += .1*stile;
		}
	}
	if (foil && finish == 0) {
		float u = min(UV.y,1.0-UV.y);
		float joint = min(abs(local_pos.x-3.08),abs(local_pos.x-9.35));
		float edge = min(abs(u-0.285),abs(u-0.108));
		float cut = max(inlay(joint,.014),inlay(edge,.0017));
		ALBEDO *= 1.0 - 0.45*cut;
		ROUGHNESS += 0.12*cut;
	}

	// Flush panels under the lacquer: hairline joints and countersunk screws on the shell, bare plate on the metal.
	Relief rl = relief_flat();
	if (finish != 1 && relief_detail > 0.5) {
		vec2 chart, cx, cy;
		vec3 along, up;
		relief_project(local_pos, object_axis, mat3(ax, ay, az), NORMAL, VERTEX, chart, cx, cy, along, up);
		float px = max(length(cx), length(cy));
		Module m = relief_plating(chart, finish == 0 ? 3.4 : 1.7, 0.21);
		float wide = min(m.size.x, m.size.y);
		float show = 1.0 - smoothstep(0.05, 0.10, px / wide);
		if (show > 0.0) relief_add(rl, relief_show(m, PLATE, cx, cy, vec2(0.0), px, 0.0), show * (finish == 0 ? 0.34 : 0.8));
		if (px < 0.012) relief_add(rl, relief_grain(finish == 0 ? PEEL : (finish == 2 ? BRUSHED : PEEL), chart, false, 0.7, cx, cy), (finish == 0 ? 0.22 : 0.7) * (1.0 - smoothstep(0.005, 0.012, px)));
		NORMAL = relief_tilt(NORMAL, along, up, rl.slope);
		ALBEDO *= mix(1.0, rl.ao, 0.6);
		EMISSION *= rl.ao;
		AO = rl.ao;
		AO_LIGHT_AFFECT = 0.5;
	}
	ROUGHNESS = relief_rough(filtered_roughness(clamp(ROUGHNESS + rl.rough * 0.6, 0.05, 1.0), NORMAL), rl);
}
