// Input is linear RGB. Gradients are taken before quantising the LED array.
// Bound both the mip footprint and its centre to this spot on the reel.
vec3 sky_print(sampler2D reel, vec2 grid, float cell, vec2 uv, vec2 dx, vec2 dy) {
	vec2 tile=vec2(mod(cell,grid.x),floor(cell/grid.x));
	vec2 dp=abs(dx)+abs(dy);
	vec2 edge=clamp(1.12*dp,vec2(.007),vec2(.105));
	vec2 local=clamp(.5+(uv-.5)*.985,edge,1.-edge);
	vec2 scale=min(vec2(1.),.054/max(dp,vec2(.00001)))*.78/grid;
	return textureGrad(reel,(tile+local)/grid,dx*scale,dy*scale).rgb;
}

// Preserve luminous primaries through tone mapping. Boost chroma in
// the midtones, but keep both the black matrix and specular whites neutral.
vec3 sky_drive(vec3 rgb) {
	float peak=max(rgb.r,max(rgb.g,rgb.b));
	float floor_rgb=min(rgb.r,min(rgb.g,rgb.b));
	float chroma=(peak-floor_rgb)/max(.02,peak);
	vec3 saturated=mix(rgb,rgb*rgb/max(.006,peak),.61*chroma);
	return saturated*(1.42/(1.+.53*peak));
}
