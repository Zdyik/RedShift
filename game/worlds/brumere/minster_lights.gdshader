shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
#include "res://shaders/common.gdshaderinc"

uniform sampler2D stone : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grisaille : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform bool inside_glass = false;

varying flat int kind;
varying flat float lot;
varying flat float block;
varying vec3 local;
varying vec2 chart;
varying float upward;
varying flat vec3 upright;
varying vec3 metric;

void vertex(){
	kind=int(UV2.x+.5);
	block=UV2.y;
	lot=INSTANCE_CUSTOM.z;
	local=VERTEX;
	upward=NORMAL.y;
	upright=normalize(MODELVIEW_MATRIX[1].xyz);
	vec3 dim=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.);
	metric=VERTEX*dim;
	chart=local_chart(metric,NORMAL);
}

void fragment(){
	vec2 q=chart*vec2(1.,-1.)+lot*5.241;
	float dust=texture(grit,q*.514).g;
	float streak=texture(deposits,q*vec2(.59,.075)).r;
	float fine=1.-smoothstep(20.,94.,length(VERTEX));
	float film=inside_glass ? .0 : planet_weather.y*clamp(.17+.61*upward+.36*streak,.0,1.);
	float wet=clamp(.18*streak+.41*film+.31*dust,.0,.68);
	float patina=hash12(vec2(block,lot));
	vec2 uv=q*.54;
	vec2 slope;
	vec3 col;
	float rough=.74;
	float metal=.0;
	float bump=.52;
	float occlusion=1.;
	float relief=.0;
	if(kind==6 || kind==7 || kind==8){
		// Each casement has two fired panels. Follow the shoulder into
		// the tracery above and carry another panel around each rose petal.
		vec2 pt=local.xy;
		vec2 dx=dFdx(pt);
		vec2 dy=dFdy(pt);
		float variant=floor(4.*lot);
		vec2 pane;
		float sector=0.;
		float ring_r=max(.0001,length(pt));
		if(kind==7){
			float angle=atan(pt.x,pt.y+.00001)*16./TAU;
			sector=mod(floor(angle+.5),16.);
			pane=vec2(fract(angle+.5),1.-(ring_r-.29)/4.87);
			variant+=mod(sector,2.);
			// Differentiate the unwrapped radial chart. Never let one
			// distant petal sample across the seam into its neighbour.
			vec2 radius=pt/ring_r;
			vec2 tang=vec2(radius.y,-radius.x)*(16./TAU)/ring_r;
			float az=(floor(angle)+.5)*TAU/16.;
			vec2 axis=vec2(sin(az),cos(az));
			if(ring_r<.901){
				pane=.5+vec2(pt.x,-pt.y)*vec2(.498,.185);
				dx*=vec2(.498,-.185);
				dy*=vec2(.498,-.185);
				variant=1.;
			}else if(length(pt-axis*4.327)<.488){
				// The painted medallions sit between the spokes. Give each
				// its own inset so the seam cannot halve a roundel.
				vec2 right=vec2(axis.y,-axis.x);
				pane=vec2(.5)+vec2(dot(pt,right)*.842,(4.327-dot(pt,axis))*.326);
				sector=mod(floor(angle),16.);
				variant=mod(sector,4.);
				dx=vec2(dot(dx,right)*.842,-dot(dx,axis)*.326);
				dy=vec2(dot(dy,right)*.842,-dot(dy,axis)*.326);
			}else{
				dx=vec2(dot(dx,tang),-dot(dx,radius)/4.87);
				dy=vec2(dot(dy,tang),-dot(dy,radius)/4.87);
			}
		}else{
			float y=pt.y-(kind==8 ? 5.62 : .21);
			float span=kind==8 ? 2.956 : 1.286;
			float row=kind==8 ? 0. : floor(y/3.31);
			variant+=row*2.+step(0.,pt.x);
			pane=vec2(.5+pt.x/(2.*span),1.-y/(kind==8 ? 4.72 : 8.74));
			vec2 rate=vec2(.5/span,-1./(kind==8 ? 4.72 : 8.74));
			if(kind==8 || row<2.){
				pane.x=fract(1.+pt.x/span);
				if(kind==6) pane.y=1.-fract(y/3.31);
				rate=vec2(1./span,-1./(kind==8 ? 4.72 : 3.31));
			}
			dx*=rate;
			dy*=rate;
		}
		vec2 sheet=clamp(pane,vec2(0.),vec2(1.));
		vec2 edge=min(sheet,1.-sheet);
		vec2 panel=vec2((mod(variant,4.)+.02+.96*sheet.x)*.25,.011+.978*sheet.y);
		vec2 pitch=vec2(.24,.978);
		vec3 paint=textureGrad(grisaille,panel,dx*pitch,dy*pitch).rgb;
		float lightness=dot(paint,vec3(.24,.67,.09));
		float lead=1.-smoothstep(.003,.032,lightness);
		vec2 shadow=smoothstep(vec2(0.),vec2(.147,.093),edge);
		float side=.48+.52*shadow.x*shadow.y;
		float pool=.42+.61*vnoise2(q*.441)+.28*patina;
		vec3 glow=mix(vec3(.25,.47,.57),vec3(1.64,.942,.43),smoothstep(.16,.82,fract(lot*6.493)));
		// The centre is clear honey glass. Darker fired oxides belong
		// to particular petals and their outer lobes, with the original
		// iron-rich paint still determining lead coverage and highlights.
		vec3 cobalt=vec3(.115,.336,1.24);
		vec3 ruby=vec3(1.25,.108,.064);
		vec3 honey=vec3(1.69,.822,.259);
		if(kind==7){
			// Fired red and blue glass surrounds each almond of warm
			// amber. Give the outer oculi a separate run of cut jewels.
			float dye=hash12(vec2(sector,lot));
			float lobe=smoothstep(3.37,4.29,ring_r);
			float rim=smoothstep(.18,.441,abs(sheet.x-.5));
			float piece=smoothstep(.07,.43,paint.r-paint.g);
			float radial=smoothstep(.7,1.28,ring_r);
			float blue=step(.57,dye);
			vec3 body=mix(cobalt,ruby,blue);
			vec3 border=mix(ruby,cobalt,blue);
			float outer=clamp(.18+.67*rim+.37*lobe+.22*piece,.0,.98);
			glow=mix(honey,mix(body,border,lobe),radial*outer);
			glow=mix(glow,honey,.57*smoothstep(.17,.47,lightness));
			// A lead centre and narrow wrapped ties interrupt the light.
			// Fold the subpixel energy into a distant pane at its mean.
			float area=max(length(dx),length(dy));
			float resolve=1.-smoothstep(.024,.148,area);
			float tie=abs(fract(ring_r*1.17+.36)-.5);
			float strip=(1.-smoothstep(.006,.018+.32*area,tie))*resolve;
			lead=max(lead,strip);
			pool*=(1.12+.23*cos(ring_r*4.03)+.26*dye)*mix(1.16,1.,resolve);
		}else if(kind==8){
			glow=mix(cobalt,honey,.37+.58*smoothstep(.08,.53,lightness));
		}else{
			glow=mix(glow,mix(ruby,cobalt,step(2.,mod(variant,4.))),.23);
		}
		float ray=clamp(dot(NORMAL,VIEW),.0,1.);
		float dirt=clamp(.24*streak+.67*dust,.0,.75);
		col=mix(vec3(.017,.023,.029)+paint*(.063+.18*glow),vec3(.013,.014,.013),lead);
		float sky=smoothstep(-.41,.69,dot(upright,reflect(-VIEW,NORMAL))+.19*streak);
		vec3 bounce=vec3(.035,.053,.081)*sky*(.312+pow(1.-ray,3.));
		vec3 transmission=mix(paint,vec3(lightness),kind==7 ? .56 : .14);
		vec3 flux=glow*transmission*pool*side*(.53+.47*ray)*(1.-dirt);
		EMISSION=(flux*(kind==7 ? 2.41 : (kind==6 ? .935 : .773))+bounce)*(1.-lead);
		if(inside_glass){
			// Daylight through the lead came has a much higher luminance
			// than the glass reflected on the outside of the church.
			vec3 clear=vec3(.73,.89,1.14)*lightness;
			vec3 jewel=mix(vec3(1.),glow,kind==7 ? .53 : .32);
			EMISSION=(1.-lead)*(jewel*flux*(kind==7 ? 6.45 : 3.15)+clear*.612);
			rough=.561+.211*lead;
			metal=.31*lead;
		}
		relief=.004*lead*fine;
		rough=.249+.178*dirt+.31*lead;
		metal=.17+.41*lead;
		occlusion=.66+.26*side;
		bump=.094;
		slope=texture(oxide_n,uv).rg;
	}else if(kind==5 || kind==9){
		float plank=floor(local.x*5.26+lot);
		float grain=hash12(vec2(lot,plank));
		uv=q*vec2(.73,.274)+vec2(grain,.43*grain);
		float ring=texture(wood,uv).r;
		slope=texture(wood_n,uv).rg;
		float sun=smoothstep(.04,.72,local.y);
		float edge=abs(abs(local.x)-1.475);
		float gap=1.-smoothstep(1.22,1.45,edge);
		float stain=texture(deposits,q*vec2(1.114,.217)).r;
		float scuff=texture(scratches,q*.642).r;
		float rail=min(abs(local.y-1.76),min(abs(local.y-3.496),abs(local.y-5.452)));
		float reveal=(kind==5 ? smoothstep(.094,.234,rail) : 1.);
		float dark=clamp(.72*stain+.32*streak+.13*(1.-sun),.0,.85);
		col=vec3(.053,.038,.032)*(.29+3.48*ring+1.31*dust)*(.46+.54*sun)*(.57+.43*gap);
		col*=(1.-dark*.63)*(.54+.46*reveal);
		col+=vec3(.042,.038,.036)*scuff*fine;
		// Oak fillets sit over the end grain. Water settles below the
		// braces and wicks up through the joints at the oak threshold.
		float groove=abs(fract(local.x*5.26+lot)-.5);
		float join=(1.-smoothstep(.0,.026+.16*stain,abs(.5-groove)))*fine;
		float curl=abs(local.x)-.312;
		float touched=1.-smoothstep(.019,.51,length(vec2(curl,local.y-1.61)));
		float rain=1.-smoothstep(.0,.32+.66*stain,local.y);
		float foot=smoothstep(.0,.18,local.y)*(1.-smoothstep(.15,.48,local.y));
		float band=min(abs(local.y-.607),min(abs(local.y-2.367),abs(local.y-4.967)));
		float oxide=(1.-smoothstep(.039,.251,band))*smoothstep(.744,2.789,abs(local.x));
		float track=texture(deposits,q*vec2(2.49,.27)).g;
		float checks=smoothstep(.372,.741,track*.46+ring*.59+scuff*.89);
		col*=mix(vec3(.69,.687,.652),vec3(1.09,.99,.91),grain);
		col*=1.-.38*join-.27*rain;
		col*=1.-.39*oxide-.21*track;
		col+=vec3(.092,.065,.041)*checks*(.26+.32*touched+.35*foot)*fine;
		float seam=1.-smoothstep(.004,.176,abs(local.x));
		float lintel=smoothstep(4.92,5.63,local.y);
		occlusion=(.53+.34*sun)*(1.-.47*seam-.27*lintel);
		col*=1.-.38*seam-.23*lintel;
		relief=(.0047*ring-.005*join-.0028*checks)*fine;
		col+=vec3(.059,.028,.013)*touched*(.35+.74*scuff);
		if(kind==9)col*=1.19+.36*max(upward,.0);
		rough=.554-.17*film+.15*streak+.114*scuff-.16*touched;
		bump=.79;
	}else if(kind>=3){
		vec3 tool=texture(scraped,uv).rgb;
		float score=texture(scratches,q*vec2(.49,1.017)).r;
		float wear=clamp(.146*upward+.68*score+.17*streak,.0,1.);
		float ox=smoothstep(.14,.36,tool.r+.37*dust+.18*streak-.2*wear);
		col=kind==3 ? mix(vec3(.302,.179,.067),vec3(.065,.133,.115),ox) :
			mix(vec3(.061,.069,.068),vec3(.167,.083,.04),ox);
		col*=.62+1.62*tool+.73*wear*fine;
		slope=texture(oxide_n,uv).rg;
		metal=.79-.46*ox;
		rough=.418-.12*film+.21*ox-.14*wear;
		// Pick up cold skylight on the rounded tops of black straps.
		// The ring is burnished only within reach of a hand.
		float contact=1.-smoothstep(.17,.418,length(vec2(abs(local.x)-.312,local.y-1.553)));
		float polish=(kind==3 ? contact : .0)*(.46+.41*wear);
		float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
		float sky=smoothstep(-.33,.84,dot(reflect(-VIEW,NORMAL),upright));
		col+=vec3(.24,.164,.077)*polish;
		col+=vec3(.053,.06,.068)*max(.0,upward)*(.41+.37*tool.g);
		rough-=.14*polish;
		EMISSION=vec3(.039,.047,.062)*sky*metal*(.21+.88*rim);
	}else{
		vec3 limestone=texture(stone,uv).rgb;
		slope=texture(stone_n,uv).rg;
		// Water spans the successive archivolts. Keep the same streak
		// wrapped over the lip and return, including the carved leaves.
		vec2 wash_uv=(metric.xy+metric.z*vec2(.153,.237))*vec2(.743,.138)+lot;
		float grime=texture(deposits,wash_uv).g;
		float pore=texture(grit,q*2.47).g;
		float fleck=texture(scraped,q*.147+vec2(patina,.179)).g;
		float seasoning=clamp(.52+.64*dust+.207*patina+.57*streak+.28*pore,.47,1.39);
		float underside=max(.0,-upward);
		float exposed=smoothstep(.035,.269,metric.z);
		float shade=clamp(.33*(1.-exposed)+.33*underside+(kind==2 ? .377 : .0),.0,.84);
		occlusion=1.-shade;
		col=(kind==1 ? vec3(.289,.275,.249) : vec3(.18,.17,.153))*(.684+limestone*.774)*seasoning;
		col*=1.-.32*underside;
		// Water carries soot down the vertical flutes. Protected coves
		// grow darker. A broken pale rim follows the evaporating edge.
		float runoff=smoothstep(.079,.42,grime+.48*streak+.13*pore);
		float deposit=smoothstep(.06,.33,runoff)*(1.-smoothstep(.48,.89,runoff));
		float damp=smoothstep(.081,.379,grime+.33*streak+.14*fleck);
		col=mix(col,col*vec3(.42,.45,.432),.712*damp);
		col+=vec3(.119,.101,.073)*deposit*(.13+.97*pore);
		col*=.83+.24*patina+clamp(fleck*.75,0.,.29);
		if(kind==2)col*=.53;
		float coat=smoothstep(.13,.664,.26*shade+.38*streak+.45*grime+.24*pore);
		col*=1.-.27*coat-.19*shade;
		float arris=exposed*smoothstep(.07,.43,upward)*(1.-coat);
		col+=vec3(.071,.067,.056)*arris*(.64+.62*pore);
		if(kind==1 && block<100.) {
			// Pale acanthus tips emerge from deposits in the coves.
			col+=vec3(.046,.041,.035)*exposed*(.41+fleck)*(1.-shade);
		}
		rough=.759-.417*film-.127*arris;
		relief=(.0033*pore+.0021*deposit)*fine;
		if(block>100.){
			float px=max(.001,fwidth(UV.x)*UV.y);
			float dist=abs(fract(UV.x+.5)-.5)*UV.y;
			float crisp=1.-smoothstep(.014,.093,px);
			float joint=crisp*(1.-smoothstep(.003,.012+.76*px,dist));
			float lip=crisp*(1.-smoothstep(.0,.014+.44*px,abs(dist-.017)));
			col*=1.-.51*joint+.123*lip;
			rough+=.086*joint-.12*lip;
			occlusion*=1.-.29*joint;
			relief-=.007*joint;
		}
		bump=.43+.29*fine;
		slope+=(texture(stone_n,uv*3.41).rg-.5)*(.28*fine);
		rough-=.11*damp;
	}
	ALBEDO=col*(1.-.51*wet);
	AO=occlusion;
	AO_LIGHT_AFFECT=.33;
	METALLIC=metal;
	NORMAL=relief_normal(VERTEX,NORMAL,uv,slope,bump);
	NORMAL=bump_dd(VERTEX,NORMAL,relief,.77);
	ROUGHNESS=filtered_roughness(rough,NORMAL);
}
