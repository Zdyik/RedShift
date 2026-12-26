shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D cliff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying flat int kind;
varying vec3 n;
varying vec3 code;
void vertex(){
	kind = int(CUSTOM0.w*32.+.5);
	n = NORMAL;
	code = CUSTOM0.xyz;
	if(kind==7){
		float phase = TIME*2.4 + VERTEX.x*.26 - UV.y*4.5;
		VERTEX.z += (.89+sin(phase)*.97+.27*sin(phase*2.53))*UV.y;
		VERTEX.x += UV.y*UV.y*(1.6+.81*sin(phase));
	}else if(kind==8){
		VERTEX.xz += vec2(.29,.12)*UV.y*UV.y*sin(TIME*1.88+VERTEX.z*.61+VERTEX.y*.31);
	}
	p = VERTEX;
}
void fragment(){
	vec3 base = pow(COLOR.rgb,vec3(2.2));
	if(kind==6){
		// Project the two sets of bedding joints in the same space across all
		// adjacent outcrops. Water-darkened seams lie under the exposed ledges.
		vec3 w = tri_w(n,4.0);
		vec3 stone = texture(cliff,p.zy*.113).rgb*w.x+
		             texture(cliff,p.xz*.113).rgb*w.y+
		             texture(cliff,p.xy*.113).rgb*w.z;
		float crag = vnoise3(p*vec3(.086,.056,.093));
		float flutes = vnoise3(p*vec3(.57,.085,.51));
		float runoff = vnoise3(p*vec3(.228,.024,.232));
		float fold = 3.8*crag+.46*flutes+.28*stone.g;
		float y = p.y+.075*p.x-.112*p.z+fold;
		float bedding = abs(fract(y*.108+.18*sin(y*.28))-.5);
		float joint = abs(fract(dot(p.xz,vec2(.178,-.117))+.037*p.y+.53*crag+.16*flutes)-.5);
		float cracks = (1.-smoothstep(.008,.064,bedding))*(.12+.68*runoff);
		cracks += (1.-smoothstep(.004,.044,joint))*smoothstep(.27,.76,flutes);
		float wash = smoothstep(.32,.74,runoff+.19*flutes);
		float layer = smoothstep(.17,.82,crag+.14*sin(y*.52)+.18*(runoff-.5));
		vec3 shale = mix(vec3(.042,.063,.074),vec3(.25,.238,.188),layer);
		base = (shale*.69+base*.31)*(.48+stone*1.81);
		base *= (.77+flutes*.38)*(1.-.41*wash)*(1.-.67*min(1.,cracks));
		base += vec3(.026,.024,.022)*smoothstep(.438,.49,bedding)*flutes;
		float shelf = smoothstep(.16,.87,n.y);
		float crown = (1.-smoothstep(.9,8.,UV.x))*smoothstep(.64,.89,UV.y);
		float moss = smoothstep(.72,1.32,crag*.62+wash*.34+stone.g*.49+shelf*.61+crown*.55);
		vec3 lichen = mix(vec3(.026,.054,.019),vec3(.116,.146,.042),flutes);
		base = mix(base,lichen*(.42+2.73*stone.g),moss*.91);
		vec2 pores = texture(relief,vec2(p.x+p.z*.73,p.y)*.086).xy*2.-1.;
		vec3 bump = vec3(pores.x*n.z,pores.y,-pores.x*n.x);
		NORMAL = normalize(NORMAL + (VIEW_MATRIX*vec4(bump,0.)).xyz*.28);
	}else if(kind==8){
		float edges = .65+.22*cos(UV.y*53.)+.17*sin(UV.y*127.+UV.x*2.);
		if(abs(UV.x)>edges) discard;
		base *= .73+.57*vnoise3(p*3.);
	}else if(kind==7){
		vec2 q = abs(UV-.5);
		float border = abs(q.x-.444);
		float sun = abs(length(vec2(UV.x-.5,(UV.y-.31)*3.4))-.31);
		float edge = min(border,min(sun,abs(q.x-.14*q.y)*1.67));
		base = mix(base,vec3(.92,.65,.21),1.-smoothstep(.009,.023,edge));
		base *= .89+.13*sin(62.*UV.x+UV.y*5.);
	}else{
		base *= .65+2.3*texture(grain,UV*vec2(.4,.20)).r;
	}
	ALBEDO = base;
	ROUGHNESS = code.x;
	METALLIC = code.y;
	EMISSION = base*code.z*12.;
}
