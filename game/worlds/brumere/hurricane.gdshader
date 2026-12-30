shader_type spatial;
// Inside the bell the cotton wick has a hot core and a cooler, soot-stained
// shoulder. Evaluate in unscaled lamp coordinates; preserve the brass cage.
varying float height;
void vertex(){
	height = VERTEX.y;
}
void fragment() {
	float side = 1.-abs(dot(VIEW,NORMAL));
	float light = exp(-pow(abs(height-.088)*42.,2.));
	float flicker = 1.+.019*sin(TIME*13.)+.027*sin(TIME*9.7+.45);
	ALBEDO = vec3(.64,.43,.24);
	EMISSION = (vec3(.73,.21,.042)*.8+vec3(2.71,1.32,.38)*light*(1.-.64*side))*flicker;
	ROUGHNESS = .173;
	SPECULAR = .74;
}
