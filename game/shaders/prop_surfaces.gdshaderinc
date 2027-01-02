// UV2 = (999, finish). Metric charts for cut fabric, object-space grain for
// organic stock. These share a single opaque surface with the shop fixtures.
uniform bool street_stock=false;
uniform int display_case=-1;
uniform sampler2D shop_print : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D rough_linen_d : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_linen_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_linen_r : filter_linear_mipmap, repeat_enable;
uniform sampler2D fabric_leather_01_d : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D fabric_leather_01_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D fabric_leather_01_r : filter_linear_mipmap, repeat_enable;

void textile(vec2 p, bool leather, float fine, inout Finish f, inout vec2 sample_n, inout float strength){
	float fibre;
	if(leather){
		fibre=(texture(fabric_leather_01_d,p).r-.214)*4.2;
		sample_n=texture(fabric_leather_01_n,p).rg+vec2(.058);
		f.rough=.44+.69*(texture(fabric_leather_01_r,p).r-.64);
		strength=1.32*fine;
	}else{
		fibre=(texture(rough_linen_d,p).g-.413)*2.35;
		sample_n=texture(rough_linen_n,p).rg;
		f.rough=.79+.69*(texture(rough_linen_r,p).r-.72);
		strength=1.24*fine;
	}
	f.albedo*=1.+clamp(fibre,-.53,.65)*fine;
	f.metal=0.;
}

void surface_detail(int id,vec2 uv,float px,vec3 pos,inout Finish f,inout vec2 chart,
		inout vec2 sample_n,inout float strength,inout float pressing){
	float fine=1.-smoothstep(.005,.025,px);
	float micro=1.-smoothstep(.0013,.005,px);
	f.metal=0.;
	if(id>=995){
		chart=uv*(id==996?2.16:1.89);
		textile(chart,id==995,fine,f,sample_n,strength);
		return;
	}
	float grains=(vnoise3(pos*468.)-.5)*micro;
	float patch=(vnoise3(pos*44.)-.5)*fine;
	float pore=(vnoise3(pos*171.)-.5)*fine;
	if(id==994){
		// Bubbles whiten the core. A freshly fractured face stays glossy.
		float rime=smoothstep(.22,.45,patch+.31*pore+grains*.3);
		f.albedo=mix(f.albedo*(.74+patch*.54),vec3(.78,.87,.91),rime);
		f.rough=.137+.32*rime+.13*grains;
		pressing=.0004*pore+.00076*patch;
	}else if(id==993){
		float groove=sin(pos.y*1320.+patch*1.5)*micro;
		float fleck=smoothstep(.31,.47,pore+grains*.41);
		f.albedo*=1.+.12*patch+.105*pore-.66*fleck+.025*groove;
		f.rough=.216+.055*patch-.048*groove+.115*fleck;
		pressing=.00004*groove+.00013*pore-.00018*fleck;
	}else if(id==992){
		float coal=smoothstep(.11,.4,patch+.37*pore);
		f.albedo*=vec3(1.)-vec3(.73,.87,.92)*coal+vec3(.24,.49,.56)*grains;
		f.rough=.33+.38*coal+.22*pore;
		pressing=.0016*pore+.00061*grains;
	}else if(id==991){
		// A smooth, honey-coloured expansion under the cut crust, darker
		// bubbles on top, scattered patches of residual bread flour.
		float scorch=patch*.53+pore*.45+grains*.25;
		float flour=smoothstep(.17,.43,scorch+grains*.38);
		float holes=1.-smoothstep(-.445,-.22,pore+grains*.49);
		f.albedo=mix(f.albedo*clamp(1.+vec3(1.,1.64,2.)*scorch-.59*holes,.18,1.65),vec3(.89,.74,.52),flour*.77);
		f.rough=clamp(f.rough+.13*scorch+.21*flour,.43,.91);
		pressing=.0021*patch+.00095*pore+.0005*grains-.00086*holes;
	}else if(id==990){
		// Limestone paving with half-bonded grout and chipped tile lips.
		vec2 t=pos.xz/vec2(.84,.52);
		t.x+=.5*mod(floor(t.y),2.);
		vec2 d=(.5-abs(fract(t)-.5))*vec2(.84,.52);
		float vein=fbm3(pos*vec3(4.,6.,11.),3)-.5;
		float seam=(1.-smoothstep(.002,.006+px*.8,min(d.x,d.y)+pore*.003))*fine;
		f.albedo*=1.+.39*vein+.17*patch+.29*pore+.34*grains+.15*(hash12(floor(t))-.5)-.47*seam;
		f.rough=.66+.28*vein+.13*pore+.14*seam;
		pressing=-.0042*seam+.0015*patch+.0007*pore;
	}else if(id==989 || id==987){
		float kiln=fbm3(pos*12.,3)-.5;
		f.albedo*=clamp(1.+.72*kiln+.49*patch+.49*pore+.61*grains,.31,1.48);
		f.rough=.78+.22*pore;
		pressing=.004*kiln+.002*patch+.0011*pore+.00053*grains;
		if(id==987){
			// Smoke stains creep up the arch. Loose ash falls on the sill.
			vec3 q=pos-vec3(4.6,1.334,-3.58);
			float stain=1.-smoothstep(.17,.45,q.z-.14*kiln-.041*patch);
			float dust=smoothstep(.08,.36,kiln+.48*pore+.46*grains);
			float sill=1.-smoothstep(-.21,-.17,q.y);
			float soot=stain*(.34+.47*smoothstep(-.12,.57,q.y));
			f.albedo=mix(f.albedo,vec3(.009,.006,.005),soot);
			f.albedo=mix(f.albedo,vec3(.153,.139,.123),sill*dust*stain);
			f.rough+=.09*stain;
		}
	}else if(id==988){
		// Knurling follows the rolled edge of the closure.
		float rib=sin(uv.x*1730.)*micro;
		f.metal=.81;
		f.albedo*=1.+.32*rib;
		f.rough=.31+.09*rib;
		pressing=.00039*rib;
	}
}

// In the shallow bays, separate the stock from the illuminated backing.
// All three sections share the same 342 mm shelf spacing, in case coordinates.
float window_shadow(vec3 p,int shop){
	if(p.y<.54 || p.y>2.17 || abs(p.x)>1.575) return 1.;
	float tier=clamp(floor((p.y-.578)/.531),0.,2.);
	float v=p.y-.612-tier*.531;
	float x=abs(mod(p.x+.171,.342)-.171);
	float r=shop==0?.119:(shop==1?.081:.137);
	float edge=shop==2?max(x,abs(p.z-.256)*1.47):length(vec2(x,p.z-.256));
	float rim=1.-smoothstep(.0,.065,abs(v));
	float occlusion=(1.-smoothstep(.34*r,1.36*r,edge))*rim;
	float back=1.-smoothstep(.162,.198,p.z);
	float cast=(1.-smoothstep(r*.58,r+.054,x))*(1.-smoothstep(.104,.38,v));
	return (1.-.73*occlusion)*(1.-back*(.16+.26*rim+.35*cast));
}

// Occluded, refractory firebrick. The luminous flame now occupies the space
// between the logs and the lining; only a low, broad return reaches the bricks.
void kiln_lining(vec3 p, float pixel, float time, inout Finish f, inout float height){
	vec2 q=p.xy-vec2(4.6,1.334);
	float ash=vnoise3(p*17.);
	float near_detail=1.-smoothstep(.001,.005,pixel);
	float pores=(vnoise3(p*205.)-.5)*near_detail;
	float soot=smoothstep(-.19,.56,q.y+.33*(ash-.5));
	float exposed=smoothstep(-3.556,-3.544,p.z);
	float light=(.83+.19*vnoise2(vec2(q.x*4.,time*2.7)))*exposed;
	f.albedo=mix(vec3(.116,.036,.013),vec3(.009,.005,.004),soot)*(.31+ash+.3*pores)*(.15+.85*exposed);
	f.glow=vec3(.37,.058,.004)*light*(.47+ash)*exp(-5.5*q.x*q.x-5.*max(q.y+.02,0.));
	f.rough=.89+.09*pores;
	height=pores*.0013;
}

// Coal remains dark on its cooler, ash-covered crown. Individual cores glow
// through broken side walls and shrinkage cracks. Small changes in the air
// supply reach adjacent coals together, without animating the crack pattern.
float draught(vec3 p, float time){
	return vnoise3(vec3(p.xz*3.8,time*.93))-.5;
}

void charcoal(vec2 stage,vec3 p,float pixel,float time,inout Finish f,inout float height){
	float near_detail=1.-smoothstep(.001,.006,pixel);
	float crust=mix(vnoise3(p*49.),.5,smoothstep(.005,.019,pixel));
	float grit=(vnoise3(p*294.)-.5)*near_detail;
	float ash=smoothstep(.48,.79,crust+.26*grit+.13*stage.y);
	float crack=(1.-smoothstep(.005,.037,abs(vnoise3(p*63.)+.11*grit-.49)))*near_detail;
	crack*=smoothstep(.31,.63,crust+.14*grit);
	float air_supply=draught(p,time);
	float burn=stage.x+.32*(crust-.5)+.12*grit+.24*air_supply;
	float t=clamp(burn-.58*stage.y+.27*crack-.16*ash+.16,0.,1.);
	float red=smoothstep(.29,.98,t);
	float yellow=smoothstep(.53,1.,t);
	f.glow=vec3(.84*red*red,.089*yellow*yellow,.002*yellow*yellow*yellow);
	f.albedo=mix(vec3(.012,.009,.008),vec3(.132,.114,.096),ash)*(.76+.61*grit);
	f.rough=.91+.13*grit;
	height=.00068*grit-.00072*crack;
}

void grill_return(vec3 p,vec3 n,float time,inout Finish f){
	float soot=vnoise3(p*vec3(16.,8.,24.));
	float heat=(.77+.32*draught(p,time))*(1.-smoothstep(.32,.48,abs(p.z)));
	f.albedo=vec3(.024,.028,.032)*(.26+.95*soot);
	f.metal=.59;
	f.rough=.39+.26*soot;
	f.glow=vec3(.26,.044,.003)*heat*(1.-smoothstep(-.73,.49,n.y))*(1.-.55*soot);
}

// Split grain runs along V. Leave most checks cold; heat wins through where
// the broken rind faces the combustion zone and the ash has flaked away.
void wood_coal(vec2 uv, bool cut, vec3 p, float pixel, float time, inout Finish f, inout float height){
	float near_detail=1.-smoothstep(.001,.007,pixel);
	float ash=fbm3(p*54.,3);
	float grain=cut ? sin(length(uv)*1570.+ash*5.)*.42 : vnoise2(uv*vec2(381.,25.))-.5;
	grain*=1.-smoothstep(.0007,.003,pixel);
	float coal=vnoise3(p*10.);
	vec2 flow=uv*(cut ? vec2(34.) : vec2(29.,9.));
	float split=vnoise2(uv*vec2(103.,26.)+p.y);
	vec3 cell=voronoi2(flow+vec2(ash*.62+.21*grain,coal*.58));
	float width=.043+.04*grain;
	float line=1.-smoothstep(.004,width+pixel*9.,cell.y-cell.x);
	float hot=smoothstep(.38,.84,coal+.28*(ash-.5)+.24*draught(p,time));
	float inner=clamp(hot+.25*cell.z-.13,0.,1.);
	// A check can remain cold along most of its length. Fine ash bridges
	// break up the light at the edges, especially on the cool outer rind.
	float ember=inner*line*smoothstep(.29,.69,split+.33*grain)*mix(.04,1.,near_detail);
	float dust=smoothstep(.45,.83,ash+.12*grain+.14*cell.z);
	f.albedo=mix(vec3(.012,.007,.005),vec3(.171,.143,.111),dust)*(.53+.67*cell.z+.21*grain);
	f.glow=vec3(.95,.096,.003)*ember+vec3(.174,.012,.001)*inner*inner*(1.-.79*dust);
	f.rough=.84+.13*grain;
	height=(ash*.004-line*.0026+grain*.00093)*near_detail;
}

vec3 rosetta(vec2 st,float pixel){
	vec2 p=st/.052;
	float r=length(p);
	float swirl=fbm2(p*3.,3);
	float pores=(vnoise2(p*92.)-.5)*(1.-smoothstep(.00025,.0015,pixel));
	float v=p.y-.42*p.x*p.x+.036*sin(5.*p.x)+.043*(swirl-.5);
	float wid=.47*sqrt(max(0.,1.-pow(abs(v+.026)*1.49,2.)));
	float leaves=sin(34.*v-2.17*abs(p.x))-.45*abs(p.x);
	float stem=1.-smoothstep(.012,.039,abs(p.x+.018*sin(v*7.)));
	float milk=max(stem,smoothstep(-.52,.42,leaves))*(1.-smoothstep(.65,1.04,abs(p.x)/max(wid,.001)));
	milk*=1.-smoothstep(.61,.69,abs(v));
	float froth=smoothstep(.82,.98,r+.16*pores);
	vec3 coffee=mix(vec3(.095,.026,.007),vec3(.42,.176,.038),swirl*.81+froth*.42+.14*pores);
	return mix(coffee,vec3(.88,.743,.495),milk*.94)*(1.-smoothstep(.95,1.07,r)*.64);
}
