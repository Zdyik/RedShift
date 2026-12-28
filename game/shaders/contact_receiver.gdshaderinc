// Analytic visibility of a rounded support. Both paths run after opaque
// lighting. Multiply the receiver rather than laying a black disk on top.
uniform sampler2D receiver_depth : hint_depth_texture, repeat_disable, filter_nearest;

// Reproject onto the opaque surface, especially for grazing views of the
// join between the 26 mm rug and the 17.5 mm floor. Input UV is in metres.
vec3 supported_point(vec2 uv,vec3 pos,vec3 n,vec2 screen,mat4 inv_proj,float tolerance){
	vec4 hit=inv_proj*vec4(2.*screen-1.,textureLod(receiver_depth,screen,0.).r,1.);
	vec3 diff=hit.xyz/max(.000001,hit.w)-pos;
	float gap=abs(dot(n,diff));
	vec3 dx=dFdx(pos),dy=dFdy(pos);
	vec3 u=cross(dy,n),v=cross(n,dx);
	float det=dot(dx,u);
	vec2 shift=dFdx(uv)*dot(u,diff)+dFdy(uv)*dot(v,diff);
	shift*=sign(det)/max(abs(det),1.e-12);
	float mask=1.-smoothstep(tolerance*.64,tolerance,gap);
	return vec3(uv+shift,mask);
}

float edge_distance(vec2 uv,vec2 halfsize,float radius){
	vec2 q=abs(uv)-halfsize+radius;
	return length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-radius;
}

// Separate the narrow join from the softer loss of sky under an overhang.
// An elevated part (low opacity footprint) has no sharp contact.
float seat_visibility(float d,float spread,float amount,float overhang){
	float outer=max(spread,.003);
	float penumbra=clamp(outer*.128,.0014,.021);
	float aa=min(.32*outer,.44*fwidth(d));
	float x=max(d,0.);
	float seam=1.-smoothstep(-aa,penumbra+aa,x);
	float wrap=1.-smoothstep(.0,outer,x);
	float shoulder=1./(1.+x*4.8/outer);
	float resting=.51*seam+.49*shoulder*wrap;
	return amount*mix(resting,.83*wrap*wrap,overhang);
}

// Approximate the hue of the missing incident light returned by the
// adjacent material. A reflective foot leaves more light than a dark one.
// Restrict to attenuation so this cannot add light in an unlit room.
vec3 seat_filter(float loss,vec3 pigment){
	vec3 albedo=clamp(pigment,vec3(0.),vec3(1.));
	vec3 returned=.05+.34*albedo;
	return vec3(1.)-min(loss,.84)*(1.-returned);
}
