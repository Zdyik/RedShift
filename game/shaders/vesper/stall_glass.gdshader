shader_type spatial;
// The transmitted image comes from the opaque pass. Keep the nearest
// surface when two filled cruets overlap at a shallow viewing angle.
render_mode unshaded, depth_draw_always, shadows_disabled, fog_disabled;
uniform sampler2D room : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform sampler2D smear : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying flat int kind;

void vertex() {
	p=VERTEX;
	kind=int(CUSTOM0.w*32.+.5);
}

float dice(vec2 a){
	vec3 v=fract(a.xyx*vec3(.159,.113,.103));
	v+=dot(v,v.yzx+32.145);
	return fract((v.x+v.y)*v.z);
}

// Two thin interfaces give a slight lateral shift. Bound the travel by
// the lip and reject a sampled foreground object at the edge of the bar.
vec3 transmit(vec3 v,vec3 n,vec3 eye,float depth,vec2 uv,mat4 proj,mat4 inv){
	vec3 ray=refract(-eye,n,1./1.51);
	vec2 tap=(ray.xy+eye.xy)*vec2(proj[0].x,proj[1].y)*depth/max(.11,-v.z);
	vec2 hit=clamp(uv+tap,vec2(.002),vec2(.998));
	float z=textureLod(scene_depth,hit,.0).r;
	float gap=-inv[3].z/max(.00001,inv[2].w*z+inv[3].w);
	hit=mix(uv,hit,smoothstep(-.01,.03,gap+v.z));
	return min(textureLod(room,hit,.0).rgb,vec3(3.6));
}

// Narrow overhead rails, port windows and reflected point lights.
// Keep the highlight finite so a clear bowl does not read as a lamp.
vec3 room_light(vec3 r,vec3 spot,float blur){
	vec3 d=r+.18*spot;
	float rail=exp2(-abs(d.y-.53)/(.024+blur))*smoothstep(-.41,.47,d.z);
	float side=exp2(-abs(d.x-.831)/(.061+blur))*smoothstep(-.43,.18,d.y);
	float edge=exp2(-abs(d.x+.626)/(.037+blur))*smoothstep(-.31,.31,d.z);
	float bulb=exp2(-dot(d.xy-vec2(-.49,.383),d.xy-vec2(-.49,.383))/(.0028+blur*.24));
	float lane=exp2(-abs(d.x-.172)/(.014+blur))*(1.-smoothstep(.11,.57,abs(d.y-.06)));
	return vec3(1.,.58,.237)*(1.76*rail+.92*edge+2.93*bulb)+vec3(.31,.656,.91)*(1.47*side+.61*lane);
}

void fragment(){
	float px=length(fwidth(p));
	float fine=1.-smoothstep(.00077,.0032,px);
	bool bottle=kind<4;
	vec3 q=p-vec3(UV2.x,.022,UV2.y);
	vec2 chart=vec2(UV.x*.27,p.y)+p.xz*.43;
	float mark=texture(smear,chart*vec2(6.,3.)).r;
	vec2 cell=chart*vec2(118.,134.);
	float seed=dice(floor(cell));
	vec2 d=fract(cell)-.5+vec2(.294,-.313)*(seed-.5);
	float bead=(1.-smoothstep(.012,.041+.129*dice(floor(cell)+.32),length(d)))*step(bottle?.85:.961,seed)*fine;
	mat3 axes=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	vec3 local=normalize(VIEW*axes);
	vec3 n=normalize(NORMAL+axes[1]*(mark-.62)*.033+vec3(d,.0)*bead*1.76);
	float facing=clamp(dot(n,VIEW),.0,1.);
	float rim=pow(1.-facing,3.);
	float heavy=bottle?.017:(p.y>.034?.012:.0084);
	vec3 col=transmit(VERTEX,n,VIEW,heavy*(1.+rim),SCREEN_UV,PROJECTION_MATRIX,INV_PROJECTION_MATRIX);
	col*=mix(vec3(.887,.946,.94),vec3(.38,.55,.55),rim);
	float film=.0;
	float lip=.0;
	float warm=.0;
	if(bottle){
		// Intersect the view ray with the horizontal free surface. The
		// circular meniscus foreshortens and vanishes from underneath.
		float level=kind==1?.129:(kind==2?.111:.119);
		float radius=kind==1?.048:(kind==2?.052:.051);
		float dist=(q.y-level)/max(.004,local.y);
		vec2 hit=q.xz-local.xz*dist;
		float aa=max(.00035,px);
		float cut=length(hit)-radius;
		float face=smoothstep(.0,.057,local.y)*smoothstep(-aa,aa,q.y-level)*(1.-smoothstep(-aa,aa,cut));
		float edge=clamp((facing-.09)*4.,.0,1.);
		float filled=1.-smoothstep(-aa,aa,q.y-level);
		filled*=smoothstep(.014,.019,q.y)*edge;
		float path=clamp(.22+.78*facing,.0,1.);
		vec3 base=kind==1?vec3(.012,.004,.001):(kind==2?vec3(.163,.013,.003):vec3(.215,.15,.042));
		vec3 extinction=kind==1?vec3(6.3,8.,13.):(kind==2?vec3(1.79,4.8,8.3):vec3(.35,.68,2.39));
		vec3 trans=exp(-extinction*path);
		float sediment=kind==2?1.-smoothstep(.069,.107,q.y):.0;
		vec3 liquid=col*trans+base*(.53+.39*mark+.21*rim);
		liquid=mix(liquid,col*vec3(.81,.31,.096),.62*sediment);
		col=mix(col,liquid,filled);
		col=mix(col,base*(.84+.17*mark)+trans*col*.31+vec3(.021,.017,.012),face);
		film=face*(1.-smoothstep(.0,.0007+aa,abs(cut+.0014)));
		film+=.29*(1.-smoothstep(.0,.00061+aa,abs(q.y-level)))*edge;
		lip=1.-smoothstep(.004,.024,q.y);
		warm=kind==2?bead*.84:bead*.41;
		col*=.39+.61*smoothstep(.058,.104,q.y);
	}else{
		lip=(1.-smoothstep(.0,.003+px,abs(p.y+.090)));
		lip+=.41*(1.-smoothstep(.0,.003+px,abs(p.y-.162)));
		col*=.83+.15*smoothstep(.018,.092,abs(p.y-.091));
	}
	vec3 reflectance=room_light(normalize(reflect(-VIEW,n)*axes),p,.001+.033*(1.-fine));
	col=mix(col,vec3(.56,.177,.018),warm);
	col+=reflectance*(.164+.49*rim+.31*bead);
	col+=vec3(.84,.57,.296)*(.37*lip+.16*film+.073*bead);
	col+=vec3(.085,.114,.126)*rim;
	ALBEDO=col;
	ALPHA=clamp(.72+.27*rim+float(bottle)*.24,.0,.995);
}
