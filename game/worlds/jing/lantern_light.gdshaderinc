// Irradiance through a thin dyed shade. Use the lantern's own continuous
// cylindrical chart: V=0 at the base. The flame sits below the equator
// and slightly off axis; the brightest band stays on the same paper when
// the camera turns. The view angle changes optical depth only.
float jing_wick(float phase) {
	return 1.+.028*sin(4.63*TIME+phase)+.014*sin(10.29*TIME-2.3*phase)
		+.009*sin(15.21*TIME+3.17*phase);
}

// Average each stay before its period falls below two pixels. In the
// distance preserve its mean transmission instead of flashing on and off.
float jing_stay(float phase, float px, float half_width) {
	float d = abs(fract(phase+.5)-.5);
	float blur = max(.009,.49*px);
	float resolved = 1.-smoothstep(half_width-blur,half_width+blur,d);
	return mix(resolved,2.*half_width,smoothstep(.21,.61,px));
}

// One register for reflected colour, raised cane and transmitted light.
// The paper wraps continuously, with heavier stock across the pasted
// overlap. Form the irregularities on a cylinder to avoid a UV seam.
vec4 jing_paper(vec2 st, float variant, float hoops, float stays) {
	float phase = variant*TAU;
	float a = st.x*TAU;
	vec2 px = fwidth(st);
	float detail = 1.-smoothstep(.006,.061,max(px.x,px.y));
	float track = hoops*st.y+.056*sin(3.*a+phase)+.017*sin(7.*a-6.1*st.y);
	float rib = jing_stay(track,px.y*hoops,.062);
	float cane = jing_stay(st.x*stays+.012*sin(4.2*st.y+phase),px.x*stays,.036);
	float paste = jing_stay(st.x-.004*sin(7.*st.y+phase),px.x,.011);
	vec3 paper = vec3(cos(a),sin(a),st.y*2.)+phase;
	float floc = vnoise3(paper*vec3(6.,6.,3.1));
	float fibre = vnoise3(paper*vec3(24.,24.,12.));
	float thickness = (floc-.5)*.53+(fibre-.5)*.63;
	return vec4(rib,cane,paste,thickness*detail);
}

vec3 jing_shade(vec2 st, vec3 dye, float facing, float source, float variant, vec4 paper) {
	vec2 px = fwidth(st);
	float near = 1.-smoothstep(.052,.27,max(px.x,px.y));
	float phase = variant*TAU;
	float a = st.x*TAU+phase;
	float y = st.y-.429-.063*sin(phase)-.017*cos(2.*a);
	float foot = smoothstep(.0,.243,st.y);
	float cuff = smoothstep(.0,.276,1.-st.y);
	float rim = smoothstep(.69,1.,st.y+.053*paper.w);
	float frame = (1.-.36*paper.x)*(1.-.263*paper.y)*(1.-.43*paper.z);
	float shelter = (.23+.77*foot)*(.34+.66*cuff)*(1.-.39*rim);
	float incidence = .59+.41*sqrt(clamp(facing,.0,1.));
	// Off-axis wick, diffuse paper and narrow warm pool. The blue and
	// green channels are absorbed faster in thick dyed stock.
	float wick = .5+.5*cos(a+.46);
	float scatter = exp2(-14.1*y*y)*(.58+.55*wick-.082*sin(2.*a+phase));
	float flame = exp2(-44.*y*y)*(.14+.86*wick*wick);
	vec3 transmission = dye*vec3(1.24,.76,.51)+vec3(.045,.005,.001);
	vec3 light = transmission*(.56+3.93*scatter)
		+vec3(.83,.218,.043)*flame*(.34+.91*dye.r);
	vec3 density = exp2(-paper.w*vec3(1.03,1.72,2.07));
	light *= density*frame*incidence*shelter;
	light = mix(transmission*1.47,light,near);
	return light*source*mix(1.,jing_wick(phase),near);
}
