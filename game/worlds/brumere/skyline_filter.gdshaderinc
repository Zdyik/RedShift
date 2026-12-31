// Projected coverage of a periodic field of openings. Begin 'phase' at
// the leading edge of the opening. Each component integrates the covered
// length over one pixel in cycles, including any intervening full cycles.
// Take derivatives on unwrapped coordinates before folding the grid.
vec2 bay_coverage(vec2 phase, vec2 fraction, vec2 footprint) {
	vec2 width = max(footprint,vec2(.0001));
	vec2 a = phase-width*.5;
	vec2 b = a+width;
	vec2 integral = (floor(b)-floor(a))*fraction
			+min(fract(b),fraction)-min(fract(a),fraction);
	return clamp(integral/width,vec2(0.),vec2(1.));
}

// Analytic overlap of a pixel with a centred strip, in metres. Softening
// just one edge with smoothstep lets subpixel lines gain energy on zoom.
float brume_strip(float d, float half_width, float pixel) {
	float w=max(.0001,pixel);
	return clamp((min(d+w*.5,half_width)-max(d-w*.5,-half_width))/w,0.,1.);
}
