shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/task_lighting.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "street_weather.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/rain_shelter.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/vessel_surface.gdshaderinc"
#include "workshop_sheet.gdshaderinc"
uniform sampler2D freestone : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D coach_paint : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D saddle : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec2 origin;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D shop_floor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_r : repeat_enable, filter_linear_mipmap_anisotropic;
varying flat vec2 cut;

uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rust : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stone_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leather_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D linen_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D linen_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D linen_r : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 world;
varying vec3 model;
varying vec3 edges;
varying vec3 local_normal;
varying vec3 axis_x;
varying vec3 axis_y;
varying vec3 axis_z;
varying vec3 normal;
varying flat float finish;
varying flat float squared;

float hash(vec2 q) {
	vec3 p = fract(q.xyx * vec3(.1031,.103,.0973));
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}

#include "wear.gdshaderinc"
#include "lamp_optics.gdshaderinc"

#include "res://shaders/horizon_surface.gdshaderinc"
void vertex() {
	vec3 size = max(vec3(.00001),vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz)));
	finish = INSTANCE_CUSTOM.x;
	squared = INSTANCE_CUSTOM.y;
	service = INSTANCE_CUSTOM.w;
	cut = fract(INSTANCE_CUSTOM.zz * vec2(17.849,73.461)+size.xy*.231);
	if (squared>=2.) {
		form_part(VERTEX,NORMAL,size,int(squared),int(finish),cut,int(service));
		// These normals were evaluated on the metric profile. Remove the
		// instance scale from the basis before rotating them.
		normal = mat3(MODEL_MATRIX)*(NORMAL/size);
	} else {
		normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
	}
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	model = VERTEX*size;
	edges = size*.5;
	local_normal = NORMAL;
	axis_x = normalize(MODELVIEW_MATRIX[0].xyz);
	axis_y = normalize(MODELVIEW_MATRIX[1].xyz);
	axis_z = normalize(MODELVIEW_MATRIX[2].xyz);
}

void fragment() {
	int id = int(finish+.5);
	bool painted_sash = id==17;
	if(painted_sash) id=5;
	if (squared>=2.) NORMAL = normalize(mat3(VIEW_MATRIX)*normal);
	vec3 n = abs(normal);
	vec3 survey = world + vec3(origin.x,0.,origin.y);
	vec2 p = n.y > max(n.x,n.z) ? survey.xz : vec2(n.x > n.z ? survey.z : survey.x,survey.y);
	float dist = -VERTEX.z;
	float detail = 1.-smoothstep(24.,90.,dist);
	vec3 c = COLOR.rgb;
	float rough = .74;
	float metal = 0.;
	vec3 light = vec3(0.);
	vec3 face = abs(local_normal);
	bool end = face.y>max(face.x,face.z);
	bool side = face.x>face.z;
	vec2 uv = end ? model.xz : (side ? model.zy : model.xy);
	vec3 u = end || !side ? axis_x : axis_z;
	vec3 v = end ? axis_z : axis_y;
	float close = 1.-smoothstep(4.,19.,dist);
	float edge_glint = 0.;
	// Keep the cheap normal roll on distant or very thin stock.
	if (squared==1. && close>0. && id!=8 && id!=10) {
		vec3 recess = max(edges-abs(model),vec3(0.));
		float width = min(.009,.29*min(edges.x,min(edges.y,edges.z)));
		vec3 bevel = sign(model)*(1.-face)*(1.-smoothstep(vec3(0.),vec3(max(.00001,width)),recess));
		vec3 rolled = axis_x*bevel.x+axis_y*bevel.y+axis_z*bevel.z;
		NORMAL = normalize(NORMAL + rolled*.83*close);
		edge_glint = length(bevel)*close;
	}
	if (id == 20) {
		vessel_surface(model.xz,UV,cut.x,VERTEX,VIEW,NORMAL,c,rough);
		SPECULAR=.36;
	} else if (id >= 9) {
		vec2 tex = uv*2.2 + edges.xy*.37+cut;
		if (id==9) tex = uv*1.54 + vec2(.667,cut.y);
		vec2 fibre = vec2(0.);
		float tooth = texture(grit,tex*1.41).g;
		float view_edge = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		if (id==18) {
			// Gilt or ivory faces with darker brass returns. Model-space
			// streaks stick to the casting when a locomotive moves.
			float plane = smoothstep(.66,.97,face.z);
			vec2 cast_uv = uv*1.61+cut;
			float scour = texture(scratches,cast_uv*.89).r;
			float stain = texture(deposits,cast_uv*vec2(.8,.31)).r;
			float oxidised = smoothstep(.19,.63,stain+.28*scour+.25*(1.-plane));
			float buffed = smoothstep(.13,.39,scour)*detail;
			vec3 alloy = vec3(.335,.161,.052)*clamp(.52+tooth*3.1,.56,1.43);
			c = mix(alloy,c,plane*(1.-.58*buffed));
			c *= clamp(.91+.95*tooth-.37*oxidised-.18*stain,.57,1.22);
			c = mix(c,vec3(.063,.099,.068),.36*oxidised);
			metal = mix(.72,.167,plane)+.16*buffed-.123*oxidised;
			rough = .304+.23*oxidised+.126*tooth-.073*buffed;
			fibre = (texture(oxide_n,cast_uv).rg-.5)*(.24+.29*oxidised);
		} else if (id==19) {
			// Thin ink shares the card stock response. A little pale fibre
			// shows through where pigment failed to enter the paper tooth.
			vec2 nap = texture(linen_n,tex*1.6).rg-.5;
			float miss = smoothstep(.097,.24,length(nap))*.14;
			c = mix(c*clamp(.75+1.65*tooth,.66,1.12),vec3(.28,.19,.105),miss);
			rough = .694+.12*tooth+miss;
			fibre = nap*.19;
		} else if (id==9) {
			// Tanned hides on cases, seats and straps.
			float hide = texture(leather_d,tex).r;
			float worn = smoothstep(.14,.28,tooth)*smoothstep(.17,.29,hide);
			c *= 1.+clamp((hide-.205)*6.4,-.57,.65)*close;
			c += vec3(.081,.037,.017)*worn*close;
			rough = .445+.74*(texture(leather_r,tex).r-.64)-.105*edge_glint;
			fibre = (texture(leather_n,tex).rg-.5)*1.63;
			fibre += (texture(linen_n,tex*2.8).rg-.5)*.135;
			// Large folds in the hide and the darker oil in them are
			// independent of the fine pore normal already on each seat.
			if(close>.001){
				vec3 hide_cut=workshop_sheet(saddle,uv*vec2(.91,-.91),cut*68.);
				float crease=clamp(1.-hide_cut.r,-.62,.84);
				c*=mix(vec3(1.),hide_cut,.78*close);
				rough+=.127*close*crease;
				NORMAL=bump_dd(VERTEX,NORMAL,-crease,.00082*close);
			}
			rough += clamp((tooth-.15)*.56,-.1,.13);
			c += vec3(.068,.043,.024)*edge_glint;
		} else if (id==12 && UV2.x>2.9) {
			// Damp translucent edges and branching veins on the raised
			// blades. UVs follow the centre rib through the bend.
			vec2 leaf_uv=UV*vec2(.25,1.)+cut;
			float freckle=texture(grit,leaf_uv*2.4).r;
			float margin=abs(UV.x);
			float vein=abs(fract((UV.y-margin*.113)*7.+.5)-.5);
			float ribs=1.-smoothstep(.021,.053+fwidth(vein),vein);
			float midrib=1.-smoothstep(.013,.051+fwidth(UV.x),margin);
			float resolved=1.-smoothstep(.05,.19,fwidth(UV.y));
			float veins=(midrib+.47*ribs)*resolved;
			float edge=smoothstep(.68,1.,margin);
			float wet=1.-smoothstep(.001,.016,model.y);
			c*=clamp(.67+1.67*freckle+.42*veins-.27*edge,.44,1.53);
			c*=1.-.26*wet;
			rough=.55+.19*freckle-.289*wet;
			NORMAL=bump_dd(VERTEX,NORMAL,veins+.61*freckle,.00039*close);
		} else if (id==12 || id==16) {
			vec2 weave = tex*(id==16 ? vec2(2.7,1.7) : vec2(.89));
			float thread = texture(linen_d,weave).g;
			c *= 1.+clamp((thread-.413)*2.74,-.5,.55)*close;
			rough = .77+.69*(texture(linen_r,weave).r-.72);
			fibre = (texture(linen_n,weave).rg-.5)*1.35;
			if (id==16) {
				float lay = sin(uv.y*807.+atan(local_normal.z,local_normal.x+.00001)*3.);
				if (UV2.x>1.9) {
					// A three-strand lay follows arc length around the coil.
					float angle = 3.*UV.y+77.*UV.x;
					float visible = 1.-smoothstep(.72,3.1,fwidth(angle));
					lay = sin(angle)*visible;
					float damp = 1.-smoothstep(.015,.093,model.y);
					float twist = lay+.21*sin(angle*4.)*visible;
					c *= (.76+.28*max(local_normal.y,0.))*(1.-.24*damp);
					rough = .69-.16*damp+.09*thread;
					NORMAL = bump_dd(VERTEX,NORMAL,twist,.0013*close);
				}
				c *= 1.+.205*lay*close;
				fibre.y += .29*lay;
			}
			light += c*.065*view_edge;
		} else if (id==10) {
			c *= clamp(.79+.99*tooth,.68,1.11);
			fibre = (texture(linen_n,tex*1.6).rg-.5)*.19;
			rough = .87-.22*tooth;
		} else if (id==13) {
			// Dense coloured bottle glass. Use a shallow reflective coat,
			// keeping crowded rows in the opaque pass.
			c *= .74+tooth*.36;
			metal = .18;
			rough = .105+.17*tooth;
			light += c*(.092+.22*view_edge);
			fibre = (texture(bump,tex*.45).rg-.5)*.047;
		} else if (id==15) {
			rough = .36+tooth*.32;
			c *= .78+.76*tooth;
			light = c*.14*view_edge;
			fibre = (texture(bump,tex).rg-.5)*.42;
		} else {
			float firing = texture(grit,tex*3.).g;
			float pits = 1.-smoothstep(.012,.062,firing);
			rough = .151+.17*tooth+.19*pits;
			c *= .92+.32*tooth-.29*pits;
			if (id==14) {
				float chip = edge_glint*smoothstep(.095,.31,firing);
				c = mix(c,vec3(.22,.15,.086),chip*.75);
				metal = .12+.55*chip;
			}
			fibre = (texture(bump,tex).rg-.5)*.069;
		}
		NORMAL = normalize(NORMAL+(u*fibre.x+v*fibre.y)*close);
	} else if (id == 8) {
		vec3 eye = vec3(dot(VIEW,axis_x),dot(VIEW,axis_y),dot(VIEW,axis_z));
		float facing = clamp(dot(NORMAL,VIEW),0.,1.);
		float opacity;
		light = lamp_glass(model,edges,local_normal,eye,facing,squared,cut,c,rough,opacity,1.);
		// Direct and reflected light sees the glass, not a second painted
		// source on top of its own flame.
		// The shared light between three chimneys would otherwise show up
		// as a second white flame on the inner side of both glass sleeves.
		bool chimney = squared<0. && edges.y>1.16*edges.x && edges.x>.61*edges.z;
		c = (vec3(.009)+c*.046)*(chimney ? .11 : .53);
		SPECULAR = chimney ? .0 : .104;
	} else if (id == 7) {
		rough = .18;
		metal = .26;
		light = c*.19;
	} else if (id == 1 || id == 2) {
		float copper = float(id == 2);
		// Keep the oxide field in part space so it also sticks to moving rods.
		vec2 rim = (end ? edges.xz : (side ? edges.zy : edges.xy))-abs(uv);
		float lip = 1.-smoothstep(.001,.024,min(rim.x,rim.y));
		vec2 q = uv*.82 + cut;
		vec3 oxide = texture(rust,q).rgb;
		float rustiness = texture(oxide_r,q).r;
		float scuff = texture(grit,uv*vec2(1.68,7.13)+cut).r;
		float etched = texture(scraped,uv*.31+cut).r;
		// The warm/cool difference of the scan separates rust from bare metal.
		float stain = smoothstep(.085,.29,oxide.r-oxide.b+.22*etched);
		float tarnish = stain*(1.-lip*.66);
		float polish = min(1.,(lip*.55+edge_glint)*smoothstep(.04,.24,scuff))*detail;
		vec3 verdigris = mix(vec3(.151,.052,.016),vec3(.029,.086,.07),copper);
		c *= clamp(.73+oxide.r*.41+scuff*.74+etched*.81,.65,1.46);
		c = mix(c,verdigris,tarnish*mix(.33,.39,copper));
		c += vec3(.058,.046,.032)*polish;
		// Lacquer on painted engines is dielectric. Exposed rubbed brass
		// takes the shape of the reflected skyline and lamps.
		float paint = (1.-copper)*smoothstep(.016,.066,max(c.r,max(c.g,c.b))-min(c.r,min(c.g,c.b)));
		metal = clamp(mix(.46,.74,copper)-.24*tarnish-.31*paint+.18*polish,.07,.94);
		rough = clamp(.155-.048*copper+rustiness*.315+.31*tarnish+etched*.39-polish*.16,.132,.82);
		light = c * (.009+copper*.024);
		NORMAL = relief_normal(VERTEX,NORMAL,q,texture(oxide_n,q).rg,detail*(.58+.69*tarnish));
	} else {
		vec2 tex = p*.25;
		if (id == 5) {
			vec2 span = end ? edges.xz : (side ? edges.zy : edges.xy);
			tex = (span.x>span.y ? uv.yx : uv)*vec2(.83,.485)+cut;
			vec3 fibre = texture(wood,tex).rgb;
			float scuffed = texture(shop_floor,uv*.59+cut).r*.58;
			c *= clamp(.41+fibre.r*5.95+scuffed*1.17,.47,1.69);
			c += vec3(.184,.111,.054)*edge_glint*clamp(scuffed*7.,.18,1.);
			rough = .196+texture(wood_r,tex).r*.43+scuffed*.39-.13*edge_glint;
			NORMAL = relief_normal(VERTEX,NORMAL,tex,texture(wood_n,tex).rg,detail*1.12);
			if(painted_sash && detail>.001){
				// Brush marks run the length of the rail. At the exposed
				// stop the coloured oil paint breaks through to raw oak.
				vec2 board=(span.x>span.y ? uv.yx : uv)*vec2(.73,-.61);
				vec3 coat=workshop_sheet(coach_paint,board,cut*79.);
				// The outer few millimetres weather along the grain. A closed
				// paint film and an exposed fibre have different roughness.
				float lip=exposed_edge(model,edges,squared)*close;
				vec2 strip=(span.x>span.y ? uv : uv.yx)*vec2(.41,.64)+cut;
				float split=texture(sawn,strip).r;
				float fibre_loss=lip*smoothstep(.074,.235,split+.46*scuffed);
				float thinning=smoothstep(.95,2.33,coat.r+.38*edge_glint);
				vec3 enamel=COLOR.rgb*(.2+.89*coat)*(.88+.94*scuffed);
				vec3 bare=vec3(.132,.067,.027)*(.61+3.2*fibre.r+split*.78);
				c=mix(c,mix(enamel,bare,max(.61*thinning,.78*fibre_loss)),detail);
				rough=mix(rough,.26+.19*coat.g+.14*thinning+.23*fibre_loss,detail);
				NORMAL=bump_dd(VERTEX,NORMAL,coat.g-1.85*fibre_loss,.00074*detail);
			}
		}
		float speck = texture(grit,tex).r;
		c *= .81 + speck*1.15;
		if (id == 3 || id == 4 || id == 6) {
			float wash = rain_on_wall(normal);
			vec2 tile = p * (id==3 ? vec2(3.4,9.5) : (id==4 ? vec2(1.1,2.4) : vec2(2.9,4.2)));
			float streak = texture(grit,p*vec2(.82,.039)).r;
			c *= (.56+streak*.91+speck*.46)*(1.-.16*wash);
			rough = .54+.39*streak-.14*wash;
			if (n.y>.69) {
				if(id==4 && edges.x>9. && edges.z>9.) {
					vec2 kerb = abs(mod(p,80.)-40.);
					float from_kerb = min(kerb.x,kerb.y);
					float wall = smoothstep(7.1,11.,from_kerb+.71*speck);
					float soot = texture(shop_floor,p*.22).g;
					float spots = texture(scraped,p*.73).r;
					c *= mix(.82,.38,wall)*clamp(.32+2.41*soot+.58*spots,.38,1.21);
					tile.x += .27*hash(vec2(floor(tile.y),8.91));
					tile += (.068*spots+.031*speck);
				}
				float pool = smoothstep(.18,.4,speck+.6*streak)*wash;
				rough = mix(rough,.23,pool);
				c *= 1.-.39*pool;
			}
			tile.x += floor(tile.y)*.5;
			vec2 f = min(fract(tile),1.-fract(tile));
			float joint = 1.-smoothstep(.009,.046,min(f.x,f.y*.55));
			c *= 1.+detail*(hash(floor(tile))-.5)*.39;
			c = mix(c, id==3 ? vec3(.23,.184,.15) : c*.44, detail*joint*.72);
			if(id==4 && detail>.001 && (n.y<.69 || min(edges.x,edges.z)<2.)){
				// Cut the cornice, jamb or voussoir in its own coordinates.
				// A moulded stone of less than one course has no mortar.
				vec2 dress=uv*vec2(.51,-.61);
				vec3 cut_stone=workshop_sheet(freestone,dress,cut*47.);
				float mass=step(.38,min(edges.y,max(edges.x,edges.z)));
				vec3 colour=COLOR.rgb*cut_stone*(.56+.92*streak+.83*speck);
				c=mix(c,colour,detail*(.93-.39*mass));
				rough+=.118*(cut_stone.g-1.)*detail;
				NORMAL=bump_dd(VERTEX,NORMAL,cut_stone.g,.0016*detail);
			}
		}
	}
	if (detail > 0. && id < 7 && id!=1 && id!=2 && id!=5) {
		vec2 grain = texture(bump,p*.5).rg*2.-1.;
		if(id==4) grain += (texture(stone_n,p*.28).rg*2.-1.)*.46;
		vec3 perturb = n.y>max(n.x,n.z) ? vec3(grain.x,0.,grain.y) : (n.x>n.z ? vec3(0.,grain.y,grain.x) : vec3(grain,0.));
		NORMAL = normalize(NORMAL+(VIEW_MATRIX*vec4(perturb,0.)).xyz*detail*.36);
	}
	if (close>0. && (id==1 || id==2 || id==5 || id==9 || id==14)) {
		float lip = exposed_edge(model,edges,squared);
		float scar = squared==3. ? UV2.x : 0.;
		contact_wear(id,int(service),model,edges,local_normal,uv,cut,lip,scar,close,VERTEX,NORMAL,c,rough,metal);
	}
	if (finish_detail && detail>0. && (id==1 || id==2 || id==3 || id==4 || id==5 || id==6 || id==14 || id==18)) {
		bool casting=id==1 || id==2 || id==14 || id==18;
		float layer=casting ? 3. : (id==5 ? 2. : (id==6 ? 4. : 1.));
		vec2 span_m=end ? edges.xz : (side ? edges.zy : edges.xy);
		vec2 stock=(span_m.x>span_m.y ? uv : uv.yx);
		vec2 detail_uv=casting ? stock*vec2(2.13,4.67) : (id==5 ? stock*vec2(1.09,3.08) : p*1.36);
		// Frequent touch is localised on the crown of a rail and the
		// accessible face of a handle. Oxides remain dull underneath.
		float grip=service==7. ? smoothstep(-.18,.86,normal.y) : (service==1. ? .71 : .0);
		float rubbed=casting ? (.17+.69*grip)*metal : (id==5 ? .49*grip : .0);
		float wet=1.-smoothstep(.19,.43,rough);
		float amount=detail*(1.-smoothstep(12.,33.,dist));
		tooling(VERTEX,detail_uv+cut,layer,amount,rubbed,wet,NORMAL,rough);
	}
	// On exposed seats and rails the darkened fibres remain readable
	// through the film. Gloss follows the grain and breaks at each hit.
	if(dist<11. && id==5 && (service==2. || service==7. || service==8.) && normal.y>-.12){
		float uncovered=rain_exposure(survey,length(VERTEX));
		float face_wet=uncovered*rain_on_wall(normal)*(1.-smoothstep(8.,11.,length(VERTEX)));
		float upturn=smoothstep(.0,.91,normal.y);
		float fibres=texture(grit,uv*vec2(.84,5.31)+cut).r;
		float film=face_wet*(.63+.37*upturn);
		float varnish=film*smoothstep(.08,.59,planet_weather.x+.34*planet_runoff.x)*upturn;
		c*=1.-.41*film-.17*varnish;
		rough=mix(rough,.172+.19*rough,film);
		rough=mix(rough,.083+.15*fibres,varnish);
		float sheen=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
		light+=varnish*(.13+.19*fibres)*sheen*vec3(.48,.59,.72);
		if(planet_weather.x>.001 && normal.y>.54 && film>.02){
			vec2 sight=CAMERA_POSITION_WORLD.xz-world.xz;
			float px=length(fwidth(survey.xz))*.55;
			vec4 impact=rain_pressure(survey.xz,TIME,px,film*.47,vec2(.0),sight);
			NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(impact.x,.0,impact.y)*(.35*film));
			c*=1.-.49*impact.z*film;
			light+=film*(.043*sheen+impact.w*.49)*vec3(.73,.83,.92);
		}
	}
	if (beam_count>0 && id!=8 && dist<13.) {
		vec3 wn = mat3(INV_VIEW_MATRIX)*NORMAL;
		vec3 wv = mat3(INV_VIEW_MATRIX)*VIEW;
		light += local_return(world,wn,wv,c,metal,rough,1.).rgb;
	}
	ALBEDO = c;
	EMISSION = light;
	METALLIC = metal;
	horizon_surface(VERTEX,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,metal>.3?3.:(id==5?2.:1.),NORMAL,rough);
	ROUGHNESS = filtered_roughness(clamp(rough,.08,1.),NORMAL);
}
