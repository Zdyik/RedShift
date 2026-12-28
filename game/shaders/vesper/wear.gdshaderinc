// A photographed layer of failed paint. Its green channel separates the
// original ochre from dark oxide. Keep each district's actual enamel colour.
// Coordinates and depth of wear stay bolted to the part, never the camera.
uniform sampler2D enamel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D scale_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D scale_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D scrapes : filter_linear_mipmap_anisotropic, repeat_enable;

void worn_coat(vec2 m, float age, float reach, float lip, float splash, float hand, float amount,
		inout vec3 base, inout vec2 slope, inout float rough, inout float metal) {
	// Exposed cuts lose their primer first. Horizontal scores follow a hand or trolley.
	vec2 uv = vec2(m.x,-m.y)*.736;
	vec3 photo = texture(enamel,uv).rgb;
	float flakes = 1.-smoothstep(.022,.159,photo.g);
	float pits = texture(scale_rough,uv).r;
	vec2 scab = texture(scale_normal,uv).rg*2.-1.;
	float drag = texture(scrapes,m*vec2(1.1,1.65)).r;
	float scoring = smoothstep(.044,.34,drag)*(.20+.83*hand+.37*lip);
	float failed = flakes*.67+age*.272+splash*.215+lip*.26+.096*(pits-.5);
	float cover = amount*reach;
	float primer = smoothstep(.763,.87,failed)*cover;
	float rust = smoothstep(.862,1.018,failed)*cover*(1.-.88*hand);
	float bare = clamp(smoothstep(.52,.87,lip+scoring*.57)*(.32+.53*flakes)+scoring,0.,1.)*cover;
	float polish = hand*cover*(.40+.46*pits);
	vec3 steel = vec3(.25,.27,.28)*(.64+.53*pits);
	vec3 oxide = vec3(.095,.028,.011)+photo*vec3(.69,.38,.14);
	base *= 1.-.29*cover*splash*(.37+.63*flakes);
	base = mix(base,vec3(.165,.119,.079)*(.61+.65*pits),.61*primer);
	base = mix(base,steel,bare*.74);
	base = mix(base,oxide,rust*.93);
	rough = mix(rough,.24+.17*pits,max(bare,polish));
	rough = mix(rough,.55+.32*pits,rust);
	metal = mix(metal,.87,bare)*(1.-.92*rust);
	slope += scab*(.032*cover+.48*primer+.25*rust);
}
