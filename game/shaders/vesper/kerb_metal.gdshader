shader_type spatial;
#include "res://shaders/vesper/street_cast.gdshaderinc"
#include "res://shaders/strip_return.gdshaderinc"

uniform bool standard=false;
uniform bool rail=false;
varying vec3 p;
varying vec3 axis;
varying vec3 tint;
varying flat int part;
varying flat vec3 stock;
varying flat float seed;

void vertex() {
	p=VERTEX;
	axis=NORMAL;
	tint=pow(COLOR.rgb,vec3(2.2));
	part=int(CUSTOM0.w*32.+.5);
	stock=CUSTOM0.xyz;
	seed=hash12(mod(MODEL_MATRIX[3].xz,vec2(192.))+.48);
}

float reflector_cell(vec2 st,float px) {
	vec2 span=vec2(1.,1.732);
	vec2 a=mod(st,span)-span*.5;
	vec2 b=mod(st+span*.5,span)-span*.5;
	vec2 d=abs(dot(a,a)<dot(b,b)?a:b);
	float edge=max(d.x,dot(d,vec2(.5,.866)));
	return 1.-smoothstep(.41-px,.474+px,edge);
}

void fragment() {
	vec3 n=normalize(axis);
	vec3 eye=VIEW*mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	vec2 st=local_chart(p,n);
	float px=length(fwidth(p));
	float reach=1.-smoothstep(.007,.042,px);
	float macro=1.-smoothstep(.00083,.0045,px);
	vec3 bump=vec3(.0);
	vec3 light=vec3(.0);
	vec3 base=tint;
	float rough=stock.x;
	float metal=stock.y;
	float x=abs(p.x-3.1*round(p.x/3.1));
	float foot=1.-smoothstep(.016,.217,p.y);
	float lip=smoothstep(.026,.26,1.-max(abs(n.x),max(abs(n.y),abs(n.z))));
	float shade=.0;
	float contact=foot*.51;
	float grip=part==4?.63+.24*max(.0,n.y):.0;
	if(rail){
		// Tube measured from street level. Cast fittings are 120 mm higher.
		float clamp_width=p.y>.72?.226:.141;
		shade=.71*(1.-smoothstep(clamp_width,clamp_width+.057,x));
		contact+=shade;
	}else{
		float anchor=standard?.238:.113;
		vec2 d=vec2(x,abs(p.z))-anchor;
		d.y=min(d.y,.0)+.24*max(.0,d.y);
		float trail=(1.-smoothstep(.018,.057,length(d)+.012*(vnoise2(st*74.)-.54)))*foot;
		float ledge=min(abs(p.y-.758),abs(p.y-.883));
		contact+=trail+.43*(1.-smoothstep(.0,.03,ledge));
		shade=.59*(1.-smoothstep(.0,.059,p.y))+.32*trail;
		if(standard){
			// Dirt runs vertically from the hinge cut and latch bosses.
			float seam=abs(abs(p.x)-.121);
			float bleed=exp2(-46.*seam-6.*abs(p.y-.377))*smoothstep(.22,.67,.744-p.y);
			contact+=.76*bleed;
			vec2 hatch=abs(p.xy-vec2(.0,.316))-vec2(.116,.135);
			float clearance=length(max(hatch,.0));
			float under=1.-smoothstep(.01,.059,clearance);
			shade+=.28*bleed+.61*under*smoothstep(.119,.179,abs(p.z))*(1.-smoothstep(.204,.222,abs(p.z)));
		}else{
			shade+=.32*(1.-smoothstep(.054,.109,abs(p.y-1.018)));
		}
	}
	if(part==2){
		// Fluted glass with a dark gasket at either edge. Use the actual
		// local strip tint even when the player stands on the street side.
		float border=abs(p.y-.82);
		float clear=1.-smoothstep(.012,.03,border);
		float u=(abs(n.z)>abs(n.x)?p.x:p.z);
		float rib=.5+.5*cos(u*708.);
		float chip=.5+.5*cos(u*202.);
		float line=.61+.33*clear+.18*rib*macro+.31*chip*reach;
		vec3 ink=strip_rgb[0]*.56;
		light=ink*(.24+.77*clear)*line;
		base=ink*.088;
		metal=.03;
		rough=.29;
	}else if(part==3){
		float cell=reflector_cell(st*124.,min(.28,px*58.));
		float flash=pow(max(.0,dot(n,eye)),4.);
		float fill=mix(.81,.53+.58*cell,macro);
		base*=fill;
		light=base*(.19+.65*flash);
	}else{
		cast_finish(p,n,st,seed,px,lip,contact,grip,base,rough,metal,bump);
		if(part==8){
			float split=min(abs(p.y-1.02),abs(x-.174));
			shade+=.87*(1.-smoothstep(.0004,.0017+px*.38,split))*macro;
		}else if(part==5){
			float ripple=sin(UV.x*108.+UV.y*420.);
			base*=.86+.27*ripple*macro;
			bump.y+=ripple*.22*macro;
		}else if(part==6){
			float pitch=UV.x*1260.+UV.y*96.;
			base*=.76+.33*sin(pitch)*macro;
			bump.x+=cos(pitch)*.49*macro;
		}
		if(foot>.01 && part==7){
			float stain=smoothstep(.53,.89,vnoise3(p*73.)+.42*contact);
			base=mix(base,vec3(.079,.038,.02),.48*stain);
			rough+=.137*stain;
			metal*=1.-stain*.59;
		}
		light+=rain_beads(st,n,px,seed,bump,rough);
	}
	vec3 normal=normalize(n+bump-n*dot(n,bump));
	if(part!=2){
		light+=wet_sheen(normal,eye,base,metal,rough);
		light+=strip_return(p,normal,eye,base,metal,rough);
	}
	float ao=1.-clamp(shade*reach,.0,.81);
	NORMAL=normalize(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX)*normal);
	ALBEDO=base*ao;
	EMISSION=light*ao;
	AO=ao;
	AO_LIGHT_AFFECT=.72;
	ROUGHNESS=filtered_roughness(clamp(rough,.124,.842),NORMAL);
	METALLIC=metal;
}
