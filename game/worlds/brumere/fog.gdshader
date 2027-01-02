shader_type fog;
#include "res://shaders/air_field.gdshaderinc"
#include "res://shaders/air_weather.gdshaderinc"
uniform vec2 origin;
uniform float level;
uniform float ravine = 0.;
uniform float city_air = 0.;
uniform vec3 haze : source_color = vec3(.53,.59,.62);
float hash(vec2 q) {
	vec3 p = fract(q.xyx * vec3(.1031,.103,.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float layer(vec2 p){
	vec2 q = floor(p);
	vec2 u = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(q),hash(q+vec2(1.,0.)),u.x),mix(hash(q+vec2(0.,1.)),hash(q+1.),u.x),u.y);
}
void fog(){
	vec2 p = WORLD_POSITION.xz + origin;
	float h = WORLD_POSITION.y - level;
	float t=air_seconds(TIME);
	vec3 wind=air_wind(p,t,1.);
	// A changing wind direction must not rotate the whole elapsed path.
	vec2 q = (p - t*prevailing_wind(1.)*.78-1.08*wind.xy)*.024;
	float n = layer(q)+.44*layer(q*2.8+h*.065)+.19*layer(q*6.9-h*.16);
	float ground = exp(-.087*abs(h-1.3));
	float banks = smoothstep(.34,.85,layer(q*.41-19.+h*.038));
	float skirt = exp(-.43*abs(h-.74))*smoothstep(.36,.86,banks);
	float humidity=mix(passing_mist(bank_phase(p,1.)+.036),1.,.38*planet_weather.x);
	float hollow=smoothstep(.69-.20*humidity,1.17,n)*ground;
	DENSITY = (.0042+.006*banks)*hollow*humidity+.0058*skirt*mix(humidity,air_weather.w,.44);
	// Keep the spandrels clear while drifting ribbons cross the footings.
	float waterline = 1.-smoothstep(7.,39.,WORLD_POSITION.y);
	float plumes = smoothstep(.49,1.11,n+.27*banks);
	DENSITY += ravine*waterline*(.0024+.020*plumes)*(.77+.23*humidity);
	ALBEDO = mix(vec3(.57,.68,.74),haze*2.15,.46);
	EMISSION = vec3(0.);
	if(city_air>.0){
		// Cool moving street fog below a separate layer of warm soot.
		// Keep the station interior and the clock face out of the banks.
		vec2 town=abs(p-vec2(24640.,21600.)*round(p/vec2(24640.,21600.)));
		float exposed=smoothstep(20.,38.,max(town.y+6.,town.x));
		vec2 drift=q*vec2(1.56,.68)+vec2(23.,-14.);
		float filaments=layer(drift+wind.xy*.082+h*.056)+.39*layer(q*3.7-h*.19);
		float sill=exp(-abs(h-1.48)*.43);
		float under=exp(-abs(h-5.6+4.3*(n-.7))*.145);
		float coal=exp(-abs(h-22.+12.*(banks-.5))*.129)*smoothstep(.49,1.13,n);
		float wisp=smoothstep(.57,1.03,filaments);
		// Narrow, torn skirts creep across the paving. Offset their
		// height by the wind field to break the line between lit piers.
		float strand=exp(-abs(h-.93-.61*(n-.71)-.45*(banks-.5))*1.32);
		strand*=smoothstep(.42,.91,filaments+.24*(n-.72));
		float street=sill*(.0014+.016*wisp)+under*(.0015+.0047*banks)+.019*strand;
		float thickness=city_air*mix(.13,1.,exposed)*(.76+.34*humidity);
		float extra=thickness*(street+.0043*coal);
		DENSITY+=extra;
		ALBEDO=mix(ALBEDO,vec3(.417,.502,.529),city_air*.79);
		// Skylight scattered a second time into the bottom of the canyon.
		EMISSION=vec3(.035,.051,.062)*extra+vec3(.00062,.00091,.00107)*strand*thickness;
	}
	EMISSION+=vec3(.047,.058,.079)*DENSITY*planet_weather.w;
}
