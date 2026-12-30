shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D sprays : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D roots : hint_default_black, repeat_disable, filter_linear;
uniform bool turf = false;
varying flat float kind;
varying flat float age;
varying float height;

void vertex(){
	kind=UV2.x;
	// On mown ground only the loose upper half of the scan is visible.
	height=1.-UV.y*(turf?1.785714:1.);
	vec3 root=MODEL_MATRIX[3].xyz;
	age=fract(47.176*sin(dot(root.xz,vec2(1.743,.437))+UV2.y));
	float reach=(kind>2.5?30.:(kind>1.5?51.:59.))*(.88+.12*age);
	float fade=1.-smoothstep(reach*.68,reach,length(MODELVIEW_MATRIX[3].xyz));
	if(turf){
		// Project to the same root field as relay_leaf mode 2.
		vec2 axis=INSTANCE_CUSTOM.zw;
		vec2 p=INSTANCE_CUSTOM.xy+mat2(vec2(axis.y,axis.x),vec2(-axis.x,axis.y))*VERTEX.xz;
		float bare=textureLod(roots,(p-vec2(-512.,366.))/vec2(1024.,128.),0.).r;
		float abundance=sin(p.x*2.91+p.y*.57)*sin(p.y*3.1-p.x*.7);
		VERTEX.y*=.93+.26*abundance;
		fade=(1.-smoothstep(5.2,7.6,length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz)))*(1.-smoothstep(.23,.81,bare));
	}
	float wave=sin(dot(root.xz,vec2(.27,.16))+TIME*1.9);
	float flutter=sin(TIME*3.84+age*13.+VERTEX.x*4.);
	// Bend along the same breeze in world space for every rotated tuft.
	vec3 drift=(vec3(1.,0.,.46)*wave+vec3(.31,0.,-.24)*flutter)*(turf?.009:.038);
	VERTEX+=(drift*mat3(MODEL_MATRIX))*height*height;
	VERTEX.y=(VERTEX.y+.037)*fade-.037;
}
void fragment(){
	vec2 tile=vec2(mod(kind,2.),floor(kind*.5));
	vec2 pad=clamp(1.3*fwidth(UV),vec2(.007),vec2(.075));
	vec2 chart=(tile+clamp(UV,pad,1.-pad))*.5;
	vec4 plant=textureGrad(sprays,chart,dFdx(UV)*.5,dFdy(UV)*.5);
	if(plant.a<.46)discard;
	vec3 light=mix(vec3(.56,.66,.59),vec3(1.,.98,.86),age);
	vec3 leaf=plant.rgb*light*mix(turf?.64:.28,turf?.96:1.12,smoothstep(.0,.93,height));
	vec3 up=normalize((VIEW_MATRIX*MODEL_MATRIX)[1].xyz);
	NORMAL=normalize((FRONT_FACING?NORMAL:-NORMAL)+up*.57);
	if(kind>2.5) leaf*=turf?vec3(.44,.51,.74):vec3(.68,.73,.69);
	ALBEDO=leaf;
	AO=mix(turf?.60:.36,.96,smoothstep(.0,.74,height));
	AO_LIGHT_AFFECT=.56;
	BACKLIGHT=leaf*vec3(.53,.58,.27);
	ROUGHNESS=.64+.18*(1.-height);
	SPECULAR=.21;
}
