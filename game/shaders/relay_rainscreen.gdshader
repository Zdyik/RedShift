shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/horizon_surface.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/relay_envelope.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relay_mill.gdshaderinc"
#include "res://shaders/relay_quarry.gdshaderinc"
uniform sampler2D red_brick_03_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D red_brick_03_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D sandstone_blocks_05_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D sandstone_blocks_05_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D red_brick_03 : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sandstone_blocks_05 : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying flat vec3 pigment;
varying flat int style;
varying flat int part;
varying flat float floors;
varying flat float vent_phase;
varying flat float exposure_age;
varying vec3 local;
varying vec3 side;

void vertex(){
	pigment=pow(INSTANCE_CUSTOM.rgb,vec3(2.2));
	style=int(mod(INSTANCE_CUSTOM.a,8.)+.01);
	vent_phase=mod(floor(INSTANCE_CUSTOM.a/8.),4.);
	floors=floor(INSTANCE_CUSTOM.a/32.);
	exposure_age=hash12(vec2(float(INSTANCE_ID),INSTANCE_CUSTOM.a*.391));
	local=VERTEX*vec3(1.,3.8*floors,1.);
	side=NORMAL;
	part=int(CUSTOM0.w*32.+.5);
}
void fragment(){
	vec3 n=normalize(side);
	vec2 p=abs(n.y)>.6?local.xz:vec2(abs(n.x)>.6?local.z:local.x,local.y);
	float level=floor(local.y/3.8);
	float y=mod(local.y,3.8);
	bool loft=style==0 || style==1;
	bool deco=style==2;
	bool tower=style==3;
	bool iron=style==5;
	bool ground=level<1.;
	bool top=level>=floors-1.;
	bool podium=level<2. && !loft;
	bool stone=podium || style==4 || deco;
	bool brick=loft && !ground;
	float far_=smoothstep(27.,165.,length(VERTEX));
	vec2 dx=dFdx(p),dy=dFdy(p);
	vec2 pixel=max(vec2(.0001),abs(dx)+abs(dy));
	float footprint=max(pixel.x,pixel.y);
	float fine=1.-smoothstep(.025,.147,footprint);
	float x=abs(UV.x);
	float bay=UV2.x;
	float edge=bay-x;
	float jamb=loft?.32:(deco?.36:(tower?.102:.27));
	float sill=ground?.32:(loft?.83:(tower?.21:.69));
	float head=ground?2.85:(iron?3.26:(deco?3.18:3.03));
	// Narrow vertical lights on the stone towers, squat punched openings
	// on the warehouses and uninterrupted ribbon windows on the exchanges.
	// Five to seven floors share a service band, offset for each building.
	bool service=mechanical_floor(level,floors,vent_phase);
	if(!ground){
		if(style==0){
			jamb=bay*.324;
			sill=1.01;
			head=2.88;
		}else if(style==1){
			jamb=bay*.269;
			sill=mod(level,2.)<1.?1.12:.73;
			head=2.73;
		}else if(deco){
			jamb=bay*.46;
			sill=.424;
			head=3.336;
		}else if(style==4){
			jamb=bay*.388;
			sill=.87;
			head=mod(level,2.)<1.?3.24:2.69;
		}else if(iron){
			jamb=bay*.21;
			sill=.68;
		}
		if(service){
			head=2.62;
			sill=1.38;
			jamb=min(jamb,.18);
		}
	}
	if(top && !tower)head-=.25;
	float arch=0.;
	if((ground || top || iron && mod(level,4.)==3. || style==0 && mod(level,4.)==1.) && !tower && !service){
		float u=clamp(x/max(.1,bay-jamb),0.,1.);
		arch=(1.-sqrt(max(.0,1.-u*u)))*.68;
		head+=.24-arch;
	}
	// Apertures reveal the actual curtain wall, including the live rooms.
	// The shader only supplies stone, metal and window muntins.
	bool opening=part==1 && edge>jamb && y>sill && y<head;
	float bars=abs(y-(sill*.28+head*.72));
	if(loft || iron)bars=min(bars,abs(y-(sill*.68+head*.32)));
	float upright=loft?min(x,abs(x-(bay-jamb)*.52)):x;
	if(service){
		// Sun-control blades. Fade the highlights before they alias.
		bars=abs(mod(y-sill,.248)-.124)*.73;
	}
	float line_width=mix(.016,.035,fine);
	// A binary slit thinner than a pixel can flash between metal and a
	// lit office. Retire the bars before the whole screen is culled.
	float line_keep=1.-smoothstep(.045,.136,footprint);
	if(opening && (line_keep<=.0 || min(bars,upright)>line_width*line_keep))discard;
	// One broad band of discoloration runs down multiple storeys. Dirt
	// collects below projecting stone, especially under the ends of sills.
	float runoff=vnoise2(p*vec2(.72,.061)+exposure_age*31.);
	float deposit=smoothstep(.34,.81,runoff)*(.19+.23*exposure_age);
	// Adjacent buildings use the same library of brick and precast.
	// Give a group of bays one batch of stone rather than tinting
	// individual storeys, which would break up the vertical piers.
	float facade_bay=floor((p.x+exposure_age*13.)/6.54);
	float batch=hash12(vec2(facade_bay,exposure_age*57.));
	float height=clamp(local.y/max(1.,3.8*floors),0.,1.);
	float age=(.97-deposit)*mix(.792,1.049,smoothstep(.0,.59,height));
	vec3 base=pigment*age;
	vec2 scanned=vec2(.5);
	float pores=0.;
	float depth_scale=0.;
	float metal=.003;
	float rough=.72;
	float bump=0.;
	vec3 pearl=vec3(.437,.392,.321);
	vec3 bronze=vec3(.317,.178,.067);
	vec3 steel=iron?vec3(.069,.113,.112):vec3(.035,.043,.052);
	if(brick){
		vec2 tile=vec2(1.56,-1.266667);
		// Offset the bond at each slab, maintaining a consistent brick size.
		vec2 uv=p/tile+vec2(fract(level*.381+exposure_age),0.);
		vec3 bond=textureGrad(red_brick_03,uv,dx/tile,dy/tile).rgb;
		base=(.21+bond*vec3(3.31,6.08,7.72))*pigment*age;
		base=mix(base,vec3(dot(base,vec3(.34,.53,.13))),.18+.24*deposit);
		if(far_<1.){
			scanned=textureGrad(red_brick_03_n,uv,dx/tile,dy/tile).rg;
			pores=textureGrad(red_brick_03_r,uv,dx/tile,dy/tile).r-.532;
			depth_scale=.93;
			bump+=dot(bond,vec3(.005));
		}
		rough=.828;
	}else if(stone || ground){
		vec2 tile=vec2(2.94,-1.9);
		vec2 uv=p/tile+vec2(fract(level*.503+exposure_age),0.);
		vec3 shell=textureGrad(sandstone_blocks_05,uv,dx/tile,dy/tile).rgb;
		vec3 limestone=podium || ground?pearl:pigment;
		vec4 stone_panel=precast_sheet(p,dx,dy,exposure_age);
		base=limestone*mix(.189+shell*1.75,stone_panel.rgb,.84)*age;
		if(far_<1.){
			vec4 cut=quarry_cut(mod(float(style),3.),p*.69+exposure_age*8.1,footprint*.69);
			base*=1.+.57*cut.rgb;
			rough-=.112*cut.a;
			bump+=.00095*cut.a;
			scanned=textureGrad(sandstone_blocks_05_n,uv,dx/tile,dy/tile).rg;
			pores=.48*(textureGrad(sandstone_blocks_05_r,uv,dx/tile,dy/tile).r-.833)+.54*(.396-stone_panel.a);
			depth_scale=.43;
			bump+=.007*(stone_panel.a-.41)+dot(shell,vec3(.001));
		}
		if(deco && part==2){
			float groove=smoothstep(.24,.48,abs(fract(p.x/.105)-.5))*fine;
			base*=1.-.29*groove;
			bump-=.004*groove;
		}
	}else if(iron || tower){
		vec4 zinc=folded_sheet(p,dx,dy,exposure_age);
		base=pigment*(.56+.44*age)*zinc.rgb;
		// Powder coating over the aluminium reads as dielectric paint.
		rough=.387+deposit*.32+clamp((.358-zinc.a)*.56,-.093,.205);
		metal=.23*smoothstep(.02,.23,zinc.a);
		bump+=.002*(zinc.a-.35);
	}
	vec3 led=vec3(0.);
	if(part==1){
		float lintel=y-head;
		float reveal=min(edge-jamb,min(y-sill,head-y));
		float corner=abs(edge-jamb);
		if(opening){
			float rebate=1.-smoothstep(.004,.012+footprint,abs(min(bars,upright)-.025));
			base=mix(steel,pearl,.18*rebate*fine);
			metal=.19;
			rough=.409+.123*deposit;
			pores=0.;
			depth_scale=0.;
			bump=.004*rebate*fine;
		}else if((deco || iron) && edge>jamb-.025 && !ground){
			// Cast chevrons beneath the tall windows.
			float flute=abs(fract((y+x*.62)*5.)-.5);
			base=mix(steel,bronze,mix(.16,1.-smoothstep(.061,.14,flute),fine));
			metal=.5;
			rough=.351;
			depth_scale=0.;
		}else{
			float seal=(1.-smoothstep(.028,.064+footprint,abs(reveal)))*.058/(.058+footprint);
			base=mix(base,steel,seal);
		}
		if(!opening){
			// A 16 cm sill flashes white against the brick if selected
			// with a point test. Integrate the stripe across the pixel.
			float reach=max(lintel,sill-y);
			float radius=max(.004,.58*pixel.y);
			float share=clamp((min(reach+radius,.16)-max(reach-radius,0.))/(2.*radius),0.,1.);
			share*=smoothstep(jamb-.17-.5*pixel.x,jamb-.17+.5*pixel.x,edge);
			float lip=1.-smoothstep(.0,.028+footprint,abs(abs(reveal)-.104));
			vec3 cap=(iron || tower)?bronze:pearl;
			base=mix(base,cap*(.76+.21*age)*(1.-.36*lip*fine),share);
			bump+=.008*lip*fine*share;
			metal=mix(metal,(iron || tower)?.714:.003,share);
			rough=mix(rough,(iron || tower)?.376:.688,share);
			depth_scale*=1.-.72*share;
			float shadow=(1.-smoothstep(.14,.43,sill-y))*smoothstep(.14-radius,.14+radius,sill-y)*smoothstep(jamb-.28,jamb+.04,edge);
			float stain=(1.-smoothstep(.025,.19,corner))*step(y,sill-.14);
			base*=1.-shadow*.41-stain*(.11+deposit*.72);
			base*=.61+.39*smoothstep(.025,.39,edge);
		}
	}
	if(part==3){
		// The 56 mm folds lie on a continuous pier. As they become
		// unresolved use the pier finish to avoid a bright line of brass.
		float fold=smoothstep(.041,.209,pixel.x);
		base=mix(deco || iron?bronze:(loft?steel:pearl),base,fold);
		metal=mix(deco || iron?.774:(loft?.37:.03),metal,fold);
		rough=(deco || iron?.362:(loft?.47:.639))+deposit*.16;
		depth_scale=0.;
		pores=0.;
	}
	if(service && !opening && part==1){
		// Complete access hatches stay below the opening. The narrower
		// folded vent sits under the slab above, separated by real glazing.
		bool bottom=y<sill;
		float h=bottom?sill:3.48-head;
		vec2 rate=vec2(1./(2.*bay),-1./h);
		vec2 chart=vec2(.5+UV.x*rate.x,1.+(bottom?y:y-head)*rate.y);
		vec4 hardware=register_sheet(chart,dx*rate,dy*rate,bottom?.0:1.);
		float occlusion=smoothstep(.024,.22,hardware.a);
		base=hardware.rgb*mix(vec3(.43,.46,.49),pigment,.46)*age;
		base*=.58+.42*smoothstep(.008,.16,edge);
		bump=.004*(hardware.a-.36);
		metal=.13+.48*occlusion;
		rough=.635-.23*occlusion;
		depth_scale=0.;
	}
	// Integrate both the head flashing and its 11 cm shadow return over
	// the pixel. Carry the shadow across the wrapped storey coordinate.
	float r=clamp(.5*pixel.y,.003,1.9);
	float upper=top?3.12:3.48;
	float cap_bottom=max(y-r,upper);
	float cap_top=min(y+r,3.8);
	float lip_width=max(.0,cap_top-cap_bottom)+min(.32,max(.0,r-y));
	float dark_width=max(.0,cap_top-max(cap_bottom,3.69))+min(.11,max(.0,r-y));
	if(level==1.)lip_width+=max(.0,min(y+r,.22)-max(.0,y-r));
	float scale=.5/r;
	vec3 flashing=(loft || stone?pearl:steel)*(.46+.34*age);
	base=mix(base,flashing,clamp(lip_width*scale,.0,1.))-flashing*.68*dark_width*scale;
	if((top || ground) && part==3){
		float lamp=max(.0,min(y+r,3.14)-max(y-r,2.62))*scale;
		led=vec3(.52,.264,.089)*lamp;
	}
	if(!opening && part!=3 && !service){
		float weathered=clamp(.54*batch+.46*exposure_age,0.,1.);
		base*=mix(vec3(.852,.896,.936),vec3(1.148,1.083,1.025),weathered);
		// Slab ends catch dirt below a projecting ledge. The vertical
		// tie strips use a dark expansion joint at each storey.
		if(part==2){
			float gasket=abs(y-3.452);
			float joint=(1.-smoothstep(.008,.024+pixel.y,gasket))*.039/(.039+pixel.y);
			float skirt=1.-smoothstep(.0,.236+.24*runoff,gasket);
			base*=1.-.54*joint-.19*skirt;
			rough+=.08*skirt;
			bump-=.007*joint;
		}
	}
	// Mill direction follows each horizontal strip. Sample before the
	// masonry repairs and use the wall derivatives from before the cutouts.
	if(metal>.08 && fine>0.){
		vec2 pitch=vec2(.44,.63);
		vec2 splice=hash22(vec2(level,exposure_age*19.));
		vec3 sheet=mill_cut_grad(p*pitch,splice,dx*pitch,dy*pitch);
		float coat=mix(.41,.78,smoothstep(.08,.58,metal));
		bump+=.00062*mill_finish(sheet,coat*fine,base,rough);
	}
	// Mineral repairs at grade and run-off from the two ends of a sill.
	// Use the existing vertical wall chart, not screen position. A patched
	// face interrupts the masonry relief instead of staining its high spots.
	float pocket=0.;
	if(!opening && !service && part!=3 && metal<.1 && fine>.0){
		float drip=vnoise2(p*vec2(11.6,.96)+exposure_age*13.);
		float grain=vnoise2(p*52.7)-.5;
		float fall=sill-y-.14;
		float drip_line=abs(edge-jamb+.032+.067*(drip-.5));
		float capillary=(1.-smoothstep(.017,.139+footprint,drip_line))
			*smoothstep(.0,.045,fall)*(1.-smoothstep(.09,.31+drip*.49,fall))*fine;
		float salt=smoothstep(.46,.72,drip+grain*.33);
		base*=1.-capillary*vec3(.41,.36,.32);
		rough-=.146*capillary;
		pocket+=.33*capillary;
		if(ground && y<.61){
			float line=.184+.079*runoff+.034*drip+.023*grain;
			float margin=abs(y-line);
			float repair=(1.-smoothstep(.022,.059+pixel.y,margin))*fine*smoothstep(.32,.56,drip+runoff*.28);
			float splash=(1.-smoothstep(.08,.29+drip*.28,y))*fine;
			base*=1.-splash*(.14+.22*salt);
			base=mix(base,vec3(.22,.203,.174)*(.87+.43*grain+.21*salt),repair*.83);
			depth_scale*=1.-repair*.73;
			bump+=.0025*repair;
			rough=mix(rough,.874,repair);
			pocket+=.48*(1.-smoothstep(.003,.018+pixel.y,margin))*fine+.39*splash;
		}
		// Mask narrow recesses in the normal scan while retaining the
		// front-lit albedo. Fade before the crack falls below a pixel.
		pocket+=smoothstep(.066,.238,length(scanned-.5))*.38*fine;
	}
	AO=clamp(1.-pocket,.26,1.);
	AO_LIGHT_AFFECT=.57;
	if(ground)base*=mix(vec3(.51,.49,.46),vec3(1.),smoothstep(.01,.54+deposit,y));
	// The underside of the projecting cassette screens receives less
	// ceiling light. Vary by slab and pier instead of tinting whole walls.
	if(part==1 && !opening){
		float corner=1.-smoothstep(.0,.36+footprint,edge);
		float lip=1.-smoothstep(.0,.354+footprint,3.8-y);
		base*=1.-.26*corner-.21*lip;
	}
	// Keep the head flashing and continuous transfer beams readable from
	// the neighbouring roofs, after the small stonework has filtered away.
	if(!opening && floors>8. && part!=3){
		float transfer=mechanical_floor(level+1.,floors,vent_phase) || level==1. ? 1. : 0.;
		float upstand=smoothstep(3.08,3.49+pixel.y,y);
		float shadow=smoothstep(2.96,3.48+pixel.y,y)*(1.-upstand*.74);
		float key=max(transfer,top?1.:.0);
		vec3 trim=mix(steel,bronze,.34*batch);
		base*=1.-.39*shadow*key;
		base=mix(base,trim*(.62+.54*runoff),.87*key*upstand);
		metal=mix(metal,.53,key*upstand);
		rough=mix(rough,.437,key*upstand);
	}
	base*=.76+.24*smoothstep(.0,.55,3.8-y);
	NORMAL=bump_dd(VERTEX,NORMAL,bump,1.-far_);
	NORMAL=relief_normal(VERTEX,NORMAL,vec2(p.x,-p.y),scanned,depth_scale*(1.-far_));
	// Distant walls past the last shadow split were almost as bright as
	// a sunlit shopfront. Soften the unshadowed shell without veiling the sky.
	float distant=smoothstep(64.,346.,length(VERTEX));
	float trans=terrace_transmission(length(VERTEX));
	// Beyond the sun's shadow splits keep the soffits and unlit stone
	// below the roof distinct. Avoid a full-strength specular return
	// from a subpixel piece of brass or zinc.
	float unresolved=max(smoothstep(.041,.24,footprint),distant*.86);
	float relief=mix(.61,.84,smoothstep(.05,.94,height));
	ALBEDO=base*trans*mix(1.,relief,distant);
	EMISSION=(base*(.057-.019*distant)+led*(1.-.39*unresolved))*trans+terrace_scatter(trans);
	SPECULAR=mix(.296,.422,metal)*trans*(1.-.47*unresolved);
	METALLIC=metal;
	float grain=pores*(1.-far_)*.74;
	horizon_surface(VERTEX,local,metal>.3?3.:1.,NORMAL,rough);
	float floor_roughness=max(depth_scale>.01?.563:.303,.303+.238*unresolved);
	ROUGHNESS=filtered_roughness(clamp(rough+grain,floor_roughness,.946),NORMAL);
}
