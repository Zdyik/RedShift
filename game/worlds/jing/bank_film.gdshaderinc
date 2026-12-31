// Distances are in metres in a gravity-aligned frame fixed to the stone.
// A pinned drop grows, releases on a steep face and leaves a damp streak.
// XY = outward normal on the cap, Z = lens coverage, W = residue.
vec4 deposit(vec2 p,float px,float spray,float slope,float salt){
	vec2 id=floor(p);
	vec3 seed=hash33(vec3(id,salt));
	vec3 random=hash33(vec3(id.yx,salt+17.31));
	float cycle=TIME*(.083+.27*spray)*(.68+.58*seed.x)+seed.z;
	float age=fract(cycle);
	float run=smoothstep(.34,.85,age)*smoothstep(.59,.9,seed.y)*slope;
	float growth=smoothstep(.0,.19,age)*(1.-smoothstep(.74,.99,age));
	float r=(.051+.159*random.z*random.z)*growth;
	vec2 origin=vec2(.24+.52*random.x,.46+.27*random.y);
	vec2 d=fract(p)-origin;
	float channel=d.x+.016*sin(d.y*16.+seed.z*31.);
	float wake=(1.-smoothstep(.004,.043,abs(channel)))*smoothstep(.0,.04,-d.y);
	wake*=smoothstep(-.23*run-.04,-.23*run+.041,d.y);
	d.y+=.23*run;
	d.x=channel;
	d.y*=1.-.22*run;
	vec2 lens=d/max(r,.002);
	float radius=length(d);
	float mask=1.-smoothstep(r-.55*px,r+.55*px,radius);
	mask*=smoothstep(.27,.85,r/max(px,.001))*smoothstep(.12,.86,seed.x+spray*.37);
	return vec4(lens*mask,mask,wake*growth);
}

// X/Y are tangent slopes. On steep faces use the vertical plane, on
// flatter faces drops pool in the pores. The density follows spray and
// capillary uptake instead of a uniform gloss threshold.
vec4 rivulets(vec3 pos,vec3 outward,float gap,float mist,float footprint,out float wet,out float glaze) {
	wet=.0;
	glaze=.0;
	if(gap<-.036 || gap>.79) return vec4(.0);
	float standing=1.-smoothstep(-.025,.028,gap);
	float capillary=vnoise3(pos*5.87);
	float flutes=vnoise3(pos*vec3(27.,4.1,27.));
	float seep=.083+.204*capillary+.194*mist;
	float rough_gap=gap+.067*(vnoise3(pos*29.6)-.5)+.124*(flutes-.5);
	wet=1.-smoothstep(.019,seep,rough_gap);
	float trace=smoothstep(.018,.049,gap)*(1.-smoothstep(seep,.31+.46*mist,rough_gap));
	float sheen=1.-smoothstep(.006,.112+.092*mist,rough_gap);
	glaze=max(standing,sheen);
	if(trace<=.001 || footprint>.008) return vec4(.0);
	float vertical=1.-smoothstep(.58,.85,abs(outward.y));
	vec3 right=abs(outward.z)>abs(outward.x)?vec3(1.,0.,0.):vec3(0.,0.,1.);
	vec3 up=vec3(.0,1.,.0);
	if(vertical<.5) {right=vec3(1.,0.,0.);up=vec3(0.,0.,1.);}
	vec2 uv=vec2(dot(pos,right),dot(pos,up));
	float px=max(.00005,footprint);
	vec4 a=deposit(uv*29.4,px*29.4,mist,vertical,43.5);
	vec4 b=deposit(uv*82.7,px*82.7,mist,.0,87.4);
	vec4 drops=(a+b*(1.-a.z)*.84)*trace;
	// Longer drainage threads on steep rock. The residual strip narrows
	// and darkens after the moving bead has passed, then drains away.
	vec2 streak=uv*vec2(15.2,7.6);
	vec3 salt=hash33(vec3(floor(streak),119.4));
	float age=fract(TIME*(.132+.16*mist)+salt.y);
	float tip=.77-.55*smoothstep(.21,.86,age);
	vec2 d=fract(streak)-vec2(.21+.58*salt.z,tip);
	d.x+=.038*sin(uv.y*43.+salt.y*7.)+.093*(flutes-.5);
	float active=smoothstep(.5,.86,salt.x)*vertical*trace*smoothstep(.0,.19,age)*(1.-smoothstep(.84,.99,age));
	float width=.029+.026*salt.z;
	float film=(1.-smoothstep(.0,width,abs(d.x)))*smoothstep(-.015,.03,d.y)*(1.-smoothstep(.73,.82,fract(streak.y)));
	vec2 ball=d*vec2(.91,1.64)/width;
	float cap=active*(1.-smoothstep(.71,1.15,length(ball)));
	drops.xy+=ball*cap;
	drops.z=max(drops.z,cap);
	drops.w=max(drops.w,film*active);
	glaze=max(glaze,clamp(drops.z+.91*drops.w+.61*wet*capillary,0.,1.));
	wet=clamp(wet+.83*drops.w+.48*drops.z,0.,1.);
	vec3 tilt=right*drops.x+up*drops.y;
	return vec4(tilt-outward*dot(outward,tilt),drops.z);
}
