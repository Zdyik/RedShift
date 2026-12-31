shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, fog_disabled;
// Local ambient occlusion under the girders and around the pier shoes.
// Keep the road paint and the moving reflections visible through the shade.
void fragment(){
	float x=UV.x*68.;
	float z=abs(UV.y-.5)*19.6;
	float roof=(1.-smoothstep(5.65,9.7,z))*(1.-smoothstep(62.,68.,x));
	float foot=max(1.-smoothstep(1.,2.2,min(abs(x-18.),abs(x-44.))),smoothstep(61.,64.,x));
	float extent=mix(1.52,7.48,smoothstep(57.,62.,x));
	float contact=foot*(1.-smoothstep(extent-.09,extent+.61,z))*(1.-smoothstep(65.,68.,x));
	// Soft footprints below paired work lights. Dim the ambient wash at
	// the pier shoes, retaining the lower road's own paint and reflections.
	// One bay in four is a maintenance box. The light from neighbouring
	// bays rolls off across the gap; keep opposite sides out of phase.
	float blank=abs(mod(x,16.)-(UV.y<.5?6.:14.));
	float lamps=exp2(-.43*(z-2.46)*(z-2.46))*(1.-.111*pow(abs(mod(x,4.)-2.),2.));
	lamps*=.165+.835*smoothstep(.22,2.,blank);
	float end=abs(mod(x+1.11,8.)-4.);
	float band=abs(mod(x,24.)-18.89);
	float entrance=exp2(-1.16*abs(z-7.69)-.85*end)*(1.-smoothstep(42.,46.,x))*smoothstep(.13,3.73,band);
	vec3 tint=mix(vec3(.104,.069,.033),vec3(.066,.096,.104),1.-smoothstep(.45,2.08,abs(mod(x+4.,12.)-6.)));
	ALBEDO=vec3(.002,.004,.008)+(tint*lamps+vec3(.19,.115,.059)*entrance)*(1.-contact);
	ALPHA=.26*roof+.46*contact;
}
