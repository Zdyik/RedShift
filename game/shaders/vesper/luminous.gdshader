shader_type spatial;
render_mode unshaded;
uniform sampler2D diffuser : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 m;
varying flat vec2 size;
varying flat float driver;

void vertex() {
	vec3 span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec2 face=abs(NORMAL.y)>.5 ? VERTEX.xz : (abs(NORMAL.x)>.5 ? VERTEX.zy : VERTEX.xy);
	size=abs(NORMAL.y)>.5 ? span.xz : (abs(NORMAL.x)>.5 ? span.zy : span.xy);
	m=face*size;
	driver=fract(dot(MODEL_MATRIX[3].xz,vec2(.25,.0625)));
}
void fragment() {
	float near = 1.-smoothstep(12.,96.,length(VERTEX));
	vec3 colour = COLOR.rgb * (1.18 + near*1.31);
	if(near>0.){
		vec2 face = size.y>size.x ? m.yx : m;
		vec2 rim = .5*size-abs(m);
		float width = min(size.x,size.y);
		float footprint = length(fwidth(m));
		float resolved = 1.-smoothstep(.15,.89,footprint/max(.002,width));
		// Return the lens under the extrusion and break long diffusers
		// at serviceable lengths. Keep the last few pixels continuous.
		float seat = smoothstep(.0,min(.016,width*.19)+footprint,min(rim.x,rim.y));
		float clip = abs(fract(face.x*.84+driver)-.5);
		float clip_mask = (1.-smoothstep(.004,.011+footprint,clip))*min(1.,.019/max(.001,footprint));
		vec3 frost = texture(diffuser,face*vec2(.72,1.9)+driver).rgb;
		vec3 veil = clamp(frost/vec3(.69,.62,.50),.49,1.24);
		colour *= mix(vec3(1.),veil*(.49+.53*seat)*(1.-.74*clip_mask),near*resolved);
	}
	ALBEDO = colour;
}
