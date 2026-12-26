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
	}else if(id==989){
		float kiln=fbm3(pos*12.,3)-.5;
		f.albedo*=clamp(1.+.72*kiln+.49*patch+.49*pore+.61*grains,.31,1.48);
		f.rough=.78+.22*pore;
		pressing=.004*kiln+.002*patch+.0011*pore+.00053*grains;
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

// Local coordinates for the opaque back of the wood oven. Noise advects
// upwards and shears sideways, keeping the coal bed behind the real logs.
vec3 firebox(vec2 q,float time){
	float y=max(0.,q.y+.195);
	float t=time*1.41;
	vec2 v=vec2(q.x*6.7,y*4.-t);
	float drift=fbm2(v*.81,3)-.5;
	float fire=fbm2(vec2(v.x+drift*(1.+5.*y),v.y-.61*t),4);
	float core=fire+.156-y*1.07-.77*q.x*q.x;
	float edge=smoothstep(.01,.31,core);
	vec3 heat=mix(vec3(.88,.046,.002),vec3(2.73,.55,.012),smoothstep(.16,.397,core));
	heat=mix(heat,vec3(4.4,1.63,.36),smoothstep(.38,.66,core));
	float haze=exp(-4.1*y-3.4*q.x*q.x)*(.37+.27*drift);
	return (heat*edge+vec3(.63,.082,.009)*haze)*(1.-smoothstep(.52,.62,abs(q.x)))*(1.-smoothstep(.58,.77,y));
}

// The sides of split logs have long grain and shrink transversely.
// Light is only visible through the hottest, broken parts of the bark.
void wood_coal(vec2 uv, vec3 p, float pixel, float time, inout Finish f, inout float height){
	vec2 flow=uv*vec2(47.,14.);
	float coal=vnoise3(p*16.);
	float ash=fbm3(p*66.,3);
	vec3 cell=voronoi2(flow+vec2(ash*.62,coal*.49));
	float line=1.-smoothstep(.004,.09+pixel*9.,cell.y-cell.x);
	float ember=smoothstep(.29,.79,coal+.23*ash);
	float heat=ember*(line+.18*pow(ash,2.))*(.78+.2*sin(4.6*time+17.*coal));
	f.albedo=mix(vec3(.017,.009,.006),vec3(.115,.081,.067),smoothstep(.46,.85,ash))*mix(.65,1.3,cell.z);
	f.glow=vec3(1.68,.211,.014)*heat+vec3(.181,.024,.002)*ember;
	f.rough=.83;
	height=(ash* .005-line*.003)*(1.-smoothstep(.004,.013,pixel));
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
