// Local occlusion at the foot of loose cargo. Depth keeps the penumbra
// on the supporting surface when an object sits near a shelf edge.
shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying flat vec4 foot;
varying vec2 metres;
void vertex(){
	foot=INSTANCE_CUSTOM;
	metres=VERTEX.xz*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
}
void fragment(){
	vec4 hit=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,textureLod(scene_depth,SCREEN_UV,0.).r,1.);
	float gap=abs(dot(hit.xyz/max(hit.w,.00001)-VERTEX,NORMAL));
	float support=1.-smoothstep(.011,.024,gap);
	vec2 q=abs(metres)-foot.xy+foot.z;
	float d=max(length(max(q,vec2(0.)))-foot.z,0.);
	float range=length(VERTEX);
	float core=exp(-d*86.)*(1.-smoothstep(4.,9.,range));
	// Keep the near contact line, but leave room for the directional
	// penumbra produced by a real lamp as the item turns or moves.
	float soft=exp(-d*34.)*(1.-smoothstep(.066,.104,d));
	ALBEDO=vec3(.005,.003,.002);
	ALPHA=foot.w*(.51*core+.33*soft)*support*(1.-smoothstep(7.,14.,range));
}
