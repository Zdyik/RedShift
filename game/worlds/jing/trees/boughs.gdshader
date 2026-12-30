shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D tufts : filter_linear_mipmap_anisotropic,repeat_disable;
varying vec3 leaf_normal;
varying vec3 dye;
varying float interior;
void vertex(){
	float hue=fract(sin(dot(MODEL_MATRIX[0].xz,vec2(97.3,61.1)))*1073.);
	vec2 scatter=fract(MODEL_MATRIX[0].xz*17.14);
	float tall=smoothstep(1.45,8.5,VERTEX.y);
	float radius=length(VERTEX.xz);
	float sunward=smoothstep(.31,2.27,radius);
	interior=clamp(.21+.39*sunward+.14*tall+.32*UV2.y,.28,1.);
	dye=pow(COLOR.rgb,vec3(2.2))*mix(vec3(.66,.79,.94),vec3(1.12,1.03,.74),hue);
	VERTEX.xz+=(scatter-.5)*tall*1.36;
	vec2 to_cam=MAIN_CAM_INV_VIEW_MATRIX[3].xz-MODEL_MATRIX[3].xz;
	float dist=length(to_cam);
	if(INSTANCE_CUSTOM.w<-.5){
		float shift=INSTANCE_CUSTOM.x*60.-30.;
		float fade=smoothstep(731.,876.,dist+shift)*(1.-smoothstep(1220.,1870.,dist+shift*2.));
		VERTEX*=fade;
	}
	if(UV2.y>0. && dist<280.){
		vec2 at=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
		float wave=sin(2.38*TIME+dot(at,vec2(67.,37.)*TAU/512.));
		VERTEX.xz+=vec2(.057,.038)*UV2.y*wave*(1.-smoothstep(101.,280.,dist));
	}
	leaf_normal=MODELVIEW_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	vec3 col=dye;
	vec3 tangent=cross(dFdx(VERTEX),dFdy(VERTEX));
	float shade=interior;
	vec3 n=normalize(leaf_normal);
	float scatter=0.;
	if(UV2.x>2.5){
		vec4 leaf=texture(tufts,UV,-1.15);
		vec2 edge=abs(fract(UV*4.)-.5)*2.;
		float coarse=smoothstep(.001,.041,max(fwidth(UV.x),fwidth(UV.y)));
		float cover=mix(.59,.31,coarse)+smoothstep(.68,.97,max(edge.x,edge.y))*.46*coarse;
		if(leaf.a<cover) discard;
		vec3 s=leaf.rgb/max(leaf.a,.001);
		float tips=clamp(.93*s.r+.29*s.g,.12,.96);
		float life=clamp(s.b+.11*UV2.y,.03,.94);
		col*=mix(vec3(.79,.98,1.17),vec3(1.36,1.04,.75),life);
		float mottling=clamp((tips-.51)*2.+.59,.23,1.34);
		col*=mottling*interior;
		col*=mix(vec3(.59,.74,.86),vec3(1.06,1.,.83),smoothstep(.13,.89,s.g));
		shade*=.65+.43*tips;
		scatter=.12+.36*tips;
		vec3 across=normalize(tangent);
		n=normalize(n+across*sign(dot(across,n))*.44+vec3(.41,.47,.33)*(tips-.5));
	} else {
		col*=.49+.5*interior;
	}
	NORMAL=n;
	ALBEDO=col;
	SPECULAR=.115;
	ROUGHNESS=.83;
	BACKLIGHT=col*scatter*vec3(1.09,1.,.74);
	AO=shade;
	AO_LIGHT_AFFECT=.42;
}
