#include "res://shaders/common.gdshaderinc"
#include "res://worlds/jing/river_surface.gdshaderinc"
uniform sampler2D behind : hint_screen_texture, repeat_disable, filter_linear;
#include "res://worlds/jing/river_trace.gdshaderinc"

// Reproject two points on the transmitted ray and refine its length
// against opaque geometry. Reject foreground pixels in world height,
// including the dry gunwale and stones which lean over the water.
vec3 transmit(vec3 at,vec3 dir,vec3 up,vec2 uv,float path,float depth,mat4 proj,mat4 ip) {
	float descent = max(.12,-dot(up,dir));
	float len = depth/descent;
	if (depth>3.8 || -at.z>88.) return vec3(uv,len);
	float confidence = 1.-smoothstep(1.56,3.8,depth);
	vec2 under = uv;
	for (int i=0;i<2;i++) {
		vec3 q = at+dir*min(1.46,len);
		vec4 clip = proj*vec4(q,1.);
		vec2 aim = clip.xy/clip.w*.5+.5;
		vec2 edge = min(aim,1.-aim);
		confidence *= smoothstep(.001,.027,min(edge.x,edge.y));
		float z = eye_z(aim,ip);
		float drop = dot(at-q*(z/max(.03,-q.z)),up);
		float valid = smoothstep(-.001,.009,drop)*smoothstep(-.02,.012,z+at.z);
		// Crossing a depth discontinuity should never import a distant
		// facade into the thin layer of water above a nearby object.
		valid *= 1.-smoothstep(.09+.53*path,.36+path,abs(z+at.z)-path);
		confidence *= valid;
		len = mix(len,max(.0,drop)/descent,.56*valid);
		under = aim;
	}
	return vec3(mix(uv,under,confidence),mix(path,len,confidence));
}

#include "res://shaders/dive_surface.gdshaderinc"

void fragment() {
	if (FRONT_FACING) {
		float t = TIME;
		vec2 centre = MODEL_MATRIX[3].xz+origin;
		vec2 q0 = centre-bridge_anchors.xy, q1 = centre-bridge_anchors.zw;
		vec2 bridge = river_local+(dot(q0,q0)<dot(q1,q1) ? q0 : q1);
		// Take derivatives before adding the atlas offset. Even when a
		// centimetre occupies several pixels the footprint stays continuous.
		float pixel = length(fwidth(river_local));
		float far = smoothstep(39.,226.,-VERTEX.z);
		mat2 wind = mat2(vec2(.915,.404),vec2(-.404,.915));
		vec2 skew = wind*river_xz;
		float fetch = smoothstep(.05,.87,drift_grain(skew*.036+t*.022,pixel*.02));
		float meander = drift_grain(skew*.52+vec2(-t*.12,t*.08),pixel*.31)-.5;
		vec2 a = skew*vec2(.62,2.17)+t*vec2(-.21,.63)+vec2(fetch,1.21*meander);
		vec2 swell;
		float large = psrdnoise(a,vec2(0.),t*.31,swell)*.45;
		float amp = (.68+fetch*.52)*(1.-far*.67)*(1.+.34*(1.-smoothstep(3.,11.,-VERTEX.z)));
		vec4 cap = ripple_band(wind*bridge+large*.05,pixel*.6,t);
		float ripple = cap.w*.72;
		vec2 gradient = transpose(wind)*(swell*vec2(.0057,.014)+cap.xy*.49)*(-amp);
		float froth, meniscus, flotsam, spread;
		gradient += river_motion(river_xz,bridge,far,pixel,large,ripple,froth,meniscus,flotsam,spread);
		vec3 up = mat3(VIEW_MATRIX)*vec3(0,1,0);
		float path = max(0.,eye_z(SCREEN_UV,INV_PROJECTION_MATRIX)+VERTEX.z)/max(.05,VIEW.z);
		float depth = path*max(.018,abs(dot(up,VIEW)));
		// A screen-depth derivative on the deformed mesh points away from
		// the visible contact even for an irregular rock or a curved hull.
		float gap = min(path,depth*3.4);
		vec2 rise = vec2(dFdx(gap),dFdy(gap));
		vec2 outward = dFdx(river_local)*rise.x+dFdy(river_local)*rise.y;
		float seam = (1.-smoothstep(.006,.073,gap))*(1.-smoothstep(.006,.05,pixel));
		outward *= inversesqrt(max(dot(outward,outward),1.e-15));
		float train = (1.-smoothstep(.018,.51,gap))*(1.-smoothstep(.006,.019,pixel));
		// Short reflected ripples lose coherence within a few wavelengths.
		float crest = sin(72.*gap-12.8*t+5.4*ripple+2.4*large)*train;
		gradient += outward*(.104*seam+.043*crest);
		// At the steep trailing face the detailed normal may face away
		// while the geometry still faces the camera. Keep its transverse
		// relief and bring only that receding component above grazing.
		vec3 look=mat3(INV_VIEW_MATRIX)*VIEW;
		float margin=.28*max(.0,look.y)*(1.+dot(gradient,gradient));
		float receding=max(.0,margin-look.y-dot(gradient,look.xz));
		gradient+=look.xz*min(.85,receding/max(.001,dot(look.xz,look.xz)))*smoothstep(.01,.23,aeration.x);
		vec3 n = normalize(vec3(gradient.x,1.,gradient.y));
		NORMAL = mat3(VIEW_MATRIX)*n;
		float cosi = clamp(dot(NORMAL,VIEW),0.,1.);
		float f = .021+.979*pow(1.-cosi,5.);
		// Shallow sediment belongs to the bed. The submerged cut of a hull
		// or a steep pier must not turn into a solid strip of sandy bottom.
		vec3 solid = VERTEX-VIEW*min(12.,path);
		vec3 surface = cross(dFdx(solid),dFdy(solid));
		float level = abs(dot(surface,up))*inversesqrt(max(1.e-18,dot(surface,surface)));
		float shallow = (1.-smoothstep(0.,.92,depth))*smoothstep(.58,.93,level);
		// Project refraction into the view plane. A world-space offset directly
		// added to screen UV would turn the distortion with the orbit camera.
		vec3 bent = refract(-VIEW,NORMAL,.7503);
		vec3 under = transmit(VERTEX,bent,up,SCREEN_UV,path,depth,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
		float through = under.z;
		vec3 bed = textureLod(behind,under.xy,0.).rgb;
		vec3 ray = reflect(-VIEW,NORMAL);
		vec3 hit = vec3(0.);
		if (-VERTEX.z<136. && dot(ray,mat3(VIEW_MATRIX)*vec3(0,1,0))>.002) {
			hit = mirror_ray(VERTEX,ray,SCREEN_UV,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,gap,96.,13);
			hit.z *= 1.-smoothstep(76.,136.,-VERTEX.z);
		}
		vec3 mirror = min(textureLod(behind,hit.xy,0.).rgb,vec3(5.));
		float contact = (1.-smoothstep(.015,.36,gap))*(1.-far);
		float wall = (1.-smoothstep(.13,.62,path))*(1.-far);
		// The sky is occluded where a solid actually meets its reflection.
		float obstructed = max(seam,wall*.8)*(1.-hit.z);
		mirror = mix(mirror,bed,obstructed)*(1.-.13*contact);
		hit.z = min(1.,hit.z+obstructed);
		float silt = clamp(drift_grain(river_xz*.142+vec2(-t*.027,0.)+large*.26,pixel*.08)+.14*flotsam,0.,1.);
		vec3 body = mix(vec3(.0035,.015,.018),vec3(.019,.035,.025),silt);
		body = mix(body,vec3(.034,.051,.031),shallow*(.32+.21*silt));
		// Keep the suspended air deeper and greener than foam. Back-lit
		// crests borrow the sun colour from the actual day/night lighting.
		float lift = smoothstep(.014,.116,elevation);
		float bubbles = aeration.x*clamp(.74+.42*flotsam+.32*ripple,.14,1.42);
		body += vec3(.007,.032,.031)*lift + vec3(.034,.093,.085)*bubbles;
		vec3 transmission = mix(.84,.99,contact)*exp(-vec3(1.95,1.37,1.51)*min(32.,through));
		// At an oblique view a single depth layer underestimates the path
		// below an overhang. Recover the missing attenuation gradually.
		float glancing = (1.-smoothstep(.29,.73,cosi))*smoothstep(.0,.25,path);
		transmission *= exp(-vec3(1.84,1.07,.93)*glancing*min(1.6,path));
		float wrack = (1.-smoothstep(.0,.136,depth))*(1.-far);
		float islands = smoothstep(.29,.84,flotsam+.31*ripple+.21*large);
		float fleck = max(froth,.29*islands*wrack*(1.-.69*meniscus))*(1.-.87*seam);
		// Short-lived light ribbons focus on the visible bed. Modulate the
		// captured radiance, so a shadowed rock cannot turn into a light source.
		float focus = smoothstep(.025,.24,depth)*(1.-smoothstep(.43,1.43,depth))*(1.-smoothstep(.026,.135,pixel));
		float fold = abs(large+.29*flotsam+.27*ripple);
		float caustic = 1.+focus*((1.-smoothstep(.01,.105,fold))*.43-.089);
		vec3 foam_colour = mix(vec3(.228,.298,.278),vec3(.49,.53,.49),smoothstep(.12,.85,fleck+.17*flotsam));
		ALBEDO = body*(1.-transmission)*(1.-.69*f)*(.86+fetch*.21)+foam_colour*fleck;
		ALBEDO *= 1.-.22*contact;
		ALBEDO += body*(.062+.048*crest)*train*(1.-seam);
		EMISSION = bed*transmission*(1.-f)*(.94+.08*silt)*caustic*(1.-.68*fleck)*(1.-.19*contact);
		// Use the HDR sky for reflections that leave the frame.
		// Break the hard transition between a dark arch and the fallback
		// sky where a footprint spans several different reflected rays.
		float variance=clamp(2.56*spread+.67*cap.z+.12*abs(ripple),.0,.42);
		vec4 reflected_scene = vec4(mirror,hit.z*(1.-.76*fleck)*(1.-variance*(1.-obstructed)));
		BACKLIGHT = vec3(.035,.128,.119)*(lift+.81*bubbles)*(1.-fleck);
		SPECULAR = (.355-.218*fleck)*(1.-.42*contact);
		ROUGHNESS = .049+.055*fetch+.33*fleck+.045*far-.021*meniscus+.069*min(.9,length(gradient))
			+.81*length(vec2(spread,.36*cap.z));
		float lens = dive_rim(VERTEX,INV_PROJECTION_MATRIX);
		ALBEDO *= lens;
		EMISSION *= lens;
#ifdef WATER_OWN_ENV
		vec3 world_ray = mat3(INV_VIEW_MATRIX)*ray;
		vec2 cover = river_supports(bridge,river_local+q1+vec2(0.,656.),elevation,world_ray,pixel);
		EMISSION += water_environment(world_ray,n,cosi,ROUGHNESS,SPECULAR,ALBEDO,reflected_scene,cover);
#else
		RADIANCE = reflected_scene;
#endif
	} else {
		// The water column already attenuates this ray. Forward+ must
		// not apply distant atmospheric haze a second time underneath.
		LIGHT_VERTEX = normalize(VERTEX)*.06;
		EMISSION = dive_exit(VERTEX,VIEW_MATRIX,INV_VIEW_MATRIX,PROJECTION_MATRIX,
			INV_PROJECTION_MATRIX,SCREEN_UV,MODEL_MATRIX[3].y,0.0);
		ALBEDO = vec3(0.);
		SPECULAR = 0.;
		ROUGHNESS = 1.;
	}
}
