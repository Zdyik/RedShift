// Display panel: emits a live SubViewport UI through an RGB sub-pixel mask behind glossy glass.
shader_type spatial;
render_mode cull_back, unshaded;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform float energy = 1.6;
uniform bool laminated = false;
uniform vec2 px = vec2(512.0, 320.0);
void fragment() {
	// A live viewport has no mip chain. Average across the projected pixel
	// footprint when an angled screen covers several texels per pixel.
	vec2 dx = dFdx(UV) * .25, dy = dFdy(UV) * .25;
	vec2 footprint = fwidth(UV * px);
	float distant = smoothstep(.78, 1.55, max(footprint.x, footprint.y));
	dx *= distant;
	dy *= distant;
	vec3 c = .25 * (texture(tex, UV+dx+dy).rgb + texture(tex, UV+dx-dy).rgb
		+ texture(tex, UV-dx+dy).rgb + texture(tex, UV-dx-dy).rgb);
	vec2 g = fract(UV * px);
	vec3 mask = vec3(step(g.x, 0.333), step(0.333, g.x) * step(g.x, 0.666), step(0.666, g.x));
	mask = mix(vec3(1.0), mask * 2.2, 0.35) * (0.8 + 0.2 * step(0.12, g.y));
	mask = mix(mask, vec3(.89), distant);
	float vig = smoothstep(0.0, 0.04, min(UV.x, 1.-UV.x)) * smoothstep(0.0, 0.05, min(UV.y, 1.-UV.y));
	// self-lit panel: cabin lights must never wash it out. A faint view-angle sheen stands in for the glass.
	float sheen = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * 0.06;
	ALBEDO = c * mask * energy * vig + vec3(0.002) + vec3(0.5, 0.6, 0.7) * sheen;
	if (laminated) {
		// Apparent reflection of a long overhead slit in the cover pane.
		// Work in panel space. Limit the reflection to the edge so a
		// heading, a white glyph or a warning keeps its original contrast.
		vec3 sight = normalize((INV_VIEW_MATRIX * vec4(VIEW,0.)).xyz);
		vec2 slope = vec2(dot(sight,normalize(MODEL_MATRIX[0].xyz)),dot(sight,normalize(MODEL_MATRIX[1].xyz)));
		vec2 edge = min(UV,1.-UV)*vec2(px.x/px.y,1.);
		float rim = 1.-smoothstep(.0,.13,min(edge.x,edge.y));
		float stripe = abs(.082+.09*(UV.x-.5)+.42*slope.y-.093*slope.x-UV.y);
		float glint = .045*(1.-smoothstep(.0,.034,stripe))+.012*(1.-smoothstep(.01,.23,stripe));
		vec3 coat = mix(vec3(.53,.76,1.),vec3(.89,.69,.47),smoothstep(.47,.99,UV.x));
		float dark = 1.-smoothstep(.055,.35,max(c.r,max(c.g,c.b)));
		// The polished bevel and its inner gasket follow the physical
		// edge of the laminate. Keep the reflected line off bright glyphs.
		float d = min(edge.x,edge.y);
		float aa = max(.0004, fwidth(d));
		float bevel = 1.-smoothstep(.002,.006+aa,abs(d-.009));
		float gasket = 1.-smoothstep(.0007,.0028+aa,abs(d-.019));
		float grazing = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);
		float line = .045*(1.-smoothstep(0.,.008+aa,abs(stripe-.043)));
		float lip = bevel*min(1.,.006/aa)*(.22+.78*(1.-UV.y));
		vec3 film = mix(coat,vec3(.32,.64,.86),clamp(.19+.57*grazing,0.,1.));
		ALBEDO *= 1.-gasket*.36*dark;
		ALBEDO += film * dark * (rim*.014+(glint+line)*(.14+.86*rim)+lip*(.078+.13*grazing));
	}
}
