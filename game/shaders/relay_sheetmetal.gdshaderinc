// Flat stock and girder webs are made of full-length sheets. Distribute
// joints from both ends so the last bay is never a cut-off narrow strip.
// Forge stores half extents in metres. Rods, turned forms and moving
// pivots do not have this chart and must be filtered by the caller.
float sheet_press(vec2 uv, vec2 span, float px, float stain,
		inout vec3 base, inout float gloss_rough, inout float occlusion) {
	vec2 half_span=span.x>span.y ? span : span.yx;
	vec2 p=span.x>span.y ? uv : uv.yx;
	float count=max(1.,floor(half_span.x*.87+.43));
	float bay=2.*half_span.x/count;
	float u=(p.x+half_span.x)/bay;
	float along=(.5-abs(fract(u)-.5))*bay;
	float across=half_span.y-abs(p.y);
	float roll=clamp(half_span.y*.17,.021,.065);
	float margin=min(across,along);
	float aa=max(.001,px*.42);
	float visible=1.-smoothstep(.03,.19,px);
	float cut=(1.-smoothstep(.004,.010+aa,along))*min(1.,.015/aa);
	float fold=(1.-smoothstep(.003,.011+aa,abs(margin-roll)))*min(1.,.012/aa);
	float flange=1.-smoothstep(roll*.65,roll*1.18+aa,margin);
	float socket=length(vec2(along,across)-roll*1.78);
	float head=(1.-smoothstep(.009,.016+aa,socket))*min(1.,.013/aa);
	float recess=(1.-smoothstep(.014,.022+aa,socket))*min(1.,.020/aa);
	float sheet=hash12(vec2(floor(u),half_span.y*6.))-.5;
	float shadow=max(cut*.84,max(fold*.61,recess*.77));
	float deposit=flange*clamp(.16+stain*.47,.06,.43);
	base*=1.+visible*(.17*sheet-.72*shadow-deposit);
	base=mix(base,vec3(.22,.236,.25),head*visible*.85);
	occlusion*=1.-visible*(.45*shadow+.19*flange)*(1.-head);
	gloss_rough+=visible*(.085*sheet+.15*shadow+.40*deposit-.27*head);
	return visible*(.0043*flange-.004*fold-.007*cut-.003*recess+.005*head);
}
