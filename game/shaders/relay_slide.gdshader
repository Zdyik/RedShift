// Lamps that ride on a freight cart. Same run, same clock and same seed as SLIDE_Z in relay_prop.gdshaderinc.
shader_type spatial;
render_mode shadows_disabled;
uniform float run = 300.;
uniform float period = 190.;
varying vec3 c;
void vertex(){
	float id=fract(sin(dot(MODEL_MATRIX[3].xyz,vec3(1.7,9.2,3.1)))*43.7);
	float t=fract(TIME/period+id*2.9);
	VERTEX.z+=run*(smoothstep(.05,.42,t)-smoothstep(.55,.92,t));
	c=pow(COLOR.rgb,vec3(2.2))*CUSTOM0.z*12.;
}
void fragment(){ ALBEDO=vec3(0.); EMISSION=c; }
