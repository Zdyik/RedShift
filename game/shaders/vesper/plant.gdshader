shader_type spatial;
#include "res://shaders/vesper/recess.gdshaderinc"
uniform sampler2D brass : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D steel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D machinery : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D oxide : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool lathe = false;
varying vec2 sheet;
varying flat vec3 alloy;
varying flat float lot;
varying float elevation;

void vertex(){
	// Cylinders use azimuth unwrapped into four service sectors. Upright
	// sections and tapered girders use their own longitudinal basis.
	if(lathe){
		sheet=UV;
		alloy=pow(COLOR.rgb,vec3(2.2));
		lot=COLOR.a;
	}else{
		vec3 span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
		vec3 local=VERTEX*span;
		sheet=abs(NORMAL.y)>.5 ? local.xz : (abs(NORMAL.x)>.5 ? local.zy : local.xy);
		alloy=COLOR.rgb;
		lot=fract(float(INSTANCE_ID)*.381966);
	}
	elevation=(MODEL_MATRIX*vec4(VERTEX,1.)).y;
}
void fragment(){
	vec2 pos=sheet*vec2(1./3.2,1./3.5);
	float px=max(.0001,length(fwidth(pos)));
	float detail=1.-smoothstep(.065,.32,px);
	pos.y+=lot*.45;
	if(!lathe)pos.x+=.5;
	vec2 joint=fract(pos);
	vec2 bay=floor(pos);
	float seed=fract(dot(bay,vec2(.27,.618))+lot);
	vec2 uv=sheet*vec2(.3125,-.16)+lot;
	vec3 surface=texture(steel,uv).rgb/vec3(.119,.167,.201);
	vec3 finish=texture(brass,uv).rgb/vec3(.366,.28,.166);
	float patina=texture(oxide,uv*vec2(1.8,.62)).g;
	float amber=smoothstep(1.1,2.,alloy.r/max(.001,alloy.b));
	float leak=1.-smoothstep(.035,.21,patina);
	vec3 base=alloy*clamp(mix(surface,finish,amber),vec3(.24),vec3(1.86));
	base=mix(base,vec3(.085,.034,.012),.62*leak);
	base*=.67+.54*seed;
	vec2 rim=min(joint,1.-joint);
	float edge=min(rim.x,rim.y);
	float break_line=1.-smoothstep(.003,.015+px,edge);
	float lap=1.-smoothstep(.008,.041+px,1.-joint.y);
	base*=1.-(.61*break_line+.26*lap)*detail;
	float service=0.;
	if(detail>0. && elevation>2.6 && seed>.685){
		vec2 hatch=(joint-.5)*vec2(1.17,1.42)+.5;
		float margin=.5-max(abs(hatch.x-.5),abs(hatch.y-.5));
		vec3 motor=recessed_photo(machinery,8.+mod(bay.x+bay.y+floor(lot*4.),4.),vec2(hatch.x,1.-hatch.y),px*1.3);
		service=detail*smoothstep(-.012-px,.006+px,margin);
		float frame=smoothstep(.01,.042+px,margin);
		base=mix(base,mix(vec3(.012,.014,.019),motor*(.6+.48*hatch.y),frame),service);
	}
	METALLIC=.54-.28*service-.23*leak;
	ROUGHNESS=clamp(.31+.34*patina+.21*leak+.14*service,.24,.82);
	ALBEDO=base;
	EMISSION=base*(.063+.21*service);
	AO=1.-.23*service-.28*detail*lap;
}
