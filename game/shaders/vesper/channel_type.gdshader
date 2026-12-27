shader_type spatial;
// Backlit acrylic faces in folded metal channels. At the museum and the
// concierge counter the same dies stamp solid satin metal (backlight = 0).
uniform sampler2D brush : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D micro : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D hairlines : filter_linear_mipmap_anisotropic, repeat_enable;
instance uniform vec4 lacquer;
instance uniform float exposure;
varying vec3 plate;
varying vec3 local_normal;
varying flat vec3 across;
varying flat vec3 up;

void vertex(){
	// Use the whole run as the coordinate frame. The same rain streak or
	// sheet-metal scratch crosses adjacent strokes and counters.
	plate=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.);
	local_normal=NORMAL;
	across=normalize(MODELVIEW_MATRIX[0].xyz);
	up=normalize(MODELVIEW_MATRIX[1].xyz);
}
void fragment(){
	vec2 uv=plate.xy;
	float pixel=max(.0001,length(fwidth(uv)));
	float face=step(.7,local_normal.z);
	float dry=texture(brush,uv*vec2(.87,2.72)).r;
	float run=texture(brush,uv*vec2(2.41,.32)).r;
	float score=texture(hairlines,uv*1.36).r;
	float dirt=clamp(.62*(.67-dry)+exposure*.46*smoothstep(.4,.89,1.-run),0.,.45);
	float grain=1.-smoothstep(.012,.06,pixel);
	float front=clamp(dot(VIEW,NORMAL),0.,1.);
	float skirt=1.-smoothstep(-.06,.03,plate.z);
	float socket=skirt*(1.-face);
	vec3 paint=pow(lacquer.rgb,vec3(2.2));
	vec3 edge=mix(vec3(.23,.175,.085),paint*.34,.34);
	float acrylic=step(.001,lacquer.a);
	float polish=score*grain;
	vec3 brushed=paint*(1.+grain*(.32*(dry-.67)+.25*polish));
	ALBEDO=mix(edge,brushed*(1.-.50*acrylic),face)*(1.-.82*dirt-.59*socket);
	ALBEDO=mix(ALBEDO,vec3(.56,.48,.37),polish*.31);
	METALLIC=mix(.72,.56-.47*acrylic,face);
	ROUGHNESS=clamp(.305+.32*(dry-.57)+.34*dirt+.22*socket-.12*polish,.18,.7);
	AO=1.-.73*socket;
	AO_LIGHT_AFFECT=.42;
	vec2 relief=texture(micro,uv*1.41).rg-.5;
	NORMAL=normalize(NORMAL+face*grain*.37*(across*relief.x+up*relief.y));
	float lens=(1.-.65*dirt-.33*polish)*(1.-.48*pow(1.-front,2.));
	EMISSION=paint*lacquer.a*face*lens*(.87+.19*dry);
}
