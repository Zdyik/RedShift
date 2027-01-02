#include "res://shaders/planet_shower.gdshaderinc"

// Atlas metres reduced by the shower's 192 m repeat, not by the 512 m
// terrain stride. Use the same event, ticket and age as the splash mesh.
vec2 rain_slope(vec2 atlas_xz, float pixel_m, float pool, vec2 flow) {
	float rate = planet_weather.x;
	if (rate<.005 || pool<.01 || pixel_m>=.036) return vec2(0.);
	vec2 wave = shower_slope(atlas_xz,TIME,pixel_m,pool,flow);
	return wave*pool*(.14+.16*rate);
}
