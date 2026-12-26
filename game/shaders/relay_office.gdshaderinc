#include "res://shaders/relay_reflect.gdshaderinc"

// Only unloaded floors use this material. Trace from a window into a unit
// room with the ray scaled to the real bay width, storey height and depth.
vec3 atelier(vec2 q, vec3 ray, vec2 px, vec2 seed, vec3 light, float detail){
	vec2 side_t=(.5+sign(ray.xy)*(.5-q))/max(abs(ray.xy),vec2(.0001));
	float back_t=1./max(ray.z,.004);
	float t=min(back_t,min(side_t.x,side_t.y));
	vec3 hit=vec3(q,0.)+ray*t;
	float aa=max(.008,max(px.x,px.y));
	vec2 plan=hash22(seed*43.);
	float edge=min(hit.x,1.-hit.x);
	float floor_edge=min(hit.y,1.-hit.y);
	vec3 room;
	if(t==side_t.y){
		// A reflected pool on the floor follows the overhead luminaire.
		vec2 d=abs(hit.xz-vec2(.35+.30*seed.x,.41+.24*seed.y));
		if(ray.y>0.){
			float panel=1.-smoothstep(-aa,aa,max(d.x-.085-.205*plan.x,d.y-.048));
			room=light*(.108+.074*(1.-hit.z)+.87*panel);
		}else{
			room=light*(.048+.105*max(0.,1.-2.8*length(d)));
		}
		room*=.58+.42*smoothstep(.0,.13,min(edge,1.-hit.z));
	}else{
		// Back and side walls meet in a shaded corner. Stagger the fitted
		// cupboards and picture frames, keeping them fixed in room space.
		bool back=t==back_t;
		float x=back?hit.x:hit.z;
		float corner=min(floor_edge,back?edge:1.-hit.z);
		float panel=1.-smoothstep(-aa,aa,max(abs(x-(.26+.48*plan.y))-.185,abs(hit.y-.517)-.113));
		float cabinet=1.-smoothstep(-aa,aa,max(abs(x-.48)-.36,hit.y-.226));
		float pool=max(0.,1.-length(vec2(x-.3-.37*seed.x,hit.y-.78))*1.7);
		room=light*((back?.176:.113)+.081*hit.y+.172*pool);
		room*=.56+.44*smoothstep(.0,.104,corner);
		room*=1.-.64*cabinet;
		room=mix(room,light*vec3(.081,.107,.13),panel*step(.29,seed.y));
	}
	// Each tenant can have a reading lamp, workstation, or window garden.
	// Use a separate seed from occupancy so well-lit interiors can differ.
	float plane=(.21+.19*seed.y)*back_t;
	if(plane<t && detail>.12){
		vec2 m=q+ray.xy*plane;
		float x=m.x-(.18+.64*plan.x);
		float top=.212+.062*seed.y;
		float desk=1.-smoothstep(-aa,aa,max(abs(x)-.21,m.y-top));
		float stem=1.-smoothstep(-aa,aa,max(abs(x)-.011,m.y-top-.13));
		room=mix(room,light*.031,max(stem,desk)*detail);
		if(plan.y<.38){
			float h=m.y-top-.14;
			float shade=1.-smoothstep(-aa,aa,max(abs(x)-.071+.27*h,abs(h)-.045));
			room+=light*(shade*.81+.177*max(0.,1.-6.*length(vec2(x,h))))*detail;
		}else if(plan.y<.67){
			float screen=1.-smoothstep(-aa,aa,max(abs(x)-.098,abs(m.y-top-.117)-.056));
			room=mix(room,vec3(.034,.108,.162),screen*detail);
		}else{
			vec2 plant=vec2(x,m.y-top-.163);
			float leaves=min(length(plant*vec2(1.68,.85)),length(vec2(abs(x)-.073,plant.y+.024+abs(x)*.52)*vec2(1.,1.48))+.012);
			room=mix(room,light*vec3(.025,.073,.041),(1.-smoothstep(.085-aa,.085+aa,leaves))*detail);
		}
	}
	// A second depth plane behind the glass, in front of the furniture.
	// The reveal clips it at grazing angles. Alternate roller shades and
	// unevenly tied drapes with bare glazing on the same run of windows.
	float liner=.046*back_t;
	if(liner<t && plan.x>.21){
		vec2 at=q+ray.xy*liner;
		float cloth=step(.56,plan.x);
		float fall=.27+.59*plan.y;
		float edge_y=at.y-fall;
		float tie=(at.y-.36)*(at.y-.36);
		float opening=.427-.282*seed.y-.086*tie;
		float drape=smoothstep(opening-aa,opening+aa,abs(at.x-.405-.19*plan.y));
		float blind=smoothstep(-aa,aa,edge_y);
		float weave=1.-smoothstep(.006,.036,mix(px.y,px.x,cloth));
		float pleat=cos(at.x*81.+2.36*tie+sin(at.x*35.));
		float fold=mix(cos(at.y*149.),pleat,cloth)*weave;
		vec3 linen=mix(vec3(1.,.784,.587),vec3(.528,.712,.816),seed.x);
		vec3 fabric=(light*.177+vec3(.041,.048,.053))*linen;
		fabric*=.86+.31*fold+.31*at.y;
		fabric*=.73+.27*smoothstep(.02,.28,min(at.x,1.-at.x));
		fabric*=1.-.63*(1.-cloth)*(1.-smoothstep(.004,.017+aa,edge_y));
		room=mix(room,fabric,mix(blind,drape,cloth)*.924);
	}
	return room;
}
