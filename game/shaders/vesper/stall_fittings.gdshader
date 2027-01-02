shader_type spatial;
uniform sampler2D wood : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D fibres : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D burnish : repeat_enable, filter_linear_mipmap;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 local_n;
varying flat int part;
varying flat vec2 metal;

void vertex(){
	p=VERTEX;
	local_n=NORMAL;
	part=int(CUSTOM0.w*32.+.5);
	metal=CUSTOM0.xy;
}

float die(vec2 a){
	vec3 v=fract(a.xyx*vec3(.159,.113,.103));
	v+=dot(v,v.yzx+32.145);
	return fract((v.x+v.y)*v.z);
}

void fragment(){
	vec3 albedo=pow(COLOR.rgb,vec3(2.2));
	vec3 gleam=vec3(.0);
	float rough=metal.x;
	float alloy=metal.y;
	float shade=1.;
	float px=length(fwidth(p));
	float detail=1.-smoothstep(.0019,.009,px);
	mat3 axes=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	vec2 q=p.xy+vec2(.37,.81)*p.z;
	float stains=texture(burnish,q*vec2(3.61,2.17)).r;
	float scratch=texture(scratches,q*vec2(1.6,.47)).r;
	float height=.00021*(stains-.64)+.00014*scratch;

	if(part==1 || part==2){
		// Match grain to each board and darken end grain exposed by
		// the finger joints. The rounded bores leave their own shadow.
		vec3 tray=p-vec3(-.989,0.,.071);
		bool box=p.y<.143;
		bool flank=box && abs(tray.x)>.214 && abs(tray.z)<.146;
		vec2 st=vec2(flank?p.z:p.x,p.y+(abs(local_n.y)>.57?p.z:.0));
		st=st.yx*vec2(1.83,.86);
		if(part==2)st=st.yx*1.46+vec2(.633,.15);
		vec3 timber=texture(wood,st).rgb;
		vec2 grain=texture(fibres,st).rg-.5;
		height+=.00074*grain.x+.00033*grain.y;
		albedo*=clamp(.86+(timber.r-.36)*3.36,.34,1.84);
		rough+=.25*(timber.g-.27);
		if(box){
			vec2 well=tray.xz-vec2(.142*clamp(round(tray.x/.142),-1.,1.),.068);
			float inner=1.-smoothstep(.063,.074,length(well));
			shade*=1.-inner*.71*(1.-smoothstep(.044,.092,p.y));
			shade*=.26+.74*smoothstep(.003,.027,p.y);
			float stream=abs(tray.x+.0027*stains+.126);
			float oil=(1.-smoothstep(.0011,.0038,stream))*(1.-smoothstep(.016,.078,.089-p.y));
			oil*=smoothstep(.139,.161,tray.z);
			oil+=.47*smoothstep(.738,.896,stains+.6*grain.x);
			albedo*=mix(vec3(1.),vec3(.48,.19,.077),oil);
			rough-=.21*oil;
			height+=.00071*oil;
		}
	}else if(part==7){
		// Wire backing sits behind the lip. Low-pass the grid at distance.
		vec2 wire=abs(fract(p.xy/.008)-.5);
		float grid=smoothstep(.384,.48,max(wire.x,wire.y))*detail;
		albedo=mix(vec3(.006,.004,.003),vec3(.153,.114,.084),grid);
		shade=.51;
		rough=.73;
		height+=grid*.00057;
	}else if(part==5 || part==6){
		float line=texture(burnish,p.xy*vec2(14.,.56)).r;
		float water=smoothstep(.754,.859,line+.11*(stains-.55));
		float brush=texture(burnish,q*vec2(.7,13.6)).r;
		// Trails start below the folded lip and collect around the two
		// handles. The brightest edge is the repeatedly wiped highlight.
		vec2 lock=vec2(p.x-.515,abs(p.y+.121)-.109);
		float seal=smoothstep(.038,.062,length(lock));
		if(part==5){
			shade*=.35+.65*seal;
			float vent=abs(abs(p.x+.001)-.204);
			float row=abs((p.y+.121)-(.124-.049*clamp(round((.003-p.y)/.049),.0,5.)));
			shade*=1.-.52*(1.-smoothstep(.174,.193,vent))*(1.-smoothstep(.008,.026,row));
			shade*=.37+.63*smoothstep(.0,.019,min(.549-abs(p.x-.061),.184-abs(p.y+.121)));
		}else{
			shade*=.34+.66*smoothstep(.055,.078,p.z);
			alloy+=.088*smoothstep(.072,.081,p.z);
		}
		albedo*=.29+.59*stains+.42*brush;
		albedo*=mix(vec3(1.),vec3(.51,.23,.098),water*.69);
		rough+=.13*(brush-.68)-water*.087;
		height+=.00026*(brush-.52)+.00039*water;
	}else if(part==3){
		albedo*=.43+.73*stains;
	}else if(part==4){
		gleam+=albedo*.14;
	}else{
		albedo*=.46+.69*stains+.14*scratch;
		if(part==8)shade*=.41+.59*smoothstep(.238,.257,p.y);
		if(part==9)shade*=.92-.52*smoothstep(.134,.195,p.y);
	}
	if(alloy>.19 || part==1){
		vec2 chart=q*vec2(96.,112.);
		vec2 d=fract(chart)-.5;
		float patch=die(floor(chart));
		float drop=(1.-smoothstep(.06,.21,length(d)))*step(.814,patch)*detail;
		height+=.00051*drop;
		rough+=.127*(stains-.63)-.15*drop;
	}
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float det=dot(dx,u);
	NORMAL=normalize(NORMAL-detail*(dFdx(height)*u+dFdy(height)*v)*sign(det)/max(abs(det),1.e-10));
	if(alloy>.1){
		vec3 r=normalize(reflect(-VIEW,NORMAL)*axes);
		float rail=exp2(-12.*abs(r.y-.49));
		float alley=exp2(-9.*abs(r.x+.742));
		float warm=exp2(-8.*abs(r.x-.581));
		vec3 room=vec3(.255,.61,.69)*alley+vec3(1.,.49,.16)*(warm+rail*.7);
		gleam+=room*(.071+albedo*.54)*alloy*(.23+.86*stains);
	}
	ALBEDO=albedo;
	ROUGHNESS=clamp(rough,.21,.91);
	METALLIC=alloy;
	SPECULAR=.31;
	AO=shade;
	AO_LIGHT_AFFECT=.67;
	EMISSION=(gleam+albedo*vec3(.141,.106,.067))*shade;
}
