shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"

uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ashlar : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ashlar_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2DArray town_rooms : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying flat int kind;
varying flat float lot;
varying vec2 metre;
varying vec2 pane;
varying vec2 slope;
varying flat float room;
varying float under;

void vertex(){
	kind=int(UV2.x+.5);
	lot=INSTANCE_CUSTOM.z;
	if(kind==5){
		// The stairwell turns by 45 degrees per flat. Project the room
		// in each casement's own frame, including both gable windows.
		vec3 tangent=vec3(NORMAL.z,0.,-NORMAL.x);
		float paired=step(.7,UV2.y);
		float side=paired*sign(VERTEX.x);
		float x=dot(VERTEX,tangent)-side*.977;
		pane=vec2(.5+x/(2.*UV2.y),1.-(VERTEX.y-.424)/(5.5*UV2.y));
		vec3 eye=normalize(-(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz);
		slope=vec2(dot(eye,normalize(mat3(MODELVIEW_MATRIX)*tangent)),
			-dot(eye,normalize(MODELVIEW_MATRIX[1].xyz)));
		room=fract(lot*17.327+dot(NORMAL.xz,vec2(.61,.47))+.36*side);
	}
	vec3 dim=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),1.);
	metre=local_chart(VERTEX*dim,NORMAL);
	if(kind==7 && abs(NORMAL.y)<.94){
		vec3 along=normalize(vec3(NORMAL.z,.0,-NORMAL.x));
		metre=vec2(dot(VERTEX*dim,along),dot(VERTEX*dim,cross(NORMAL,along)));
	}
	under=clamp(-NORMAL.y,0.,1.);
}

void fragment(){
	vec2 q=metre*vec2(1.,-1.)+lot*5.2;
	float dust=texture(grime,q*.625).g;
	float streak=texture(deposits,q*vec2(.62,.082)).r;
	float damp=smoothstep(.18,.67,dust+streak*.55);
	vec3 col;
	float rough=.735;
	float metal=0.;
	vec2 bump;
	vec2 chart=q*.62;
	if(kind==0){
		vec3 blocks=texture(brick,chart).rgb;
		col=mix(blocks*vec3(.74,.88,.91),vec3(.086,.068,.056),.33);
		bump=texture(brick_n,chart).rg;
	}else if(kind<=2){
		vec3 blocks=texture(ashlar,chart).rgb;
		vec3 stone=kind==2 ? vec3(.263,.236,.194) : vec3(.163,.151,.139);
		col=stone*(.529+blocks*1.32+.664*dust);
		bump=texture(ashlar_n,chart).rg;
	}else{
		chart=q*.8;
		vec3 wear=texture(scraped,chart).rgb;
		bump=texture(oxide_n,chart).rg;
		vec3 lead=vec3(.042,.062,.062);
		vec3 aged=vec3(.137,.088,.04);
		col=mix(kind==4 ? aged : lead,vec3(.067,.113,.098),damp*.66);
		col*=.756+wear*1.28;
		rough=.484;
		metal=.67-damp*.32;
		if(kind==7){
			// Short staggered pans wrap each rake. Filter the standing
			// seams before they turn into bright subpixel stripes.
			vec2 span=vec2(.563,1.613);
			vec2 sheet=metre/span;
			sheet.y+=mod(floor(sheet.x),2.)*.5;
			vec2 sep=abs(fract(sheet+.5)-.5)*span;
			vec2 px=fwidth(metre);
			float crisp=1.-smoothstep(.039,.159,max(px.x,px.y));
			vec2 ribs=1.-smoothstep(vec2(.004),vec2(.033,.022)+px*.47,sep);
			float lip=crisp*max(ribs.x,ribs.y);
			float patina=texture(deposits,q*vec2(.53,.243)).g;
			float age=texture(grime,(floor(sheet)+lot)*.174).r;
			col=mix(vec3(.054,.067,.07),vec3(.113,.154,.136),patina*.84);
			col*=.783+1.68*wear+1.13*age+.67*dust;
			col+=lip*vec3(.082,.085,.073);
			metal=.422-.147*patina+.15*lip;
			rough=.528+.112*patina-.213*lip;
		}else if(kind==4){
			col+=vec3(.042,.031,.017)*(.62+wear);
			rough=.415+.167*damp;
		}else if(kind==5){
			float lit=step(.73,room);
			vec2 interior=.5+(pane-.5)*vec2(.57,.81)-slope*vec2(.16,.08);
			vec3 walls=texture(town_rooms,vec3(interior,floor(fract(room*4.41)*4.))).rgb;
			float edge=smoothstep(.0,.19,min(pane.x,1.-pane.x));
			float glint=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
			col=vec3(.019,.024,.027)+wear*.054+walls*.066;
			rough=.236;
			metal=.17;
			vec3 room_light=mix(vec3(.051,.064,.076),vec3(.93,.623,.351),lit);
			EMISSION=walls*room_light*(.45+.55*edge)*(1.-.5*glint-.22*damp)+vec3(.04,.062,.071)*glint;
		}else if(kind==6){
			col=vec3(.016,.012,.011)*(.74+wear);
			metal=.08;
			rough=.8;
		}
	}
	ALBEDO=col*(1.-.36*damp)*(1.-.43*under);
	AO=1.-.287*under;
	METALLIC=metal;
	NORMAL=relief_normal(VERTEX,NORMAL,chart,bump,kind==5 ? .045 : .533);
	ROUGHNESS=filtered_roughness(rough-.078*damp,NORMAL);
}
