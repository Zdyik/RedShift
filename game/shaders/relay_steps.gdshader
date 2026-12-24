shader_type spatial;
uniform vec3 travel;
uniform float frequency;
void vertex(){
	VERTEX+=travel*(fract(TIME*frequency)-.5);
}
void fragment(){
	float edge=step(.194,abs(UV.x));
	float groove=.78+.22*cos(UV.y*132.);
	ALBEDO=mix(vec3(.075,.11,.158)*groove,vec3(.49,.32,.12),edge);
	METALLIC=.54;
	ROUGHNESS=.41;
	EMISSION=ALBEDO*.23;
}
