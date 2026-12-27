// Both sheets are upright elevations. Keep runoff vertical on each
// cladding chart, even when a whole address follows the curved city.
uniform sampler2D precast_elevation : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D maintenance_elevation : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

// Three courses on the precast sheet. Break the mould repeat only where
// a horizontal joint also breaks the panel. The anchor holes, porous
// surface and lime streaks affect the finish as well as its colour.
vec4 precast_sheet(vec2 metres,vec2 dx,vec2 dy,float run){
	vec2 pitch=vec2(2.46,-1.90);
	vec2 uv=metres/pitch;
	uv.x+=run+.412*floor(uv.y);
	vec3 grain=textureGrad(precast_elevation,uv,dx/pitch,dy/pitch).rgb;
	float lightness=dot(grain,vec3(.24,.65,.11));
	vec3 colour=clamp(grain*vec3(1.79,2.13,2.54)-.061,vec3(.043),vec3(1.68));
	return vec4(colour,lightness);
}

// Rolled edges and narrow support members use the unperforated lower
// part of the sheet. The two ventilators belong to mechanical bays.
vec4 folded_sheet(vec2 metres,vec2 dx,vec2 dy,float run){
	vec2 pitch=vec2(2.15,-2.15);
	vec2 uv=metres/pitch;
	uv=vec2(uv.x+run,.749+mod(uv.y,.224));
	vec3 grain=textureGrad(maintenance_elevation,uv,dx/pitch,dy/pitch).rgb;
	return vec4(clamp(grain*2.94-.092,vec3(.063),vec3(1.64)),dot(grain,vec3(.24,.65,.11)));
}

// Each vent is a separate cassette. Use this for a real rectangular
// component, never as a free-running window texture across piers.
vec4 register_sheet(vec2 chart,vec2 dx,vec2 dy,float seed){
	vec2 pad=vec2(.014,.011);
	vec2 box=vec2(.972,.467);
	vec2 uv=pad+clamp(chart,vec2(0.),vec2(1.))*box;
	uv.y+=.471*step(.5,seed);
	vec3 grain=textureGrad(maintenance_elevation,uv,dx*box,dy*box).rgb;
	return vec4(grain,dot(grain,vec3(.24,.65,.11)));
}

// A six-floor cycle shared by the solid wall and distant curtain.
bool mechanical_floor(float level,float floors,float phase){
	return floors>9. && level>2. && level<floors-1. && mod(level+phase,6.)<1.;
}
