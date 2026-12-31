// Scene-linear camera radiance. Separate coefficients for light lost on the
// direct ray and light scattered back into the ray (metres, not device Z).
// Fresh river, estuary, night harbour. Profiles are art-directed, not surveys.
uniform sampler2D dive_scene : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D dive_z : hint_depth_texture, repeat_disable, filter_nearest;
uniform float dive_profile = 0.;
uniform vec2 dive_offset;
uniform vec4 dive_light = vec4(.24,.8,.55,1.);

float dive_day(){
	return smoothstep(.19,3.32,dive_light.w);
}

vec3 dive_coeff(float kind){
	vec3 k=mix(vec3(.43,.186,.212),vec3(.365,.153,.131),min(kind,1.));
	return mix(k,vec3(.46,.212,.168),max(kind-1.,0.));
}

vec3 dive_water(float kind, float depth_m, vec3 ray){
	vec3 haze=mix(vec3(.034,.158,.151),vec3(.024,.139,.176),min(kind,1.));
	haze=mix(haze,vec3(.022,.086,.149),max(kind-1.,0.));
	float sky=.69+.72*ray.y+.36*ray.y*ray.y;
	return haze*sky*(.265+.735*sqrt(dive_day()))*exp(-.092*max(.0,depth_m));
}

// Wave slopes in an origin-stable horizontal basis. Use packets with
// distinct phase speeds so highlights at fixed world points evolve.
vec2 dive_chop(vec2 p,float t){
	vec3 phase=vec3(dot(p,vec2(4.31,7.02)),dot(p,vec2(-8.8,2.75)),dot(p,vec2(6.43,-13.28)));
	vec3 major=sin(phase+t*vec3(6.5,7.91,9.8));
	vec3 minor=cos(phase.yzx*2.73-t*vec3(9.4,12.3,13.7)+major.zxy*1.78);
	return vec2(major.x+major.z*.53,major.y-major.x*.45)+.47*vec2(minor.x-minor.z*.63,minor.y+minor.z*.57);
}

vec3 dive_path(vec3 source,vec3 ray,float metres,float below,float kind){
	vec3 transfer=exp(-dive_coeff(kind)*metres);
	vec3 veil=1.-exp(-vec3(.244,.159,.14)*metres);
	return source*transfer+dive_water(kind,below,ray)*veil;
}

// Evaluate the identical in-scattering term on rays ending at the water
// surface and on rays ending at opaque objects. Otherwise a distant plane
// edge is visible even when both direct terms have attenuated to zero.
vec3 dive_shafts(vec3 camera,vec3 ray,float dist,float below,float kind,vec3 light){
	vec2 tilt=light.xz/max(.42,light.y);
	vec2 start=camera.xz+dive_offset+below*tilt;
	vec2 drift=(ray.xz-ray.y*tilt)*min(13.,dist);
	// Integrate three oblique light bands over the ray segment in closed
	// form. The sinc term averages high frequencies over long paths and
	// goes to unity when looking directly into a shaft.
	vec3 kx=vec3(.58,-1.25,.94),kz=vec3(.95,.39,-1.78);
	vec2 centre=start+drift*.5;
	vec3 phase=centre.x*kx+centre.y*kz+TIME*vec3(.51,.62,.77);
	vec3 half_phase=max(vec3(.0001),abs(drift.x*kx+drift.y*kz)*.5);
	float streak=dot(sin(phase)*sin(half_phase)/half_phase,vec3(.23,.17,.15));
	return dive_water(kind,below,ray)*streak
		*(.46+.64*dive_day())*(.35+.86*pow(max(.0,dot(ray,light)),4.))*(1.-exp(-dist*.32));
}

float dive_edge(vec2 uv){
	vec2 margin=min(uv,1.-uv);
	return smoothstep(.0,.043,min(margin.x,margin.y));
}
