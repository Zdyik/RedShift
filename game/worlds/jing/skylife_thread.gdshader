shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;
instance uniform vec3 strand = vec3(0.,1.,0.);
instance uniform float phase = 0.;

void vertex() {
	float t = VERTEX.y;
	float sway = sin(3.141592*t);
	float len = length(strand);
	vec3 point = t*strand;
	point.y -= sway*len*.033;
	point.x += sway*.16*sin(phase*.91-4.2*t);
	vec3 view = INV_VIEW_MATRIX[3].xyz-MODEL_MATRIX[3].xyz-point;
	vec3 side = normalize(cross(strand,view)+vec3(.00001,0.,0.));
	float width = clamp(length(view)*.00086,.004,.043);
	VERTEX = point+side*width*VERTEX.x;
}

void fragment() {
	ALBEDO = vec3(.69,.49,.23);
}
