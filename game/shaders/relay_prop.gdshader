shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/prop_print.gdshaderinc"
#include "res://shaders/relay_readout.gdshaderinc"
#include "res://shaders/relay_diode.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#define STATION_FITTINGS
#include "res://shaders/relay_prop.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/edge_finish.gdshaderinc"
#include "res://shaders/relay_sheetmetal.gdshaderinc"
#include "res://shaders/relay_lightbox.gdshaderinc"
#include "res://shaders/prop_surfaces.gdshaderinc"
#include "res://shaders/vessel_surface.gdshaderinc"
#include "res://shaders/prop_bottle.gdshaderinc"
#include "res://shaders/task_lighting.gdshaderinc"
#include "res://shaders/relay_suite_light.gdshaderinc"
#include "res://shaders/strip_return.gdshaderinc"
#include "res://shaders/room_scatter.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
#include "res://shaders/kestrel_service.gdshaderinc"
#include "res://shaders/relay_train_finish.gdshaderinc"
uniform sampler2D wood_table_001_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_table_001_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_table_001_r : repeat_enable, filter_linear_mipmap;
uniform float air = 0.;                  // 1 on the trade canyon's street
uniform vec4 lamps[8];                   // the group's own lamps: place in the model, reach in metres
uniform vec3 lamp_c[8];                  // and colour times strength
uniform int lamp_n = 0;
uniform bool annex_panel = false;
uniform float lamp_soft = .10;           // how quickly a lamp falls off: small for floodlights
varying vec3 facing;
varying flat vec4 mine;                  // per instance: tint, and whether to use it
varying vec3 local;
void vertex(){
	mine=INSTANCE_CUSTOM;
	PROP_PAINT(fract(sin(dot(MODEL_MATRIX[3].xyz,vec3(1.7,9.2,3.1)))*43.7));
	if(service_kit>0)seed=hash11(float(INSTANCE_ID)+.317);
	if(train_lot>=0. && train_lot<100.)seed=hash11(train_lot+.712);
	prop_motion(kind,CUSTOM0.z,VERTEX,NORMAL,UV2,seed);
	// Vesper market curtain. Pin the top, carry the wave along the
	// lower hem, then use the ordinary linen response for both sides.
	if(kind==0 && UV2.x==-14.){
		float phase=dot(mod(MODEL_MATRIX[3].xz,vec2(192.)),vec2(.51,.74))+VERTEX.x*2.2;
		float gust=.015*sin(TIME*1.66+phase)+.007*sin(TIME*2.51-phase*.42+VERTEX.y*5.);
		VERTEX.zy+=UV2.y*UV2.y*vec2(gust,.34*gust);
		UV2=vec2(999.,996.);
	}
	local=VERTEX;
	facing=NORMAL;
}
void fragment(){
	Finish f=prop_finish(UV,UV2,clamp(dot(NORMAL,VIEW),0.,1.),mine.rgb,mine.a);
	// Roll highlights over a milled lip without subdividing every fitting.
	vec2 remain=UV2-abs(UV);
	float px=length(fwidth(at));
	float fine=1.-smoothstep(.01,.085,px);
	if(kind==3 && abs(UV2.y-777.)<.1){
		vec2 q=UV*4.;
		vec3 face;
		if(annex_panel){
			float id=dot(floor(q),vec2(1.,4.));
			vec2 local_uv=clamp(fract(q),vec2(.005),vec2(.995));
			vec2 atlas=(vec2(mod(id,2.),floor(id*.5))+local_uv)/vec2(2.,4.);
			face=textureLod(panel_faces,atlas,0.).rgb;
			face*=.72+.28*clamp(dot(NORMAL,VIEW),0.,1.);
		}else{
			face=relay_readout(floor(q),fract(q),dFdx(q),dFdy(q),clamp(dot(NORMAL,VIEW),0.,1.),seed);
		}
		f.glow=face*1.44;
		f.albedo=vec3(.005,.009,.011)+.048*face;
		f.rough=.212;
		f.metal=.058;
		f.ao=1.;
	}
	if(kind==31){
		float x=abs(UV.x);
		float midrib=1.-smoothstep(.009,.042,x);
		float vein=abs(fract((UV.y-.15*x+.056*x*x)*15.)-.5);
		float strand=(1.-smoothstep(.017,.077,vein))*fine*(1.-x);
		f.albedo*=vec3(.94,1.08,.85)*(1.+.66*midrib+.41*strand);
		f.albedo*=.88+.31*UV.y-.11*x;
		f.rough=.48+.14*x-.1*midrib;
	}
	float edge=min(remain.x,remain.y);
	float size=min(UV2.x,UV2.y);
	float bevel=min(.014,max(.001,size*.19));
	float chamfer=clamp(1.-edge/bevel,0.,1.);
	float machining=vnoise2(UV*vec2(13.,129.));
	float brush=(machining-.5)*.00037*f.metal;
	float pressing=0.;
	if(kind==13){
		// Works and market sheets both contain 512 x 256 cells.
		vec2 texel=UV*vec2(textureSize(art,0));
		float pitch=max(length(dFdx(texel)),length(dFdy(texel)));
		vec2 cover=fract(texel/vec2(512.,256.));
		float front=clamp(dot(NORMAL,VIEW),0.,1.);
		vec3 lens=lightbox_finish(cover,pitch,front);
		// Condensate crosses letters and background in one continuous layer.
		float haze=vnoise2(cover*vec2(16.,5.)+floor(texel/vec2(512.,256.)));
		float veil=smoothstep(.17,.89,haze)*(.065+.28*smoothstep(.69,1.,cover.y));
		float streak=(vnoise2(cover*vec2(152.,7.))-.5)*(1.-smoothstep(.74,3.,pitch));
		float glass=clamp(veil*(1.+.74*streak)+.085*lens.z,0.,.52);
		f.albedo=mix(f.albedo+vec3(.009,.014,.018)+glass*vec3(.081,.077,.069),vec3(.028,.034,.043),lens.y)+vec3(.20,.23,.25)*lens.z;
		f.glow*=lens.x*(.69+.24*smoothstep(.05,.95,front))*(1.-glass*.47);
		f.metal=max(lens.y,lens.z)*.64;
		f.rough=.223+.34*glass+.16*lens.y-.08*lens.z;
	}else if((kind==1 || kind==2 || kind==5 || kind==11) && size>.001 && max(UV2.x,UV2.y)<500.){
		// Keep the existing flash, chase and pulse modulation on emergency
		// guides. A rod or a turned lens uses a different chart.
		float ndv=clamp(dot(NORMAL,VIEW),0.,1.);
		vec2 glass=relay_diffuser(UV,UV2,fwidth(UV),ndv);
		float narrow=smoothstep(3.,8.,max(UV2.x,UV2.y)/size);
		f.glow*=glass.x*mix(1.,.56+.44*ndv,narrow);
		f.albedo*=1.-.53*narrow;
		f.albedo=mix(f.albedo,vec3(.041,.047,.055),glass.y);
		f.rough=.32+.21*glass.y;
	}else if((kind==1 || kind==2 || kind==11) && UV2.x>990.){
		float mu=clamp(dot(NORMAL,VIEW),0.,1.);
		float range_px=max(.0001,length(fwidth(UV)));
		float ripple=.086*cos(UV.x*170.)*(1.-smoothstep(.004,.019,range_px));
		float ends=smoothstep(-.31*range_px,.012+range_px,UV2.y-abs(UV.y));
		f.glow*=(.44+.68*mu+ripple)*(.25+.75*ends);
		f.albedo*=.31;
	}
	// Use metre UVs even after rotation. A rod's axial coordinate runs
	// along V. The scan also has its fibres along V.
	vec2 chart=UV*.47;
	vec2 sample_n=vec2(.5);
	float strength=0.;
	bool liquid=(kind==0 || kind==1) && is_drink(UV2);
	if(liquid){
		f.albedo=pow(paint_,vec3(2.2));
		if(int(UV2.x)==972) f.albedo=rosetta(UV,px);
		vessel_surface(UV,UV2,seed,VERTEX,VIEW,NORMAL,f.albedo,f.rough);
		f.ao=1.;
		f.metal=0.;
	}else if(kind==0 && abs(UV2.x-999.)<.1 && UV2.y>986.9 && UV2.y<996.1){
		surface_detail(int(UV2.y+.5),UV,px,at,f,chart,sample_n,strength,pressing);
	}else if(kind==0 && abs(UV2.x+13.)<.01){
		if(UV2.y>4.5){
			grill_return(at,normalize(facing),TIME,f);
		}else if(UV2.y>3.5){
			charcoal(UV,at,px,TIME,f,pressing);
		}else if(UV2.y>2.5){
			wood_coal(UV,UV2.y>3.1,at,px,TIME,f,pressing);
		}else if(UV2.y>1.5){
			kiln_lining(at,px,TIME,f,pressing);
		}else{
			f.albedo=rosetta(UV,px);
			f.rough=.228;
			pressing=.000035*vnoise2(UV*900.);
		}
	}else if(kind==0 && abs(UV2.x+12.)<.01){
		// A single picture spans the four cloth drops. Select one of four
		// designs per fixture without duplicating the shop mesh or material.
		float row=4.*round(UV2.y)+round(mine.r*3.);
		vec2 scale=vec2(1024.,170.)/vec2(3072.,2048.);
		vec2 pad=clamp(fwidth(UV)*1.25,vec2(.004,.014),vec2(.068));
		vec2 p=vec2(2./3.,row*scale.y)+clamp(UV,pad,1.-pad)*scale;
		f.albedo=textureGrad(shop_print,p,dFdx(UV)*scale,dFdy(UV)*scale).rgb;
		f.rough=.74;
		f.metal=0.;
		f.ao=.93;
		chart=UV*vec2(3.4,.89);
		sample_n=texture(rough_linen_n,chart).rg;
		strength=.31*fine;
	}else if(kind==0 && abs(UV2.x+11.)<.01){
		// The inverted UV2.y flags fired glaze. Sample away from the
		// edges of the cell to protect the linework at oblique angles.
		float cell=abs(UV2.y+11.)<.01?floor(UV.x*4.)+4.*floor(UV.y*4.):1.;
		float grid=cell==1. && UV2.y<0.?8.:4.;
		vec2 cell_mid=(floor(UV*grid)+.5)/grid;
		vec2 span=vec2(.5/grid-.002)-min(vec2(.216/grid),fwidth(UV));
		vec2 st=cell_mid+clamp(UV-cell_mid,-span,span);
		vec2 scale=vec2(2./3.,1.);
		f.albedo=textureGrad(shop_print,st*scale,dFdx(UV)*scale,dFdy(UV)*scale).rgb;
		f.metal=0.;
		f.ao=1.;
		if(cell==1. || UV2.y>0.){
			surface_detail(993,UV,px,at,f,chart,sample_n,strength,pressing);
		}else{
			f.rough=.69;
			chart=UV*2.5;
			sample_n=texture(rough_linen_n,chart).rg;
			strength=.21*fine;
		}
	}else if(kind==0 && is_print(UV2)){
		f.albedo=print_colour(UV);
		f.ao=1.;
		// Registered paper grain stays put when a label turns with a bottle.
		chart=UV*vec2(2.21,2.45);
		sample_n=texture(rough_linen_n,chart).rg;
		strength=.19*fine;
		float tooth=texture(rough_linen_r,chart).r-.55;
		vec3 ink_layer=ink_finish(f.albedo);
		f.rough=ink_layer.y+tooth*.29;
		f.albedo*=1.+tooth*.24*fine;
		f.metal=ink_layer.x;
		pressing=ink_layer.z;
		if(street_stock && UV.y>.75){
			chart=UV*vec2(3.1,6.8);
			textile(chart,false,fine,f,sample_n,strength);
		}
	}else if(kind==0 && abs(UV2.x+10.)<.01){
		// M2 stock uses the last row of its own atlas for scales and
		// fruit skin. Retain the gloss, unlike the matte paper labels.
		vec3 skin=texture(print_sheet,UV).rgb;
		f.albedo=skin*UV2.y;
		float pore=dot(skin,vec3(.3,.6,.1));
		f.rough=clamp(f.rough-.18*pore,.16,.55);
		pressing=pore*.00061;
	}else if(kind==6){
		float fresnel=1.-clamp(dot(NORMAL,VIEW),0.,1.);
		float haze=vnoise3(at*vec3(154.,16.,154.))-.5;
		f.albedo*=.52+.35*fresnel;
		f.metal=.01;
		f.rough=.113+.074*fine*haze;
		pressing=.000052*haze*fine;
		pressed_glass(UV,UV2,vec2(0.),dot(NORMAL,VIEW),px,f.albedo,f.rough,pressing);
	}else if(kind==32){
		vec2 board=UV2.x>UV2.y && UV2.x<500.?UV.yx:UV;
		// Different cuts from the same stock, continuous along each face.
		chart=board*vec2(1.12,.63)+vec2(seed,dot(facing,at)*.65);
		vec3 oak=texture(wood_table_001_d,chart).rgb;
		float pore=texture(wood_table_001_r,chart).r-.234;
		sample_n=texture(wood_table_001_n,chart).rg;
		strength=1.48*fine;
		float ring=clamp((oak.r-.05)*13.2,-.48,.65);
		f.albedo*=vec3(1.)+ring*vec3(.91,1.,1.05);
		f.rough=clamp(.16+.63*f.rough+1.33*pore-.089*ring,.34,.86);
	}else if(kind==0 && abs(UV2.y-998.)<.1){
		// Line 3 moquette. The seat UVs run in metres along each curved
		// cushion and preserve the weave across its rolled shoulder.
		float lip_dist=UV2.x-abs(UV.x);
		float resolve=1.-smoothstep(.0018,.006,px);
		float sewn=1.-smoothstep(.001,.0025+.4*px,abs(lip_dist-.045));
		float stitch=sewn*(1.-smoothstep(.19,.35+.12*px*95.,abs(fract(UV.y*97.)-.5)))*resolve;
		float tuck=(1.-smoothstep(.002,.008+.5*px,abs(lip_dist-.038)))*(1.-smoothstep(.004,.018,px));
		float yarn=sin(UV.x*1450.)*cos(UV.y*1380.)*resolve;
		float pick=abs(fract(UV.x*19.)-.5);
		float motif=abs(fract(UV.y*23.+pick*.78)-.5);
		float twill=(1.-smoothstep(.06,.15+px*21.,motif))*(1.-smoothstep(.006,.023,px));
		f.albedo*=1.+.14*yarn+.115*twill-.38*tuck+.63*stitch;
		f.rough=clamp(.805+.075*yarn-.064*stitch+.053*tuck,.63,.96);
		f.ao*=1.-.22*tuck;
		pressing=-.0022*tuck+.00058*stitch+.00023*twill;
		chart=UV;
		sample_n+=vec2(sin(UV.x*1450.),cos(UV.y*1380.))*.16;
		strength=.58*resolve;
	}else if(kind==0 || kind==14){
		// Enamel is insulating. Bare stock shows the rolled metal pattern
		// and much stronger directional tooling in the reflected light.
		float core=smoothstep(.13,.36,pay.y);
		float patina=texture(metal_plate_02_r,chart).r-.659;
		float grain=texture(metal_plate_02_d,chart).g-.067;
		sample_n=texture(metal_plate_02_n,chart).rg;
		float micro=1.-smoothstep(.026,.16,length(fwidth(chart)));
		strength=core*micro*(.12+.44*f.metal);
		f.albedo*=1.+strength*clamp(grain*7.4,-.43,.47);
		f.rough+=micro*core*(patina*(.33+.41*f.metal)+.055*(1.-f.metal));
		f.rough=max(f.rough,mix(.31,.184,f.metal));
		if(core>.03 && px<.19 && pay.x>.17){
			float extent=max(UV2.x,UV2.y);
			if(size>.116 && extent<500. && extent>.39 && extent>size*1.01){
				pressing=sheet_press(UV,UV2,px,patina,f.albedo,f.rough,f.ao);
				// Dust builds up on the lower return. Interrupted oxides
				// take the direction of the original rolled plate.
				float toe=(1.-smoothstep(0.,.22,UV.y+UV2.y))*smoothstep(.4,.95,1.-abs(facing.y));
				float oxide=clamp(.44+patina*1.83-grain*3.1,.0,1.);
				float wash=core*(1.-smoothstep(.045,.19,px))*(.31+.69*toe)*oxide;
				f.albedo*=vec3(1.)-wash*vec3(.23,.32,.37);
				f.rough+=wash*.23;
				f.metal*=1.-wash*.35;
			}else if(UV2.x>999. && UV2.y>.66 && UV2.y<500.){
				// A rolled collar where structural tubes meet a socket.
				float endcap=UV2.y-abs(UV.y);
				float collar=(1.-smoothstep(.054,.073+px*.45,endcap))*fine;
				float weld=(1.-smoothstep(.008,.019+px*.25,abs(endcap-.063)))*fine;
				pressing=.004*collar-.003*weld;
				f.albedo*=1.-.21*collar-.44*weld;
				f.rough+=.12*collar;
			}
		}
	}
	if(service_kit>0 && (kind==0 || kind==14) && !is_print(UV2) && px<.031){
		service_finish(f,local,normalize(facing),UV,UV2,px,chart,sample_n,strength,pressing,mine.a);
	}
	if(train_lot>=0. && px<.085){
		carriage_finish(f,UV,UV2,px,chart,sample_n,strength,pressing,normalize(facing),normalize(VIEW*(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX))));
	}
	if((kind==0 || kind==32 || kind==14) && !liquid && px<.031 && pay.x<.79){
		int stock_type=kind==32?CUT_WOOD:(pay.y>.11?CUT_ALLOY:CUT_RESIN);
		pressing+=edge_finish(at,remain,UV2,px,stock_type,wear,f.albedo,f.rough);
	}
	float trim=!liquid && (kind==0 || kind==32 || kind==1 || kind==3 || kind==6) && size>.002 ? fine : 0.;
	NORMAL=bump_dd(VERTEX,NORMAL,pressing+trim*(brush-.32*bevel*chamfer*chamfer),1.);
	NORMAL=relief_normal(VERTEX,NORMAL,chart,sample_n,strength);
	if(display_case>=0){
		float occlusion=window_shadow(local,display_case);
		f.albedo*=occlusion;
		f.glow*=occlusion;
		f.ao*=occlusion;
	}
	ALBEDO=f.albedo;
	ROUGHNESS=clamp(f.rough+trim*(f.metal*(machining-.5)*.14-chamfer*.10),.055,1.);
	METALLIC=f.metal;
	AO=f.ao;
	ROUGHNESS=filtered_roughness(ROUGHNESS,NORMAL);
	AO_LIGHT_AFFECT=.47;
	SPECULAR=liquid ? .36 : .45;
	// Analytic lighting covers distant props, fading under nearby shadowed lamps.
	vec3 lit=vec3(0.);
	vec3 n=normalize(facing);
	vec3 gloss=vec3(0.);
	// Bring the perturbed normal and the view into the same local space
	// as the lamps. A ceramic lip should catch each light as the eye moves.
	mat3 to_view=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
	vec3 eye=normalize(VIEW*to_view);
	if(lamp_n>0 || strip_count>0) n=normalize(NORMAL*to_view);
	float facing_eye=clamp(dot(eye,n),0.,1.);
	float refl=pow(1.-facing_eye,5.);
	vec3 substrate=mix(vec3(.034),ALBEDO,METALLIC);
	vec3 spec=mix(substrate,vec3(1.),refl);
	float alpha=max(.018,ROUGHNESS*ROUGHNESS);
	for(int i=0;i<lamp_n;i++){
		vec3 d=lamps[i].xyz-local;
		float r=length(d);
		float fall=clamp(1.-r/lamps[i].w,0.,1.);
		vec3 l=d/max(r,.01);
		vec3 flux=lamp_c[i]*fall*fall/(1.+r*r*lamp_soft);
		float cosine=max(0.,dot(n,l));
		lit+=flux*(.08+.92*cosine);
		if(cosine>.001 && ROUGHNESS<.68 && fine>.0 && fall>0.){
			float nh=max(dot(n,normalize(l+eye)),0.);
			float width=alpha*alpha+clamp(.008/(r*r+.02),.002,.18);
			float denom=1.+(width-1.)*nh*nh;
			float lobe=width/(denom*denom);
			gloss+=flux*spec*(min(19.,lobe)*cosine*.16*fine)*(1.-smoothstep(.48,.68,ROUGHNESS));
		}
	}
	if(kind==6 && fine>0.){
		// Stretched reflections of recessed strip lights on curved glass.
		vec3 ray=reflect(-eye,n);
		float bars=smoothstep(.988,.9998,abs(dot(normalize(ray.xz+vec2(.0001)),vec2(.8,.6))));
		gloss+=vec3(.68,.86,1.)*(.083+.65*refl)*bars*fine;
	}
	vec4 indirect=vec4(0.);
	if(beam_count>0){
		vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		mat3 frame=mat3(INV_VIEW_MATRIX);
		indirect=local_return(world,frame*NORMAL,frame*VIEW,ALBEDO,METALLIC,ROUGHNESS,f.ao);
	}
	if(use_suite_field && (kind==0 || kind==32 || kind==6 || kind==12)){
		vec4 probe=suite_probe(local,normalize(facing));
		float access=smoothstep(.04,.99,probe.a);
		lit*=.08+.92*access;
		gloss*=.16+.84*access;
		AO*=.57+.43*access;
		indirect.rgb+=suite_return(probe,ALBEDO,METALLIC,n)*AO;
		indirect.rgb+=room_scatter(local,normalize(facing),ALBEDO*(1.-METALLIC))*AO;
	}
	// Emissive displays and bulbs keep their output. Let the shadow map
	// handle the key, leaving just a subdued broad fill from the old lamps.
	EMISSION=f.glow/(1.+.056*f.glow)+indirect.rgb
		+(f.albedo*(1.-f.metal*.74)*lit*.69*(1.-.87*indirect.a)+gloss*(1.-.79*indirect.a))*f.ao;
	if(strip_count>0 && kind!=1 && kind!=2 && kind!=11) {
		EMISSION+=f.ao*strip_return(local,n,eye,ALBEDO,METALLIC,ROUGHNESS);
	}
	if(air>0.){
		// Weak diffuse return from nearby shop lights. Keep the air tint
		// independent of this term so black trim and metal retain contrast.
		vec3 canyon=mix(vec3(.30,.13,.30),vec3(.13,.20,.38),clamp(n.y*.5+.5+local.y*.012,0.,1.));
		EMISSION+=ALBEDO*canyon*.36*f.ao*air*(1.-METALLIC);
		vec3 w=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		float thick=air_thick(length(VERTEX))*air;
		EMISSION=mix(EMISSION,air_tint(8.,w.x),thick);
		ALBEDO*=1.-thick;
	}

}
