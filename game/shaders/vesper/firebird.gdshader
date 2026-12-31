shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, fog_disabled;
instance uniform float epoch = 0.0;
varying vec3 rest;
varying float beat;
varying float level;

void vertex(){
	rest=VERTEX;
	beat=TIME*1.57079633 + epoch*TAU;
	vec3 p=VERTEX;
	if(UV2.x>0.5 && UV2.x<2.5){
		// Wrist flexion trails the shoulder, with a softer recovery stroke.
		float s=abs(p.x);
		float a=beat-2.1*s-0.54*UV.x;
		float angle=.21+.72*sin(a)+.085*sin(2.*a+.3);
		p.y+=s*sin(angle);
		p.x*=cos(angle);
		p.z+=s*.14*cos(a);
	}else if(UV2.x>2.5 && UV2.x<3.5){
		float lag=.5*beat-9.*p.z+UV2.y;
		p.y+=UV.x*(.077*sin(lag)-.062);
		p.x+=UV.x*.086*cos(lag);
	}
	float bank=.29*sin(beat*.25)+.14;
	p.xy=mat2(vec2(cos(bank),sin(bank)),vec2(-sin(bank),cos(bank)))*p.xy;
	p.y+=.035*sin(beat-.8)+.056*sin(.5*beat);
	p.x+=.092*sin(.25*beat);
	p.z+=.083*cos(.25*beat);
	level=p.y;
	VERTEX=p;
}

void fragment(){
	float dist=length(VERTEX);
	float fade=smoothstep(3.,15.,dist)*(1.-smoothstep(475.,839.,dist));
	vec3 light;
	float power;
	vec3 amber=vec3(2.47,.65,.046);
	vec3 ice=vec3(.21,1.38,1.77);
	if(UV2.x<.5){
		float eye=length((rest.yz-vec2(.077,-.22))*vec2(1.32,1.));
		float plate=.5+.5*cos(360.*UV.x+3.7*sin(24.*PI*UV.y));
		light=mix(amber,vec3(1.33,.117,.027),smoothstep(-.23,-.04,UV.x));
		light*=.74+.28*plate;
		light=mix(light,vec3(.02,.014,.012),1.-smoothstep(.008,.012,eye));
		light+=ice*2.*(1.-smoothstep(.003,.006,eye));
		power=.40;
	}else{
		float u=UV.x;
		float v=abs(UV.y);
		float k=UV2.y;
		float shaft=exp(-13.*v);
		float edge=smoothstep(.71,.97,v);
		float line=26.*u-2.61*v+.51*v*v;
		float barb=.5+.5*cos(line*TAU)*(1.-smoothstep(.16,.48,fwidth(line)));
		float trail=smoothstep(.82,.98,.5+.5*cos(10.2*u-2.*beat+6.*k));
		light=mix(vec3(.72,.009,.073),amber,smoothstep(.55,.96,u));
		if(UV2.x>1.5 && UV2.x<2.5)light*=vec3(.57,.061,.96);
		if(UV2.x>2.5)light=mix(amber,ice,.5+.5*cos(11.*k+2.1*u));
		light*=.54+.42*barb;
		light+=amber*(shaft*.61+.37*edge)+ice*(trail*.38+.68*smoothstep(.905,.98,u));
		// The roots and coverts overlap. Attenuate their contribution
		// before adding the illuminated shafts of individual feathers.
		power=(.084+.39*smoothstep(.12,.94,u))*(1.-.36*edge);
		if(UV2.x>2.5)power=.4;
	}
	float row=level*186.;
	light*=1.+.2*cos(row*TAU+beat)*(1.-smoothstep(.1,.55,fwidth(row)));
	ALBEDO=light;
	ALPHA=power*fade;
}
