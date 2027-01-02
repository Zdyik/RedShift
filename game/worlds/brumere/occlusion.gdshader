shader_type spatial;
render_mode unshaded, blend_mul, fog_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying flat vec2 extent;
varying flat vec3 support_normal;
varying flat vec3 centre;
varying flat vec3 along;
varying flat vec2 patina;

void vertex() {
	extent = .5*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	support_normal = normalize(MODELVIEW_NORMAL_MATRIX*vec3(0.,1.,0.));
	centre=MODELVIEW_MATRIX[3].xyz;
	along=normalize(MODELVIEW_MATRIX[0].xyz);
	patina=INSTANCE_CUSTOM.zw;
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
	// At a grazing angle even a 1.5 mm offset can detach the dark seam
	// from the object. Measure on the visible pavement in view space.
	vec3 delta=pt.xyz/max(.00001,pt.w)-centre;
	vec2 ground=vec2(dot(delta,along),dot(delta,cross(along,support_normal)));
	if(patina.y>.5)uv=abs(ground)/extent;
	float rad = mix(max(uv.x,uv.y),length(uv),COLOR.r);
	float flank = 1.-smoothstep(.08,1.,rad);
	float sky = .68*flank;
	float edge = 0.;
	float seam = 0.;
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
		if(patina.y>.5){
			// A long straight run of sill loses light along its whole
			// length. Fade over the free margin beyond the two returns.
			vec2 free_edge=max(vec2(.001),extent-size);
			vec2 reach=max(d,vec2(0.))/free_edge;
			float limit=1.-smoothstep(.47,.995,max(reach.x,reach.y));
			float grains=texture(grit,ground*2.19+patina.x*4.1).g;
			float crust=smoothstep(.045,.31,grains);
			float loss=1.-separation*inversesqrt(separation*separation+h*h);
			edge=(.51+.13*crust)*loss*limit;
			float width=.008+.028*crust;
			seam=(1.-smoothstep(.001,width,separation))*limit*(.38+.32*crust);
			seam*=1.-smoothstep(3.,13.,distance_m);
		}
	}
	float blocked = COLOR.a*(sky+edge*(1.-sky))*receiver;
	blocked *= 1.-smoothstep(11.,43.,distance_m);
	// A little warm reflected light remains in shadow. Multiply so
	// that stone grains and changes of exposure are preserved.
	ALBEDO = (1.-vec3(.87,.91,.96)*blocked)*(1.-vec3(.58,.64,.72)*seam*receiver*COLOR.a);
	ALPHA = 1.;
}
