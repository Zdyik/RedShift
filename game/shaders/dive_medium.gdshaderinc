// Included after each map's dive_height(xz, camera, surface_origin).
// Reconstruct the near plane in view space, including camera roll. Sampling
// its wet fraction prevents an all-screen switch at the mean sea level.
#include "res://shaders/dive_optics.gdshaderinc"
#include "res://shaders/dive_flux.gdshaderinc"
#ifdef BRUMERE_RECEIVER
#include "res://worlds/brumere/receiver_flux.gdshaderinc"
#endif
varying float dive_wet;
varying vec3 dive_vector;
varying float dive_base;

void vertex(){
	POSITION=vec4(VERTEX.xy,1.,1.);
	vec4 near_v=INV_PROJECTION_MATRIX*POSITION;
	dive_vector=mat3(INV_VIEW_MATRIX)*(near_v.xyz/near_v.w);
	vec3 lens=CAMERA_POSITION_WORLD+dive_vector;
	dive_base=MODEL_MATRIX[3].y;
	dive_wet=dive_base-lens.y;
	if(abs(dive_wet)<1.48){
		dive_wet=dive_height(lens.xz,CAMERA_POSITION_WORLD,MODEL_MATRIX[3].xyz)-lens.y;
	}
}

void fragment(){
	float band=max(.00001,fwidth(dive_wet));
	if(dive_wet < -band) discard;
	vec2 uv=SCREEN_UV;
	float raw=textureLod(dive_z,uv,0.).r;
	vec4 hit=INV_PROJECTION_MATRIX*vec4(uv*2.-1.,raw,1.);
	vec3 ray=normalize(dive_vector);
	float dist=clamp(length(hit.xyz)/max(hit.w,.000001),.0,88.);
	vec3 end=CAMERA_POSITION_WORLD+ray*dist;
	// The displaced surface covers the air endpoint on these rays. Do not
	// shade a second water column behind it. Leave a generous crest margin.
	if(end.y>dive_base+1.6) discard;
	float below=max(.0,dive_base-CAMERA_POSITION_WORLD.y);
	float cover=max(.0,dive_base-end.y);
	vec3 sun=normalize(dive_light.xyz);
	vec3 light=-refract(-sun,vec3(0.,1.,0.),.75019);
	vec2 tilt=light.xz/max(.42,light.y);
	vec2 floor_uv=end.xz+dive_offset+tilt*cover;
	float pixel=length(fwidth(floor_uv));
	vec3 normal=cross(dFdx(end),dFdy(end));
	// Orient the receiver towards the lens. Lighting the absolute value
	// would project the brightest caustics onto the backs of the stones.
	normal*=inversesqrt(max(dot(normal,normal),1e-18));
	if(dot(normal,ray)>.0) normal=-normal;
	float incidence=max(.0,dot(normal,light));
	float reach=smoothstep(.025,.24,cover)*exp(-.21*cover)*(1.-smoothstep(.023,.16,pixel));
	float focus=0.;
	if(reach>.001){
#ifdef BRUMERE_RECEIVER
		focus=receiver_flux(floor_uv,TIME,pixel,cover);
#else
		focus=dive_focus(floor_uv,TIME,pixel,cover);
#endif
		focus*=reach*(.33+.74*dive_day())*(.09+.91*incidence);
	}
	vec3 source=textureLod(dive_scene,uv,0.).rgb;
	// Do not let the skybox shine through a hole in the bed or under a pier.
	source*=1.-smoothstep(35.,68.,dist);
	// A near sunlit bed returns some diffuse skylight. Keep the coloured
	// path loss and fall off before the water fills the distant view.
	float fill=dive_day()*(1.-smoothstep(2.,6.4,dist))*smoothstep(.04,.38,cover);
	source*=vec3(.92,1.08,1.14)*exp(-cover*vec3(.159,.062,.069))*max(.12,1.+focus);
	source*=1.+fill*(.22+.24*max(.0,normal.y))*vec3(1.36,1.,.78);
#ifdef BRUMERE_RECEIVER
	// Warm, concentrated downwelling light on exposed faces, with
	// blue-green ambient fill retained in the cracks. Do not displace
	// the captured pebbles, or shade the distant haze twice.
	float lit=smoothstep(.16,.93,incidence);
	vec3 local=mix(vec3(.78,.84,.88),vec3(1.43,1.22,1.06),lit);
	// This overcast coast has a much lower peak key than the other
	// climates. Drive the fill from its actual daylight range.
	float daylight=smoothstep(.08,.92,dive_light.w);
	float near_bed=(1.-smoothstep(2.35,7.5,dist))*smoothstep(.035,.40,cover);
	source*=mix(vec3(1.),local,daylight*near_bed);
	source+=source*max(.0,focus)*lit*daylight*vec3(1.08,.91,.65);
#endif
	vec3 colour=dive_path(source,ray,dist,below,dive_profile);
	// Oblique, surface-locked shafts. Integrate across the visible segment
	// only, so the foreground cannot pick up rays from behind a solid wall.
	colour+=dive_shafts(CAMERA_POSITION_WORLD,ray,dist,below,dive_profile,light);
	// A narrow refracting rim on the wetted side of a lens, in pixel units.
	float line=abs(dive_wet)/band;
	colour*=1.-.37*exp(-line*.25);
	colour+=vec3(.038,.073,.069)*exp(-abs(line-2.1)*1.33);
	ALBEDO=max(vec3(.0),colour);
	ALPHA=smoothstep(-.65,.65,dive_wet/band);
}
