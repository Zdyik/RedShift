shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_masonry.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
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
varying vec3 local;
varying vec3 side;

void vertex(){
	pigment=pow(INSTANCE_CUSTOM.rgb,vec3(2.2));
	style=int(mod(INSTANCE_CUSTOM.a,8.)+.01);
	floors=floor(INSTANCE_CUSTOM.a/8.);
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
	float x=abs(UV.x);
	float bay=UV2.x;
	float edge=bay-x;
	float jamb=loft?.32:(deco?.36:(tower?.102:.27));
	float sill=ground?.32:(loft?.83:(tower?.21:.69));
	float head=ground?2.85:(iron?3.26:(deco?3.18:3.03));
	if(top && !tower)head-=.25;
	float arch=0.;
	if((ground || top || iron && mod(level,4.)==3.) && !tower){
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
	if(opening && bars>.034 && upright>.036)discard;
	vec4 block=masonry(p,pigment,brick,deco && part==2);
	float age=.85+.22*vnoise2(p*vec2(2.3,.44));
	vec3 base=block.rgb*age;
	vec2 scanned=vec2(.5);
	float pores=0.;
	float depth_scale=0.;
	float metal=.039;
	float rough=.72;
	float bump=block.a;
	vec3 pearl=vec3(.565,.485,.362);
	vec3 bronze=vec3(.317,.178,.067);
	vec3 steel=iron?vec3(.069,.113,.112):vec3(.035,.043,.052);
	if(brick){
		scanned=texture(red_brick_03_n,p/vec2(1.56,-1.266667)).rg;
			pores=texture(red_brick_03_r,p/vec2(1.56,-1.266667)).r-0.532;
			depth_scale=0.86;
			vec3 bond=texture(red_brick_03,p/vec2(1.56,-1.26667)).rgb;
		base=mix(base,(.18+bond*vec3(4.87,7.8,9.3))*pigment,.73);
		bump+=dot(bond,vec3(.007));
	}else if(stone || ground){
		scanned=texture(sandstone_blocks_05_n,p/vec2(2.94,-1.9)).rg;
			pores=texture(sandstone_blocks_05_r,p/vec2(2.94,-1.9)).r-0.833;
			depth_scale=0.64;
			vec3 shell=texture(sandstone_blocks_05,p/vec2(2.94,-1.9)).rgb;
		vec3 limestone=podium || ground?pearl:pigment;
		base=limestone*(.32+shell*1.78)*age;
		bump+=dot(shell,vec3(.004));
	}else if(iron || tower){
		base=pigment*(.76+.22*age);
		rough=.31;
		metal=.56;
	}
	vec3 led=vec3(0.);
	if(part==1){
		float lintel=y-head;
		float reveal=min(edge-jamb,min(y-sill,head-y));
		if(opening){
			base=steel;
			metal=.46;
			rough=.36;
		}else if(edge>jamb-.17 && ((lintel>0. && lintel<.16) || (sill-y>0. && sill-y<.14))){
			base=(iron || tower)?bronze:pearl;
			base*=.76+.21*age;
		}else if((deco || iron) && edge>jamb-.025 && !ground){
			// Cast chevrons beneath the tall windows.
			float flute=abs(fract((y+x*.62)*5.)-.5);
			base=mix(steel,bronze,1.-smoothstep(.061,.14,flute));
			metal=.5;
		}else if(abs(reveal)<.046)base=steel;
		base*=.55+.45*smoothstep(.03,.41,edge);
	}
	if(part==3){
		base=deco || iron?bronze:(loft?steel:pearl);
		metal=.38;
		rough=.36;
	}
	if(y>3.48 || level==1. && y<.22 || top && y>3.12){
		base=(loft || stone?pearl:steel)*(.46+.34*age);
		if(y>3.69)base*=.32;
	}
	if((top || ground) && part==3 && y>2.62 && y<3.14)led=vec3(.52,.264,.089);
	base*=.76+.24*smoothstep(.0,.55,3.8-y);
	NORMAL=bump_dd(VERTEX,NORMAL,bump,1.-far_);
	vec2 projection=depth_scale>0. && (brick || stone || ground) ? vec2(p.x,-p.y) : p;
	NORMAL=relief_normal(VERTEX,NORMAL,projection,scanned,depth_scale*(1.-far_));
	ALBEDO=base;
	EMISSION=base*(.116+.057*far_)+led;
	SPECULAR=.28;
	METALLIC=metal;
	ROUGHNESS=filtered_roughness(rough+pores*(1.-far_)*.94,NORMAL);
}
