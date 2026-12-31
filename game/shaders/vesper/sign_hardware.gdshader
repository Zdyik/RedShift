// Folded metal, insulating sleeves and glazed ceramic on a shared die.
// INSTANCE_CUSTOM.rgb carries this shop's own linear lamp colour.
shader_type spatial;
uniform sampler2D sheet : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D stain : repeat_enable, filter_linear_mipmap;
varying flat vec4 shop;
varying flat vec2 finish;
varying vec3 mount;
varying vec3 local_normal;

void vertex(){
	shop=INSTANCE_CUSTOM;
	finish=CUSTOM0.xy;
	if(CUSTOM0.w>.015){
		// A tight or repaired run stays along the lintel. Only the loose
		// leads cross the paint. Never move either gland off its seat.
		float span=4.*UV.y*(1.-UV.y);
		float drop=.047+.402*smoothstep(.59,.98,shop.a);
		VERTEX.y-=span*drop;
		VERTEX.z+=.064*span*shop.a;
	}
	mount=VERTEX;
	local_normal=NORMAL;
	COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}

void fragment(){
	vec3 n=normalize(local_normal);
	vec2 xy=mount.xy+mount.z*vec2(.42,.91)+shop.a*11.;
	vec3 scale=texture(sheet,xy*.83).rgb;
	float streak=texture(stain,xy*vec2(3.86,.49)).r;
	float px=max(.0002,length(fwidth(mount)));
	float resolved=1.-smoothstep(.024,.084,px);
	float runoff=smoothstep(.32,.73,1.-streak+.14*shop.a);
	float rust=smoothstep(.26,.79,runoff*.78+.34*shop.a);
	float metal=finish.y;
	float corner=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
	float edge=(1.-smoothstep(.0006,.004+px*.42,corner))*resolved;
	vec3 paint=COLOR.rgb;
	vec3 oxide=mix(vec3(.102,.037,.015),scale,.36);
	paint=mix(paint,oxide,rust*metal);
	paint*=1.-.36*runoff;
	paint+=vec3(.24,.21,.17)*edge*metal*(1.-.62*rust);
	// The folded flanges occlude their backs. The black lead picks up a
	// narrower coloured rim than the much wider porcelain post and straps.
	vec3 source=vec3(clamp(mount.xy,vec2(-2.68,-.603),vec2(2.68,.603)),.017);
	vec3 ray=source-mount;
	float d2=dot(ray,ray);
	float lit=clamp(.24+.78*dot(n,ray)*inversesqrt(d2+.014),0.,1.);
	float facing=clamp(dot(normalize(NORMAL),VIEW),.0,1.);
	float rim=pow(1.-facing,3.);
	float spill=(.12+.88*smoothstep(-.18,.11,mount.z))/(1.+7.7*d2);
	ALBEDO=paint;
	ROUGHNESS=clamp(finish.x+.18*rust*metal-.11*runoff-.17*edge*metal,.18,.95);
	METALLIC=metal*(1.-.69*rust);
	AO=.64+.36*smoothstep(-.25,.01,mount.z);
	EMISSION=shop.rgb*spill*(paint*(.07+.87*lit)+(.008+.128*rim)*(.18+.82*lit));
}
