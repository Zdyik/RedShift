shader_type spatial;
instance uniform vec3 gas_colour;
instance uniform float arc_fault = 0.;
void fragment(){
	float d=UV.x;
	float line=UV.y;
	float forward=clamp(dot(NORMAL,VIEW),.0,1.);
	float excitation=.91+.07*sin(4.7*d+line*6.15);
	// The E's short return has blackened at one electrode. Even a worn
	// starter cannot modulate the other letters or the area lighting.
	if(abs(line-3.)<.1){
		float wear=1.-smoothstep(.038,.202,d);
		excitation*=1.-wear*.79-arc_fault*.19;
	}
	float core=smoothstep(.33,.96,forward);
	vec3 glow=mix(pow(gas_colour,vec3(2.2)),vec3(1.),.29*core*core);
	ALBEDO=glow*.18;
	ROUGHNESS=.26;
	EMISSION=glow*(.69+core*1.33)*excitation*(1.-.34*smoothstep(13.,43.,length(VERTEX)));
}
