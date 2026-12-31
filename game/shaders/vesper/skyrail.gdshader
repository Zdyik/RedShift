shader_type spatial;
uniform sampler2D concrete : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D alloy : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxidation : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pores : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 p;
varying vec3 norm;
varying flat vec4 finish;

void vertex(){
	p=VERTEX;
	norm=NORMAL;
	finish=CUSTOM0;
	// The forge only ships normals. Construct a local frame even on downward caps.
	TANGENT=normalize(cross(abs(norm.y)>.91?vec3(.0,.0,-1.):vec3(.0,1.,.0),norm));
	BINORMAL=cross(norm,TANGENT);
}

float spacing(float x,float period){
	return abs(mod(x+period*.5,period)-period*.5);
}

float band(float d,float w,float aa){
	return (1.-smoothstep(max(.0,w-aa),w+aa,d))*min(1.,w*2./aa);
}

void fragment(){
	int part=int(round(finish.w*32.));
	bool sweep=(part>=3 && part<=7) || part==10 || part==11;
	bool cast=finish.y<.1 && finish.z==0.;
	vec3 side=abs(norm);
	vec2 plane=side.y>.71?p.xz:vec2(side.x>side.z?p.z:p.x,p.y);
	// Distances along curved flanks remain continuous, including at the apex.
	if(sweep) plane=vec2(UV.x,side.y>.71?UV2.x:UV2.y);
	else if(part>=8 && COLOR.a>.06) plane=UV;
	float aa=clamp(length(fwidth(p))*.42,.001,1.);
	vec2 sheet=plane*.246;
	vec2 run=plane*vec2(.611,mix(.034,.292,side.y));
	vec2 weather=plane*vec2(.211,.156);
	vec2 backing=plane*vec2(.187,.128);
	if(part==10){
		// One wrap per circumference. Every map meets itself at the pipe seam.
		sheet=vec2(UV.x*.53,UV.y);
		weather=vec2(UV.x*.372,UV.y+.17);
		backing=vec2(UV.x*.322,UV.y+.38);
		run=vec2(UV.x*.66,UV.y+.67);
	}
	float grit=texture(alloy,sheet).r;
	vec3 oxide=texture(oxidation,weather).rgb;
	vec3 stain=texture(concrete,backing).rgb;
	float leak=texture(alloy,run).r;
	vec3 paint=pow(COLOR.rgb,vec3(2.2));
	float scale=clamp(dot(stain,vec3(.98))+.15,.36,1.46);
	float dirt=smoothstep(.48,.81,leak)*smoothstep(.38,.72,grit);
	float ao=1.;
	float rough=finish.x;
	vec3 col=paint;
	vec3 bounce=vec3(.0);
	float under=clamp(-norm.y+.18,.0,1.);
	if(cast){
		float seam=max(band(spacing(plane.x,2.28),.013,aa),band(spacing(plane.y,3.6),.018,aa));
		col*=mix(.38,1.,smoothstep(.0,4.6,p.y+.58*leak))*(.68+.54*leak)*scale;
		ao-=seam*.41;
		NORMAL_MAP=texture(pores,plane*vec2(.187,.128)).xyz;
		NORMAL_MAP_DEPTH=.68;
	}else{
		col*=mix(1.,scale,.45)*(.53+.9*grit);
		float rust=clamp(.087+.34*dirt+.17*(oxide.r-oxide.b),0.,.5);
		if(part==10 || part==11)rust*=.48;
		col=mix(col,oxide*vec3(.73,.65,.62),rust);
		rough+=.21*rust;
		NORMAL_MAP=texture(grain,sheet).xyz;
		NORMAL_MAP_DEPTH=part==10?.17:.47;
	}
	if(sweep){
		float lengthwise=UV.x;
		float z=abs(UV2.x);
		float y=UV2.y;
		float support=spacing(lengthwise,4.);
		float joint=spacing(lengthwise,16.);
		float work=spacing(lengthwise-8.,24.);
		float rib=band(joint,.39,aa);
		vec3 hue=spacing(lengthwise-8.,72.)<12.?vec3(1.,.48,.18):vec3(.36,.78,.94);
		if(part==10){
			float collar=band(support,.158,aa);
			ao-=.31*collar;
			float rub=smoothstep(.3,.92,norm.y)*smoothstep(.54,.82,y);
			col+=vec3(.038,.045,.049)*rub;
			rough-=.15*rub;
		}else if(part==11){
			float rail=abs(abs(z-2.96)-1.18);
			if(y<.109){
				float joint_x=spacing(lengthwise,2.);
				float anchor=band(joint_x,.208,aa)*band(rail,.41,aa);
				ao-=.32*band(joint_x,.027,aa)+.42*anchor+.34*band(rail,.294,aa);
				col*=.86+.23*fract(floor(lengthwise*.5)*.719);
			}else if(y>.283 && rail<.095){
				float polish=band(rail,.063,aa);
				rough-=.16*polish;
				col=mix(col,vec3(.53,.59,.64),.51*polish);
			}
		}else if(part==5){
			// Recessed inspection plates, welded seams and grime beside the cable racks.
			float gap=min(spacing(lengthwise,4.),spacing(UV2.x-.1,1.87));
			float seam=band(gap,.028,aa);
			float lip=band(abs(gap-.05),.018,aa);
			float plate=floor((lengthwise+.01)/4.)+floor((UV2.x-.1)/1.87)*23.;
			col*=.92+.14*fract(plate*.618)+lip*.31;
			float rack=min(abs(UV2.x+.15)*.25,abs(z-3.13)*.68);
			ao-=.42*seam+.23*rib+.38*(1.-smoothstep(.15,.46,rack));
			float pocket=1./(1.+.42*work*work+1.13*(z-2.73)*(z-2.73));
			bounce+=hue*pocket*1.9;
		}else if(part==4 || part==6 || part==3){
			float down=1.-smoothstep(.0,1.15,abs(y+1.03));
			ao-=.33*down+.34*band(support,.24,aa);
			col*=1.-.34*dirt*band(abs(support-.21),.25,aa);
			bounce+=vec3(1.,.47,.18)*1.82/(1.+joint*joint+.87*(y+1.58)*(y+1.58));
			bounce+=hue*.88/(1.+work*work+(z-2.73)*(z-2.73));
		}else if(part==7){
			ao-=.32*band(support,.16,aa);
			if(z<5.93 && side.y>.8){
				float slots=max(band(spacing(lengthwise,.13),.017,aa),band(spacing(z,.25),.018,aa));
				col=mix(col*.39,vec3(.092,.105,.11)*(.54+grit),slots);
				ao-=.37*(1.-slots);
			}
		}
	}else if(part==8 && under>.6){
		// The relay floor's UVs share the room's centre. Paired banks face opposite ways.
		vec2 q=UV*(UV.y<.0?-1.:1.);
		float rib=min(min(abs(q.x+13.5),abs(q.x+8.)),min(abs(q.x+2.),min(abs(q.x-4.),min(abs(q.x-9.),abs(q.x-14.)))));
		float seam=min(spacing(q.y,1.62),spacing(q.x,2.46));
		ao-=.35*band(seam,.028,aa)+.48*band(rib,.52,aa)+.32*band(abs(q.y-5.71),.43,aa);
		float lamp=min(abs(q.x+13.5),min(abs(q.x+2.),abs(q.x-9.)));
		bounce+=vec3(1.,.54,.22)*2.75/(1.+.53*lamp*lamp+.82*(q.y-3.83)*(q.y-3.83));
	}else if(part==9){
		float seam=min(spacing(plane.x,2.),spacing(plane.y,.937));
		ao-=.32*band(seam,.011,aa);
		bounce+=vec3(.19,.22,.31)*under;
		if(UV2.x<1. && UV2.y>4.){
			float cool=abs(UV.y+2.35);
			float warm=abs(UV.y-.94);
			ao-=.36*band(min(warm,cool),.296,aa)*band(abs(UV.x),.59,aa);
			bounce+=vec3(.33,.54,.68)*exp(-1.7*cool)+vec3(.73,.38,.16)*exp(-1.7*warm);
		}
	}
	if(!sweep && COLOR.a>.065 && finish.z==0.){
		vec2 edge=UV2-abs(UV);
		float rim=band(min(edge.x,edge.y),.014,aa);
		col+=vec3(.032,.028,.021)*rim*(.35+.78*grit);
	}
	vec3 lamp=vec3(.0);
	if(finish.z>.001){
		float marker=part==2?.37:1.;
		vec2 coord=abs(UV)/max(UV2,vec2(.001));
		float lens=COLOR.a>.065?1.-smoothstep(.43,1.06,max(coord.x,coord.y)):1.;
		float face=COLOR.a>.065?smoothstep(.01,.064,min(UV2.x,UV2.y)):1.;
		float output_level=mix(.21,1.,lens)*mix(.51,1.,face);
		lamp=(paint+.15*lens*lens)*finish.z*(10.+3.*grit)*marker*output_level;
		col*=.26;
	}
	float low=1.-smoothstep(.0,3.,min(abs(54.-p.y),abs(49.7-p.y)));
	bounce+=under*low*vec3(.46,.58,.78);
	ao=clamp(ao,.22,1.);
	AO=ao;
	AO_LIGHT_AFFECT=.46;
	ROUGHNESS=clamp(rough+.23*(grit-.54),.15,.97);
	ALBEDO=col*mix(.53,1.,ao);
	METALLIC=finish.y;
	EMISSION=lamp+col*bounce*ao;
}
