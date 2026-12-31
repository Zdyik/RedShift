// Integrate the strip under the whole footprint. A grazing ray can span
// multiple periods, in which case widening a smoothstep adds excess paint.
float lane_band(float d,float radius,float footprint){
	float r=max(.002,.5*footprint);
	return clamp((min(d+r,radius)-max(d-r,-radius))/(r+r),0.,1.);
}
float lane_run(float x,float width,float period){
	return floor(x/period)*width+min(mod(x,period),width);
}
float lane_repeat(float d,float width,float period,float footprint){
	float r=.5*max(.004,footprint);
	float x=mod(d+.5*width,period);
	return clamp((lane_run(x+r,width,period)-lane_run(x-r,width,period))/(2.*r),0.,1.);
}
