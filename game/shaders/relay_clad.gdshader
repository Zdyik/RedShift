shader_type spatial;
#include "res://shaders/emitter.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/prop_print.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_fixture_reflection.gdshaderinc"
#include "res://shaders/relay_suite_light.gdshaderinc"
#include "res://shaders/room_scatter.gdshaderinc"
#include "res://shaders/soft_contact.gdshaderinc"
#include "res://shaders/relay_wear.gdshaderinc"
#include "res://shaders/relay_kitchen.gdshaderinc"
uniform bool room_capture=false;
uniform int street_region=-1;
#include "res://shaders/relay_quartz.gdshaderinc"
#include "res://shaders/relay_masonry.gdshaderinc"
#include "res://shaders/relay_envelope.gdshaderinc"
uniform bool building_envelope=false;
// Used only on facade-mounted screens and rooftop air conditioners.
uniform float mount_inverse_range=0.;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/edge_finish.gdshaderinc"
#include "res://shaders/relay_mill.gdshaderinc"
#include "res://shaders/relay_quarry.gdshaderinc"
#include "res://shaders/vessel_surface.gdshaderinc"
uniform sampler2D provision_art : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D woven_art : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D red_brick_03_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D red_brick_03_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D sandstone_blocks_05_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D sandstone_blocks_05_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_floor_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_floor_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_table_001_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_table_001_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D wool_boucle_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wool_boucle_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D terrazzo_tiles_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D terrazzo_tiles_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D red_brick_03 : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sandstone_blocks_05 : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_floor : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_table_001 : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wool_boucle : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D terrazzo_tiles : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D studio_prints : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D shelf_art : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D white_plaster_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D white_plaster_02_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D white_plaster_02_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D herringbone_parquet_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D herringbone_parquet_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D herringbone_parquet_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D marble_01_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D marble_01_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D marble_01_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
// Suite furnishings have a local origin shared with the suspended lamps.
// The large shell batches on the permanent storey use the default -1.
uniform int suite_type=-1;
uniform sampler2D optical_bench : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 suite_tint : source_color=vec3(1.);
uniform vec4 pendant_a=vec4(0.);
uniform vec4 pendant_b=vec4(0.);
float lantern_light(vec4 source,vec3 pt,vec3 n){
	vec3 v=source.xyz-pt;
	float d=dot(v,v)+.06;
	float cosine=clamp(dot(n,v)*inversesqrt(d),0.,1.);
	return source.w*(.36+cosine)*2.31/(.62+d);
}
uniform sampler2D rough_linen_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rough_linen_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D rough_linen_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D jacquard_diff : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D jacquard_nor_gl : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D jacquard_rough : repeat_enable, filter_linear_mipmap;
varying vec3 point;
varying vec3 side;
varying flat int finish;
varying vec3 paint;
varying vec3 detail;

// xy = elastic load, zw = actual occupancy. The shadow clears on pickup
// even while the depression and ridge continue to relax.
uniform vec4 pillow_load = vec4(0.);
uniform vec4 cup_ring = vec4(0.);
vec2 pad_coords(vec2 plane){
	float s=plane.x<0.?-1.:1.;
	vec2 v=plane-vec2(.51*s,-1.771+.016*s);
	float theta=.027-.087*s;
	vec2 q=vec2(cos(theta)*v.x-sin(theta)*v.y,sin(theta)*v.x+cos(theta)*v.y);
	return q/vec2(.349,.256);
}
float pad_height(vec2 plane,float load){
	vec2 q=pad_coords(plane);
	float r=length(q);
	float ridge=1.-smoothstep(.0,.24,abs(r-1.09));
	float pleat=sin(18.*q.x+7.*q.y)*sin(14.*q.y-3.*q.x);
	return load*((.005+.0035*pleat)*ridge-.026*(1.-smoothstep(.61,1.09,r)));
}
void vertex(){
	if(abs(CUSTOM0.w-.75)<.004)soft_contact(VERTEX,NORMAL,CUSTOM0.y,suite_type);
	if(suite_type==0 && abs(CUSTOM0.y-.36)<.004 && abs(CUSTOM0.w-.75)<.004){
		float load=VERTEX.x<0.?pillow_load.x:pillow_load.y;
		vec2 q=VERTEX.xz;
		vec2 step_=vec2(.009,0.);
		VERTEX.y+=pad_height(q,load);
		float dx=pad_height(q+step_,load)-pad_height(q-step_,load);
		float dz=pad_height(q+step_.yx,load)-pad_height(q-step_.yx,load);
		NORMAL=normalize(NORMAL-vec3(dx,0.,dz)/.018);
	}
	point=VERTEX;
	if(mount_inverse_range>0.){
		// Local +Z is the outward normal of every attachment. Return
		// pieces to their own wall inside the subpixel range. Using the
		// main eye here keeps the depth and shadow silhouettes aligned.
		float ratio=distance(MODEL_MATRIX[3].xyz,MAIN_CAM_INV_VIEW_MATRIX[3].xyz)*mount_inverse_range;
		float end=.958+.042*fract((float(INSTANCE_ID)+.5)*.618034);
		float amount=smoothstep(end-.16,end,ratio);
		VERTEX.z=mix(VERTEX.z,-.08,amount);
		if(ratio>=end)VERTEX=vec3(0.);
	}
	side=NORMAL;
	paint=COLOR.rgb;
	finish=int(CUSTOM0.w*32.+.5);
	detail=CUSTOM0.xyz;
}
// Permanent pile damage follows the measured glide centres. Pulling a
// chair lays the nap in one direction and raises a narrow displaced edge.
vec3 chair_wear(vec2 p,int kind){
	vec2 q;
	float seed;
	float trail;
	if(kind==1){
		vec2 delta=abs(p-vec2(0.,.48))-vec2(.82,.976);
		seed=sign(p.x)*3.+sign(p.y-.48)*7.+sign(delta.x)+sign(delta.y)*2.;
		q=delta-sign(delta)*vec2(.25566,.24992);
		trail=.176+.048*cos(seed);
	}else{
		vec2 v=p-vec2(1.91,.67);
		vec2 local=vec2(-.28519*v.x+.95847*v.y,-.95847*v.x-.28519*v.y);
		seed=sign(local.x)*2.71+sign(local.y)*4.4;
		vec2 shoe=local.y>0.?vec2(.41308,.3645):vec2(.30532,-.2916);
		q=vec2(abs(local.x),local.y)-shoe;
		q.y=-q.y;
		trail=.126+.028*sin(seed);
	}
	float u=clamp(q.y/trail,0.,1.);
	q.x-=u*(.014*sin(seed)+.008*u);
	float dist=length(q-vec2(0.,u*trail));
	float nap=vnoise2(vec2(q.x*380.+seed,q.y*47.));
	float width=.012+.008*nap;
	float worn=(1.-smoothstep(width,width+.016,dist))*(1.-.61*u);
	float ridge=1.-smoothstep(.003,.014,abs(dist-width-.009));
	float dent=1.-smoothstep(.014,.048,length(q));
	return vec3(worn*(.41+.71*nap),ridge*(1.-u),dent);
}

void fragment(){
	vec3 n=normalize(side);
	vec3 r=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	if(room_capture)r=suite_ray(point,r);
	vec2 p=abs(n.y)>.59?point.xz:(abs(n.x)>.6?point.zy:point.xy);
	float far_=smoothstep(12.,110.,length(VERTEX));
	vec2 lip=UV2-abs(UV);
	float edge=min(lip.x,lip.y);
	float radius=clamp(min(UV2.x,UV2.y)*.24,.0016,.019);
	float roll=1.-smoothstep(0.,radius,edge);
	float grain=vnoise2(p*vec2(9.,217.))-.5;
	float bump=-.34*radius*roll*roll;
	vec3 c=pow(max(paint,vec3(.001)),vec3(2.2));
	float lum=dot(c,vec3(.2126,.7152,.0722));
	float glancing=arch_fresnel(dot(NORMAL,VIEW));
	vec3 glow=vec3(0.);
	vec2 scanned=vec2(.5);
	float pores=0.;
	float depth_scale=0.;
	vec2 projection=p;
	float pixel_span=length(fwidth(point));
	float micro_fade=1.-smoothstep(.002,.018,pixel_span);
	float finish_ao=1.;
	float metal=.58;
	float rough=.235;
	bool liquid=finish==17 && is_drink(UV2);
	if(liquid){
		metal=0.;
		bump=0.;
		vessel_surface(UV,UV2,0.,VERTEX,VIEW,NORMAL,c,rough);
		vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
		glow=skylight(reflected,1.5)*(.018+.095*arch_fresnel(dot(NORMAL,VIEW)));
	}else if(finish==0 && abs(UV2.x-982.)<.125){
		// Ink pressed into matte paper. The stock curves around each can,
		// and is lit by the same shelf strip as the faces behind it.
		float px=max(length(dFdx(UV)),length(dFdy(UV)));
		vec3 paper=patina_face(provision_art,UV2.y,UV,px);
		float level=mod(point.y-.42,.449);
		float pigment=dot(paper,vec3(.24,.65,.11));
		vec2 trim=min(UV,1.-UV);
		float hem=1.-smoothstep(.001,.012+px,min(trim.x,trim.y));
		finish_ao=.43+.57*smoothstep(.022,.097,level);
		c=paper*finish_ao*(.83-.15*hem);
		metal=.012;
		rough=.67-.16*pigment+.091*hem;
		bump=.00016*pigment-.00027*hem;
		glow=c*vec3(1.,.71,.41)*(.13+.95*level);
	}else if(building_envelope && finish==15){
		// Grille inserts are made in real rectangles, including both
		// attachment flanges. The fins are under the projecting hood.
		vec2 chart=.5+UV/UV2*vec2(.5,-.5);
		vec4 part=register_sheet(chart,dFdx(chart),dFdy(chart),paint.r);
		float open_area=1.-smoothstep(.084,.236,part.a);
		c=part.rgb*(.31+.54*paint);
		rough=.356+.27*open_area;
		metal=.51-.42*open_area;
		finish_ao=1.-.58*open_area;
		bump+=.007*part.a;
		glow=c*.076+skylight(r,3.25)*(.024+.094*glancing)*(1.-open_area);
	}else if(finish>=3 && finish<=5){
		vec4 wall=masonry(p,c,finish==3,finish==5 && abs(n.y)<.2);
		// Keep full-height courses aligned at the storey joint.
		if(finish==3){
			projection=p/vec2(1.56,-1.266667);
			scanned=texture(red_brick_03_n,p/vec2(1.56,-1.266667)).rg;
			pores=texture(red_brick_03_r,p/vec2(1.56,-1.266667)).r-0.532;
			depth_scale=0.86;
			vec3 fired=texture(red_brick_03,p/vec2(1.56,-1.266667)).rgb;
			vec3 bond=fired*clamp(c/vec3(.17,.074,.049),vec3(.42),vec3(1.65));
			wall.rgb=mix(wall.rgb,bond*.93,.94);
			wall.a=dot(fired,vec3(.5))*.016;
		}else if(finish==4){
			projection=p/vec2(2.94,-1.9);
			scanned=texture(sandstone_blocks_05_n,p/vec2(2.94,-1.9)).rg;
			pores=texture(sandstone_blocks_05_r,p/vec2(2.94,-1.9)).r-0.833;
			depth_scale=0.64;
			vec3 stone=texture(sandstone_blocks_05,p/vec2(2.94,-1.9)).rgb;
			wall.rgb=mix(wall.rgb,c*(stone*2.2+.23),.77);
			wall.a=dot(stone,vec3(.32))*.018;
		}
		if(building_envelope && finish!=3){
			// Project in metres so a coping stretched to fit an entire
			// wing has the same joint spacing as a one-metre jamb.
			vec3 m=point*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
			vec2 face_m=local_chart(m,n);
			vec4 stone_panel=precast_sheet(face_m,dFdx(face_m),dFdy(face_m),paint.b);
			wall.rgb=mix(wall.rgb,c*stone_panel.rgb,.79);
			wall.a=wall.a*.23+.006*(stone_panel.a-.41);
			vec4 cut=quarry_cut(mod(floor(paint.b*19.),3.),face_m*.69,length(fwidth(face_m))*.69);
			wall.rgb*=1.+cut.rgb*.58;
			wall.a+=cut.a*.00081;
			pores-=cut.a*.104;
			pores+=.52*(.43-stone_panel.a);
			depth_scale*=.44;
			finish_ao*=mix(.68,1.,smoothstep(.058,.343,stone_panel.a));
		}
		float cap=1.-smoothstep(.01,.52,3.36-mod(point.y,3.8));
		float side_ao=.68+.32*smoothstep(0.,.21,point.z-.19);
		float weather=(.94-.27*cap)*side_ao;
		c=wall.rgb*weather*.85;
		bump+=wall.a;
		metal=.019;
		rough=finish==3?.83:.61;
		glow=c*.119;
	}else if(finish==7){
		// Compressed leather on the pull, with a 15 mm spiral lap.
		float band=abs(fract(UV.y/.015-UV.x/.075398)-.5);
		float press=1.-smoothstep(.012,.073+fwidth(UV.y)*40.,band);
		float polish=1.-smoothstep(.012,.047,abs(UV.y));
		float hide=vnoise2(UV*vec2(724.,512.))-.5;
		c*=1.27+.29*polish+(.44*hide-.51*press)*micro_fade;
		bump=(.00055*hide-.00071*press)*micro_fade;
		rough=.56-.23*polish+.13*press+.24*hide*micro_fade;
		if(patina_maps){
			// Burnishing favours the outside of the grip. Moisture and wax
			// remain at the compressed ends beside the ferrules.
			projection=UV*vec2(4.8,-4.8);
			vec3 skin=texture(hide_colour,projection).rgb;
			scanned=texture(hide_n,projection).rg;
			pores=(texture(hide_r,projection).r-.66)*.55;
			depth_scale=.62;
			float pinch=1.-smoothstep(.002,.015,lip.y);
			float contact=(1.-pinch)*(.52+.48*polish);
			float tears=hairline_mask(UV*5.,length(fwidth(UV)));
			float rubbed=smoothstep(.034,.149,skin.r)*contact;
			c*=.64+clamp(skin.r*4.7,.03,1.);
			c=mix(c,vec3(.305,.129,.056),.37*rubbed+.42*tears);
			c*=1.-.24*pinch;
			rough=.57-.25*contact+.11*pinch+.1*press+.13*tears;
			bump-=.00027*tears;
			finish_ao=1.-pinch*.34;
		}
		metal=.012;
		glow=c*.086;
	}else if(finish==8){
		// Flour catches on raised areas of the crust. The darker strip
		// follows the point where the loaf meets its serving plate.
		float toast=vnoise2(p*39.);
		float flour=vnoise2(p*149.);
		float cooked=smoothstep(.84,.988,point.y);
		c*=mix(vec3(.73,.61,.39),vec3(1.02,.86,.69),cooked)*(.68+.62*toast);
		c=mix(c,vec3(.73,.493,.268),smoothstep(.58,.94,flour)*.38);
		float base=smoothstep(.845,.923,point.y);
		c*=.46+.54*base;
		rough=.64+.16*flour;
		metal=0.;
		bump+=.003*toast+.00067*flour;
		glow=c*vec3(.34,.21,.11)*base;
	}else if(finish==9){
		// Domed sign paint, gilded rules and a darker rolled perimeter.
		// Circular end-caps have radial UVs, including the back face.
		float border=abs(UV2.x-.84133)<.002?.833-length(UV):edge;
		float pixel=max(.0001,length(fwidth(p)));
		float band=1.-smoothstep(.009,.016+.48*pixel,abs(border-.046));
		float hair=1.-smoothstep(.002,.006+.48*pixel,abs(border-.082));
		float foil=clamp(band*.036/(.036+pixel)+hair*.012/(.012+pixel),0.,1.);
		float shade=smoothstep(.0,.151,border);
		projection=p*vec2(1.18,-1.18);
		scanned=texture(white_plaster_02_n,projection).rg;
		float chip=texture(white_plaster_02_d,projection).g-.246;
		depth_scale=.21;
		float stipple=sin(p.x*272.)*sin(p.y*272.)*(1.-smoothstep(.002,.013,pixel));
		c*=clamp(.59+.46*shade+chip*1.38+.047*stipple,.47,1.26);
		c=mix(c,vec3(.88,.564,.189),foil);
		metal=.065+.81*foil;
		rough=.404+.43*chip-.133*foil;
		bump+=.0037*foil+.008*shade;
		glow=c*vec3(.6,.42,.24)*(.47+.61*shade)+skylight(r,2.7)*(.014+.079*glancing);
	}else if(finish==14){
		projection=p*vec2(1.03,-1.03);
		float linen=texture(rough_linen_d,projection).g-.41;
		scanned=texture(rough_linen_n,projection).rg;
		pores=(texture(rough_linen_r,projection).r-.718)*.61;
		depth_scale=.86;
		c*=clamp(1.+linen*1.67,.64,1.34);
		// Sun-faded cotton duck. Retain broad folds when the weave falls
		// below a pixel. Limit the seam to the bound edges of the cloth.
		float footprint=length(fwidth(p));
		if(UV2.x>900. && UV2.y>900.){
			float ribs=abs(fract(atan(point.z,point.x)*1.90985932+.5)-.5);
			float seam=1.-smoothstep(.007,.036+footprint,ribs);
			float drape=sin(6.283185*ribs)*.071;
			c*=.88+.17*ribs+.149*seam+drape;
			bump+=.013*drape-.0021*seam;
		}
		float warp=sin(3010.*p.x)*cos(2390.*p.y)*(1.-smoothstep(.0007,.002,footprint));
		float fold=vnoise2(p*vec2(9.,1.7))-.5;
		float sun=vnoise2(p*2.31);
		float seam=1.-smoothstep(.002,.008+footprint,abs(edge-.016));
		seam*=1.-smoothstep(.009,.022,footprint);
		c=mix(c,vec3(lum+.16),.13*sun);
		c*=(.88+.12*sun+.15*fold+.098*warp)*(1.-.21*seam);
		bump+=.003*fold+.00012*warp-.00088*seam;
		rough=.78+.092*fold;
		metal=0.;
		glow=c*(.082+.104*glancing+.066*max(0.,-n.y));
	}else if(finish==10 && suite_type>=0){
		// Opal diffuser: milled end stops and a shallow fluted lens.
		float px=max(.0001,length(fwidth(UV)));
		float lip_light=smoothstep(.001,.012,lip.y)*smoothstep(.004,.027,lip.x);
		float flute=sin(UV.y*590.)*(1.-smoothstep(.002,.009,px));
		float trans=(.58+.42*lip_light)*(.93+.07*flute);
		glow=c*trans*(.64+.76*max(-n.y,0.));
		c*=.22;
		bump+=.00028*flute;
		metal=0.;
		rough=.49;
	}else if(finish==11 && suite_type==5){
		// Cyanotype on laid paper. The polar grid is printed under the
		// star positions and terminates within the printer's margin.
		vec2 centre=UV-vec2((detail.y-.28)*.65,.063);
		float dist=length(centre);
		float px=max(.0001,length(fwidth(UV)));
		float radius_line=abs(fract(dist*6.4+.5)-.5)/6.4;
		float ruled=1.-smoothstep(.0007,.0027+px,radius_line);
		float radial=abs(sin(atan(centre.y,centre.x)*12.))*dist/12.;
		ruled=max(ruled,(1.-smoothstep(.0006,.002+px,radial))*smoothstep(.06,.21,dist));
		ruled*=smoothstep(.053,.061,edge)*smoothstep(-.474,-.462,UV.y)*.006/(.006+px);
		float inset=1.-smoothstep(.002,.006+px,abs(edge-.035));
		projection=UV*1.24+detail.y;
		float pulp=texture(white_plaster_02_d,projection).r;
		scanned=texture(white_plaster_02_n,projection).rg;
		float dye=vnoise2(UV*vec2(2.,3.8)+detail.y);
		c*=.37+1.44*pulp+.61*dye;
		c+=vec3(.061,.104,.122)*ruled+vec3(.197,.125,.05)*inset;
		c*=.49+.51*smoothstep(.0,.062,edge);
		depth_scale=.33;
		metal=0.;
		rough=.81;
		glow=c*.13;
	}else if(finish==12 && suite_type>=0){
		// Backlit paper, with a warmer sleeve at the caps. The stretched
		// fibre scan follows the longitude and latitude of each lantern.
		projection=UV*vec2(1.41,3.72);
		float paper=texture(white_plaster_02_d,projection).g-.246;
		float pulp=vnoise2(UV*vec2(19.,116.))-.5;
		float warp=abs(n.y);
		// Stay in the local lamp frame. The sphere chart has a seam on
		// the meridian and compresses to a point at each end.
		float azimuth=atan(n.z,n.x+.000001);
		float fibre=texture(rough_linen_d,UV*vec2(1.28,2.44)).g-.41;
		float resolved=1.-smoothstep(.002,.013,pixel_span);
		float joint=(1.-smoothstep(.02,.135,abs(sin(azimuth*4.))))*(1.-warp*warp);
		float mu=clamp(dot(NORMAL,VIEW),.0,1.);
		// A short, offset filament diffused through overlapping layers.
		float heat=exp(-6.1*(n.y+.113)*(n.y+.113))*(.46+.54*mu);
		float transmission=(.79+.88*paper+.19*pulp+.68*fibre*resolved)*(1.-.23*joint);
		transmission*=1.-.49*warp*warp-.17*smoothstep(.86,.97,warp);
		glow=c*mix(vec3(1.,.61,.32),vec3(1.,.93,.77),heat)*(.86+1.72*heat)*max(.0,transmission);
		c*=.19;
		bump+=.00039*pulp-.00046*joint;
		metal=0.;
		rough=.87;
	}else if(finish==15){
		// Linen at book scale. Fade threads before they alias into a grid.
		float weave=1.-smoothstep(.00032,.0014,length(fwidth(UV)));
		float yarn=sin(UV.x*4080.)*sin(UV.y*3500.)*weave;
		float scuff=vnoise2(UV*vec2(161.,31.))-.5;
		float corner=1.-smoothstep(.001,.004,edge);
		float flank=smoothstep(.0,.014,max(lip.x,0.));
		c*=(.72+.17*scuff+.14*yarn)*(.72+.28*flank);
		finish_ao=.61+.39*smoothstep(.0,.033,lip.y)*flank;
		c=mix(c,vec3(.49,.385,.24),.089*corner);
		metal=0.;
		bump+=.000071*yarn+.00018*scuff;
		rough=.73+.083*scuff-.13*corner;
		if(patina_maps && suite_type>=0 && UV2.y<.27){
			// Rounded ends are handled most. Cloth on different volumes
			// frays at different heights, exposing thread and card stock.
			float age=detail.y;
			vec2 cut=UV+vec2(age*.615,.38*age);
			// A marbled insert framed by the existing cloth, headbands
			// and foil title. The curved spine and boards carry book UVs.
			if(UV2.y>.073 && UV2.x>.012){
				float pattern=6.+min(2.,floor(age*3.));
				float pitch=length(fwidth(UV))/.235;
				vec3 marbling=patina_repeat(woven_art,pattern,cut*vec2(1.,-1.)/.235,pitch);
				float inset=smoothstep(.002,.006,lip.x)*smoothstep(.012,.021,lip.y);
				float gilding=smoothstep(.12,.38,marbling.r);
				c=mix(c,marbling*(.56+.31*flank),.67*inset);
				rough-=.18*gilding*inset;
				bump+=.000094*gilding*inset;
			}
			float fibre=vnoise2(cut*vec2(264.,127.));
			float pulp=vnoise2(cut*vec2(63.,87.));
			float turn_in=1.-smoothstep(.0007,.0021+age*.0056,min(lip.x,lip.y*.68));
			float thumb=(1.-smoothstep(.01,.059,lip.y))*(.19+.81*age);
			float nick=hairline_mask(cut*2.71,length(fwidth(UV)));
			float wear=turn_in*smoothstep(.19,.71,.43*fibre+.57*pulp)*(.33+.66*age);
			float hinge=1.-smoothstep(.00038,.00128+fwidth(UV.x),abs(lip.x-.0048));
			c*=1.-.29*hinge-.25*thumb+.14*age;
			c=mix(c,vec3(.49,.341,.175)*(.62+.41*fibre),min(.88,.93*wear+.45*nick*thumb)*micro_fade);
			float fold=abs(UV.y-UV.x*(age-.5)*.42+UV2.y-.015-.04*age);
			float wrinkle=(1.-smoothstep(.0003,.0019,fold))*smoothstep(.25,.92,age);
			c*=1.-.24*wrinkle;
			bump-=micro_fade*(.00074*wrinkle+.00093*hinge+.00032*wear);
			rough+=.14*wear-.17*thumb;
		}
		glow=c*(.066+.14*glancing);
	}else if(finish==16){
		// Merchandise recessed under the shelf light. The label and
		// single foil rule sit on the paper, below a satin overprint.
		float level=mod(point.y-.42,.449);
		float label=1.-smoothstep(.037,.049,abs(level-.148));
		float rule=1.-smoothstep(.004,.009,abs(level-.093));
		// Register the stamp on the centre of each packet, even when
		// a missing carton interrupts a whole row.
		vec2 mark=vec2(mod(abs(point.x)-1.637+.134,.268)-.134,level-.148);
		float dist=length(mark);
		float aa=max(.001,length(fwidth(point))*.54);
		float seal=1.-smoothstep(.019-aa,.019+aa,dist);
		vec3 ink=mix(c*.22,vec3(.083,.031,.009),.58);
		c=mix(c,vec3(.52,.412,.263),label*.87);
		float bleeds=1.-smoothstep(.001,.003+aa,abs(dist-.026));
		float type=1.-smoothstep(.001,.002+aa,abs(mod(mark.y,.014)-.007));
		type*=smoothstep(.028,.035,abs(mark.x))*(1.-smoothstep(.062,.074,abs(mark.x)))*.004/(.004+aa);
		c=mix(c,ink,clamp(seal+bleeds+type,0.,1.)*label);
		c=mix(c,vec3(.41,.224,.062),rule);
		metal=rule*.76;
		rough=.58+.17*label-.24*rule;
		finish_ao=.43+.57*smoothstep(.022,.097,level);
		c*=.78*finish_ao;
		glow=c*vec3(1.,.71,.41)*(.13+.95*level);
	}else if(finish==17){
		// Wheel-thrown stoneware. The foot stays unglazed, throwing rings
		// soften under the glaze and iron specks interrupt the reflection.
		float rings=sin(UV.y*658.+.57*sin(UV.y*277.))*micro_fade;
		float glaze=smoothstep(.004,.017,UV.y);
		float slip=vnoise3(point*37.);
		float speck=smoothstep(.77,.93,vnoise3(point*387.))*micro_fade;
		c*=.87+.22*slip-.57*speck+.016*rings;
		metal=0.;
		rough=mix(.74,.194+.16*slip+.25*speck,glaze);
		bump+=rings*.000087+.00038*slip-.00028*speck;
		glow=skylight(r,2.42)*(.028+glancing*.17)*glaze+c*.031;
	}else if(finish>=18 && finish<=20){
		// Centre-crop the 1:2 source prints to the different frame heights.
		vec2 chart=vec2(UV.x,.5+(UV.y-.5)*(finish==19?.94:.79));
		chart.x=(.008+.984*chart.x+float(finish-18))/3.;
		c=texture(studio_prints,chart).rgb*vec3(.94,.91,.86)+vec3(.009,.008,.007);
		c*=.94+.09*vnoise2(UV*vec2(1024.,527.));
		rough=.71;
		metal=.012;
		// A hooded picture rail above the mat lights the paper unevenly.
		float wash=exp2(-2.32*UV.y)*smoothstep(.0,.23,min(UV.x,1.-UV.x)+.075);
		c*=.72+.29*wash;
		glow=c*(vec3(.092)+vec3(.78,.472,.23)*wash);
	}else if(finish>=22 && finish<=26){
		// Domestic finishes: plank, veneer, woven fabric, lime and enamel.
		metal=0.;
		rough=.57;
		if(finish==23 && detail.y>.5 && patina_maps && suite_type>=0){
			aged_stock(UV,UV2,point,detail.xy,n,c,rough,finish_ao,bump,projection,scanned,pores);
			depth_scale=.52;
			glow=skylight(r,3.18)*glancing*.052;
		}else if(finish<=23){
			bool plank=finish==22;
			// On the veneer cut with the longest axis of each board. For
			// floors use one continuous chart through all door openings.
			vec2 along=UV2.x>UV2.y && UV2.x<500.?UV.yx:UV;
			float cut_offset=UV2.x>=500.?.14:dot(point,n)*.36;
			// Recover the centre of each rectangular board from the signed
			// chart. Adjacent matched boards no longer repeat the same knot.
			bool face=!plank && abs(n.y)<.02 && UV2.x<20. && max(abs(n.x),abs(n.z))>.99999;
			float centre=abs(n.x)>.6?point.z+sign(n.x)*UV.x:point.x-sign(n.z)*UV.x;
			vec2 offset=face?hash22(floor(vec2(centre*93.67+.38,(point.y-UV.y)*73.81+.21))):vec2(0.);
			projection=plank?p*.33:along*vec2(.94,.61)+vec2(cut_offset,.11)+offset;
			// Each laid-up board has a different cut of the scanned wood.
			if(!plank && suite_type==1 && n.y>.97 && abs(point.y-.871)<.001 && max(UV2.x,UV2.y)>.54){
				float centre_line=UV2.x>UV2.y?point.z+UV.y:point.x-UV.x;
				projection+=hash22(vec2(round(centre_line*500.),.74));
			}
			scanned=plank?texture(wood_floor_n,projection).rg:texture(wood_table_001_n,projection).rg;
			pores=plank?texture(wood_floor_r,projection).r-.472:texture(wood_table_001_r,projection).r-.235;
			depth_scale=plank?1.25:1.58;
			vec3 wood_c=plank?texture(wood_floor,projection).rgb:texture(wood_table_001,projection).rgb;
			float ring=clamp(plank?(wood_c.r-.218)*4.7:(wood_c.r-.05)*13.4,-.58,.68);
			c*=plank?vec3(.71,.58,.49):vec3(.487,.397,.337);
			c*=1.+ring*vec3(.84,.97,1.04);
			float burnish=vnoise2(p*1.78);
			bump+=ring*.00054;
			if(face){
				float px=max(.0001,length(fwidth(UV)));
				float rebate=1.-smoothstep(.004,.024+px,lip.x);
				c*=(.898+.205*offset.y)*(1.-.42*rebate);
				bump-=.0024*rebate;
				// Raised stiles and shadow grooves of the fitted sideboard,
				// lab cupboards and upper kitchen cabinets.
				if(UV2.x>.24 && UV2.x<.38 && UV2.y>.289 && UV2.y<.418){
					float rail=min(lip.x,lip.y*.786);
					float groove=(1.-smoothstep(.003,.012+px,abs(rail-.052)))*.016/(.016+px);
					float bevel=smoothstep(.052,.063,rail)*(1.-smoothstep(.064,.079,rail));
					c*=1.-.59*groove+.24*bevel-.13*smoothstep(.069,.085,rail);
					bump-=.006*groove+.004*smoothstep(.052,.079,rail);
					finish_ao=1.-.37*groove;
					// Resolve the opening side of each paired studio door.
					if(suite_type==6 && abs(point.z-.037)<.002 && n.z>.99){
						float panel_id=floor((point.x-1.62*sign(point.x)+1.06)/.53);
						float grip_x=(1.-2.*mod(panel_id,2.))*.154;
						vec2 touch=(UV-vec2(grip_x,.188))*vec2(14.,7.8);
						float mark=(1.-smoothstep(.41,1.39,length(touch)))*micro_fade;
						pores-=.18*mark;
						c*=1.+(.13+.32*grain)*mark;
						finish_ao*=.58+.42*smoothstep(.33,.83,length(touch));
					}
				}
				// Narrow vertical battens. The grain on the arris catches
				// light before falling into the joint at the next strip.
				if(UV2.y>.32 && UV2.x>.065 && UV2.x<.15){
					float fillet=1.-smoothstep(.001,.006+px,abs(lip.x-.019));
					c*=1.-.31*fillet+.13*smoothstep(.01,.03,lip.x);
					bump-=.0022*fillet;
					finish_ao=1.-.46*rebate;
				}
			}
			rough=(plank?.55:.472)-ring*.114+.162*(burnish-.5)-.047*roll;
			if(patina_maps && !plank && abs(n.y)<.6 && length(VERTEX)<8. && max(UV2.x,UV2.y)>.17){
				// A broad, book-height rail takes impacts where a volume
				// clears it. Keep protected corners and narrow trim darker.
				float shelf=step(.49,UV2.x)*step(UV2.y,.038);
				float rub=1.-smoothstep(.001,.006+.005*shelf,edge);
				float worn=vnoise2(point.xy*vec2(26.,87.)+point.z);
				float score=hairline_mask(p*.96,length(fwidth(p)));
				float raw=rub*smoothstep(.37,.76,worn+.17*score)*micro_fade;
				c=mix(c,vec3(.423,.21,.087)*(.87+.31*ring),.6*raw);
				c*=1.+score*(.17+.72*shelf);
				rough+=.179*raw-.125*score-.085*rub*shelf;
				bump-=.0004*raw+.00019*score;
			}
			glow=skylight(r,3.48)*glancing*.045;
		}else if(finish==24){
			bool rug=n.y>.94 && point.y<.042;
			bool pillow=suite_type==2 && detail.y>.7 && !rug;
			// Upholstery uses the sewn panels' coordinates, so the weave
			// follows the stuffing over the front and around the corners.
			bool runner=suite_type==0 && abs(detail.y-.61)<.003;
			bool duvet=suite_type==0 && abs(detail.y-.8)<.003;
			if(pillow || runner || duvet)p=UV;
			if((runner || duvet) && foot_load>.001){
				float furrow=clamp(-quilt_deflection(point.xz)*13.,0.,1.);
				c*=1.-.21*furrow;
				finish_ao*=1.-.38*furrow;
			}
			if(runner){
				float hem=abs(UV.y)-.169;
				float lines=min(abs(hem),abs(abs(hem)-.038));
				float line=1.-smoothstep(.002,.005+fwidth(UV.y),lines);
				float chevron=abs(fract(UV.x*13.+abs(hem)*12.)-.5);
				float weave=(1.-smoothstep(.026,.034,abs(hem)))*(1.-smoothstep(.108,.144,chevron));
				c=mix(c,vec3(.65,.433,.21),.68*max(line,weave));
				bump+=.00084*line;
			}
			projection=p*(pillow?2.16:(rug?1.42:2.84));
			scanned=texture(wool_boucle_n,projection).rg;
			pores=texture(wool_boucle_r,projection).r-0.656;
			depth_scale=pillow?.53:.76;
			float thread=sin(p.x*1210.)*cos(p.y*1008.);
			float micro=1.-smoothstep(.001,.009,length(fwidth(p)));
			float loop=dot(texture(wool_boucle,projection).rgb,vec3(.26,.56,.18));
			loop=mix(.355,loop,pillow?.35:(rug?.49:.62));
			c*=(.53+1.38*loop)*(.84+.23*vnoise2(p*159.)+micro*thread*.14);
			// Much of the fibre height is already in the tangent normal.
			bump+=loop*.00082;
			float pile=vnoise2(p*vec2(5.,17.));
			c*=.93+.13*pile;
			// Straight grain in the cloth pattern, before the mesh folds.
			// Both the hem and the load depression use these same sewn UVs.
			if(duvet || pillow || runner || (suite_type==0 && abs(detail.y-.36)<.004)){
				bool twill=pillow || runner;
				float repeats=twill?4.64:8.1;
				vec3 yarn=patina_repeat(woven_art,twill?1.:0.,UV*repeats,length(fwidth(UV))*repeats);
				float density=dot(yarn,vec3(.24,.65,.11));
				float tooth=clamp(twill?(density-.058)*8.4:(density-.46)*1.36,-.45,.66);
				float ink=runner?1.-smoothstep(.112,.128,abs(UV.y)):1.;
				c*=1.+tooth*ink;
				if(twill)c=mix(c,yarn*(.8+.46*loop),.34*ink);
				bump+=.00047*tooth*ink;
				pores-=.108*tooth*ink;
			}
			if(pillow){
				float piping=1.-smoothstep(.001,.006,abs(edge-.009));
				float pleat=(vnoise2(p*vec2(36.,6.))-.5)*(1.-smoothstep(.02,.13,lip.y));
				float settle=smoothstep(.45,.602,point.y);
				if(detail.y>.86){
					float band=abs(abs(p.x)-.171);
					float stripe=1.-smoothstep(.013,.016,band);
					stripe+=1.-smoothstep(.001,.004,abs(band-.023));
					c=mix(c,vec3(.54,.34,.153)*(.59+loop),stripe*.73);
				}
				c*=.87+.091*piping+.34*pleat;
				c*=.43+.57*settle;
				finish_ao=.62+.38*settle;
				bump+=.0014*piping+.003*pleat;
			}
			// Round bar seats use a separate welt above the side gusset.
			// Their cap UVs are centred on each seat in metres.
			bool stool=suite_type<0 && abs(point.y-.8)<.0004 && n.y>.99 && abs(UV2.x-.27674)<.0031;
			if(stool){
				float radius_=length(UV);
				float px=max(.0001,length(fwidth(UV)));
				float piping=1.-smoothstep(.003,.008+px,abs(radius_-.249));
				float stitch=1.-smoothstep(.001,.003+px,abs(radius_-.231));
				float polish=1.-smoothstep(.067,.227,radius_);
				vec2 crop=hash22(vec2(round((point.z+11.)/3.4),.7));
				vec3 hide=patina_face(woven_art,2.,UV*1.36+.38+.24*crop,px*1.36);
				float crease=clamp((hide.r-.132)*5.1,-.46,.74);
				c=mix(c,hide,.74);
				bump-=.00062*crease;
				projection=UV*1.4;
				scanned=texture(hide_n,projection).rg;
				pores=texture(hide_r,projection).r-.57;
				depth_scale=.49;
				c*=1.+.19*polish-.48*piping+.37*stitch*.006/(.006+px);
				bump-=.0037*piping+.009*polish;
				finish_ao=1.-.36*piping;
			}
			glow=c*glancing*(.16+.12*pile);
			if(duvet){
				// Fine cotton ticking follows the drape. Suppress the coarse
				// boucle relief used on the headboard and wool runner.
				projection=p*1.45;
				scanned=texture(rough_linen_n,projection).rg;
				pores=(texture(rough_linen_r,projection).r-.718)*.48;
				depth_scale=.37;
				float spun=texture(rough_linen_d,projection).g;
				c*=.88+.42*spun;
				glow=c*(.055+.22*glancing);
			}
			if(suite_type==0 && abs(detail.y-.36)<.004){
				vec2 q=pad_coords(point.xz);
				float r=length(q);
				float load=point.x<0.?pillow_load.x:pillow_load.y;
				float occupied=point.x<0.?pillow_load.z:pillow_load.w;
				float shadow=occupied*(1.-smoothstep(.68,1.19,r));
				float groove=load*(1.-smoothstep(.57,.99,r));
				c*=1.-.39*shadow-.095*groove;
				finish_ao*=1.-.68*shadow;
				float pleat=sin(q.x*43.+q.y*26.+sin(q.x*14.));
				bump+=.0014*pleat*load*(1.-smoothstep(.04,.34,abs(r-1.11)));
				projection=UV*2.3;
				scanned=texture(rough_linen_n,projection).rg;
				depth_scale=.44;
				c*=.86+.41*texture(rough_linen_d,projection).r;
			}
			if(rug){
				// Faded wool ground with a cut pile border and opposing twill.
				float stitch=abs(fract(dot(p,vec2(26.,31.)))-.5);
				float weave=sin(54.*p.y+sin(43.*p.x))*.06*micro;
				float nap=.5+.5*sin(2.47*p.y+2.16*sin(p.x*3.));
				vec3 linen=suite_type==5?vec3(.078,.097,.122):vec3(.188,.153,.118);
				float matting=.23+.14*nap+.08*step(.39,stitch)*micro;
				c=mix(c,linen,matting)*(.89+weave+.24*vnoise2(p*vec2(7.,21.)));
				// Inlaid wool along the four edges of the suite runner.
				vec2 border=vec2(2.545,1.995)-abs(p+vec2(0.,.13));
				float rim=min(border.x,border.y);
				// Use the local runner chart so the pattern ends at the
				// woven edge instead of crossing the middle of small rugs.
				if(suite_type<0){
					bool round_mat=abs(UV2.x-1.42814)<.001 || abs(UV2.x-.7272)<.001;
					border=round_mat?vec2(UV2.x/1.01-length(UV)):lip;
				}
				rim=min(border.x,border.y);
				vec2 cartouche=abs(fract((p+vec2(0.,.13))/.29)-.5);
				float reed=abs(cartouche.x+cartouche.y-.42);
				float braid=(1.-smoothstep(.042,.073,reed))*smoothstep(.21,.26,rim)*(1.-smoothstep(.44,.49,rim));
				float edging=1.-smoothstep(.007,.019,abs(rim-.512));
				float runners=suite_type<0?smoothstep(.33,.71,min(UV2.x,UV2.y)):1.;
				c=mix(c,vec3(.24,.139,.058)*(.49+loop),(braid*.47+edging*.65)*(1.-far_)*runners);
				// A room-specific woven medallion inside the existing jacquard
				// selvedge. Centre the pair of cuts at the rug's centreline.
				if(suite_type>=0 && abs(point.y-.026)<.0002){
					vec2 centre=p+vec2(0.,.13);
					float ink=smoothstep(.005,.09,rim);
					float field=smoothstep(.541,.558,rim);
					float scale=(suite_type==6 || suite_type==5)?1.51:1.;
					vec2 weave_uv=centre*vec2(.86,.57)*scale;
					vec2 dx=dFdx(weave_uv),dy=dFdy(weave_uv);
					float facing=dot(n,arch_ray(VIEW_MATRIX*MODEL_MATRIX,VIEW));
					float choice=3.+mod(float(suite_type),3.);
					vec2 field_uv=centre*vec2(.505,.69);
					vec3 loom=patina_repeat(woven_art,choice,field_uv,length(fwidth(field_uv)));
					float field_yarn=dot(loom,vec3(.24,.65,.11));
					float edge_yarn=textureGrad(jacquard_diff,weave_uv*1.94+.37,dx*1.94,dy*1.94).g;
					float motif=mix(smoothstep(.025,.093,edge_yarn),smoothstep(.072,.273,field_yarn),field);
					float worn=.5+.5*vnoise2(centre*vec2(4.2,2.6));
					float density=(suite_type==0 || suite_type==2 || suite_type==7)?.84:.46;
					float pile_mask=ink*density*worn;
					vec3 light_wool=mix(c*1.95,vec3(.32,.208,.107),.41-.15*field);
					c=mix(c*.86,light_wool,pile_mask*motif*(1.-.48*braid)*(1.-field));
					c=mix(c,loom*(.381+.33*loop+.19*worn),field*(.42+.37*density));
					float hem=1.-smoothstep(.003,.008+length(fwidth(centre)),abs(rim-.555));
					c*=.92+.075*field+.24*hem;
					// Alternate cut-pile direction between the pattern and its ground.
					projection=mix(weave_uv*1.94+.37,projection,field);
					scanned=mix(scanned,textureGrad(jacquard_nor_gl,weave_uv*1.94+.37,dx*1.94,dy*1.94).rg,.64*(1.-field));
					pores+=(1.-field)*.31*(textureGrad(jacquard_rough,weave_uv*1.94+.37,dx*1.94,dy*1.94).r-.7);
					pores+=field*(.052-.124*motif);
					depth_scale=.52;
					bump+=.0013*motif*pile_mask-.0011*hem;
					glow=c*(.11+.24*motif)*(1.-clamp(facing,0.,1.))*(.65+.35*nap);
				}
			}
			rough=stool?.515-.12*smoothstep(.031,.181,edge):.867-.075*pile;
			if(rug && (suite_type==1 || suite_type==2) && abs(point.y-.026)<.0002 && length(VERTEX)<7.){
				vec3 tracks=chair_wear(point.xz,suite_type)*(1.-smoothstep(3.,7.,length(VERTEX)));
				c*=1.+.28*tracks.x-.13*tracks.y-.42*tracks.z;
				rough-=.22*tracks.x;
				depth_scale*=1.-.45*tracks.x;
				bump+=.0013*tracks.y-.0023*tracks.x-.0024*tracks.z;
			}
			bump+=micro*thread*.00014;
		}else if(finish==25){
			// Lime plaster follows the wall continuously across cut openings.
			vec2 tex=vec2(p.x,-p.y)*.795;
			vec3 lime=texture(white_plaster_02_d,tex).rgb;
			projection=tex;
			scanned=texture(white_plaster_02_n,tex).rg;
			pores=texture(white_plaster_02_r,tex).r-.906;
			depth_scale=.54;
			c*=.46+lime*vec3(2.04,2.28,2.86);
			float base=smoothstep(.04,.375,point.y);
			float head=smoothstep(.045,.31,3.62-point.y);
			float edge_shade=smoothstep(0.,.19,lip.x);
			c*=.61+.39*base*head*(.71+.29*edge_shade);
			if(UV2.y>1.67 && abs(n.y)<.1){
				float track=exp2(-3.78*abs(3.27-point.y))*edge_shade;
				float lower=exp2(-2.77*abs(.92-point.y));
				c*=vec3(.825,.726,.672)*(.84+.16*edge_shade);
				// Fitted plaster panels terminate at the actual jambs. A
				// continuous picture rail caps the upper reveal on each run.
				if(UV2.x>.46 && UV2.x<40.){
					float width=UV2.x*2./max(1.,round(UV2.x*2./1.94));
					float px=max(.0001,length(fwidth(UV)));
					float end=abs(fract((UV.x+UV2.x)/width+.5)-.5)*width;
					float field=min(end-.114,min(point.y-1.105,3.112-point.y));
					float bead=(1.-smoothstep(.006,.018+px,abs(field)))*.036/(.036+px);
					float recess=(1.-smoothstep(.005,.016+px,abs(field+.014)))*.025/(.025+px);
					float shadow=1.-smoothstep(.008,.058,abs(field+.019));
					float rail=1.-smoothstep(.011,.021+px,abs(point.y-3.243));
					float cap=1.-smoothstep(.004,.011+px,abs(point.y-3.261));
					float joint=(1.-smoothstep(.002,.006+px,end))*.012/(.012+px);
					c*=1.+.23*bead-.28*recess-.126*shadow-.21*joint-.31*rail+.26*cap;
					c*=1.-.086*smoothstep(.013,.041,field)-.22*(1.-smoothstep(.17,.92,point.y));
					bump+=.009*bead-.004*recess-.003*joint+.013*rail;
					finish_ao=1.-.24*shadow-.19*recess;
				}
				// Only suite partitions carry a physical lamp offset. The
				// door returns and passage faces retain their own wash.
				if(abs(n.x)>.99 && detail.x>.48 && detail.x<.50 && (2.*detail.y-1.)*n.x>-.5){
					vec3 wash=suite_wall_wash(detail.x,point.y,UV.x,UV2.x);
					glow+=c*wash*finish_ao;
				}else{
					glow+=c*vec3(1.,.566,.228)*(.85*track+.14*lower);
				}
			}
			rough=.79;
		}else if(suite_type==1 && finish==26 && abs(detail.x-.26)<.005 && abs(UV2.y-.0585)<.0001){
			supper_glaze(point.xy,UV,edge,detail.y,c,rough,finish_ao,bump);
			glow=skylight(r,1.5+rough*3.)*(.025+.142*glancing);
		}else{
			vec2 u=p*vec2(6.,3.);
			vec2 tile_id=floor(u+.5);
			vec2 margin=(.5-abs(u-tile_id))/vec2(6.,3.);
			float rim=min(margin.x,margin.y);
			float pitch=max(.0001,length(fwidth(p)));
			float grout=(1.-smoothstep(.001,.0025+.55*pitch,rim))*.008/(.008+pitch);
			float bevel=(1.-smoothstep(.001,.007+.45*pitch,rim))*.012/(.012+pitch);
			float firing=hash12(tile_id);
			vec3 glaze=mill_cut(p*1.73,hash22(tile_id));
			c*=.897+.204*firing;
			rough=.225+.085*firing;
			bump+=.00072*mill_finish(glaze,.84*(1.-grout),c,rough);
			c=mix(c,vec3(.126,.117,.105),grout);
			bump-=.0012*bevel+.0016*grout;
			rough=mix(rough,.79,grout);
			finish_ao=1.-.33*grout;
			glow=skylight(r,2.)*(.02+.08*glancing)*(1.-grout);
		}
		glow+=c*.047;
	}else if(finish==27){
		// Small chips are cut flush. Change reflection at aggregate
		// boundaries instead of embossing every fleck into the counter.
		projection=p*.52;
		scanned=texture(terrazzo_tiles_n,projection).rg;
		pores=texture(terrazzo_tiles_r,projection).r-.283;
		depth_scale=.59;
		vec3 chips=texture(terrazzo_tiles,projection).rgb;
		float stone=smoothstep(.19,.35,chips.r);
		c*=.186+chips*vec3(2.33,3.09,4.37);
		bump+=stone*.00011;
		rough=.527-.163*stone+.09*(vnoise2(p*4.2)-.5);
		// Each room plan orders its own counter stock. Keep the saw cut
		// continuous across sink returns and the two halves of a desk.
		vec4 fleck=quarry_cut(3.+mod(float(suite_type+1),3.),p*.84,length(fwidth(p))*.84);
		c*=1.+.64*fleck.rgb;
		rough-=.126*fleck.a;
		bump+=.00035*fleck.a;
		if(patina_maps && length(VERTEX)<9.){
			float px=length(fwidth(p));
			float score=hairline_mask(p*.84,px);
			float acid=0.;
			if(suite_type==7 && n.y>.96 && abs(point.y-.763)<.002){
				vec2 q=point.xz-vec2(sign(point.x)*1.59,-.39);
				acid=cup_foot(q-vec2(-.226,.319),.051,2.17,px);
				acid+=cup_foot(q-vec2(.177,-.312),.048,1.27,px);
			}
			float flakes=0.;
			if(UV2.y>999. && suite_type>=0){
				// The turned shoulder shares a damage mask with its mesh.
				float aggregate=vnoise2(UV*vec2(273.,342.));
				flakes=smoothstep(.03,.53,detail.y*(.53+aggregate));
				c=mix(c,mix(vec3(.102,.048,.019),vec3(.441,.269,.134),aggregate),.78*flakes);
				float patina=1.-smoothstep(.001,.006,abs(UV.y+.048));
				c*=1.-patina*(.24+.33*aggregate);
				finish_ao*=1.-.34*patina-.22*flakes;
			}
			rough+=.16*score+.27*flakes+.2*acid;
			c*=1.-.082*score-.21*acid;
			bump-=.00022*score+.0015*flakes;
		}
		if(suite_type==2 && point.y<.57){
			// Honed, handled stone, with one broken condensation mark
			// from a previous cup. It stays on the stone after pickup.
			c=mix(c,vec3(lum*.765),.33);
			if(n.y>.96 && abs(point.y-.47)<.002){
				vec2 mark=p-vec2(-.321,.837);
				float damp=1.-smoothstep(.001,.005,abs(length(mark)-.054));
				damp*=smoothstep(.32,.76,vnoise2(p*47.))*micro_fade;
				rough-=.19*damp;
				c*=1.-.22*damp;
				if(cup_ring.z>0.){
					vec2 rel=point.xz-cup_ring.xy;
					float wet=cup_ring.w;
					float mottling=vnoise2(rel*vec2(174.,146.));
					float radius=length(rel)+.0024*(mottling-.5);
					float lip_dist=abs(radius-cup_ring.z);
					float trace=(1.-smoothstep(.001,.004+wet*.003,lip_dist))*micro_fade;
					float edge=trace*smoothstep(.19,.54,mottling);
					float film=(1.-smoothstep(.031,.055,radius))*wet*mottling;
					c=mix(c,c*vec3(.83,.72,.56),edge);
					c*=1.-.23*wet*trace-.21*film;
					rough=mix(rough,.16,clamp(trace*wet+film,0.,1.));
					bump+=.00032*trace*wet;
				}
			}
		}
		if(n.y>.99 && ((suite_type==2 && point.y<.57) || (suite_type==5 && abs(point.y-.912)<.002))){
			// Waterjet-cut edge band on the round tables, matching the
			// metal lip below. The lamp base sits directly on the slab.
			float px=max(.0001,length(fwidth(UV)));
			float dist=length(UV);
			float border=UV2.x/1.01-dist;
			float band=1.-smoothstep(.002,.005+px,abs(border-.047));
			float edge_cut=1.-smoothstep(.002,.007+px,abs(border-.029));
			float rim=1.-smoothstep(.023,.029,border);
			c*=1.-.28*rim-.49*edge_cut;
			c=mix(c,vec3(.32,.167,.059),band*.79);
			bump-=.0018*edge_cut;
			rough-=.18*band;
			if(suite_type==5)c*=.31+.69*smoothstep(.203,.31,dist);
		}
		metal=0.;
		glow=c*.069+skylight(r,3.6)*(.016+glancing*.087);
	}else if(finish==21){
		// Matched oak panels. A setback, a brushed cap and a recessed
		// plinth use the same return on both sides of a partition.
		vec2 tex=p*vec2(.81,.49);
		projection=tex;
		vec3 grain_c=texture(wood_table_001,tex).rgb;
		scanned=texture(wood_table_001_n,tex).rg;
		pores=texture(wood_table_001_r,tex).r-.235;
		depth_scale=1.41;
		float width=UV2.x*2./max(1.,round(UV2.x*2./.624));
		float along=UV.x+UV2.x;
		float pitch=max(.0001,fwidth(along));
		float joint=abs(fract(along/width+.5)-.5)*width;
		float cut=(1.-smoothstep(.001,.003+pitch*.6,joint))*.009/(.009+pitch);
		float top=1.-smoothstep(.006,.011,lip.y);
		float skirt=1.-smoothstep(.108,.112,point.y);
		float seam=(1.-smoothstep(.003,.009,abs(point.y-.123)));
		c*=vec3(.197,.211,.19)+grain_c*vec3(4.9,13.4,22.);
		c*=.9+.12*hash12(vec2(floor(along/width),.64));
		c=mix(c,vec3(.025,.024,.023),skirt);
		c=mix(c,vec3(.28,.177,.081),top);
		c*=1.-.78*max(seam,cut);
		if(abs(n.y)<.05 && UV2.x>.43 && UV2.y>.32){
			// Narrow oak mouldings above the kick, with a rubbed highlight
			// on the inside return. The top is under the bronze chair rail.
			float inset=min(joint-.047,min(point.y-.204,.84-point.y));
			float bevel=1.-smoothstep(.003,.016+pitch,abs(inset));
			float groove=1.-smoothstep(.002,.011+pitch,abs(inset+.013));
			float shelf=1.-smoothstep(.011,.072,.92-point.y);
			c*=1.+.46*bevel-.48*groove-.18*smoothstep(.011,.028,inset)-.39*shelf;
			bump+=.005*bevel-.005*groove;
		}else if(n.y<-.93 && suite_type>=0){
			float slot=abs(fract(UV.x/.093+.5)-.5)*.093;
			float gap=(1.-smoothstep(.003,.007+pitch,slot))*smoothstep(.061,.074,edge);
			c*=1.54-.97*gap;
			bump-=.007*gap;
		}
		bump-=.0024*(cut+seam);
		rough=.51-top*.18+.23*cut+.25*seam-.85*(grain_c.r-.05);
		finish_ao=1.-.53*max(seam,cut);
		metal=top*.89+skirt*.13;
		glow=c*.11;
	}else if(finish==28){
		// Gypsum panel joints are centred and fade below a pixel.
		vec2 tex=p*.67;
		vec3 lime=texture(white_plaster_02_d,tex).rgb;
		scanned=texture(white_plaster_02_n,tex).rg;
		pores=texture(white_plaster_02_r,tex).r-.906;
		depth_scale=.31;
		vec2 span=2.*UV2;
		vec2 size=span/max(vec2(1.),round(span/vec2(1.23,2.39)));
		vec2 seam=abs(fract((UV+UV2)/size+.5)-.5)*size;
		float px=max(.0001,length(fwidth(p)));
		float gasket=(1.-smoothstep(.001,.004+px*.47,min(seam.x,seam.y)))*.015/(.015+px);
		float line=min(seam.x,seam.y);
		float rolled=1.-smoothstep(.004,.017+px,abs(line-.016));
		float join=1.-smoothstep(.003,.015+px,line);
		float panel=hash12(floor((UV+UV2)/size));
		// Small recessed fixings in the metal strips at panel corners.
		float bolt=1.-smoothstep(.005,.009+px,length(seam-vec2(.034)));
		bolt*=1.-smoothstep(.006,.021,px);
		c*=(.956+.087*panel)*(1.-.23*join+.096*rolled-.44*bolt);
		bump+=.0019*rolled-.003*join-.0033*bolt;
		float cove=1.-smoothstep(.012,.43,edge);
		float reveal=1.-smoothstep(.038,.047,edge);
		c*=(.66+lime*vec3(1.22,1.41,1.65))*(1.-.73*gasket)*(1.-.83*reveal);
		bump-=gasket*.0025+reveal*.004;
		rough=.78;
		vec3 facing=mill_cut(p*.69,hash22(floor((UV+UV2)/size)));
		bump+=.00051*mill_finish(facing,.68*(1.-gasket)*(1.-reveal),c,rough);
		metal=.008;
		// Light returned by the perimeter tray, strongest beside the slots.
		float strip=abs(lip.x-.44);
		float fill=exp2(-strip*3.6)*smoothstep(.14,.57,lip.y);
		c*=vec3(.77,.66,.57)*(.71+.29*smoothstep(.21,.95,edge));
		glow=c*(vec3(.079)+vec3(1.,.62,.29)*(.43*cove+.91*fill));
	}else if(finish==29 || finish==30){
		bool wood=finish==29;
		vec2 tex=p*(wood?.278:.34);
		vec3 stone=wood?texture(herringbone_parquet_d,tex).rgb:texture(marble_01_d,tex).rgb;
		scanned=wood?texture(herringbone_parquet_n,tex).rg:texture(marble_01_n,tex).rg;
		pores=wood?texture(herringbone_parquet_r,tex).r-.101:texture(marble_01_r,tex).r-.51;
		depth_scale=wood?1.23:.78;
		if(!wood) scanned+=vec2(.01,.012);
		float polish=vnoise2(p*vec2(1.27,2.38))-.5;
		pores*=wood?1.73:1.46;
		c*=wood?.14+stone*vec3(2.43,3.48,4.71):.106+stone*vec3(1.76,2.12,3.34);
		rough=wood?.515+.193*polish-.42*(stone.r-.295):.41+.143*polish-.21*(stone.r-.443);
		metal=0.;
		if(wood)c*=vec3(.845,.888,.965);
		// Mitred border and inlaid pinstripe, only on the floating inserts.
		if(n.y>.9 && point.y>.002 && point.y<.019){
			float rim=1.-smoothstep(.122,.129,edge);
			float band=1.-smoothstep(.002,.007,abs(edge-.117));
			c=mix(c*(1.-rim*.44),vec3(.39,.223,.081),band);
			bump+=.00084*band;
			metal+=band*.84;
			rough-=.167*band;
		}
		glow=c*.062+skylight(r,4.1)*(.01+glancing*.057);
	}else if(finish==31){
		vec2 tile=abs(n.y)>.6?vec2(1.61,1.01):vec2(1.26,3.8);
		Mineral m=stone_face(p+vec2(.17,.08),tile,c,.95);
		c=m.base*.62;
		bump+=m.relief;
		metal=m.metal;
		rough=m.polish;
		vec2 block=floor((p+vec2(.17,.08))/tile);
		vec4 fleck=quarry_cut(6.+floor(hash12(block)*3.),p*.57+hash22(block),length(fwidth(p))*.57);
		c*=1.+.55*fleck.rgb;
		bump+=.00071*fleck.a;
		rough-=.123*fleck.a;
		// The boulevard's long stone runs are exposed to foot traffic.
		// Honed lanes, darker expansion joints and porous edges age apart.
		if(UV2.x>15. && n.y>.5 && UV2.x<120.){
			float tread=1.-smoothstep(.15,.79,abs(UV.y)/max(.25,UV2.y));
			float track=vnoise2(p*vec2(.76,3.81));
			float dirt=(1.-smoothstep(.004,.073,lip.y))*(.21+.69*track);
			c*=.87+.23*track-.37*dirt;
			rough=clamp(rough+.217-.09*tread+.133*dirt,.43,.92);
			// Top of the boulevard slabs. UV.x follows the long run so
			// the saw cuts stay square to the kerb even on a tilted facet.
			vec2 metres=vec2(UV.x,UV.y);
			vec2 pitch=vec2(1.61,1.01);
			vec2 tile_id=floor(metres/pitch+.5);
			vec2 dist=abs(fract(metres/pitch+.5)-.5);
			vec2 inset=(.5-dist)*pitch;
			float footprint=max(.0001,length(fwidth(metres)));
			float seam=min(inset.x,inset.y);
			float fine=1.-smoothstep(.018,.14,footprint);
			float cut=(1.-smoothstep(.002,.007+footprint*.55,seam))*.026/(.026+footprint);
			float bevel=(1.-smoothstep(.006,.027+footprint,seam))*fine;
			float mottling=texture(terrazzo_tiles_r,p*.47).r;
			float grit=bevel*smoothstep(.18,.81,track+.34*mottling);
			float hue=hash12(tile_id+24.1);
			c*=mix(vec3(.85,.91,.97),vec3(1.12,1.06,.99),hue)*(1.-.52*cut-.18*grit);
			rough+=.18*grit+.08*(hue-.5)-.079*track*tread;
			bump-=.005*cut+.0028*bevel;
			finish_ao=clamp(1.-.54*dirt-.49*cut-.18*grit,.18,1.);
			if(street_region>=2){
				// Work in the paving chart, not a global horizontal plane.
				// Water settles at joints, grit is pushed out of the footpath.
				float band=abs(UV.y)+.24*(track-.5)+.064*fleck.a;
				float edge_zone=smoothstep(.54,.94,band/max(.25,UV2.y));
				float heel=1.-smoothstep(.062,.36,abs(band-.27));
				float basin=smoothstep(.41,.64,vnoise2(p*vec2(.39,1.7))+.11*track);
				float wet=(.13+.61*basin)*(.23+.64*edge_zone+.25*heel);
				c*=1.-.31*wet-.126*heel;
				rough=mix(rough,.29,wet);
				if(street_region==6){
					// Avoid repeated stripes down the five stone panels.
					// The plough covers the whole walk, leaving the outer
					// curb and scattered patches in the joints unswept.
					float walk_d=abs(point.z-640.);
					float kerb=smoothstep(6.45,8.17,walk_d);
					float wind=vnoise2(point.xz*vec2(.16,.73));
					float sheltered=mix(.35*edge_zone,kerb,1.-smoothstep(8.37,9.,walk_d));
					float pack=smoothstep(.4,.97,.66*sheltered+.26*basin+.23*track+.13*fleck.a+.73*(wind-.32));
					c=mix(c,vec3(.47,.57,.685)*(.78+.28*track+.23*fleck.a),pack*.89);
					rough=mix(rough,.79,pack);
					bump+=pack*(.009+.012*track);
				}
			}
		}
		glow=c*(abs(n.y)>.6?.077:.123)+skylight(r,2.4+rough*3.3)*(.011+.078*glancing);
		scanned=texture(white_plaster_02_n,p*.73).rg-vec2(.008,.007);
		depth_scale=.37;
		pores=texture(white_plaster_02_r,p*.73).r-.907;
		if(UV2.x>15. && UV2.x<120. && n.y>.5){
			scanned=mix(scanned,texture(terrazzo_tiles_n,p*.47).rg,.65);
			depth_scale=.84;
			pores=clamp(pores*1.47,-.091,.083);
		}
	}else if(finish==6){
		c=vec3(.014,.036,.049);
		metal=0.;
		float dust=(1.-smoothstep(.0,.134,edge))*(.14+.82*vnoise2(p*vec2(12.,3.)));
		rough=.127+.23*dust;
		glow=skylight(r,1.31+far_*2.7+dust)*vec3(.46,.66,.74)*(.74+glancing)+vec3(.038,.034,.03)*dust;
	}else if(finish==1 || finish==2){
		glow=led_lens(c*min(2.4,detail.z*12.),UV,UV2,pixel_span*.71,dot(NORMAL,VIEW),paint.g);
		c*=.24;
		metal=.25;
		rough=.33;
	}else if(finish==13 && abs(UV2.x-981.)<.125){
		// The two instruments share a calibration strip but use separate feeds.
		vec2 lcd=vec2(UV.x,(.003+.994*UV.y+round(UV2.y))*.5);
		vec3 plate=texture(optical_bench,lcd).rgb;
		float border=min(min(UV.x,1.-UV.x)*1.43,min(UV.y,1.-UV.y)*.77);
		float seal=smoothstep(0.,.012,border);
		float smear=vnoise2(UV*vec2(10.,29.));
		c=vec3(.007,.013,.017)*seal;
		rough=.17+.061*smear;
		metal=0.;
		glow=plate*(.83+.09*seal)*(1.-.23*glancing);
		glow+=skylight(r,2.3+smear)*vec3(.053,.073,.093)*(.58+glancing);
	}else if(finish==13 || paint.g>paint.r*1.24 && paint.g>paint.b*1.17){
		metal=.016;
		rough=.73;
		c*=.82;
		glow=c*.18;
	}else{
		// Brushed stainless steel, anodised reveals and champagne edge caps.
		float bare=smoothstep(.37,.56,detail.y);
		float oxide=vnoise2(p*4.24);
		float abrasion=roll*micro_fade*smoothstep(.38,.83,oxide+grain*.48);
		metal=mix(bare*.942,.93,abrasion*.55);
		c=mix(c,vec3(lum),bare*.14);
		c=mix(c,vec3(.412,.373,.314),abrasion*.22);
		c*=.91+oxide*.16;
		float key=clamp((lum+.13)*1.37,.21,1.);
		rough=clamp(detail.x+.069-.108*bare+(oxide-.5)*.19+grain*.21*micro_fade-.121*abrasion,.19,.76);
		bump+=grain*.00039*micro_fade*(.33+.67*bare);
		// Painted shopfascias, lintels and cabinet fronts. Keep the
		// finish on the larger faces, off the prints and polished fittings.
		if(finish==0 && UV2.x<160. && max(UV2.x,UV2.y)>.21 && bare<.99 && far_<1.){
			vec3 paint_cut=mill_cut(p*.86,hash22(UV2));
			bump+=.00048*mill_finish(paint_cut,.83*(1.-bare)*(1.-far_),c,rough);
		}
		if(building_envelope && (finish==32 || finish==0) && max(UV2.x,UV2.y)>.14 && UV2.x<160.){
			vec3 m=point*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
			vec2 face_m=local_chart(m,n);
			vec4 zinc=folded_sheet(face_m,dFdx(face_m),dFdy(face_m),paint.r);
			c*=mix(vec3(1.),zinc.rgb,.82);
			bump+=.003*(zinc.a-.35);
			rough+=clamp((.34-zinc.a)*.74,-.116,.21);
			metal*=smoothstep(.06,.26,zinc.a);
			finish_ao*=1.-.36*(1.-smoothstep(.032,.32,zinc.a));
		}
		if(patina_maps && finish==32 && length(VERTEX)<6. && (bare>.14 || detail.y>.22)){
			float grip=step(UV2.y,.035)*step(.33,point.y)*step(point.y,1.39);
			float contact=grip*(.45+.5*max(0.,n.z));
			handled_metal(p,point,edge,contact,bare,c,rough,metal,bump);
		}
		vec3 refl=skylight(r,1.47+rough*5.1+far_*1.35);
		glow=refl*(.014+.131*bare*key+glancing*.082)*mix(vec3(1.),paint,.44*bare);
		glow+=c*.086;
	}
	bool archive=abs(UV2.x-980.)<.125;
	if(finish==0 && (is_print(UV2)||archive)){
		if(archive){
			// Five spine strips on the left, one portrait inlay on the right.
			vec2 extent=UV2.y>4.5?vec2(512.,1024.):vec2(1024.,204.);
			vec2 offset=UV2.y>4.5?vec2(1024.,0.):vec2(0.,204.*round(UV2.y));
			vec2 pad=clamp(1.2*fwidth(UV),vec2(.012),vec2(.09));
			vec2 p=(offset+clamp(UV,pad,1.-pad)*extent)/vec2(1536.,1024.);
			c=textureGrad(shelf_art,p,dFdx(UV)*extent/vec2(1536.,1024.),dFdy(UV)*extent/vec2(1536.,1024.)).rgb;
		}else{
			c=print_colour(UV);
		}
		vec3 ink_layer=ink_finish(c);
		metal=ink_layer.x;
		rough=ink_layer.y;
		finish_ao=1.;
		glow=vec3(0.);
		depth_scale=0.;
		bump=ink_layer.z;
	}
	// No interior seams on laid floors, upholstery, glass or print.
	if(pixel_span<.047){
		int edge_type=0;
		if(finish==23 || finish==21)edge_type=CUT_WOOD;
		else if(finish==27 || finish==3 || finish==4 || finish==5)edge_type=CUT_STONE;
		else if(finish==32 || finish==0)edge_type=CUT_ALLOY;
		if(edge_type>0)bump+=edge_finish(point,lip,UV2,pixel_span,edge_type,.85,c,rough);
	}
	NORMAL=bump_dd(VERTEX,NORMAL,bump,1.-far_);
	NORMAL=relief_normal(VERTEX,NORMAL,projection,scanned,depth_scale*(1.-far_));
	// Contact under the desk and occupied bay. Only the interior floor
	// carries the plan index in the spare material channel.
	if(n.y>.95 && abs(point.y-.0075)<.0003 && (finish==22 || finish==31 || finish==4 || finish==29 || finish==30)){
		int plan=int(round(detail.y*10.))-1;
		vec2 q=point.xz;
		vec2 centre=plan==0?vec2(1.86,-4.19):(plan==1?vec2(1.56,-4.87):(plan==2?vec2(2.48,-4.104):(plan==3?vec2(2.51,-4.057):vec2(1.19,-4.63))));
		vec2 radius=plan==0?vec2(.93,1.21):(plan==1?vec2(1.26,.45):(plan==4?vec2(.472,.43):vec2(.45,1.12)));
		float d=length(max(abs(q-centre)-radius,vec2(0.)));
		d=min(d,length(max(abs(q-vec2(-6.05,-3.65))-vec2(1.17,.51),vec2(0.))));
		if(plan==3)d=min(d,length(max(abs(q-vec2(1.24,-4.26))-.27,vec2(0.))));
		if(plan==4)d=min(d,length(max(abs(q-vec2(2.787,-4.01))-vec2(.21,1.2),vec2(0.))));
		if(plan==1 || plan==2)d=min(d,length(q-(plan==1?vec2(1.56,-3.48):vec2(.895,-4.104)))-.32);
		d=min(d,min(3.084-q.x,q.y+5.51));
		float occ=.47+.53*smoothstep(-.051,.326,d);
		c*=occ;
		glow*=occ;
	}
	// Local ambient contact under the low furniture on the suite rug.
	if(finish==24 && n.y>.94 && abs(point.y-.026)<.0002){
		int use_id=int(round(detail.y*16.))-1;
		vec2 q=point.xz;
		float d=10.;
		if(use_id==0) d=length(max(abs(q-vec2(0.,-.93))-vec2(1.14,1.29),vec2(0.)));
		else if(use_id==1) d=min(length(max(abs(q-vec2(0.,.48))-vec2(1.29,.47),vec2(0.))),length(abs(q-vec2(0.,.48))-vec2(.82,.98))-.28);
		else if(use_id==2){
			d=length(max(abs(q-vec2(0.,-.75))-vec2(1.06,.39),vec2(0.)))-.064;
			d=min(d,length(q-vec2(-.51,.755))-.43);
			d=min(d,length(q-vec2(1.715,-.75))-.23);
			d=min(d,length(q-vec2(1.91,.67))-.416);
			d=min(d,length(q-vec2(-2.61,-.63))-.245);
		}
		else if(use_id==3) d=length(vec2(abs(q.x)-.995,q.y-.25))-.28;
		else if(use_id==4)d=abs(abs(q.x)-2.13)-.64;
		else if(use_id==6)d=length(max(abs(vec2(abs(q.x)-1.62,q.y+.32))-vec2(1.,.31),vec2(0.)));
		else if(use_id==7)d=length(vec2(abs(q.x)-1.59,q.y+.39))-.39;
		else if(use_id==5){
			d=length(q-vec2(0.,-.26))-.748;
			vec2 chair=abs(q-vec2(1.97,.026));
			d=min(d,length(chair-vec2(.24))-.02);
		}
		else d=length(q-vec2(0.,-.54))-.89;
		float contact=.22+.37*smoothstep(-.1,.11,d)+.41*smoothstep(-.06,.58,d);
		c*=contact;
		glow*=contact;
	}
	if(n.y>.94 && abs(point.y-.0175)<.0003 && (finish==29 || finish==22 || finish==30)){
		// Corner pots extend onto the wood beyond the woven border.
		float rim=min(3.38-abs(point.x),2.635-abs(point.z));
		float border=.62+.38*smoothstep(0.,.45,rim);
		if(suite_type==2)border*=.28+.72*smoothstep(.202,.453,length(point.xz-vec2(-2.61,-.63)));
		if(suite_type==0)border*=.28+.72*smoothstep(.202,.453,length(point.xz-vec2(-2.8,.8)));
		c*=border;
		glow*=border;
	}
	if(suite_type>=0 && finish!=10 && finish!=12){
		float pool=lantern_light(pendant_a,point,n)+lantern_light(pendant_b,point,n);
		float strip=length(point.yz-vec2(3.405,-.27));
		pool+=.61*exp2(-3.5*strip);
		// Shelf undersides are recessed from the lamp by 3.8 cm.
		if((suite_type==2 || suite_type==6) && point.z< -1.94 && point.y<2.56 && point.y>.23){
			float top=mod(.202-point.y,.465);
			float under=exp2(-8.3*top)*smoothstep(-2.31,-2.05,point.z)*smoothstep(.0,.049,top);
			pool+=under*(.53+max(n.z,0.)*1.22);
			c*=.76+.24*smoothstep(.0,.28,.465-top)*smoothstep(.0,.034,top);
		}
		float access=1.;
		if(use_suite_field){
			vec4 probe=suite_probe(point,n);
			access=smoothstep(.04,.99,probe.a);
			// Reduce broad fill under furniture. Keep the live key and
			// existing close-contact shadows rather than baking them in.
			finish_ao*=.54+.46*access;
			glow*=.34+.66*access;
			glow+=suite_return(probe,c,metal,n)*finish_ao;
		}
		glow+=room_scatter(point,n,c*(1.-metal))*finish_ao;
		glow+=c*(1.-.57*metal)*suite_tint*pool*(.08+.92*access);
		if((finish==32 || finish==7 || finish==27 || finish==23) && length(VERTEX)<10.){
			vec3 mirror=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
			float lobe=.012+.69*rough*rough;
			float sparkle=track_reflection(point,mirror,lobe);
			sparkle+=shade_reflection(point,mirror,lobe,pendant_a)
				+shade_reflection(point,mirror,lobe,pendant_b);
			vec3 f0=mix(vec3(.04),c,metal);
			vec3 spec=mix(f0,vec3(1.),arch_fresnel(dot(NORMAL,VIEW)));
			glow+=spec*suite_tint*sparkle*finish_ao*(1.-smoothstep(5.,10.,length(VERTEX)))*1.36*(.2+.8*access);
			if(room_capture){
				float blur=clamp(1.+rough*5.2,1.,5.);
				glow+=spec*precinct(suite_ray(point,mirror),blur)*finish_ao*(.45+.43*access);
			}
		}
	}
	AO=finish_ao;
	AO_LIGHT_AFFECT=.32;
	SPECULAR=liquid ? .36 : ((finish==24 || finish==14)?.27:.46);
	ALBEDO=c;
	METALLIC=metal;
	ROUGHNESS=filtered_roughness(clamp(rough+pores*(1.-far_)*.94,.08,1.),NORMAL);
	EMISSION=glow;
}
