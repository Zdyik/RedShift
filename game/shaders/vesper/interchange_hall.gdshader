shader_type spatial;
uniform sampler2DArray halls : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2DArray shops : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D film : filter_linear_mipmap,repeat_enable;
varying vec3 pos;
varying vec3 span;
varying vec3 normal;
varying flat float slot;
varying flat vec3 light;

void vertex(){
	pos=VERTEX;
	span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	normal=NORMAL;
	slot=floor(COLOR.a*64.);
	light=COLOR.rgb;
}
void fragment(){
	bool roof=slot>=48.;
	vec2 chart=roof ? pos.xz : pos.xy;
	vec2 p=chart*(roof?span.xz:span.xy);
	vec2 uv=vec2(.5,.5)+chart*vec2(1.,-1.);
	float grit=texture(film,p*vec2(.41,.16)+slot*.343).r-.57;
	vec3 room;
	if(roof){
		room=texture(halls,vec3(uv,8.+mod(slot,2.))).rgb;
	}else if(slot<32.){
		room=texture(shops,vec3(uv,slot)).rgb;
	}else{
		room=texture(halls,vec3(uv,slot-32.)).rgb;
	}
	float facing=roof?abs(normal.y):abs(normal.z);
	if(roof)room=mix(room,vec3(.92,.851,.673)*dot(room,vec3(.3,.49,.21)),.693);
	float reflection=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 tint=mix(vec3(.89),light,.47);
	vec3 metal=vec3(.039,.067,.091)*(1.+grit*.48);
	ALBEDO=metal+room*tint*.31*facing;
	ROUGHNESS=.205+grit*.15;
	METALLIC=.25;
	CLEARCOAT=.32;
	CLEARCOAT_ROUGHNESS=.19;
	EMISSION=room*tint*(roof?1.93:1.26)*facing*(1.-.54*reflection)*(1.+grit*.22);
}
