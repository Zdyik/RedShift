// A beam replaces part of the unshadowed analytic light on its own mesh.
// Its reflector approximates one diffuse return from a finite table or wall.
// Positions, directions and receiver normals share world space. RGB is linear.
uniform int beam_count=0;
uniform vec4 beam_data[16];

vec4 local_return(vec3 p,vec3 normal,vec3 view,vec3 diffuse,float metal,float rough,float ao){
	vec3 bounce=vec3(0.);
	float live=0.;
	for(int i=0;i<beam_count;i++){
		vec4 source=beam_data[i*4];
		vec4 direction=beam_data[i*4+1];
		vec4 plane=beam_data[i*4+2];
		vec4 tint=beam_data[i*4+3];
		vec3 path=p-source.xyz;
		vec3 offset=path-direction.xyz*plane.w;
		float radius=tint.w;
		float r2=radius*radius;
		if(dot(offset,offset)>r2*3.24) continue;
		float cone=dot(path,direction.xyz)/max(.001,length(path));
		float inside=smoothstep(direction.w,direction.w+.24,cone);
		float reach=1.-smoothstep(.72,1.76,length(offset)/radius);
		live=max(live,reach*inside*source.w);
		float height=dot(offset,plane.xyz);
		if(height<.002 || height>radius)continue;
		vec3 along=offset-plane.xyz*height;
		// A broad reflector seen near its centre fills the lower hemisphere.
		// As the object recedes, its solid angle shrinks and shifts sideways.
		float spread=radius*.49;
		float radial=dot(along,along)/r2;
		vec3 axis=normalize(-plane.xyz*(height+spread)-along*min(1.,.18+radial));
		float vis=1.-smoothstep(.35,1.44,radial);
		float solid=spread*spread/(spread*spread+height*height);
		float wrap=.47*solid;
		float exposed=clamp((dot(normal,axis)+wrap)/(1.+wrap),0.,1.);
		float reflectance=pow(1.-clamp(dot(normal,view),0.,1.),5.);
		vec3 f0=mix(vec3(.035),diffuse,metal);
		float arc=smoothstep(1.-.86*solid-.27*rough,1.,dot(reflect(-view,normal),axis));
		vec3 body=diffuse*(1.-metal)*exposed;
		vec3 rim=mix(f0,vec3(1.),reflectance)*arc*(1.-.66*rough);
		bounce+=tint.rgb*(body+rim)*(.46*vis*solid*ao);
	}
	return vec4(bounce,live);
}
