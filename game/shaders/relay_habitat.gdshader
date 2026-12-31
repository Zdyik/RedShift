shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_quartz.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D concrete_floor_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D concrete_floor_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D concrete_floor_r : repeat_enable, filter_linear_mipmap;
#include "res://shaders/relay_snow.gdshaderinc"
uniform int region=0;
varying vec3 world;
varying float lit;
void vertex(){world=VERTEX;lit=CUSTOM0.z;}
void fragment(){
	vec2 p=world.xz;
	vec2 q=vec2(p.x,abs(p.y-430.));
	float detail=1.-smoothstep(.03,.28,length(fwidth(p)));
	float noise=fbm2(p*.41,3);
	float fleck=mix(.5,vnoise2(p*26.),detail);
	vec3 paint=pow(COLOR.rgb,vec3(2.2));
	float grain=.078*noise+.049*fleck;
	float height=grain*.09;
	bool avenue=q.y<5.1 || q.y>61.9;
	if(avenue){
		vec3 shade=region==0?vec3(.194,.277,.29):(region==1?vec3(.346,.238,.166):vec3(.305,.355,.428));
		Mineral floor_=stone_face(p,vec2(2.85,1.42),mix(shade,paint,.17)*.51,.55);
		paint=floor_.base;
		height=floor_.relief;
	}else{
		float coverage=fbm2(p*.126,3);
		vec3 turf=mix(vec3(.03,.08,.043),vec3(.15,.27,.17),noise);
		if(region==1)turf=mix(vec3(.195,.086,.043),vec3(.55,.301,.126),noise);
		if(region==2)turf=mix(vec3(.28,.41,.53),vec3(.71,.81,.92),noise);
		paint=mix(paint*.59,turf,smoothstep(.21,.51,coverage))*(.76+fleck*.32);
		float path=1.-smoothstep(2.1,2.53,abs(mod(q.x+14.5,29.)-14.5)+noise*.42);
		paint=mix(paint,vec3(.21,.178,.134)+(region==2?.16:0.),path*.61);
		height+=coverage*.061+fleck*.018;
	}
	// Mineral deposits along the canal lip, dry dust in the foundry,
	// compacted grains in the snow. Keep the bridge markings clean.
	float edge=abs(abs(q.y-(region==1?36.:31.))-6.04);
	float bank=1.-smoothstep(.04,.54+.36*noise,edge);
	float at_grade=1.-smoothstep(.06,.12,world.y-190.-float(region+1)*230.);
	float deposit=bank*at_grade*smoothstep(.06,.81,noise+.22*fleck);
	paint*=1.-deposit*(region==2?.14:.34);
	float cut=0.;
	if(avenue){
		vec2 tile=vec2(2.85,1.42);
		vec2 seam=(.5-abs(fract(p/tile)-.5))*tile;
		float width=max(.001,length(fwidth(p)));
		cut=(1.-smoothstep(.003,.012+.61*width,min(seam.x,seam.y)))*.032/(.032+width);
		height-=.0048*cut;
	}
	AO=clamp(1.-.49*cut-.4*deposit,.23,1.);
	AO_LIGHT_AFFECT=.48;
	vec2 slab_uv=p*.36;
	float aggregate=texture(concrete_floor_d,slab_uv).g-.244;
	float sealed=texture(concrete_floor_r,slab_uv).r-.83;
	vec2 grain_xy=texture(concrete_floor_n,slab_uv).rg;
	float polish=clamp(avenue?.543+sealed*1.12+.13*cut:.88-.21*deposit,.32,.96);
	paint*=1.+clamp(aggregate*(avenue?1.48:.67),-.42,.39);
	if(region==2 && lit<.01){
		// Return to the local facet for the three footbridges. The X
		// component of world coordinates contracts along the ring.
		float a=round(atan(world.x,4450.-world.y)/.02617993878)*.02617993878;
		float x=abs(dot(vec2(world.x,world.y-4450.),vec2(cos(a),sin(a))));
		float path=min(x,abs(x-29.));
		float main_dist=min(q.y,abs(q.y-67.));
		float band=min(path,main_dist*.57);
		float wake=band+.63*(noise-.51)+.18*(fleck-.5);
		float traffic=1.-smoothstep(.43,1.91,wake);
		float scraped=1.-smoothstep(.09,.36,abs(wake-.77));
		float mass=.21+.71*smoothstep(.5,2.5,wake)+.23*noise-.22*scraped;
		if(q.y>77.){
			// Secondary courts are cleared, leaving broken packs in pockets.
			mass=.1+.26*noise+.24*smoothstep(.54,.75,noise);
			traffic=.62;
		}
		winter_surface(p,mass,traffic,.15+.32*scraped,paint,polish,grain_xy,height);
	}
	NORMAL=bump_dd(VERTEX,NORMAL,height,.94);
	NORMAL=relief_normal(VERTEX,NORMAL,slab_uv,grain_xy,avenue?1.13:(region==2?1.04:.59));
	ALBEDO=paint;
	ROUGHNESS=filtered_roughness(polish,NORMAL);
	METALLIC=0.;
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float fres=arch_fresnel(dot(NORMAL,VIEW));
	EMISSION=paint*lit*6.;
	if(avenue)EMISSION+=skylight(reflected,2.87)*(.012+.082*fres);
	// Only the two Tideglass lanes have an exposed curb and recessed
	// bed. Work in slab-relative metres, including on the ring's slope.
	float lane=abs(q.y-31.);
	if(region==0 && lane<6.33 && detail>.0){
		float turn=round(atan(world.x,3990.-world.y)/.02617993878)*.02617993878;
		vec2 local=vec2(world.x,world.y-3990.);
		float elevation=3570.+dot(local,vec2(-sin(turn),cos(turn)));
		float x=abs(dot(local,vec2(cos(turn),sin(turn))));
		float walk=abs(min(x,abs(x-29.))-2.92);
		float curb=abs(lane-6.);
		float contact=1.-smoothstep(.062,.19,min(walk,curb));
		float tideline=elevation-.065+.023*(fleck-.48)+.018*(noise-.47);
		float wet=contact*detail*(1.-smoothstep(.012,.098,tideline));
		float damp=contact*detail*(1.-smoothstep(.068,.148,tideline));
		ALBEDO*=vec3(1.)-wet*vec3(.39,.32,.27)-.089*damp;
		ROUGHNESS=mix(ROUGHNESS,.22+.17*fleck,wet);
		AO*=1.-wet*.19;
		// Recessed vertical stone receives diffuse bounce from the
		// moving water even underneath the Tide Keeper platform.
		float face=1.-abs(dot(NORMAL,mat3(VIEW_MATRIX*MODEL_MATRIX)*vec3(-sin(turn),cos(turn),0.)));
		float bounce=vnoise2(vec2(x*.72-TIME*.34,p.y*1.14+TIME*.13));
		EMISSION+=vec3(.014,.037,.042)*damp*face*(.37+.62*bounce);
	}
}
