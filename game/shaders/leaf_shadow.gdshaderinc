// A paper-thin blade can be lit from either side. Normal bias on the
// receiving surface alone can offset its back face into its own shadow.
// Nudge only caster depth along the orthographic sun ray: no change to
// the projected silhouette, nor to visible positions or velocity.
uniform float leaf_depth_scale = 1.0;
vec3 leaf_shadow_offset(mat4 projection, mat4 model_view, vec3 normal) {
	if (projection[3][3] < .5) return vec3(0.);
	float pitch = 2. / (4096. * abs(projection[0][0]));
	mat3 frame = mat3(model_view);
	vec3 toward_eye = vec3(frame[0].z,frame[1].z,frame[2].z);
	float angle = abs(dot(normalize(frame*normal),vec3(0.,0.,1.)));
	float slope = sqrt(max(0.,1.-angle*angle))/max(.21,angle);
	float offset = leaf_depth_scale * min(.012, pitch*(.63+1.46*slope));
	return -offset*toward_eye/max(1.e-8,dot(toward_eye,toward_eye));
}
