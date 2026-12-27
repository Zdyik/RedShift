shader_type spatial;
uniform float stride;
void vertex(){
	int kind = int(CUSTOM0.w*32.+.5);
	float phase = TIME*(5.36+stride*.53)+stride*3.2;
	if(kind>=25 && kind<=28){
		float side = (kind==25 || kind==28) ? 1. : -1.;
		float a = sin(phase)*side*UV2.y*.6;
		vec2 limb = VERTEX.yz-vec2(UV2.x,0.);
		mat2 rotation = mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		VERTEX.yz += rotation*limb-limb;
		NORMAL.yz = rotation*NORMAL.yz;
	}
}
void fragment() {
	ALBEDO = pow(max(COLOR.rgb,vec3(0.)),vec3(2.2));
	ROUGHNESS = .81;
}
