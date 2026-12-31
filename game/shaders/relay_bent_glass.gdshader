// Rose discharge beneath a separate clear glass jacket. UV.x follows
// the bent run in metres and UV.y identifies the pair of electrodes.
shader_type spatial;
instance uniform float arc_fault=0.;
void fragment(){
	float run=UV.y;
	float angle=clamp(dot(NORMAL,VIEW),0.,1.);
	float cover=smoothstep(.02,.38,angle);
	float power=.88+.12*cos(run*37.07);
	float spot=1.-smoothstep(.082,.119+fwidth(UV.x),abs(UV.x-.41));
	// A single tired section on the I. The rest of the word stays steady.
	if(abs(run-14.)<.25){
		power*=1.-spot*(.57+.33*arc_fault+.026*sin(TIME*43.98));
	}
	vec3 rose=mix(vec3(1.,.027,.105),vec3(1.,.187,.31),angle*angle);
	ALBEDO=vec3(.235,.029,.031);
	ROUGHNESS=.25;
	EMISSION=rose*power*(.63+1.36*cover)*(.91+.09*cos(UV.x*6.1+run));
}
