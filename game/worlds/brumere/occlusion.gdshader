shader_type spatial;
render_mode unshaded, blend_mul, fog_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
varying flat vec2 extent;
varying flat vec3 support_normal;

void vertex() {
	extent = .5*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	support_normal = normalize(MODELVIEW_NORMAL_MATRIX*vec3(0.,1.,0.));
}

void fragment(){
	// Use the distance perpendicular to the receiving surface. Looking
	// across a slab must not spread its shadow to the ground underneath.
	float z = textureLod(scene_depth,SCREEN_UV,0.).r;
	vec4 pt = INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,mix(CLIP_SPACE_FAR,1.,z),1.);
	float gap = abs(dot(pt.xyz-VERTEX*pt.w,support_normal))/max(.00001,pt.w);
	float receiver = 1.-smoothstep(.0025,.009,gap);
	float distance_m = length(VERTEX);
	vec2 uv = abs(UV-.5)*2.;
	float rad = mix(max(uv.x,uv.y),length(uv),COLOR.r);
	float flank = 1.-smoothstep(.08,1.,rad);
	float sky = .68*flank;
	float edge = 0.;
	if(COLOR.g>.0 && COLOR.b>.0){
		vec2 size = extent*COLOR.gb;
		vec2 d = (uv-COLOR.gb)*extent;
		float corner = min(.009,min(size.x,size.y)*.2);
		vec2 q = d+corner;
		float box = length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-corner;
		float arc = (length(uv/COLOR.gb)-1.)*min(size.x,size.y);
		float separation = max(0.,mix(box,arc,COLOR.r));
		// Irradiance lost to a nearby low lip, tapering into the
		// softer sky shadow of the chassis or the cast frame above it.
		float h = clamp(.4*min(size.x,size.y),.012,.057);
		edge = .61*(1.-separation*inversesqrt(separation*separation+h*h));
		edge *= 1.-smoothstep(.68,1.,rad);
		sky *= .47;
	}
	float blocked = COLOR.a*(sky+edge*(1.-sky))*receiver;
	blocked *= 1.-smoothstep(11.,43.,distance_m);
	// A little warm reflected light remains in shadow. Multiply so
	// that stone grains and changes of exposure are preserved.
	ALBEDO = 1.-vec3(.87,.91,.96)*blocked;
	ALPHA = 1.;
}
