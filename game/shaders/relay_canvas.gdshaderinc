uniform vec3 dye : source_color = vec3(.22);
varying vec3 weave_position;

void canvas_surface(vec3 v,inout vec3 n,vec3 eye,out vec3 albedo,out float roughness,out float specular){
	vec3 p=weave_position;
	float pixel=max(.00001,length(fwidth(p)));
	float close=1.-smoothstep(.00085,.0035,pixel);
	vec2 q=vec2(p.x+p.z*.78,p.y);
	float warp=sin(2220.*q.x+6.*sin(p.y*13.))*sin(2160.*q.y);
	float folds=vnoise3(p*vec3(21.,42.,19.));
	float nap=.8+.32*folds+.13*warp*close;
	float rim=pow(1.-clamp(dot(n,eye),0.,1.),3.);
	albedo=dye*nap+vec3(.025,.031,.034)*rim;
	roughness=.73+.11*folds;
	specular=.21;
	n=bump_dd(v,n,folds*.0017+warp*close*.000057,1.);
}
