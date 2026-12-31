// One layer is a complete four-storey elevation, not an atlas of single
// panes. Independent mip chains average through actual piers and string
// courses. A return wall can lose its columns without losing its floors.
uniform sampler2DArray town_fronts : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray town_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray town_rooms : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
#include "res://shaders/room_volume.gdshaderinc"

// The sash and ornaments stay on the near sheet. A different intersection
// is calculated behind each clear aperture, including oblique side views.
vec3 town_interior(vec2 unit,vec2 size,vec3 ray,float room_id,float depth,
		vec2 dx,vec2 dy) {
	vec2 travel = ray.xy*depth/(size*max(.09,ray.z));
	vec3 hit = room_exit(fract(unit),travel);
	vec2 pos = room_projection(hit,.341);
	float width = 1.22+.57*(1.-hit.z);
	vec3 col = textureGrad(town_rooms,vec3(pos,room_id),dx*width,dy*width).rgb;
	float shade = mix(.58,1.,smoothstep(.0,.66,hit.z));
	return col*shade;
}

// unit runs right and DOWN in bays. Pass differentials of the continuous
// face, taken before changing floor, wrapping, or tracing the recess.
vec4 town_plate(vec2 unit, vec2 dx, vec2 dy, float layer, vec3 ray, vec2 depth_ratio,
		out vec2 tilt, out float aperture, out float resolved) {
	vec2 extent = abs(dx)+abs(dy);
	float width = max(extent.x,extent.y);
	resolved = 1.-smoothstep(.14,.56,width);
	vec3 uv = vec3(unit*.25,layer);
	// Keep the finest levels for arm's-length views. A small reconstruction
	// margin when the lattice undersamples suppresses shimmer in camera pans.
	float filter_scale = mix(1.,1.56,smoothstep(.004,.034,width));
	dx *= .25*filter_scale;
	dy *= .25*filter_scale;
	float close = (1.-smoothstep(.009,.044,width))*smoothstep(.12,.39,ray.z);
	if (close>.0) {
		// The wall plane is at .165. Stop at a projecting jamb instead
		// of dragging its colour into the adjoining window at grazing angles.
		vec2 travel = ray.xy/max(.2,ray.z)*depth_ratio*.25*close;
		float t = .0;
		float prev = .0;
		for (int i=0;i<5;i++) {
			float gap = textureGrad(town_relief,vec3(uv.xy+travel*t,layer),dx,dy).b-.165-t;
			if (gap<=.0) {
				t -= .2*clamp(-gap/max(prev-gap,.001),.0,1.);
				break;
			}
			prev = gap;
			t += .2;
		}
		uv.xy += travel*max(t,.0);
	}
	vec4 surface = textureGrad(town_relief,uv,dx,dy);
	aperture = surface.a;
	tilt = (surface.rg*2.-1.)*(1.-smoothstep(.009,.05,width));
	return textureGrad(town_fronts,uv,dx,dy);
}
