shader_type spatial;
uniform sampler2D scale : source_color, filter_linear_mipmap,repeat_enable;
uniform sampler2D steel : filter_linear_mipmap,repeat_enable;
uniform sampler2D rolled : hint_normal, filter_linear_mipmap,repeat_enable;
varying flat vec4 finish;
varying vec3 pos;
varying vec3 normal_local;
varying float fine_wire;
void vertex() {
	pos=VERTEX;
	normal_local=NORMAL;
	finish=CUSTOM0;
	fine_wire=0.;
	// Only ring vertices tagged with the true span radius participate.
	// Leave the mast, insulators, small loops and contact shoe untouched.
	if(UV2.x<-.99 && UV2.y>0. && UV2.y<.09){
		float r=UV2.y;
		vec3 centre=VERTEX-NORMAL*r;
		float z=max(.01,-(MODELVIEW_MATRIX*vec4(centre,1.)).z);
		float ppm=.5*VIEWPORT_SIZE.y*abs(PROJECTION_MATRIX[1][1])/z;
		float diameter=2.*r*ppm;
		float extra=clamp((.95-diameter)*.5/max(ppm,.001),0.,min(.037,r*.84));
		VERTEX+=NORMAL*extra;
		fine_wire=1.-smoothstep(.85,2.15,diameter);
	}
	vec3 axis=abs(NORMAL.y)<.89?vec3(0.,1.,0.):vec3(0.,0.,1.);
	TANGENT=normalize(cross(axis,NORMAL));
	BINORMAL=cross(NORMAL,TANGENT);
}
void fragment() {
	int part=int(round(finish.a*32.));
	vec3 n=abs(normal_local);
	vec2 chart=n.y>.79?pos.xz:vec2(n.x>n.z?pos.z:pos.x,pos.y);
	vec3 color=pow(COLOR.rgb,vec3(2.2));
	vec3 spot=texture(scale,chart*vec2(.36,.21)).rgb;
	float paint=texture(steel,chart*.88).r;
	float tarnish=smoothstep(.13,.41,spot.r-spot.g)*smoothstep(.48,.92,paint);
	float wet=smoothstep(.02,.86,normal_local.y);
	float wear=part==1?.0:(part==2?.09:.47);
	vec3 surface=color*mix(.64,1.32,paint);
	surface=mix(surface,vec3(.285,.089,.038)*(.26+spot.r),tarnish*wear);
	// The old draw lines have a spiralled jacket. Preserve the dark
	// silhouette as the ridges and their glancing highlights minify.
	float micro=1.-smoothstep(.008,.054,length(fwidth(pos)));
	if(part==1 || part==3) {
		float ribs=cos(UV.x*201.+dot(normal_local,vec3(.0,.8,.6))*6.);
		float moisture=smoothstep(.53,.8,texture(steel,chart*vec2(1.16,1.33)).r);
		surface*=1.+.17*ribs*micro+.22*moisture;
		surface+=vec3(.016,.023,.029)*(.42+.58*moisture)*wet;
	}
	if(part==2) {
		surface*=.71+.34*abs(normal_local.y)+.19*paint;
	}
	ALBEDO=surface;
	METALLIC=finish.y*(1.-wear*tarnish);
	ROUGHNESS=clamp(finish.x+.17*(paint-.5)+wear*tarnish*.25-.127*wet,.16,.88);
	// A whole jacket facet can be narrower than the specular lobe.
	ROUGHNESS=mix(ROUGHNESS,max(.54,ROUGHNESS),fine_wire);
	NORMAL_MAP=texture(rolled,chart*.88).rgb;
	NORMAL_MAP_DEPTH=(part==0?.38:.098)*(1.-fine_wire);
	float shade=1.-smoothstep(.0,.74,min(abs(pos.y-11.71),abs(pos.y-58.)));
	AO=1.-.41*shade;
	AO_LIGHT_AFFECT=.37;
	RADIANCE=vec4(vec3(.041,.068,.086),.73-.51*wet);
	EMISSION=surface*vec3(.14,.074,.028)*max(.0,-normal_local.y)+color*finish.z*11.;
}
