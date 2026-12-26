shader_type spatial;
// The same metric face coordinates and material payload as the station props.
uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
uniform sampler2D micro : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D oxide : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 stock;
varying vec3 pos;
varying vec3 tint;
varying vec3 n;
varying flat int kind;
void vertex(){
	stock = CUSTOM0.xyz;
	kind = int(CUSTOM0.w*32.+.5);
	pos = VERTEX;
	n = NORMAL;
	tint = pow(COLOR.rgb,vec3(2.2));
	if(kind==10){
		float phase = TIME*1.29+VERTEX.z*.31+VERTEX.x*.34;
		VERTEX.xz += vec2(.097,.013)*sin(phase)*clamp(UV.y,0.,1.);
	}
}
void fragment(){
	vec3 a = abs(n);
	vec2 m = (a.y>max(a.x,a.z)) ? pos.xz : (a.z>a.x ? pos.xy : pos.zy);
	float r = texture(brush,m*.56).r;
	float px = length(fwidth(pos));
	float close = 1.-smoothstep(.009,.073,px);
	float edge = min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
	float trim = (1.-smoothstep(.0,.012+px,edge))*close;
	float rim = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	vec3 lit = tint*(stock.b*12.);
	vec3 base = tint;
	if(kind==10){
		vec2 uv = UV;
		float vein = (1.-smoothstep(.0,.065,abs(uv.x)))*close;
		float rib = pow(.5+.5*cos((uv.y-.14*abs(uv.x))*94.),5.)*close;
		base *= (.61+.39*uv.y+.21*rib+.36*vein);
		lit += base*(.23+.37*rim);
	} else if(kind==1 || kind==2 || kind==11) {
		if(kind==11) lit *= .69+.31*cos(TIME*1.27+pos.x*.49+pos.z*.27);
		if(kind==2) lit *= .3+.7*smoothstep(.4,.85,sin(TIME*3.));
		lit *= 1.-.36*rim;
	} else {
		base = base*(.56+.64*r);
		base = mix(base,texture(oxide,m*.34).rgb,.09*clamp(r,0.,1.));
		lit += vec3(.014,.021,.035)*stock.g+rim*vec3(.058,.083,.104);
		lit += trim*vec3(.087,.103,.132);
		vec2 ridge = texture(micro,m*.71).rg*2.-1.;
		NORMAL = normalize(NORMAL+vec3(ridge*.124*close,0.));
	}
	ALBEDO = base;
	ROUGHNESS = clamp(stock.r+(r-.47)*.16-trim*.08,.11,.87);
	METALLIC = stock.g;
	EMISSION = lit;
}
