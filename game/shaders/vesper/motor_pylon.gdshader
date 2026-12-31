shader_type spatial;
uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
uniform sampler2D micro : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec3 p;
varying vec3 n;
varying flat vec4 finish;
varying flat vec3 pigment;

void vertex() {
	p=VERTEX;
	n=NORMAL;
	finish=CUSTOM0;
	pigment=pow(COLOR.rgb,vec3(2.2));
}

float stripe(float d,float width,float aa) {
	return 1.-smoothstep(width,width+aa,abs(d));
}

float wall_wash(float height,float offset,float rise) {
	float width=.62+.185*max(height,0.);
	float k=max(height,0.)/rise;
	return smoothstep(-.06,.46,height)*exp(-3.*k*k-1.42*offset*offset/(width*width));
}

void fragment() {
	vec3 axis=abs(n);
	vec2 m=axis.y>.73?p.xz:(axis.x>axis.z?p.zy:p.xy);
	float grain=texture(brush,m*.39).r;
	float px=max(.002,.53*length(fwidth(p)));
	float close=1.-smoothstep(.035,.15,px);
	float rim=pow(1.-max(.0,dot(NORMAL,VIEW)),3.);
	float damp=1.-smoothstep(.085,.87,p.y);
	float rough=finish.x+(grain-.52)*.21;
	float metal=finish.y;
	vec3 base=pigment*(.52+.89*grain);
	vec3 light=vec3(0.);
	int kind=int(finish.w*32.+.5);
	if(kind==15) {
		// Spandrels, interrupted tube lights, mullions and recessed office
		// fittings. The room behind the glass slips against the front grid.
		vec2 q=vec2(m.x/1.49,.5+.5*UV.y/max(.1,UV2.y));
		float bay=fract(sin(floor(q.x*.49)*39.414+floor(p.y*.1))*354.713);
		vec3 eye=VIEW*mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
		float slide=(axis.x>axis.z?eye.z:eye.x)/max(.36,dot(eye,n));
		float inner=q.x-slide*.61;
		float grille=stripe(fract(q.x)-.5,.036,px*.35);
		float frame=stripe(q.y-.5,.386,.051)*(1.-grille);
		float strip=stripe(q.y-.86+eye.y*.208,.034,px*.22)*stripe(fract(inner*.49)-.5,.31,.042);
		float divider=stripe(fract(inner*.57)-.5,.05,.054);
		float bright=(.18+.9*smoothstep(.19,.82,bay))*(.19+.45*q.y+strip*2.39);
		light=finish.z*12.*mix(pigment,vec3(1.,.93,.69),.31*bay)*bright*frame*(1.-.56*divider);
		light*=smoothstep(.45,.93,1.-.57*rim)*(1.-axis.y);
		base=vec3(.017,.029,.04)+vec3(.019,.032,.053)*rim;
		rough=.19;
	} else if (finish.z>.0) {
		float d=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
		float marker=kind==2?.37:1.;
		light=(pigment+.024)*finish.z*12.*marker*(.67+.64*grain)*(.51+.49*smoothstep(.0,.054,d+px))*(1.-.45*rim);
		base*=.19;
	} else {
		float joints=abs(mod(p.y+.23,3.45)-1.725);
		float edge=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
		float streak=texture(brush,m*vec2(.72,.058)).r;
		if (metal<.1) {
			vec2 wall=m*vec2(.121,.145);
			vec3 pores=texture(stone,wall).rgb;
			float split=stripe(joints,.024,px)*(.22+.78*close);
			float ties=stripe(length(mod(m+vec2(.67,.23),vec2(1.34,1.15))-vec2(.67,.575)),.037,px)*close;
			float oxide=clamp((.55-streak)*1.96,.0,.78)*(1.-smoothstep(.03,1.36,joints));
			base=mix(base*vec3(1.27,1.5,1.8)*(.23+pores*3.52),vec3(.112,.066,.033),oxide);
			base*=1.-.66*split-.46*ties;
			rough=clamp(rough-damp*.23-oxide*.11,.27,.91);
			vec2 dent=(texture(micro,wall).rg*2.-1.)*.32*close;
			vec3 bump=axis.y>.73?vec3(dent.x,0.,dent.y):(axis.x>axis.z?vec3(0.,dent.y,dent.x):vec3(dent,0.));
			NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*bump);
		} else {
			base*=.68+.48*streak;
			base+=vec3(.077,.064,.051)*stripe(edge,.011,.038)*close;
		}
		// Baked lamp falloff in tower coordinates. Worklights are close to
		// the service core. Cool ascending lances graze each crown blade.
		float dx=abs(p.x);
		float warm=wall_wash(3.76-p.y,mod(UV.x+3.09,6.18)-3.09,3.77);
		warm+=wall_wash(38.84-p.y,dx-9.83,18.74);
		warm+=wall_wash(67.5-p.y,dx-5.7,12.7);
		if(p.y>9. && p.y<47.) {
			warm+=wall_wash(mod(53.02-p.y,7.11),p.x+2.01,6.68)*stripe(p.z,4.88,.38);
		}
		float ice=wall_wash(p.y-13.54,dx-7.4,10.21);
		ice+=wall_wash(p.y-74.24,dx-5.02,20.17);
		ice+=wall_wash(p.y-93.19,abs(UV.x),21.53);
		float fringe=1.-.84*abs(n.y);
		light+=base*fringe*(warm*vec3(2.82,1.07,.34)+ice*vec3(.33,.92,1.73));
		light+=base*vec3(.094,.14,.19)*(.6+.41*rim);
		// The vent strips spill out over the ribs below the control room.
		// Centre the pools on the two possible cantilever offsets.
		if (p.y>34. && p.y<39. && abs(p.z)>5.) {
			float wing=sign(p.x);
			float across=abs(mod(p.x+wing*2.7,2.78)-1.39);
			float d=p.y-37.62;
			float bounce=exp(-1.8*d*d-1.6*across*across)*max(.0,-n.y);
			light+=vec3(.191,.096,.046)*bounce*(.23+.88*grain);
		}
		base*=1.-.49*damp;
		light*=1.-.32*damp;
	}
	ALBEDO=base;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,.12,.96);
	EMISSION=light;
}
