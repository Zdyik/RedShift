// Local, finite emitters for a suite. Evaluate the reflected ray in
// room coordinates, including when the real fixtures are off screen.
// Filter the solid angle with the roughness lobe. This is a highlight
// approximation, not a screen read, ray trace or LTC lookup.
float shade_reflection(vec3 pt,vec3 ray,float spread,vec4 light){
	vec3 d=light.xyz-pt;
	float t=max(.0,dot(d,ray));
	float visible=light.w/(light.w+.012+t*spread);
	float miss=length(d-ray*t);
	return (1.-smoothstep(.36,1.13,miss/(light.w+.012+t*spread)))*visible*visible;
}
float track_reflection(vec3 pt,vec3 ray,float spread){
	// The track in RelaySuite._track is split into six one-metre lenses.
	float h=3.377-pt.y;
	float t=h/max(.035,ray.y);
	vec2 xz=pt.xz+ray.xz*t;
	float blur=.012+spread*max(.0,t);
	vec2 miss=abs(xz+vec2(0.,.27))-vec2(3.034,.038);
	float att=1.-smoothstep(0.,blur,length(max(miss,vec2(0.))));
	return att*.038/(.038+blur)*smoothstep(.04,.21,ray.y)*smoothstep(.01,.13,h);
}
