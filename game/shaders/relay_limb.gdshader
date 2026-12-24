shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
varying vec3 aim;
void vertex(){
	aim=VERTEX-(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}
float hash(vec2 v){
	vec3 p=fract(vec3(v.xyx)*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float value(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),
		mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
float mist(vec2 p){
	float v=0.;
	float a=.53;
	for(int i=0;i<6;i++){
		v+=a*value(p);
		a*=.495;
		p=mat2(vec2(1.66,1.27),vec2(-1.27,1.66))*p+vec2(17.1,11.);
	}
	return v;
}
vec3 stars(vec2 uv,float scale){
	vec2 q=uv*scale;
	float seed=hash(floor(q));
	float light=(1.-smoothstep(.01,.16,length(fract(q)-.5)))*step(.982,seed);
	return mix(vec3(.52,.83,1.2),vec3(1.1,.87,.71),fract(71.*seed))*light*(.32+fract(162.*seed)*1.6);
}
void fragment(){
	vec3 r=normalize(aim);
	vec2 uv=vec2(atan(r.x,-r.z),asin(clamp(r.y,-1.,1.)));
	vec3 sun=normalize(vec3(.54,.35,-1.));
	float glow=pow(max(dot(r,sun),.0),12.);
	float band=mist(uv*vec2(2.3,4.8)+3.7);
	vec3 c=mix(vec3(.009,.023,.073),vec3(.081,.16,.32),band*band)+vec3(.3,.24,.19)*glow;
	c+=stars(uv,87.)+stars(uv,191.)*.51;
	// A curved limb stays fixed in station space while the gallery moves past it.
	vec3 centre=normalize(vec3(-.36,-.91,-.56));
	float d=dot(centre,r);
	float limb=d-.477;
	c+=vec3(.044,.29,.51)*exp(-abs(limb)*13.);
	c+=vec3(.58,1.07,1.24)*exp(-abs(limb)*139.);
	if(limb>0.){
		float along=d-sqrt(max(0.,d*d-.477*.477));
		vec3 n=normalize(r*along-centre);
		vec2 map=n.xz*vec2(8.,15.);
		map+=vec2(mist(map*1.21),mist(map*.8+1.1))*1.74;
		float cloud=mist(map*3.5);
		float light=.39+.53*smoothstep(-.5,.68,dot(n,sun));
		vec3 sea=mix(vec3(.012,.068,.165),vec3(.035,.35,.52),mist(map*.92)*.96);
		vec3 planet=mix(sea,vec3(.8,.9,.96),smoothstep(.41,.77,cloud))*light;
		planet=mix(planet,vec3(.14,.49,.81),.7*exp(-limb*7.));
		c=mix(c,planet,smoothstep(0.,.024,limb));
	}
	ALBEDO=c;
}
