// Lane buoys: a light that runs down the road in the direction the traffic goes.
shader_type spatial;
render_mode cull_disabled;
uniform float way = 1.;
varying vec3 c;
varying float glow;
varying float run;
void vertex(){
	c=pow(COLOR.rgb,vec3(2.2));
	glow=CUSTOM0.z*12.;
	if(glow>.1){
		float d=distance(CAMERA_POSITION_WORLD,(MODEL_MATRIX*vec4(0.,6.,0.,1.)).xyz);
		VERTEX=vec3(0.,6.,0.)+(VERTEX-vec3(0.,6.,0.))*max(1.,d*.0011);
	}
	run=pow(fract(INSTANCE_CUSTOM.a+TIME*.35),9.);
}
void fragment(){
	ALBEDO=c*step(glow,.01);
	METALLIC=.3;
	ROUGHNESS=.5;
	EMISSION=(way>0.?vec3(.05,.62,.75):vec3(.95,.36,.06))*step(.01,glow)*(.35+5.*run);
}
