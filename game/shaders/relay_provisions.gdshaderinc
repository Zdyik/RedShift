// Six 2:1 prints shared by the market stalls, advertising screens and shop windows.
uniform sampler2D street_provisions : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
const vec2 STREET_MAX_GRAD=vec2(.021,.042);

// Keep the filter footprint within one photograph at the cut line and in coarse mips.
vec2 street_crop(vec2 p,vec2 dx,vec2 dy){
	vec2 pad=min(1.65*STREET_MAX_GRAD,vec2(.005,.009)+1.3*(abs(dx)+abs(dy)));
	return clamp(p,pad,vec2(1.)-pad);
}
vec3 provisions_picture(int tile,vec2 p,vec2 dx,vec2 dy){
	vec2 grid=vec2(2.,3.);
	vec2 origin=vec2(float(tile%2),float(tile/2));
	vec2 chart=(origin+street_crop(p,dx,dy))/grid;
	vec2 gx=clamp(dx,-STREET_MAX_GRAD,STREET_MAX_GRAD)/grid;
	vec2 gy=clamp(dy,-STREET_MAX_GRAD,STREET_MAX_GRAD)/grid;
	return textureGrad(street_provisions,chart,gx,gy).rgb;
}
