// The glass and the projected wall above it must share a layer and hand.
vec2 bay_grid(int family,float phase,float col,float level,float shaft_y,float wing){
	float x=mod(col+phase,4.);
	float y=mod(level+floor(shaft_y*4.)+
		floor(4.*hash12(vec2(wing+phase,floor(level/4.)))),4.);
	return vec2(16.*float(family)+y*4.+x,
		((family==0 || family==2) && hash22(vec2(col,phase)).x<.46)?-1.:1.);
}
