uniform sampler2DArray dive_flux : filter_linear_mipmap, repeat_enable;

// Energy per receiver area at two path lengths. Bend the ray using the
// real key light, then filter at the actual footprint on the receiver.
float dive_focus(vec2 p,float t,float footprint,float cover){
	const float scale=.52;
	p*=scale;
	float seconds=t*.72;
	vec2 warp=vec2(dot(p,vec2(.92,1.28)),dot(p,vec2(-1.81,.76)));
	vec2 coord=(p+.064*sin(warp+seconds*vec2(.36,-.42)))/.96;
	float frame=mod(seconds*60.,128.);
	float a=floor(frame);
	float lod=log2(max(1.,footprint*(scale/.0075)));
	vec2 first=textureLod(dive_flux,vec3(coord,a),lod).rg;
	vec2 next_flux=textureLod(dive_flux,vec3(coord,mod(a+1.,128.)),lod).rg;
	vec2 field=mix(first,next_flux,fract(frame))*5.-1.;
	return mix(field.x,field.y,smoothstep(.24,.62,cover*scale));
}
