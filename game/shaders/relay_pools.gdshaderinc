// Coordinates in metres along and across the market, relative to z = 430.
// The deck and the reflected shop signs must agree where a puddle ends.
// x = damp stone, y = standing water. The former darkens well before it shines.
#include "res://shaders/relay_shelter.gdshaderinc"
#include "res://shaders/rain_events.gdshaderinc"
#include "res://shaders/water_field.gdshaderinc"
uniform sampler2D pool_relief : repeat_enable, filter_linear_mipmap;
const float STRAINER_RADIUS=.6525;
vec2 street_water(vec2 q, float pixel){
	float across=abs(q.y);
	float chips=vnoise2(q*vec2(2.27,3.9))-.5;
	float bed=fbm2(q*vec2(.18,.26)+vec2(5.1,11.4),3);
	float resolved=1.-smoothstep(.045,.32,pixel);
	bed+=.173*chips*resolved;
	// Water follows the drains. Under the two rows of market awnings
	// the paving dries out first, with a wet strip under the drip edge.
	float gutter=abs(across-47.6);
	// Water collects against the grate's lip, not on the tops of its bars.
	bed+=.124*exp(-.98*gutter);
	float canopy=1.-smoothstep(1000.,1048.,abs(q.x));
	float edge=abs(across-58.)+.44*chips;
	float extent=market_extent(q);
	float shelter=0.;
	float runoff=0.;
	if(extent>0.){
		// Wind-blown spray breaks up the wet edge without moving the roof.
		float coverage=market_roof(q,1.48).g;
		coverage+=chips*coverage*(1.-coverage)*1.55;
		shelter=extent*smoothstep(.29,.975,coverage);
		runoff=extent*smoothstep(.025,.24,coverage)*(1.-smoothstep(.28,.72,coverage));
	}
	bed+=canopy*(1.-extent)*(.105*exp(-2.8*abs(edge-2.95))-.118*(1.-smoothstep(.9,2.8,edge)));
	bed+=runoff*(.096+.164*chips)-.102*shelter;
	// A shallow crown sheds water from each hex tile into the joints.
	// The shoulders of the travelled lanes dry sooner than the gutter.
	vec2 tile=q/vec2(2.7,1.7);
	vec2 a=mod(tile,vec2(1.,1.732))-vec2(.5,.866);
	vec2 b=mod(tile-vec2(.5,.866),vec2(1.,1.732))-vec2(.5,.866);
	vec2 h=abs(dot(a,a)<dot(b,b)?a:b);
	float crown=smoothstep(.008,.218,.5-max(h.x,dot(h,vec2(.5,.866))));
	// Break up the meniscus with the scanned low spots in the aggregate.
	// Both the deck and its overlaid shop reflections sample the same LOD.
	// Use an explicit pixel footprint since the mirror pass discards non-road pixels.
	if(pixel<.17){
		vec2 uv=.5*q+.13*vec2(bed,chips);
		float lod=clamp(log2(max(1.,pixel*384.)),0.,8.);
		float depression=.322-textureLod(pool_relief,uv,lod).r;
		float pore_fade=1.-smoothstep(.024,.17,pixel);
		bed+=clamp(1.2*depression,-.145,.132)*pore_fade;
		bed+=.074*pore_fade*(1.-crown)*smoothstep(-.035,.067,depression);
	}
	float lane=1.-smoothstep(.3,2.4,abs(across-10.12));
	bed-=(.087*crown-.027+.047*lane)*resolved;
	// The original scanned depressions are the low-water mark. Only feed
	// the joints and the low side of each drain, respecting the canopy.
	float catchment=(.34+.66*(1.-crown))*exp(-.68*gutter)+runoff;
	if(catchment>.002 && resolved>0.){
		float surge=vnoise2(vec2(q.x*.46-sign(q.y)*TIME*.39,across*1.65-TIME*.08));
		bed+=.054*resolved*catchment*smoothstep(.25,.84,surge);
	}
	float aa=min(.097,.22*pixel);
	vec2 moisture=vec2(smoothstep(.275,.643,bed),smoothstep(.512-aa,.654+aa,bed));
	// The shared water channel drives both splash rings and reflections.
	// Damp stone persists in the lee after the drops themselves have stopped.
	moisture*=vec2(1.-.24*shelter,1.-shelter);
	moisture.y*=smoothstep(.30,.49+aa,gutter);
	// Strainer and cross-drain at the lift. Sediment stays wet around
	// their edges but the slots cannot hold a mirror-smooth water film.
	vec2 cover=q-vec2(.035,-54.58);
	if(abs(cover.x)<1.35 && abs(cover.y-3.)<4.45){
		float basin=length(cover);
		float trench=abs(cover.x)+max(0.,abs(cover.y-3.50)-3.48);
		float d=min(basin-STRAINER_RADIUS,trench-.16);
		moisture.y*=smoothstep(-.015,.23+aa,d+chips*.109);
		moisture.x=max(moisture.x,.83*(1.-smoothstep(.05,.46,d)));
	}
	return moisture;
}

// Distort the sign and the dielectric normal with the same two-component
// slope. Only well-resolved crests carry a short highlight from the canopy.
vec3 pool_waves(vec2 q,float pixel,float depth){
	float channel=abs(abs(q.y)-47.6);
	vec2 run=vec2(0.);
	vec2 current=vec2(0.);
	if(channel<1.8){
		float feed=1.-smoothstep(.4,1.8,channel);
		current.x=sign(q.y)*.18*feed;
		vec2 uv=q*vec2(3.7,19.)-vec2(sign(q.y)*TIME*2.1,0.);
		run.y=(vnoise2(uv)-.5)*.042*feed;
	}
	vec3 rain=rain_wave_flow(q,TIME,pixel,depth,current);
	// The sign pass now sees the smaller wave train too. Combining the
	// signed slopes here avoids an unrelated height bump on the deck.
	rain.xy+=.45*fine_rain(q,TIME,pixel,depth,current);
	rain.xy*=inversesqrt(1.+.53*dot(rain.xy,rain.xy));
	return vec3(.15*rain.xy+wake_slope(q)+run,rain.z)*depth*(1.-smoothstep(.016,.052,pixel));
}
