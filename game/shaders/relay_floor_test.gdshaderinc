// Is the thing drawn at this pixel the street deck? Mirror images are drawn over the finished picture and
// kept only where the answer is yes, so they stay under people, stalls and walls.
// Returns the point on the deck in xyz (station-local) and 1 or 0 in w.
vec4 deck_at(vec2 screen, float raw, mat4 inv_proj, mat4 inv_view, mat4 inv_model, float axis_y){
	vec4 v=inv_proj*vec4(screen*2.-1.,raw,1.);
	vec3 p=(inv_model*inv_view*vec4(v.xyz/v.w,1.)).xyz;
	vec2 o=vec2(p.x,axis_y-p.y);
	float a=atan(o.x,o.y);
	const float step_rad=.0261799388;
	float h=3810.-length(o)*cos(a-round(a/step_rad)*step_rad);
	float far=length(v.xyz/v.w);
	float ok=step(abs(h-.2),.05+far*.0012)*step(332.,p.z)*step(p.z,528.);
	return vec4(p,ok);
}
