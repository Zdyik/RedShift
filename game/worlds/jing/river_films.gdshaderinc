#include "res://shaders/ripple_spectrum.gdshaderinc"
uniform sampler2D foam_film : repeat_enable, filter_linear_mipmap;

// Hardware interpolation in a periodic lattice. Mip levels converge to
// mean coverage instead of blinking as a wake crosses the pixel grid.
float drift_grain(vec2 p, float span) {
	return textureLod(foam_film,(p+.5)/512.,log2(max(1.,span))).r;
}

// 23 large cells and 73 small ones per tile, see bake_foam.gd.
vec3 film_cells(vec2 uv, float footprint) {
	return textureLod(foam_film,uv,log2(max(1.,footprint*512.))).gba;
}
