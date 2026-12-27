shader_type spatial;
#include "res://shaders/relay_lightbox.gdshaderinc"
// Use one 3 by 4 atlas. Limit the sampling footprint to one poster even
// at oblique angles, where the minified LED pattern should disappear.
uniform sampler2D campaign : source_color, filter_linear_mipmap, repeat_disable;
varying flat vec3 cell;
void vertex(){
	cell=INSTANCE_CUSTOM.rgb;
}
void fragment(){
	vec2 size=vec2(512.,256.);
	vec2 dx=dFdx(UV)*size,dy=dFdy(UV)*size;
	float pitch=max(length(dx),length(dy));
	float lod=clamp(log2(max(1.,pitch)),0.,5.);
	vec2 guard=max(vec2(.009),exp2(ceil(lod))*.82/size);
	vec2 loc=(cell.xy+clamp(UV,guard,1.-guard))/vec2(3.,4.);
	vec3 ink=textureLod(campaign,loc,lod).rgb;
	float flicker_free=1.-.48*smoothstep(70.,256.,length(VERTEX));
	float facing=smoothstep(.0,.69,dot(NORMAL,VIEW));
	vec3 lens=lightbox_finish(UV,pitch,facing);
	ALBEDO=mix(ink*.13,vec3(.028,.034,.043),lens.y)+vec3(.20,.23,.25)*lens.z;
	float runoff=smoothstep(.74,.99,UV.y)*(1.-smoothstep(2.,8.,pitch));
	ALBEDO+=vec3(.013,.017,.022)+vec3(.025,.024,.023)*runoff;
	EMISSION=ink*(.58+.51*facing)*lens.x*cell.z*flicker_free*(1.-runoff*.09);
	ROUGHNESS=.23+.18*lens.y-.08*lens.z+.11*runoff;
	METALLIC=max(lens.y,lens.z)*.62;
	SPECULAR=.31;
}
