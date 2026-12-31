// Sci-fi hull and bulkhead plating: ships, stations, corridors, crates, tugs, the flight deck.
// A box small enough to be one object is dressed face by face. Anything larger is plated: panels 1/scale metres
// across, made up of sheets a crew could lift, with accent paint, hazard chevrons, lit windows, grime and wear.
shader_type spatial;
render_mode cull_back;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
uniform vec3 base_col : source_color = vec3(0.42, 0.43, 0.45);
uniform vec3 alt_col : source_color = vec3(0.33, 0.34, 0.36);
uniform vec3 accent_col : source_color = vec3(0.78, 0.55, 0.1);
uniform float accent = 0.0;      // fraction of panels painted in accent colour
uniform float hazard = 0.0;      // fraction of accent panels with chevrons
uniform float scale = 1.0;       // panels per metre
uniform float groove = 1.0;      // how deep the joints between panels read, 0 for none
uniform float grime = 0.6;
uniform float wear = 0.5;
uniform float metal = 0.55;
uniform float rough = 0.48;
uniform vec3 emit_col : source_color = vec3(1.0, 0.78, 0.5);
uniform float windows = 0.0;     // fraction of panels with lit windows
uniform float emit_e = 3.0;
uniform float lights = 0.0;      // small running lights
uniform vec3 light_col : source_color = vec3(0.3, 0.8, 1.0);
uniform bool world_space = false;
uniform float seed = 0.0;
uniform float scorch = 0.0;      // battle damage / burn marks
uniform float dust = 0.0;        // sand settling on up-facing surfaces
uniform float macro_var = 0.28;  // tone difference between groups of panels
uniform vec3 dust_col : source_color = vec3(0.62, 0.42, 0.26);
uniform float fittings = 0.0;    // share of the sheets that are more than plain plate

varying vec3 P;
varying vec3 NN;
varying vec3 WP;
varying vec3 ax;
varying vec3 ay;
varying vec3 az;
varying vec2 on_face;
varying vec2 half_;
varying flat float own;
varying float level;

void vertex() {
	WP = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 m = max(vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz)), vec3(1e-5));
	P = world_space ? WP : VERTEX * m;
	level = normalize((MODEL_MATRIX * vec4(NORMAL / (m * m), 0.0)).xyz).y;
	NN = normalize(world_space ? (MODEL_MATRIX * vec4(NORMAL / (m * m), 0.0)).xyz : NORMAL / m);
	mat4 mv = VIEW_MATRIX * MODEL_MATRIX;
	ax = world_space ? VIEW_MATRIX[0].xyz : mv[0].xyz / m.x;
	ay = world_space ? VIEW_MATRIX[1].xyz : mv[1].xyz / m.y;
	az = world_space ? VIEW_MATRIX[2].xyz : mv[2].xyz / m.z;
	on_face = vec2(UV.x, -UV.y);
	// Only unscaled boxes from Geo.rbox know their own size.
	half_ = UV2.y > 0.0 && abs(m.x - m.y) + abs(m.x - m.z) < 0.01 * m.x ? UV2 * m.x : vec2(0.0);
	on_face *= m.x;
	own = relief_hash(floor(MODEL_MATRIX[3].xz * 7.0) + floor(MODEL_MATRIX[3].y * 5.0) + seed);
}

void fragment() {
	vec2 size = abs(half_);
	bool object = size.y > 0.0 && max(size.x, size.y) < 3.2 && windows <= 0.0;
	vec2 chart, cx, cy;
	vec3 along, up;
	if (object) {
		chart = on_face;
		cx = dFdx(on_face);
		cy = dFdy(on_face);
		relief_frame(VERTEX, NORMAL, cx, cy, along, up);
	} else relief_project(P, NN, mat3(ax, ay, az), NORMAL, VERTEX, chart, cx, cy, along, up);
	float px = max(max(length(cx), length(cy)), 1e-5);
	float unit = 1.0 / scale;
	float face = fract(own + relief_hash(floor(size * 61.0)) * 0.37);
	Module panel = object ? relief_split(on_face, size, face, 1.35) : relief_plating(chart, unit, seed);
	Module sheet = object ? panel : relief_sheets(panel, 2.7);
	float wide = min(sheet.size.x, sheet.size.y);
	vec2 lip = min(panel.q, panel.size - panel.q);
	float e = min(lip.x, lip.y);                       // metres to the edge of the panel
	vec2 lf = panel.q / panel.size;
	float id = panel.id;
	float fw = px / max(min(panel.size.x, panel.size.y), 1e-5);
	float near_f = 1.0 - smoothstep(0.06, 0.3, px * scale);

	bool lit = windows > 0.0 && hash11(id * 13.0) < windows;
	bool upright = abs(level) < 0.6;
	bool painted = accent > 0.0 && step(1.0 - accent, hash11(id * 29.0)) > 0.5;
	bool striped = painted && hazard > 0.0 && hash11(id * 41.0) < hazard;
	if (object) {
		// An object is painted by somebody: a line round it, and stripes along the edge that gets hit.
		striped = hazard > 0.0 && upright && size.y > 0.2 && on_face.y < min(0.14, size.y * 0.5) - size.y;
		painted = striped || (accent > 0.0 && upright && size.y > 0.2 && abs(on_face.y - size.y * 0.52) < clamp(size.y * 0.11, 0.03, 0.15));
	}

	Relief r = relief_flat();
	if (relief_detail > 0.5) {
		float show = 1.0 - smoothstep(0.05, 0.10, px / wide);
		if (show > 0.0 && wide > 0.12) {
			vec2 run = vec2(dot(VIEW, along), dot(VIEW, up)) / max(dot(VIEW, NORMAL), 0.18);
			// Service sheets gather in some panels and leave the rest calm.
			float busy = object ? fittings : fittings * mix(0.25, 2.2, step(0.68, hash11(id * 53.0)));
			// Within a panel, a whole row of sheets is the same part.
			float h = object ? (fract(face * 13.7) < 0.6 ? fract(face * 31.7) : sheet.id) : hash11(id * 71.0 + floor(chart.y / 2.7) * 3.1);
			int layer = lit || !upright ? PLATE : relief_dress(sheet.size, h, clamp(1.0 - busy, 0.0, 1.0));
			relief_add(r, relief_show(sheet, layer, cx, cy, run, px, relief_dither(FRAGCOORD.xy, TIME)), show * clamp(groove, 0.0, 1.0));
		}
		if (px < 0.012) {
			int stuff = relief_stuff(base_col, rough, metal, hash11(id * 7.0));
			relief_add(r, relief_grain(stuff, chart, false, relief_stuff_pitch(stuff), cx, cy), relief_stuff_gain(stuff) * (1.0 - smoothstep(0.005, 0.012, px)));
		}
	}
	// The joints between large panels: a wide chamfered channel, deeper than the seams between sheets.
	float channel = 0.0;
	if (!object && groove > 0.0) {
		float w = clamp(unit * 0.0065, 0.004, 0.09) * min(groove, 1.6);
		float d = clamp(1.0 - (e - w * 0.4) / w, 0.0, 1.0) * clamp(w * 1.6 / px, 0.0, 1.0);
		channel = d;
		vec2 way = lip.x < lip.y ? vec2(lf.x < 0.5 ? 1.0 : -1.0, 0.0) : vec2(0.0, lf.y < 0.5 ? -1.0 : 1.0);
		r.slope += way * smoothstep(0.0, 0.3, d) * smoothstep(1.0, 0.85, d) * 0.9 * near_f;
		r.ao *= 1.0 - 0.55 * d * near_f;
	}
	if (object && half_.x < 0.0) r.slope += relief_round(on_face, size, clamp(min(size.x, size.y) * 0.17, 0.0015, 0.022), px);

	// Paint. Neighbouring panels differ by a shade, groups of them by a little more.
	vec4 pm = panel2(chart * scale * 0.2 + 11.7);
	float n1 = fbm3(WP * 0.35 + seed, 4);
	float n2 = px < 0.6 ? mix(fbm3(WP * 3.1 + seed, 3), 0.5, smoothstep(0.2, 0.6, px)) : 0.5;
	vec3 col = mix(base_col, alt_col, step(0.72, hash11(id * 3.0)) * 0.8 + hash11(id) * 0.2);
	col *= 0.98 + 0.04 * hash11(id * 5.0);
	col *= 1.0 - macro_var * 0.35 + macro_var * 0.7 * hash11(pm.y * 3.7);
	if (painted) {
		vec3 ac = accent_col;
		if (striped) {
			float s = fract((chart.x + chart.y) * 3.0 / max(1.0, unit * 0.8));
			ac = mix(vec3(0.05), accent_col, smoothstep(0.5 - px * 2.0, 0.5 + px * 2.0, s) * smoothstep(1.0, 1.0 - px * 4.0, s));
		}
		col = ac;
	}
	// Dark only where light does not reach: the joints and recesses. A wreck is another matter.
	float gr = grime * (0.22 * channel * near_f + 0.40 * (1.0 - r.ao));
	if (scorch > 0.0) gr += grime * 0.50 * smoothstep(0.38, 0.85, n1);
	col *= 1.0 - clamp(gr, 0.0, 0.85);
	// Bright metal along the edges that stand proud, and chipped joints on a wreck.
	float w = wear * 0.25 * r.edge;
	if (scorch > 0.0) w = wear * max(smoothstep(0.62, 0.8, n2) * (1.0 - smoothstep(0.0, 0.05, abs(e - 0.02))) * near_f, r.edge * smoothstep(0.35, 0.7, n2));
	float mtl = mix(metal, 1.0, w);
	col = mix(col, vec3(0.62, 0.62, 0.6), w * 0.7);
	float rgh = clamp(rough + gr * 0.25 - w * 0.22 + r.rough, 0.05, 1.0);
	if (scorch > 0.0) {
		float s = smoothstep(0.55, 0.75, fbm3(WP * 0.6 + 4.0, 4)) * scorch;
		col = mix(col, vec3(0.02, 0.018, 0.016), s); rgh = mix(rgh, 0.85, s); mtl = mix(mtl, 0.2, s);
	}
	if (dust > 0.0) {
		float upward = smoothstep(0.2, 0.8, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y);
		float d = clamp(dust * (upward * 0.8 + 0.25 * (1.0 - r.ao) + 0.3 * smoothstep(0.4, 0.7, n1)), 0.0, 1.0);
		col = mix(col, dust_col, d); rgh = mix(rgh, 0.95, d); mtl = mix(mtl, 0.0, d);
	}
	vec3 em = vec3(0.0);
	if (lit) {
		vec2 wq = fract(lf * vec2(6.0, 2.0));
		float tenant=hash12(floor(lf*vec2(6.,2.))+id);
		vec2 inset=vec2(.32,.2)-abs(wq-.5);
		vec2 aa=clamp(fw*vec2(2.6,1.),vec2(.001),vec2(.37));
		vec2 cover=smoothstep(-aa,aa,inset);
		float detail=1.-smoothstep(.024,.16,fw);
		float win=mix(.192,cover.x*cover.y*step(.25,tenant),detail);
		float diffuser=.41+.37*wq.y+.31*exp(-116.*(wq.y-.61)*(wq.y-.61));
		float bars=1.-smoothstep(.009,.017+fw*2.,abs(wq.x-.55));
		vec3 bulb=mix(emit_col,emit_col*vec3(.73,.88,1.21),tenant*detail);
		em+=bulb*win*emit_e*(.6+.4*hash11(id*7.))*mix(.74,diffuser*(1.-.71*bars),detail);
		col = mix(col, vec3(0.02), win);
	}
	if (lights > 0.0) {
		float lh = hash11(id * 53.0);
		if (lh < lights) {
			vec2 lp = lf - vec2(0.5, 0.85);
			vec2 q=lp*vec2(1.,2.);
			float d2=dot(q,q);
			float cell=.00062+.32*fw*fw;
			float lens=exp(-d2/cell)*.00062/cell;
			float spill=exp(-d2/.0045)*near_f;
			em += (mix(light_col,vec3(1.),.19*lens)*lens*1.75+light_col*spill*.11)*emit_e;
			col *= 1.-.62*spill;
		}
	}
	col *= 1.0 + (r.part - 0.5) * 0.05;
	rgh += (r.part - 0.5) * 0.05;
	ALBEDO = col;
	METALLIC = mtl;
	SPECULAR = 0.5;
	EMISSION = em;
	AO = r.ao;
	AO_LIGHT_AFFECT = 0.55;
	NORMAL = relief_tilt(NORMAL, along, up, r.slope);
	ROUGHNESS = relief_rough(filtered_roughness(rgh, NORMAL), r);
}
