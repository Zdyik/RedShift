shader_type spatial;
varying flat vec4 code;
varying vec3 p;
varying vec3 side;
void vertex(){
	code=INSTANCE_CUSTOM;
	p=VERTEX+.5;
	side=NORMAL;
}
void fragment(){
	vec3 c=code.rgb;
	c=mix(c*c,vec3(.19,.237,.268),.53);
	vec2 panel=vec2(abs(side.x)>.5?p.z:p.x,p.y*code.w);
	vec2 edge=abs(fract(panel)-.5);
	float seed=fract(sin(dot(floor(panel*vec2(4.,1.)),vec2(6.249,9.73))+code.w*5.4)*377.37);
	float lit=smoothstep(.38,.69,seed);
	float glass=(1.-smoothstep(.345,.45,edge.y))*(1.-smoothstep(.413,.49,abs(fract(panel.x*6.)-.5)));
	float rib=smoothstep(.408,.466,edge.x)+smoothstep(.385,.478,edge.y);
	vec3 pane=mix(vec3(.025,.046,.087),mix(vec3(.55,.361,.189),vec3(.235,.392,.52),seed),lit*.48);
	float wall=1.-abs(side.y);
	ALBEDO=mix(c,mix(c,pane,glass)*clamp(1.-rib*.37,.22,1.),wall);
	EMISSION=wall*glass*pane*.28;
	ROUGHNESS=.28;
	METALLIC=.29;
}
