shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D blade : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D coverage : filter_linear_mipmap_anisotropic;
uniform sampler2D veins : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D surface : filter_linear_mipmap;
uniform bool fern = false;
varying float shade;
varying float chlorophyll;

void vertex() {
	vec3 p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float reach = fern ? smoothstep(.012,.35,VERTEX.y) : smoothstep(1.45,4.3,VERTEX.y);
	float gust = .71+.29*sin(TIME*1.32+dot(p.xz,vec2(27.,13.)*.01227185));
	float breeze = gust*(sin(TIME*1.41+dot(p.xz,vec2(24.,37.)*.01227185))+.39*sin(TIME*3.4+p.z*212.*.01227185+p.y));
	vec2 drift = vec2(1.,-.34)*breeze*reach*(fern ? .016 : .031);
	float fringe = smoothstep(.18,fern?.74:1.64,length(VERTEX.xz));
	shade = mix(.39,1.,reach*.6+fringe*.4);
	// Light gaps in the same crown expose small clusters of young leaves.
	// Use rest-space position so this gradient stays on the wind-blown leaf.
	shade *= .95+.088*sin(VERTEX.x*6.1+VERTEX.z*5.9)*cos(VERTEX.y*4.4);
	chlorophyll = clamp(.43+.19*sin(dot(MODEL_MATRIX[0].xz,vec2(7.,29.)))+.45*shade,0.,1.);
	VERTEX += transpose(MODEL_NORMAL_MATRIX)*vec3(drift.x,0.,drift.y);
}
void fragment() {
	float distance_fade = smoothstep(7.,fern?39.:78.,length(VERTEX));
	ALPHA = texture(coverage,UV,-.18).r;
	ALPHA_SCISSOR_THRESHOLD = mix(fern?.37:.34,fern?.26:.23,distance_fade);
	vec3 col = texture(blade,UV).rgb;
	vec3 arm = texture(surface,UV).rgb;
	vec3 tissue = mix(vec3(1.19,.91,.52),vec3(.79,1.14,.84),chlorophyll);
	ALBEDO = col*tissue*(.64+.53*shade);
	if(!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL_MAP = texture(veins,UV).rgb;
	NORMAL_MAP_DEPTH = mix(.66,.23,distance_fade);
	ROUGHNESS = clamp(arm.g+.085*distance_fade,.48,.94);
	AO = arm.r*mix(.14,1.,shade);
	AO_LIGHT_AFFECT = .25;
	SPECULAR = .22;
	BACKLIGHT = col*vec3(.89,.83,.39)*shade*arm.r;
}
