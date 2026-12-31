shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D brushing : filter_linear_mipmap, repeat_enable;
uniform sampler2D night : filter_linear_mipmap, repeat_enable;
uniform sampler2D letters : filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 paint : source_color;
uniform vec3 band : source_color;
uniform vec3 trim : source_color;
uniform int service;

varying vec3 pos;
varying vec3 normal_m;
varying vec3 base;
varying flat int part;
varying vec3 finish;

void vertex(){
	part=int(round(CUSTOM0.w*32.));
	base=pow(COLOR.rgb,vec3(2.2));
	finish=CUSTOM0.xyz;
	pos=VERTEX;
	normal_m=NORMAL;
	if(part==5 || part==6){
		bool main_disc=part==5;
		float theta=TAU*fract(TIME*(main_disc?290.:1400.)/60.)+float(service)*2.17;
		mat2 spin=mat2(vec2(cos(theta),-sin(theta)),vec2(sin(theta),cos(theta)));
		if(main_disc){
			VERTEX.xz=spin*(VERTEX.xz+vec2(0.,.45))-vec2(0.,.45);
			NORMAL.xz=spin*NORMAL.xz;
		}else{
			VERTEX.zy=spin*(VERTEX.zy-vec2(8.42,1.36))+vec2(8.42,1.36);
			NORMAL.zy=spin*NORMAL.zy;
		}
	}
}

float pane(vec2 p,vec2 extent,float r){
	vec2 q=abs(p)-extent+r;
	return length(max(q,vec2(0.)))+min(max(q.x,q.y),0.)-r;
}

// Agency callsigns use the same registration stock as city fleet vehicles.
float script_ink(vec2 q,bool tail){
	vec2 dx=dFdx(q),dy=dFdy(q);
	float k=floor(q.x);
	float g;
	if(tail){
		g=k<1.?31.:(k<2.?28.:(k<3.?36.:(k<4.?4.+float(service):(k<5.?1.:7.-float(service)))));
	}else{
		// RESCUE, PATROL, ASCENT, FREIGHT
		if(service==0)g=k<1.?27.:(k<2.?14.:(k<3.?28.:(k<4.?12.:(k<5.?30.:14.))));
		else if(service==1)g=k<1.?25.:(k<2.?10.:(k<3.?29.:(k<4.?27.:(k<5.?24.:21.))));
		else if(service==2)g=k<1.?10.:(k<2.?28.:(k<3.?12.:(k<4.?14.:(k<5.?23.:29.))));
		else g=k<1.?15.:(k<2.?27.:(k<3.?14.:(k<4.?18.:(k<5.?16.:(k<6.?17.:29.)))));
	}
	vec2 cell=vec2(mod(g,8.),floor(g/8.));
	vec2 p=vec2(fract(q.x),q.y);
	vec2 size=vec2(8.,5.);
	float pixel=max(length(dx),length(dy));
	float shrink=min(1.,.086/max(pixel,.00001));
	float alpha=textureGrad(letters,(cell+clamp(p,vec2(.037),vec2(.963)))/size,dx*shrink/size,dy*shrink/size).a;
	float width=service==3 && !tail?7.:6.;
	return alpha*step(0.,min(min(q.x,width-q.x),min(q.y,1.-q.y)))*(1.-smoothstep(.16,.49,pixel));
}

void fragment(){
	vec3 c=base;
	vec3 light=vec3(0.);
	vec3 view_reflect=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float edge=pow(1.-max(0.,dot(VIEW,NORMAL)),3.);
	float pix=clamp(length(fwidth(pos))*.48,.001,.18);
	float close=1.-smoothstep(.018,.104,pix);
	vec2 grain=vec2(pos.z+pos.x*.47,pos.y+pos.x*.84);
	float wear=texture(brushing,grain*.537).r-.53;
	float rough=finish.x+wear*.174;
	float metal=finish.y;
	float glass=0.;
	float y=pos.y;
	float z=pos.z;
	float x=abs(pos.x);
	float side=sign(pos.x);
	if(part==1){
		// Continuous painted cheat line sweeps onto the tail shoulders.
		float stripe=y+.406-.562*smoothstep(1.12,2.84,z)+.26*smoothstep(-4.4,-2.8,z);
		c=mix(paint,band,1.-smoothstep(.313-pix,.313+pix,abs(stripe)));
		c=mix(c,trim,1.-smoothstep(.039-pix,.039+pix,abs(stripe+.388)));
		c=mix(c,paint*.31,smoothstep(.926,1.293,-y));
		float shell=abs(normal_m.x);
		vec2 word=vec2(-(z-.394)*side/.295+(service==3?3.5:3.),.5-(stripe-.123)/.358);
		c=mix(c,service==0?trim:paint,script_ink(word,false)*smoothstep(.53,.88,shell));
		// Split, swept windscreen, two sliding doors and aft quarter ports.
		float pillar=z+3.21-.454*y-.25*x;
		float wind=max(max(.045-x,pillar+.047),abs(y-.318)-.561);
		float front=max(-pillar+.065,pane(vec2(z+2.391,y-.294),vec2(.987,.588),.161));
		float port=pane(vec2(z+.772,y-.389),vec2(.482,.391),.131);
		float aft=pane(vec2(z-.301,y-.389),vec2(.475,.391),.131);
		float quarter=pane(vec2(z+max(0.,y-.34)*.229-1.328,y-.383),vec2(.423,.35),.167);
		float pane_d=min(min(wind,front),min(port,min(aft,quarter)));
		float gasket=1.-smoothstep(.054-pix,.054+pix,pane_d);
		glass=1.-smoothstep(-pix,pix,pane_d);
		c=mix(c,vec3(.008,.013,.021),gasket);
		float outline=abs(pane(vec2(z-.292,y-.087),vec2(1.598,.901),.189));
		float stile=abs(pane(vec2(z+2.237,y-.064),vec2(.906,.939),.174));
		float seam=1.-smoothstep(.014-pix,.014+pix,min(outline,stile));
		float row=abs(fract((z+1.428)*10.84)-.5);
		float rivet=(1.-smoothstep(.004,.017,length(vec2(row*.082,y+.866))))*close;
		c*=1.-.73*seam*shell*(1.-gasket)-rivet*.46;
		c*=1.-.47*smoothstep(.883,1.152,y)*(1.-smoothstep(1.3,2.6,abs(z)));
		// Weather collects under the rub rail, engine covers and latches.
		float runoff=texture(brushing,vec2(z*1.41+.06*y,y*.25)).r;
		float sill=exp(-abs(y+.89)*7.)+.84*exp(-abs(y-.955)*9.);
		float soot=exp(-abs(y-1.09)*3.9)*smoothstep(-1.3,1.45,z);
		c*=1.-close*(.34*sill*runoff+soot*(.25+.55*runoff));
	}else if(part==2){
		float h=y-.407-(z-4.315)*.099;
		float mid=1.-smoothstep(.214-pix,.214+pix,abs(h));
		c=mix(paint,band,mid);
		vec2 code=vec2((5.25-z)*side/.234+3.,.5-h/.464);
		c=mix(c,service==0?trim:paint,script_ink(code,true)*smoothstep(.22,.72,abs(normal_m.x)));
		float warning=abs(z-7.24+.29*h);
		c=mix(c,trim,1.-smoothstep(.215-pix,.215+pix,warning));
		c=mix(c,band,1.-smoothstep(.092-pix,.092+pix,warning));
		c*=1.-.51*(1.-smoothstep(.014-pix,.014+pix,abs(z-4.354)));
	}else if(part==3){
		c=paint;
		if(z>7.32){
			float slash=abs(y-1.806-.464*(z-8.411));
			c=mix(paint,band,1.-smoothstep(.241-pix,.241+pix,slash));
			c=mix(c,trim,1.-smoothstep(.051-pix,.051+pix,slash));
		}else if(z<2.08){
			c=mix(paint,band,.92*smoothstep(1.31,1.556,y));
			c*=1.-.61*(1.-smoothstep(.022-pix,.022+pix,abs(z+.089)));
		}
	}else if(part==4)c=band;
	else if(part>=7){
		float phase=fract(TIME*.92+float(service)*.273);
		float blink=exp2(-950.*pow(abs(phase-.192),2.))+exp2(-1410.*pow(abs(phase-.378),2.));
		float gate=part==8?.061+1.72*blink:1.;
		light=c*finish.z*12.*gate*(.35+.65*max(dot(VIEW,NORMAL),0.));
	}
	// A curved canopy catches the same night panorama as the rain and
	// windshield beads. Keep it dark enough to read the dashboard behind it.
	vec3 ray=normalize(view_reflect);
	float lod=clamp(log2(71.*max(length(fwidth(ray)),.001)),.46,5.5);
	if(glass>.001){
		vec2 uv=vec2(atan(ray.x,-ray.z)/TAU+.137,acos(clamp(ray.y,-1.,1.))/PI);
		vec3 towers=textureLod(night,uv,lod).rgb;
		vec3 sky=towers*vec3(.34,.44,.55)/(1.+.24*towers);
		float sill=exp(-abs(y+.028)*9.);
		float console=(1.-smoothstep(-3.9,-3.2,z))*sill;
		float instruments=smoothstep(.74,1.,sin(47.*x+14.*z))*(1.-smoothstep(.012,.064,abs(y-.044)));
		light+=glass*(sky*(.26+.64*edge)+vec3(.003,.009,.018)
			+vec3(.024,.23,.28)*console*(.12+instruments));
	}
	// Reflected underlighting and field of the port and starboard lamps.
	light+=c*(.092+.127*smoothstep(.0,.86,-normal_m.y))*vec3(.82,.931,1.);
	light+=c*(pos.x<0.?vec3(.51,.009,.002):vec3(.014,.49,.291))
			*exp2(-length(vec3(x,y,z)-vec3(1.96,.918,6.139))*3.44);
	ALBEDO=c*(1.+wear*.49);
	EMISSION=light;
	METALLIC=mix(metal,.14,glass);
	ROUGHNESS=clamp(mix(rough,.104+wear*.04,glass),.065,.97);
	SPECULAR=.49+glass*.062;
}
