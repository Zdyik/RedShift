// Photographic cladding for the relay's *exterior* only. The same procedural base
// shaders also run on market stalls, bridge ribs and trams.
uniform bool orbital_finish = false;
uniform sampler2D yard_hull : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D yard_heat : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D yard_orbital : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

// Pick the orientation and crop per actual plate, not per pixel. Differentiate
// the continuous chart to keep the correct mip across the staggered joints.
vec3 yard_sheet(sampler2D sheet,vec2 chart,vec2 tile,float seed){
	vec2 flip=step(vec2(.5),hash22(tile+seed))*2.-1.;
	vec2 crop=vec2(.57)+hash22(tile*3.1-seed)*.43;
	vec2 map=(chart-tile-.5)*flip*crop+.5+(hash22(tile+seed*3.2)-.5)*(1.-crop);
	return textureGrad(sheet,map,dFdx(chart)*flip*crop,dFdy(chart)*flip*crop).rgb;
}
float yard_luma(vec3 c){return dot(c,vec3(.24,.68,.08));}

// Tool marks concentrate on exposed flanges; carbon and lubricant stay
// where the two halves of a seal meet. Return pigment and lost height.
vec4 yard_coating(vec2 metres, vec2 panel, vec2 stagger, float gasket, float access, float hot, float oxide){
	vec2 id=floor(panel+stagger)-stagger;
	float tag=hash12(id+41.);
	vec3 ivory=yard_sheet(yard_hull,panel,id,7.);
	vec3 casing=yard_sheet(yard_orbital,panel,id,19.);
	vec3 foil=texture(yard_heat,metres*vec2(.064,.041)).rgb;
	float drift=vnoise2(metres*vec2(.163,.031)+.2);
	float dirt=smoothstep(.32,.93,drift*.68+oxide*.42);
	float cut=smoothstep(.09,.43,.66-yard_luma(ivory));
	float polish=cut*smoothstep(.24,.76,drift+.23*gasket);
	vec3 paint=ivory*mix(vec3(.88,.92,1.03),vec3(1.,.96,.86),tag);
	paint*=mix(1.,.58,dirt*(.5+.5*oxide));
	paint=mix(paint,vec3(.27,.30,.32),.47*polish);
	vec3 c=mix(paint,casing,access);
	c=mix(c,foil*vec3(.84,.91,1.03),hot);
	c*=1.-(.32+.41*dirt)*gasket;
	float relief=yard_luma(c)*(.08+.16*access+.12*hot)-.11*gasket-.058*access;
	return vec4(c,relief);
}
