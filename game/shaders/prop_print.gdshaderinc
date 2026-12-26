// Shared by cargo, shop fixtures and apartment fittings. A small unprinted
// gutter around each cell plus a bounded mip footprint protects adjacent art.
uniform sampler2D print_sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
bool is_print(vec2 tag) {
	return tag.x < -8.99 && tag.y < -8.99 && tag.x > -9.01 && tag.y > -9.01;
}
vec3 print_colour(vec2 uv){
	vec2 texel=1./vec2(textureSize(print_sheet,0));
	vec2 middle=(floor(uv*8.)+.5)*.125;
	vec2 grad=fwidth(uv);
	vec2 p=middle+clamp(uv-middle,-.0625+min(.045*vec2(1.),grad+texel),.0625-min(.045*vec2(1.),grad+texel));
	vec3 ink=textureGrad(print_sheet,p,clamp(dFdx(uv),vec2(-.024),vec2(.024)),clamp(dFdy(uv),vec2(-.024),vec2(.024))).rgb;
	float fibre=(vnoise2(uv*vec2(1580.,2540.))-.5)*(1.-smoothstep(.00022,.0022,length(grad)));
	return ink*(.92+.16*fibre);
}
