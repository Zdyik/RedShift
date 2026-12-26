shader_type spatial;
uniform sampler2D cement : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scuff : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D marble : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D polish : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 metres;
varying vec2 half_span;
varying flat vec3 u_axis;
varying flat vec3 v_axis;
varying flat vec4 paint;

void vertex(){
	vec3 span = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	vec3 p = VERTEX*span;
	metres = abs(NORMAL.y) > .5 ? p.xz : (abs(NORMAL.x) > .5 ? p.zy : p.xy);
	half_span = .5 * (abs(NORMAL.y) > .5 ? span.xz : (abs(NORMAL.x) > .5 ? span.zy : span.xy));
	u_axis = normalize(abs(NORMAL.x)>.5 ? MODELVIEW_MATRIX[2].xyz : MODELVIEW_MATRIX[0].xyz);
	v_axis = normalize(abs(NORMAL.y)>.5 ? MODELVIEW_MATRIX[2].xyz : MODELVIEW_MATRIX[1].xyz);
	paint=COLOR;
}
float stripe(float d,float w,float aa){ return 1.-smoothstep(w-aa,w+aa,abs(d)); }
void fragment(){
	bool wood = paint.r > paint.b*1.35;
	bool floor_panel = paint.a < .75;
	float aa = max(.001,length(fwidth(metres))*.42);
	float near = 1.-smoothstep(.03,.125,aa);
	vec2 border = half_span-abs(metres);
	vec2 rolled = (1.-smoothstep(vec2(.0),vec2(.012+aa),border))*sign(metres)*near;
	vec2 uv = metres/vec2(1.2,1.8);
	float wear = texture(scuff, uv*.57).r;
	vec3 tex = texture(cement,uv*.38).rgb;
	vec2 n = (texture(relief,metres*.47).rg-.5)*.15;
	float rough = .29+.22*wear;
	float metal = .18;
	vec3 base = paint.rgb * (.46+tex*2.2);
	if(wood){
		vec2 grain_uv = metres*vec2(.51,.213);
		base = paint.rgb*(.37+texture(grain,grain_uv).rgb*2.42);
		n = (texture(wood_normal,grain_uv).xy-.5)*.41;
		rough = .26+.28*wear;
		metal = .09;
		uv = vec2(metres.x/.48,metres.y/3.);
	}
	if(floor_panel){
		bool lobby = paint.a < .36;
		vec2 p = metres;
		vec2 at = p+vec2(0.,lobby ? -27.5 : 4.);
		float lane = lobby ? min(abs(at.x),abs(at.y)) : abs(at.x);
		vec2 marbling = p*.19;
		vec3 stone = texture(marble,marbling).rgb;
		float burnish = texture(polish,marbling).r;
		base *= .52+stone*1.2;
		float along = lane == abs(at.x) ? at.y : at.x;
		float runner = smoothstep(.86,.9,lane)*(1.-smoothstep(1.69,1.72,lane));
		float pattern = abs(fract((along+abs(lane-1.28))*1.83)-.5);
		metal = .31+.18*runner;
		rough = .15+.16*burnish+.081*wear;
		float border_ink = stripe(lane-1.65,.019,aa)+stripe(lane-.94,.019,aa);
		border_ink += runner*stripe(pattern,.029,aa)*.34*near;
		if(lobby){
			float r = length(at);
			float phi = atan(at.y,at.x+.00001);
			runner = mix(runner,1.,1.-smoothstep(3.08,3.1,r));
			border_ink *= smoothstep(3.1,3.13,r);
			border_ink += stripe(r-3.1,.042,aa)+stripe(r-2.61,.023,aa)+stripe(r-1.2,.03,aa);
			float ticks = abs(fract(phi*11.459156)-.5);
			border_ink += stripe(ticks,.057,aa)*stripe(r-2.83,.114,aa);
			border_ink += stripe(r-1.54-.78*cos(phi*8.),.027,aa);
			border_ink += stripe(r-1.53+.72*cos(phi*8.),.019,aa);
		}
		base = mix(base,base*vec3(.19,.27,.46),runner);
		base = mix(base,vec3(.55,.326,.11),clamp(border_ink,0.,1.));
		uv = p/1.35;
	}
	vec2 lines = abs(fract(uv+.5)-.5);
	float seam = stripe(min(lines.x,lines.y),.003,aa)*near;
	if(!floor_panel && min(half_span.x,half_span.y)<.35) seam=0.;
	ALBEDO = base*(1.-.58*seam)+.07*length(rolled);
	ROUGHNESS = rough;
	METALLIC = metal;
	vec2 slope = n+.32*rolled;
	NORMAL = normalize(NORMAL+u_axis*slope.x+v_axis*slope.y);
}
