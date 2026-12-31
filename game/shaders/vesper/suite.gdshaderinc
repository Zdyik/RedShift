#include "res://shaders/room_volume.gdshaderinc"
uniform sampler2DArray room_panels : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2DArray room_ceilings : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

// Derivative on a side of the room. t is the distance along a ray to
// that plane. The hit point slides along it as the view changes. q, dx,
// dy all share the right / down orientation of the photographed elevation.
vec2 return_gradient(vec2 delta,vec2 travel,bool vertical) {
	float a = vertical ? travel.x : travel.y;
	float dt = -(vertical ? delta.x : delta.y)*sign(a)/max(.002,abs(a));
	return vertical ? vec2(dt,delta.y+dt*travel.y) : vec2(delta.x+dt*travel.x,dt);
}

vec3 suite_surface(vec3 hit,vec2 travel,vec2 dx,vec2 dy,vec3 rear,
		float decor,vec2 tenant,vec2 size,float depth) {
	vec2 border = min(hit.xy,1.-hit.xy);
	float joint = min(border.x*size.x,border.y*size.y);
	if (hit.z>=1.) return rear*(.61+.39*smoothstep(.0,.44,joint));
	bool vertical = border.x<border.y;
	vec2 gx = return_gradient(dx,travel,vertical);
	vec2 gy = return_gradient(dy,travel,vertical);
	vec3 c;
	if (vertical) {
		vec2 uv = vec2(hit.z,hit.y);
		if (hit.x>.5) {
			uv.x=1.-uv.x;
			gx.x=-gx.x;
			gy.x=-gy.x;
		}
		c = textureGrad(room_panels,vec3(uv,decor),gx,gy).rgb;
		float light = .31+.45*tenant.x;
		if (decor==0. && tenant.y<.47) {
			// Alternate plaster returns with shelving along the office run.
			vec3 plaster=textureGrad(plinth_stone,uv*1.4+tenant,gx*1.4,gy*1.4).rgb;
			c = mix(c,plaster*vec3(.17,.146,.113),.91);
		}
		c *= light*(.57+.43*smoothstep(.0,.21,border.y));
	} else if (hit.y<.5) {
		c = textureGrad(room_ceilings,vec3(hit.x,hit.z,decor),gx,gy).rgb;
		c *= (.37+.13*tenant.y)*(.6+.4*smoothstep(.0,.12,border.x));
	} else {
		// Keep the floor in its own UV chart. A map of wall luminance
		// would smear lamps and blinds across the horizontal surface.
		vec2 scale=vec2(size.x,depth)*.49;
		vec3 stone=textureGrad(plinth_stone,hit.xz*scale+tenant,gx*scale,gy*scale).rgb;
		c = (vec3(.018,.021,.025)+stone*vec3(.15,.145,.139))*(.52+.68*hit.z);
		c *= .42+.58*smoothstep(.0,.31,border.x*size.x);
	}
	// Soft contact at the back and the shadow of the front slab.
	c *= .43+.57*smoothstep(.0,.39,min(hit.z,1.-hit.z)*depth);
	return c;
}

// The shade hangs on a track 16 cm behind the glass. Stop the ray at
// this plane before it reaches other faces. Filter folds at long range.
vec3 veiled_light(vec3 room,vec2 q,vec2 shift,vec2 size,vec2 tenant,float px,
		vec3 lamp,float occupied){
	vec2 cloth=(q+shift*.16)*size;
	float drape_offset=abs(cloth.x-size.x*.5);
	float opening=size.x*(.08+.41*tenant.y);
	float curtain_mask=smoothstep(opening-.019,opening+.019+px,drape_offset);
	float hem=smoothstep(.11,.128+px,size.y-cloth.y);
	float coverage=curtain_mask*hem*smoothstep(.44,.58,tenant.x);
	float phase=cloth.x*39.+.23*sin(5.1*cloth.x+tenant.y*9.);
	float fold=(cos(phase)+.22*cos(2.*phase+.51))*(1.-smoothstep(.015,.119,px));
	float lit=.34+.66*smoothstep(.0,.76,cloth.y);
	vec3 fabric=lamp*(.026+.14*occupied)*lit*(1.+fold*.28);
	return mix(room,fabric+room*(.14+.052*fold),coverage*.9);
}

// A separately occluded object plane. These cutouts move independently
// of both the exterior reflection and the furnished rear wall. The floor
// hit receives a matching footprint and contact shadow.
vec3 suite_furniture(vec3 inside,vec3 hit,vec2 q,vec2 travel,vec2 size,
		vec2 dx,vec2 dy,vec2 tenant,float decor,float fade) {
	float obj = decor==0. ? (tenant.y>.68 ? 1. : 0.) :
		(decor==1. ? 3. : (decor==2. ? 2. : 1.));
	vec2 wh = vec2(2.47,1.49);
	if (obj==1.) wh=vec2(2.32,2.64);
	if (obj==2.) wh=vec2(3.42,1.37);
	if (obj==3.) wh=vec2(2.75,1.56);
	wh *= (.88+.23*tenant.y)*min(1.,size.x/6.);
	float t = .29+.29*tenant.x;
	float centre = .27+.46*tenant.y;
	vec2 scale = size/wh;
	vec2 pos = (q+travel*t-vec2(centre,1.))*scale+vec2(.5,1.);
	vec2 close = (vec2(hit.x,hit.z)-vec2(centre,t))*vec2(2.*scale.x,6.2);
	if (hit.y>.9999 && hit.z<1.) inside *= 1.-.71*exp(-1.9*dot(close,close))*fade;
	if (min(pos.x,pos.y)>.0 && max(pos.x,pos.y)<1. && hit.z>=t) {
		vec4 thing = textureGrad(room_panels,vec3(pos,4.+obj),dx*scale,dy*scale);
		vec3 tint = mix(vec3(.51,.64,.79),vec3(.95,.76,.53),tenant.x);
		if (obj==2.) tint=vec3(.94,.52,.56);
		float lamp = smoothstep(.19,.79,max(thing.r,thing.b));
		vec3 lit = thing.rgb*mix(tint,vec3(1.37),lamp);
		inside = mix(inside,lit,thing.a*fade);
	}
	return inside;
}
