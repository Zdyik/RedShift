// Surface stock for Kestrel and the relay interiors. One photograph per
// material. Derivatives stay in the continuous chart when a sheet is cut.
uniform sampler2D mill_stock : source_color, repeat_disable, filter_linear_mipmap_anisotropic;

vec3 mill_cut_grad(vec2 chart, vec2 offset, vec2 dx, vec2 dy) {
	vec2 p=chart+offset;
	// Crop the border and turn the cut back on itself at either end.
	// A second, off-centre pass carries the grain across the turn.
	vec2 fold=abs(fract(.5*p)-.5)*2.;
	vec2 second_pitch=vec2(1.671,1.319);
	vec2 second=abs(fract(.5*(chart*second_pitch+offset.yx)+vec2(.12,.32))-.5)*2.;
	vec2 dist=min(fold,1.-fold);
	float fade=smoothstep(.0,.154,min(dist.x,dist.y));
	vec3 a=textureGrad(mill_stock,.022+.956*fold,dx,dy).rgb;
	vec3 b=textureGrad(mill_stock,.022+.956*second,dx*second_pitch,dy*second_pitch).rgb;
	// Reference the coarsest mip in linear light. Neutralising the base
	// dye preserves the authored paint and the original light response.
	vec3 mean=textureLod(mill_stock,vec2(.5),10.).rgb;
	vec3 grain=(mix(b,a,.19+.58*fade)-mean)/(mean+.018);
	return clamp(grain,vec3(-.74),vec3(.79));
}

vec3 mill_cut(vec2 chart, vec2 offset) {
	return mill_cut_grad(chart,offset,dFdx(chart),dFdy(chart));
}

// Keep large-scale colour, submillimetre relief and brightness-dependent
// polish together. Existing normal maps supply the finer pores and scratches.
float mill_finish(vec3 grain, float weight, inout vec3 base, inout float scatter) {
	float value=dot(grain,vec3(.2126,.7152,.0722));
	base*=1.+weight*(.62*grain+.38*value);
	scatter-=weight*value*.203;
	return value*weight;
}
