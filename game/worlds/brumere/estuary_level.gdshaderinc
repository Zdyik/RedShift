// Both sides of the interface and the cut at the camera near plane
// must include the same head over a rock, pile runup and boat wakes.
#include "res://shaders/water_field.gdshaderinc"
#include "swell.gdshaderinc"
#include "inland.gdshaderinc"
#include "breaking.gdshaderinc"
#include "rock_wave.gdshaderinc"
uniform vec2 origin;

float estuary_level(vec2 p,float r,out vec4 waves,out vec2 contact_lift,out float wake){
	float salt=smoothstep(22900.,23900.,p.y);
	waves=ordinary_waves(p,TIME,lake_fade(salt,r));
	float height=swell_height(p-jetty,TIME,r,salt)+waves.x;
	vec2 shelf=chute_coord(p);
	float rapid=chute_weight(shelf);
	if(rapid>.0){
		height+=rapid*(chute_height(shelf,TIME,chute_sample(shelf))-waves.x);
		waves.yz*=1.-rapid;
	}
	wake=wake_height(p);
	float close=1.-smoothstep(9.,18.,r);
	contact_lift=vec2(0.);
	if(close>.0){
		contact_lift.x=pile_runup(p-jetty,TIME)*close;
		if(fine_contacts){
			float d=rock_distance(vec3(p.x,height+wake,p.y));
			if(d<.56){
				float surge=breaker_state(swell_phase(p-jetty,TIME),salt).y
					+smoothstep(.042,.26,waves.w+2.4*waves.x);
				float reflected=sin(17.2*d-6.85*TIME+dot(p-jetty,vec2(.69,.53)));
				float decay=close*(1.-smoothstep(.18,.56,d));
				contact_lift.y=decay*exp(-6.8*d);
				contact_lift.x+=decay*((.014+(.022+.033*salt)*surge)*exp(-10.*d)
					+(.003+.009*surge)*reflected*exp(-3.4*d));
			}
		}
	}
	return height+contact_lift.x;
}
