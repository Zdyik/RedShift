// The dressed bed, including its returns, is one local chart. Stains run
// from the actual plate positions through several courses of stone.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
#include "workshop_sheet.gdshaderinc"
uniform sampler2D freestone : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rust : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D soil_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leaf_mat : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D leaf_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 block;
varying vec3 axis;
varying flat float shift;

void vertex(){
	shift=INSTANCE_CUSTOM.z;
	block=VERTEX;
	axis=NORMAL;
}

void fragment(){
	vec3 n=normalize(axis);
	vec2 p=local_chart(block,n);
	vec2 uv=p*.86+vec2(shift*2.79,shift);
	vec3 grain=texture(grit,uv).rgb;
	vec2 slope=texture(bump,uv).rg;
	vec3 cut=workshop_sheet(freestone,p*vec2(.64,-.79),vec2(shift*37.,COLOR.r*23.));
	float speck=texture(deposits,p*2.2+shift).r;
	float detail=1.-smoothstep(14.,49.,-VERTEX.z);
	float crown=smoothstep(.4,.7,COLOR.g);
	float up=max(n.y,0.);
	vec2 edge=UV2-abs(UV);
	float bevel=step(5.,UV2.x);
	float seam=(1.-smoothstep(.001,.019+.022*speck,min(edge.x,edge.y)))*(1.-bevel);
	vec3 stone=mix(vec3(.205,.182,.155),vec3(.25,.231,.20),crown);
	stone*=COLOR.r*(.64+1.65*grain)*mix(vec3(1.),cut,.62*detail);

	// Use the nearest return or front, never the unguarded back face.
	vec2 a=abs(block.xz);
	float along=a.x-7.833;
	float outwards=block.z-1.696;
	bool side=along>outwards;
	float line=side ? block.z : block.x;
	float run=side ? 1.696 : (15.666/9.);
	float u=side ? line : line+7.833;
	float dx=u-round(u/run)*run;
	float across=side ? along : outwards;
	float guarded=1.-smoothstep(.27,.56,abs(across));
	vec2 plate=abs(vec2(dx,across))-vec2(.132,.1175);
	float contact=(1.-smoothstep(0.,.064,length(max(plate,vec2(0.)))))*up*crown;
	float streak=texture(deposits,vec2(line*1.8,block.y*.25)+shift).r;
	float head=1.-smoothstep(.05,.18+.06*speck,abs(dx));
	float stream=guarded*head*smoothstep(.29,.91,block.y+streak*.32);
	vec3 leach=texture(rust,vec2(line*2.9,block.y*.47)+shift).rgb;
	float iron=clamp((.16+speck+.41*streak)*stream+.62*contact,0.,.91);
	stone=mix(stone,vec3(.069,.03,.016)+leach*vec3(.32,.18,.08),iron);

	// Porous courses wick ground water. Moss gathers along the uneven
	// tide line and immediately below the projecting drip.
	float foot=1.-smoothstep(.121,.21+.125*streak+.08*speck,block.y);
	float recess=(1.-smoothstep(.0,.105,.804-block.y))*(1.-crown);
	float damp=clamp(.77*foot+.45*recess+.46*stream+.33*streak+.19*seam,0.,1.);
	float moss=smoothstep(.85,1.5,damp+grain.g+.31*speck+.38*streak);
	stone=mix(stone,vec3(.058,.069,.033)*(.6+grain.g*2.),moss);
	float wet=clamp(.19+.48*damp+.62*planet_weather.y+up*.34*planet_weather.x,0.,1.);
	float occlusion=clamp(.54*contact+.39*foot+.4*recess+.21*seam,0.,.78);
	stone*=1.+.095*bevel-.31*wet-.39*occlusion;
	float width=mix(.84,.32-.1*up,wet)+.093*speck;
	float height=(cut.g*.0017-.003*seam+.002*moss)*detail;
	if(COLOR.b>.8){
		// Dark leaf litter within the bed, in the forest floor's scale.
		uv=block.xz*.61+shift;
		float inset=min(7.65-a.x,1.51-a.y);
		float litter=smoothstep(.39,.71,vnoise2(uv*6.)+.27*(1.-smoothstep(.01,.35,inset)));
		// Keep a readable damp bed under lamps even on settings without
		// contact shadows. The three trees are spaced at six metre centres.
		float roots=length(vec2(block.x-6.*round(block.x/6.),block.z));
		float hedge=1.-smoothstep(.73,1.57,a.y+.28*(vnoise2(block.xz*2.)-.5));
		float shelter=max(.76*hedge,1.-smoothstep(.21,.78,roots));
		vec3 mulch=mix(texture(soil,uv).rgb,texture(leaf_mat,uv).rgb,litter);
		stone=mix(mulch,vec3(dot(mulch,vec3(.21,.72,.07))),.21);
		stone*=vec3(.445,.463,.468)*(1.-.46*shelter-.26*wet);
		slope=mix(texture(soil_n,uv).rg,texture(leaf_n,uv).rg,litter);
		occlusion=.19+.31*shelter+.32*(1.-smoothstep(.0,.21,inset));
		width=.84-.22*wet-.19*litter;
		height=stone.g*.016*detail;
	}
	NORMAL=relief_normal(VERTEX,NORMAL,uv,slope,detail*(.83-.32*wet));
	NORMAL=bump_dd(VERTEX,NORMAL,height,1.);
	ALBEDO=stone;
	ROUGHNESS=filtered_roughness(width,NORMAL);
	AO=1.-occlusion;
	AO_LIGHT_AFFECT=.32;
}
