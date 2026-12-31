// Integral of a periodic opening [margin,1-margin]. Work in local cells
// to retain precision even on the far side of the ring. Each axis filters
// independently: a grazing facade can lose its columns but keep its floors.
vec2 window_integral(vec2 u,vec2 margin){
	vec2 area=vec2(1.)-2.*margin;
	return floor(u)*area+clamp(fract(u)-margin,vec2(0.),area);
}

vec2 window_coverage(vec2 grid,vec2 margin,vec2 pixel){
	vec2 span=clamp(pixel*1.14,vec2(.001),vec2(4.));
	vec2 uv=fract(grid);
	vec2 visible=(window_integral(uv+.5*span,margin)-window_integral(uv-.5*span,margin))/span;
	// Suppress residual beating above Nyquist without washing out the
	// broad bands that are still legible along the other axis.
	return mix(clamp(visible,vec2(0.),vec2(1.)),vec2(1.)-2.*margin,smoothstep(vec2(.31),vec2(.92),pixel));
}