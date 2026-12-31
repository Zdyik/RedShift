// Shared by opaque materials. Surface foam belongs to the water pass.
#include "swell.gdshaderinc"
#include "inland.gdshaderinc"

float bank_level(vec2 p,float t,float r,float salt,float lake){
	return swell_height(p-jetty,t,r,salt)+inland_waves(p,t,lake).x
		+pile_runup(p-jetty,t)*(1.-smoothstep(9.,18.,r));
}

// X = thin draining film, Y = moisture in the pores. Re-evaluate the last
// two moments of run-up at the same piece of material. The high-water mark
// therefore lags the receding wave, independently of the camera and FPS.
vec2 bank_contact(vec3 p,float r,float pore){
	if(abs(p.y)>.61 || r>=44.) return vec2(0.);
	float salt = smoothstep(22900.,23900.,p.z);
	float lake = lake_fade(salt,r);
	float reach = mix(.53,1.,salt);
	float y = p.y-reach*(.003+.029*pore);
	float now = bank_level(p.xz,TIME,r,salt,lake)+wake_height(p.xz);
	float prev = bank_level(p.xz,TIME-.33,r,salt,lake);
	float last = bank_level(p.xz,TIME-.83,r,salt,lake);
	float runoff = max(now,prev-.038*reach);
	float high = max(max(now,prev),last-.027*reach);
	float film = 1.-smoothstep(-.026,.036,(y-runoff)/reach);
	float damp = 1.-smoothstep(-.025,.062+.073*pore,(y-high)/reach);
	// A submerged object has no second air/water interface. Preserve
	// its scan for transmission through the first one.
	float exposed = smoothstep(-.125,-.006,p.y-now);
	return vec2(film,damp)*exposed*(1.-smoothstep(27.,44.,r));
}
