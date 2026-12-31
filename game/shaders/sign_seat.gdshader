shader_type spatial;
// A feathered contact footprint, following the actual glyph outline. It sits
// on the substrate, behind the metal wall. No screen-aligned drop shadow.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 lacquer;
uniform float exposure;
varying float em;
void vertex(){
	em=length(MODEL_MATRIX[0].xyz);
	VERTEX.z+=.00135/max(.0001,length(MODEL_MATRIX[2].xyz));
}
void fragment(){
	float x=UV.y;
	float seam=1.-smoothstep(.09,.58,x);
	float wrap=(1.-smoothstep(.12,1.,x))*smoothstep(.0,.32,x);
	float lit=min(lacquer.a,1.)*(1.-.13*exposure);
	float visible=1.-smoothstep(16.,54.,length(VERTEX)/max(.13,em));
	vec3 bounced=pow(lacquer.rgb,vec3(2.2))*.28*lit;
	ALBEDO=mix(bounced,vec3(.002,.003,.004),seam);
	ALPHA=visible*(.63*seam+(.186+.09*lit)*wrap);
}
