// R6. Coverage and compaction are separate so a wet, swept track can
// continue through a drift. Coordinates stay in metres on each deck.
uniform sampler2D snow_colour : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D snow_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D snow_rough : repeat_enable, filter_linear_mipmap;
void winter_surface(vec2 p, float deposit, float traffic, float thaw, inout vec3 base, inout float rough, inout vec2 normal_xy, inout float height){
	vec2 st=p*.392;
	vec3 scan=texture(snow_colour,st).rgb;
	vec2 crystals=texture(snow_normal,st).rg;
	float frost=texture(snow_rough,st).r;
	float loose=clamp(1.-traffic,0.,1.);
	float wind=vnoise2(p*vec2(.62,1.49)+2.68)-.5;
	float patch=deposit+wind*.51+.146*(vnoise2(p*6.)-.5)+.26*(scan.g-.56);
	float blanket=smoothstep(.17,.62,patch);
	float wet=clamp(thaw+traffic*.37+.16*wind,0.,1.);
	vec3 ice=mix(vec3(.227,.28,.31),vec3(.68,.779,.86),loose);
	vec3 powder=ice*clamp(.39+.84*scan+.17*wind,vec3(.49),vec3(1.23));
	base=mix(base*(1.-.43*wet),powder,blanket);
	rough=mix(mix(rough,.26,wet),.38+.31*loose+.26*frost,blanket);
	normal_xy=mix(normal_xy,crystals,blanket*(.45+.55*loose));
	height=height*(1.-.84*blanket)+blanket*(.008+.041*loose+.019*wind+.014*(scan.g-.55));
}
