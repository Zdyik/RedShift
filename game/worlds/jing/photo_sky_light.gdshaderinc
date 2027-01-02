#include "res://worlds/jing/nimbus.gdshaderinc"
uniform sampler2D day : filter_linear, repeat_enable;
uniform sampler2D evening : filter_linear, repeat_enable;
uniform int hour;
uniform float azimuth;
uniform vec3 sunward;
#include "res://worlds/jing/heaven_river.gdshaderinc"
#include "res://worlds/jing/high_clouds.gdshaderinc"

vec3 surface_sky(vec3 d, bool convolution) {
	float u = (atan(d.x,-d.z)-azimuth)/TAU;
	float v = acos(clamp(d.y,-1.,1.))/PI;
	float view_v = min(v,.499);
	float sun = clamp(dot(d,sunward),0.,1.);
	vec3 radiance;
	if (hour==0) {
		// Use the photographed high cirrus as fine variation only. Its
		// original disc would otherwise light up behind the moving cloud.
		float cirrus=texture(day,vec2(u+.6001,view_v)).g;
		float haze=exp(-4.8*max(.0,d.y));
		radiance=mix(vec3(.028,.147,.426),vec3(.587,.786,1.09),haze);
		radiance+=vec3(.043,.055,.069)*smoothstep(.27,1.14,cirrus)*(.53+.51*haze);
		radiance+=vec3(.64,.531,.465)*pow(sun,9.);
		radiance+=vec3(2.55,1.948,1.42)*pow(sun,144.);
		if(!convolution)radiance+=vec3(41.,34.,23.)*smoothstep(.999945,.999984,sun);
		else radiance=min(radiance,vec3(3.2));
	} else if (hour==2) {
		vec3 cloud = texture(evening,vec2(u+.08,view_v)).rgb;
		radiance = vec3(.008,.019,.04)*(.5+cloud.b*.28)+vec3(.021,.049,.098)*pow(sun,48.);
		radiance += vec3(.018,.025,.037)*exp(-10.*max(d.y,0.));
		radiance += vec3(.82,.9,1.) * smoothstep(.999905,.999938,sun)*2.9;
	} else {
		float veil=texture(evening,vec2(u+.6084,view_v)).g;
		float low=exp(-3.4*max(.0,d.y));
		float apricot=pow(sun,5.);
		vec3 top=hour==1?vec3(.058,.088,.193):vec3(.081,.194,.37);
		vec3 horizon=hour==1?vec3(.656,.351,.278):vec3(.779,.649,.579);
		radiance=mix(top,horizon,low);
		radiance+=vec3(.073,.054,.063)*smoothstep(.56,1.94,veil);
		radiance+=apricot*(.21+.79*low)*(hour==1?vec3(2.64,.976,.233):vec3(1.03,.565,.46));
		radiance+=vec3(2.72,1.138,.557)*pow(sun,121.);
		if (!convolution) radiance+=vec3(17.,11.,6.)*smoothstep(.999953,.999989,sun);
	}
	// A high, faint neighbouring planet keeps the setting alien. Haze washes
	// out its surface by day and it never acts as a second source of sunlight.
	vec3 disk = normalize(vec3(.655,.412,-1.));
	float facing = dot(d,disk);
	if (facing>.95 && !convolution) {
		vec3 x = normalize(cross(disk,vec3(0,1,0)));
		vec2 p = vec2(dot(d,x),dot(d,cross(x,disk)))/.078;
		p = mat2(vec2(.94,-.34),vec2(.34,.94))*p;
		float r = length(p);
		float rings = length(p*vec2(1.,7.1));
		float shade = clamp(.52-.54*p.x+.23*p.y,0.,1.);
		float opacity = hour==2 ? .047 : .093;
		float arc = smoothstep(1.33,1.38,rings)*(1.-smoothstep(2.1,2.22,rings));
		float bands = .91+.08*sin(p.y*58.+1.7*sin(p.x*7.));
		radiance += vec3(1.,.94,.84)*opacity*((1.-smoothstep(.97,1.,r))*shade*bands+arc*(.21+.11*sin(rings*48.)));
	}
	radiance=jing_heavens(radiance,d,hour,sun,convolution);
	radiance=far_convection(radiance,d,sunward,hour,convolution);
#ifdef WATER_OWN_ENV
	// The GI-safe water path supplies its own environmental reflection.
	// Reuse the live world-space volume at a lower integration count.
	radiance=sky_merge(radiance,sky_column(d,sunward,hour,8,true,false),sun,hour);
#endif
	if (planet_weather.z>.22) {
		// Reuse the photographed cloud structure, without a second sun
		// or the dusk panorama's orange cast. Shear the two layers on
		// the scene clock, independently of the player's render origin.
		float t = air_seconds(0.);
		float az = u+azimuth/TAU;
		float lower = texture(day,vec2(az+.13-.00145*t,view_v*.97)).g;
		float upper = texture(evening,vec2(az-.00062*t,view_v)).g;
		float billow = .68*smoothstep(.14,.88,lower)+.32*smoothstep(.64,1.85,upper);
#ifdef WATER_OWN_ENV
		radiance = nimbus_light(radiance,d,hour,sun,billow,false);
#else
		radiance = nimbus_light(radiance,d,hour,sun,billow,convolution);
#endif
	}
	radiance = mix(radiance,radiance*vec3(.15,.14,.115),smoothstep(.0,.18,-d.y));
	return radiance;
}
