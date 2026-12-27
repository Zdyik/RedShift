// One diffuse return from the movable contents of this room. All points
// are in metres in the unit frame (also while the station turns). Slots
// belong to each active room, never to the shared deck material.
uniform vec4 return_key = vec4(0.0);
uniform vec4 patch_0 = vec4(0.0);
uniform vec4 flux_0 = vec4(0.0);
uniform vec4 patch_1 = vec4(0.0);
uniform vec4 flux_1 = vec4(0.0);
uniform vec4 patch_2 = vec4(0.0);
uniform vec4 flux_2 = vec4(0.0);
uniform vec4 patch_3 = vec4(0.0);
uniform vec4 flux_3 = vec4(0.0);
uniform vec4 patch_4 = vec4(0.0);
uniform vec4 flux_4 = vec4(0.0);
uniform vec4 patch_5 = vec4(0.0);
uniform vec4 flux_5 = vec4(0.0);

// centre.xyz, equivalent projected radius, diffuse radiance.rgb, support y
vec3 object_return(vec4 patch_data, vec4 flux, vec3 p, vec3 n){
	vec3 to=patch_data.xyz-p;
	float d2=dot(to,to);
	float r=patch_data.w;
	float a=r*r;
	// Reject receivers below the supporting slab. This also keeps light from
	// a tabletop object off the floor underneath it.
	if(d2>=36.*a || p.y<flux.w-.003)return vec3(0.);
	vec3 dir=to*inversesqrt(max(d2,.000001));
	float incident=max(0.,dot(n,dir));
	float phase=dot(normalize(return_key.xyz-patch_data.xyz),-dir);
	float solid=a/(d2+a);
	return flux.rgb*(incident*solid*(.57+.43*phase)*(1.-smoothstep(12.*a,36.*a,d2)));
}
vec3 room_scatter(vec3 p,vec3 n,vec3 diffuse){
	if(return_key.w<.5)return vec3(0.);
	vec3 sum=object_return(patch_0,flux_0,p,n);
	if(return_key.w>1.5)sum+=object_return(patch_1,flux_1,p,n);
	if(return_key.w>2.5)sum+=object_return(patch_2,flux_2,p,n);
	if(return_key.w>3.5)sum+=object_return(patch_3,flux_3,p,n);
	if(return_key.w>4.5)sum+=object_return(patch_4,flux_4,p,n);
	if(return_key.w>5.5)sum+=object_return(patch_5,flux_5,p,n);
	return diffuse*sum;
}
