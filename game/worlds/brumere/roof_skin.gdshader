// Local metre charts. The flue never changes its brick bond on an origin shift.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "skyline_filter.gdshaderinc"

uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec2 metres;
varying float to_cap;
varying flat float lot;
varying flat float sheet;
varying flat float tank;
varying flat float lantern;
varying vec3 local_roof;
varying vec3 through;

void vertex(){
	vec3 span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	lot=INSTANCE_CUSTOM.z;
	lantern=UV2.x>=81. && UV2.x<=83. ? UV2.x-80. : 0.;
	local_roof=VERTEX;
	if(lantern==2.){
		vec3 eye=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		through=eye*mat3(MODELVIEW_MATRIX);
	}
	// Rolled sheet and rectangular hearth stacks share one box stream.
	sheet=float(INSTANCE_CUSTOM.y>.5 && span.z<.1);
	tank=float(INSTANCE_CUSTOM.y<.5 && span.x>9.);
	// The instance bounds enclose the eave. Set back just the ridge end
	// to meet the folded hips, preserving full-size sheets at the bottom.
	if(sheet>.5 && VERTEX.y>0.) VERTEX.x*=COLOR.a;
	vec3 p=VERTEX*span;
	metres=local_chart(p,NORMAL);
	to_cap=.5*span.y-p.y;
	if(lantern>2.5){
		metres=vec2(UV.x,UV.y*span.y);
	}else if(lantern>.5){
		metres=local_chart(p,NORMAL);
	}else if(tank>.5){
		metres=vec2(UV.x*43.9823,p.y+5.75);
	}else if(INSTANCE_CUSTOM.y<.5){
		// Seven full repeats around the circumference, including the return
		// inside the mouth. UVs never wrap within a polygon.
		metres=vec2(UV.x*8.75,p.y);
		to_cap=28.*span.y-p.y;
	}
}

void fragment(){
	vec2 q=metres+lot*4.61;
	vec2 px=max(fwidth(metres),vec2(.0001));
	float visible=1.-smoothstep(.035,.183,max(px.x,px.y));
	float dust=texture(grime,q*.48).r;
	float runoff=texture(deposits,q*vec2(.54,.054)).r;
	float stain=smoothstep(.09,.56,runoff+dust*.64);
	float rough;
	if(lantern>2.5){
		// Carbon builds on the leeward lip. Rain carries the firing
		// oxides down the tube and leaves a wet ring over the flashing.
		float height=local_roof.y;
		float bore=1.-smoothstep(.111,.131,length(local_roof.xz));
		float soot=smoothstep(.654,.956,height+.116*runoff+.071*dust);
		float root=1.-smoothstep(.024,.162,height);
		float salts=texture(grime,q*vec2(3.2,1.99)).r;
		float fire=texture(deposits,q*vec2(1.573,.671)).g;
		float crust=smoothstep(.27,.71,salts+fire*.422);
		vec3 body=COLOR.rgb*(.718+.748*fire+.973*dust+.618*salts);
		body=mix(body,vec3(.266,.195,.137),.456*crust);
		body=mix(body,vec3(.023,.014,.011),soot*(.42+.39*stain));
		ALBEDO=body*(1.-.903*bore)*(1.-.346*root);
		rough=.671+.147*salts-.167*stain;
		NORMAL=relief_normal(VERTEX,NORMAL,q,texture(oxide_n,q*2.14).rg,.274*visible);
	}else if(lantern>1.5){
		// Warm spill through the side panes and a cooler, dirty dome.
		float incidence=clamp(dot(NORMAL,VIEW),0.,1.);
		float sky=smoothstep(3.17,5.17,local_roof.y);
		float angle=atan(local_roof.z,local_roof.x);
		float lamp=pow(max(0.,cos(angle*3.+lot*6.)),4.);
		float bulb=exp(-2.41*pow(abs(local_roof.y-1.95),2.));
		vec3 light=vec3(.447,.27,.113)*(.268+.372*lamp+.638*bulb*lamp);
		// The gas mantles are set back from the glazing. Their spread
		// follows the sight line rather than sticking to the window.
		vec3 ray=normalize(through);
		for(int i=0;i<3;i++){
			float a=float(i)*2.094395+lot;
			vec3 to_lamp=vec3(cos(a)*1.537,1.876,sin(a)*1.537)-local_roof;
			float radius=length(to_lamp-ray*max(.0,dot(ray,to_lamp)));
			light+=vec3(.946,.514,.193)*(.727*exp(-radius*radius*34.)+.142*exp(-radius*radius*4.));
		}
		ALBEDO=vec3(.041,.052,.062)*(.76+stain+dust);
		EMISSION=mix(light,vec3(.149,.166,.184),sky)*(.41+.59*incidence)*(.74+.89*dust-.126*stain);
		rough=.213+.208*stain;
		METALLIC=.122;
	}else if(lantern>.5){
		vec3 wear=texture(plate,q*.611).rgb;
		ALBEDO=mix(vec3(.042,.034,.026),vec3(.073,.118,.112),stain)*(.72+wear+dust);
		rough=.386+.22*stain;
		METALLIC=.534;
		NORMAL=relief_normal(VERTEX,NORMAL,q,texture(oxide_n,q*.81).rg,.511*visible);
	}else if(tank>.5){
		// Riveted boiler plates. The lap joint changes side on every
		// course. Iron oxide washes down from the hoops and the rivet rows.
		float course=metres.y<2.4 ? 0. : (metres.y<5.75 ? 1. : (metres.y<9.1 ? 2. : 3.));
		float bay=metres.x*(24./43.9823)+course*.5;
		float edge=abs(fract(bay+.5)-.5)*1.8326;
		float seam=(1.-smoothstep(.004,.031+px.x,edge))*visible;
		vec2 to_rivet=vec2(edge-.103,fract(metres.y/.246+.5)*.246-.123);
		float rivet=(1.-smoothstep(.026,.049+px.y,length(to_rivet)))*visible;
		float top=course==0. ? 2.4 : (course==1. ? 5.75 : (course==2. ? 9.1 : 11.5));
		float wet=1.-smoothstep(.23,.5+1.23*stain,top-metres.y);
		float patch=hash12(vec2(mod(floor(bay),24.),course+lot));
		vec2 uv=q*vec2(.32,.26);
		vec3 plate_tint=texture(plate,uv).rgb;
		vec3 coat=COLOR.rgb*(.65+patch*.4+dust+plate_tint*.83);
		coat=mix(coat,vec3(.038,.071,.063),(.4*stain+.42*wet));
		ALBEDO=coat*(1.-.48*seam-.17*wet)+rivet*vec3(.051,.031,.009);
		METALLIC=.54-.27*stain;
		rough=.447-.12*wet+.18*runoff;
		NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(oxide_n,uv).rg,.42*visible);
		NORMAL=bump_dd(VERTEX,NORMAL,.018*rivet-.009*seam,visible);
	}else if(sheet>.5){
		// Cross-welts fall across the pitch. Rain collects above the fold
		// and scours a darker channel immediately below it.
		vec2 pitch=vec2(.791,2.14);
		vec2 bay=metres/pitch;
		float band=floor(bay.x+.5);
		// Match the raised iron rolls at (k + 1/2) pitches from centre.
		bay.x+=.5;
		bay.y+=.5*mod(band,2.);
		vec2 width=vec2(.044,.021);
		vec2 fold=bay_coverage(bay+width*.5/pitch,width/pitch,px/pitch);
		float lap=max(fold.x,fold.y);
		vec2 uv=q*vec2(.39,.27);
		vec3 bloom=texture(plate,uv).rgb;
		float dent=texture(grime,q*vec2(.87,.27)).g;
		float patch=hash12(vec2(band,floor(bay.y))+lot);
		float sheen=smoothstep(.13,.44,dust+.19*stain+.28*dent);
		float oxides=texture(deposits,q*vec2(.42,.29)+.73).r;
		float scale=texture(grime,q*vec2(2.14,1.17)).g;
		// Broad folded pans have a soft sky response. Keep patina on
		// the standing seams, with a bright line on the upturned lip.
		float root=brume_strip(abs(fract(bay.x+.5)-.5)*pitch.x,.071,px.x);
		float rim=brume_strip((fract(bay.x+.5)-.5)*pitch.x-.019,.007,px.x);
		vec3 lead=mix(vec3(.095,.110,.116),COLOR.rgb,.24);
		lead*=.74+dust+.15*stain+.38*(patch-.5)*visible;
		lead*=.81+bloom*.83+scale*.72;
		lead=mix(lead,vec3(.056,.078,.072),stain*(.28+.34*root));
		lead=mix(lead,vec3(.118,.103,.071),.47*smoothstep(.37,.91,oxides+scale));
		ALBEDO=lead*(1.-.34*lap-.13*root+.67*rim);
		METALLIC=.34-.16*stain;
		rough=.564-sheen*.146+.058*lap+.097*oxides-.079*rim;
		NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(oxide_n,uv).rg,.47*visible);
		NORMAL=bump_dd(VERTEX,NORMAL,.012*fold.x+.005*fold.y+.005*dent+.0023*scale,visible);
		// A broken, grazing reflection of the cloud ceiling on wet metal.
		vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float sky=smoothstep(-.27,.74,reflected.y);
		float glint=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		EMISSION=vec3(.045,.055,.061)*sky*(.13+.46*glint)*sheen*(1.-.78*oxides);
	}else{
		vec2 uv=metres*vec2(.8,-.8)+lot;
		vec3 course=texture(brick,uv).rgb;
		float fired=texture(brick_r,uv).r;
		float soot=1.-smoothstep(.16,.81+2.36*stain,to_cap);
		float drips=(1.-smoothstep(.14,5.1,to_cap))*stain;
		vec3 wall=mix(COLOR.rgb*(.64+1.22*dust),course*(.6+1.17*COLOR.rgb),.63);
		wall*=.89+.34*runoff-.22*drips;
		ALBEDO=mix(wall,wall*.29+vec3(.006,.007,.008),soot)*COLOR.a;
		rough=.52+.33*fired-.17*drips;
		NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(brick_n,uv).rg,1.31*visible);
	}
	ROUGHNESS=filtered_roughness(rough,NORMAL);
}
