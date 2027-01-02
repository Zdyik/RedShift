#ifndef PLANET_WEATHER_INCLUDED
#define PLANET_WEATHER_INCLUDED
// Instantaneous rain, retained surface water, cloud cover and sheet lightning.
global uniform vec4 planet_weather;
// Street waterline, discharge, distance travelled (wraps at 128 m),
// and water retained in depressions after the street drains.
global uniform vec4 planet_runoff;
// Wind velocity xz in m/s, snow intensity, normalized gust strength.
global uniform vec4 planet_wind;

// One continuous moisture budget, redistributed by local storage.
// Convex crowns lose their sheen first. Recesses and mortar still
// wick from trapped water after the exposed film has evaporated.
float pore_wetness(float storage){
	float hold=clamp(storage,0.,1.);
	float film=planet_weather.y;
	float wet=film+film*(1.-film)*(1.76*hold-.88);
	return max(wet,.81*planet_runoff.w*smoothstep(.52,1.,hold));
}
#endif
