// For shallow films, the falling streak dents a wet coating and pushes
// a very short crown out into the pores. Its maximum 42 mm radius fits
// inside the 50 mm margin guaranteed by rain_event in every cell.
vec3 rain_dent(vec2 point,float seconds,float pixel){
	vec2 cell=floor(point*RAIN_GRID);
	vec4 hit=rain_event(cell,seconds,false);
	float t=hit.z;
	if(t>.24 || planet_weather.x<.001)return vec3(0.);
	vec2 offset=(fract(point*RAIN_GRID)-hit.xy)/RAIN_GRID;
	float r=length(offset);
	float front=r-.002-.12*t;
	float wave=(1.-smoothstep(.0,.009+pixel,abs(front)))*sin(front*409.);
	float pulse=(1.-smoothstep(.0,.24,t))*hit.w*rain_event_weight(hit);
	return vec3(wave*offset/max(.001,r),1.-smoothstep(.005,.037,r))*pulse;
}

// Keep aggregate, oxide and paint underneath a second mobile normal.
// Water runs over a top face and around the rounded edge into the
// upright return. A single uphill coordinate unfolds both surfaces.
void rain_contact(vec2 face,vec2 world_xz,vec3 tangent,vec3 uphill,vec3 view,mat3 inv_view,
		float pixel,float seconds,float amount,float porosity,float top,
		inout vec3 base,inout vec3 normal,inout float rough,inout vec3 light){
	if(pixel>.009 || amount<.001)return;
	float fade=(1.-smoothstep(.0023,.009,pixel))*amount;
	vec4 film=beaded_rain(face,pixel,seconds,.89,1.);
	if(pixel<.0055 && porosity>.12){
		// A rough, saturated edge also releases larger, slower drops.
		// Darkening along a wet path persists after its bead has left.
		vec4 run=runnel(face*.64+.78,pixel*.64,seconds*.78,.121,28.4);
		run.z*=.86;
		film.z*=1.-.7*run.w;
		film=capillary_join(film,run);
	}
	vec3 impact=rain_dent(world_xz,seconds,pixel)*top;
	float wetness=clamp(.32+(.41-.19*porosity)*top+.58*film.w+.29*impact.z,.0,1.);
	float water=fade*wetness*planet_weather.y;
	float beads=fade*film.z*(1.-.42*porosity);
	// Water fills the hollows of porous stone first. Leftover air pockets
	// break up the reflection even within a broad, freshly wet area.
	base*=1.-(.14+.21*porosity)*water-.23*beads-.22*film.w*fade;
	rough=mix(rough,.117+.119*porosity,water);
	rough=mix(rough,.092,beads);
	vec3 tilt=wet_tilt(normal,tangent,uphill,film.xy);
	vec3 outgoing=normalize(normal+tilt*beads*1.31+transpose(inv_view)*vec3(impact.x,0.,impact.y)*.53*fade);
	vec3 ray=inv_view*reflect(-view,outgoing);
	float grazing=pow(1.-clamp(dot(view,outgoing),.0,1.),4.);
	float fresnel=(.027+.56*grazing)*water+.22*beads;
	vec3 reflection=night_reflection(ray,vec3(world_xz.x,.1,world_xz.y),rough);
	light+=reflection*fresnel*(1.-.51*porosity);
	light+=vec3(.053,.096,.123)*beads*smoothstep(.22,.84,ray.y);
	normal=outgoing;
}
