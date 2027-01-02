shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
#include "wall_bond.gdshaderinc"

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
varying float pavement_height;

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
	vec3 dim=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	metre=local_chart(VERTEX*dim,NORMAL);
	pavement_height=VERTEX.y-.12;
	// Turned stone uses the continuous chart around each shaft. Give
	// the separate pieces of a clustered pier distinct quarry offsets.
	if(kind==2 && UV2.y>1.5){
		metre=UV*vec2(UV2.y>2.5 ? .36 : 1.,1.)+UV2.y*vec2(.193,.287);
	}
	if((kind==7 || kind==10 || kind==11) && abs(NORMAL.y)<.94){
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
	float incision=0.;
	float cavity=0.;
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
		// The upright backing stones of the free corner buttresses share
		// the weathering of the nave. Leave bright coping and trim intact.
		if(kind==1){
			float upright=1.-smoothstep(.39,.81,abs((mat3(INV_VIEW_MATRIX)*NORMAL).y));
			vec2 pixel=fwidth(metre);
			float resolved=upright*(1.-smoothstep(.014,.075,max(pixel.x,pixel.y)));
			float joint=brume_recess(blocks,true);
			float streaks=texture(deposits,q*vec2(1.78,.115)+.37).r;
			float wash=smoothstep(.14,.74,.59*streaks+.33*streak+.76*dust);
			float oxide=smoothstep(.13,.52,.84*dust+.49*streaks+.08*joint);
			float flow=wash*pore_wetness(oxide)*resolved;
			cavity=joint*resolved;
			col*=mix(vec3(1.),vec3(.85,.862,.899)*(.91+.57*dust-.49*wash),upright);
			col*=1.-.57*cavity;
			col+=vec3(.053,.051,.042)*smoothstep(.48,.87,oxide)*dust*resolved;
			incision=.006*dust*resolved-.005*cavity;
			rough=mix(rough,.339+.29*joint,flow);
		}else if(UV2.y>.5){
			// Only the tagged shop stones sit on the .12 m pavement.
			// Water and soot settle into pores below the splash line.
			// Worn horizontal edges catch a broken reflection above it.
			vec2 px=fwidth(metre);
			float near_work=1.-smoothstep(.009,.036,max(px.x,px.y));
			float up=(mat3(INV_VIEW_MATRIX)*NORMAL).y;
			float fleck=texture(grime,q*2.86+.13).g;
			float trail=texture(deposits,q*vec2(2.71,.53)+.41).r;
			float pit=brume_recess(blocks,true);
			float splash=.023+.135*trail+.051*fleck+.037*pit;
			float soak=1.-smoothstep(splash-.039,splash+.073,pavement_height);
			float soil=smoothstep(.17,.72,.67*trail+.73*fleck+.38*pit);
			float run=near_work*(.41+.59*soil);
			float wear=smoothstep(.37,.86,up);
			float water=pore_wetness(soil)*run;
			float salt=smoothstep(.37,.73,.67*fleck+.61*dust+.46*pit);
			cavity=near_work*(.47*pit+.38*soak);
			col*=1.-.24*run-.27*cavity;
			col*=mix(vec3(1.),vec3(.58,.65,.48),soak*(.56+.44*soil));
			col+=vec3(.113,.105,.083)*salt*near_work*(1.-.77*soak);
			rough=mix(.781,.29+.19*pit,clamp(.77*water+.58*wear+.27*soak,0.,1.));
			incision=near_work*(.0019*fleck-.00147*pit+.00088*trail)*(1.-.67*wear);
		}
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
		if(kind==10){
			// Thin irregular slate courses, with a chipped lower corner
			// and a bright wet arris. Fade the joint before the tile.
			vec2 px=max(fwidth(metre),vec2(.0001));
			float resolve=1.-smoothstep(.023,.133,max(px.x,px.y));
			float course=(metre.y+.024*(dust-.18)*resolve)/.231;
			float along=metre.x/.348+.5*floor(course)+.048*streak;
			vec2 grade=hash22(floor(vec2(along,course))+lot);
			float butt=.348*(.5-abs(fract(along)-.5));
			float chip=.061*smoothstep(.72,.99,grade.x)*(1.-smoothstep(.0,.113,butt));
			float lap=.231*fract(course)-chip-.009*grade.y;
			float joint=1.-smoothstep(.002,.012+px.x*.61,butt);
			float shade=1.-smoothstep(.003,.019+px.y*.67,lap);
			float edge=1.-smoothstep(.0,.01+px.y*.51,abs(lap-.023));
			col=mix(vec3(.049,.059,.071),vec3(.107,.119,.128),.5+(grade.y-.5)*resolve);
			col*=.673+wear*1.36+dust*.92;
			col*=1.+resolve*(.458*edge-.59*shade-.368*joint);
			metal=.046;
			rough=.539-.136*damp+.137*grade.x*resolve;
		}else if(kind==11){
			float verdigris=smoothstep(.153,.581,dust+streak*.68+wear.g*.257);
			col=mix(vec3(.113,.092,.071),vec3(.087,.182,.158),verdigris);
			col*=.73+wear*1.094+dust;
			metal=.557-.243*verdigris;
			rough=.484+.139*verdigris;
		}else if(kind==7){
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
		}else if(kind==12){
			// Amber panes at the top of the harbour lantern.
			vec2 bay=fract(metre*vec2(1.24,.917));
			float lit_area=smoothstep(.0,.1,min(bay.x,1.-bay.x))*smoothstep(.0,.083,min(bay.y,1.-bay.y));
			EMISSION=vec3(.485,.284,.127)*lit_area*(.65+.38*streak);
			col=vec3(.039,.045,.04);
			rough=.274;
			metal=.123;
		}else if(kind==6){
			col=vec3(.016,.012,.011)*(.74+wear);
			metal=.08;
			rough=.8;
		}else if(kind==8){
			float rust=smoothstep(.16,.45,wear.r+.25*dust+.11*damp);
			col=mix(vec3(.051,.072,.076),vec3(.204,.085,.044),rust);
			col*=.81+1.45*wear;
			metal=.52-.33*rust;
			rough=.371+.26*rust;
		}else if(kind==9){
			vec2 fibre=metre*vec2(.116,2.67)+lot;
			vec3 board=texture(grime,fibre).rgb;
			col=vec3(.142,.105,.074)*(.44+2.36*board+.81*wear.rgb);
			metal=.024;
			rough=.74;
		}
	}
	ALBEDO=col*(1.-.36*damp)*(1.-.43*under);
	AO=1.-.287*under-.26*cavity;
	METALLIC=metal;
	NORMAL=relief_normal(VERTEX,NORMAL,chart,bump,kind==5 ? .045 : .533);
	if(kind==1 || (kind==2 && UV2.y>.5))NORMAL=bump_dd(VERTEX,NORMAL,incision,.77);
	ROUGHNESS=filtered_roughness(rough-.078*damp,NORMAL);
}
