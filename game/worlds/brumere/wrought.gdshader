shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"

uniform sampler2D flaking : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D rust : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 metal;
varying vec3 facing;
varying flat vec2 cut;

void vertex(){
	// Some salvaged scrolls were fitted upside down. Turn the complete
	// insert on its horizontal axis, including rivets and both clips.
	bool post=INSTANCE_CUSTOM.w>1.5;
	if(!post && INSTANCE_CUSTOM.w>.5){
		VERTEX.yz=vec2(2.*.566,0.)-VERTEX.yz;
		NORMAL.yz=-NORMAL.yz;
	}
	metal=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	facing=NORMAL;
	cut=fract(vec2(29.735,63.541)*INSTANCE_CUSTOM.z);
	// Bend the whole pattern together so the clips, pin and scroll stay
	// seated. End sockets have zero movement and colours survive a rebase.
	float loose=1.-smoothstep(.57,.746,abs(VERTEX.x));
	float height=smoothstep(.08,.72,VERTEX.y);
	if(post) height=smoothstep(1.,1.37,VERTEX.y);
	VERTEX.z+=loose*height*(cut.y-.5)*.018;
	VERTEX.y+=loose*height*(cut.x-.58)*.017;
	// A minor set above the collar changes the crest silhouette. Preserve
	// the socket, shaft, weld and both sides of the handrail.
	float leaf=max(0.,metal.y-(post ? 1.108 : 1.01));
	float drift=sin(cut.x*47.+round(metal.x/.1)*3.79);
	VERTEX.x+=leaf*.038*drift;
	VERTEX.z+=leaf*.039*cos(cut.y*68.+drift);
	VERTEX.y-=leaf*(.028+.04*drift+.105*step(.876,cut.y));
}
// A projected scan on just one plane streaks at the tangent of each
// tube. Crossfade all three in part space, including on the fillets.
vec3 scan(sampler2D sheet, vec3 q, vec3 weight){
	return texture(sheet,q.zy+cut).rgb*weight.x
		+texture(sheet,q.xz+cut.yx).rgb*weight.y
		+texture(sheet,q.xy+cut).rgb*weight.z;
}
void fragment(){
	vec3 f=normalize(facing);
	vec3 weight=f*f;
	weight*=weight;
	weight/=dot(weight,vec3(1.));
	vec3 stock=metal*2.71;
	float scale=scan(deposits,stock*.67,weight).r;
	float blot=scan(deposits,stock*3.88,weight).r;
	float hair=scan(scratches,stock*.97,weight).r;
	vec3 pits=scan(flaking,stock,weight);
	vec2 ao_rough=scan(flaking_arm,stock,weight).rg;
	vec3 dirt=scan(rust,stock*1.68,weight);
	vec3 rolled=scan(scraped,stock*.91,weight);
	float brass=1.-smoothstep(.032,.12,abs(COLOR.b-.31));
	float weld=1.-smoothstep(.051,.113,abs(COLOR.b-.64));
	float repair=1.-smoothstep(.018,.052,abs(COLOR.b-.162));
	float handle=smoothstep(.86,.925,COLOR.b);
	float bed=1.-smoothstep(.028,.197+.28*scale,metal.y);
	float shoulder=max(f.y,0.);
	float rub=clamp(COLOR.r*(.29+.73*shoulder+.89*hair+.19*cut.y),0.,1.);
	float hidden=clamp(COLOR.g+.53*bed-.52*rub,0.,1.);
	// Red oxides accumulate inside laps. The crest is scoured back to
	// steel by hands. Deep pits are dull even when the sound paint is wet.
	float flakes=clamp(pits.r-pits.b,0.,.4);
	float stain=flakes*.66+blot*.37+scale*.35+.257*hidden+.24*(dirt.r-dirt.b)+.057*cut.x;
	float oxide=smoothstep(.444,.615,stain+.079*bed-.093*repair)*(1.-.86*rub);
	float chip=smoothstep(.261,.517,hair+blot*.64+scale*.34);
	float bare=clamp(rub*.63+(.25+COLOR.r*.67)*chip+.35*weld+.23*handle*shoulder,0.,1.);
	vec3 coat=mix(vec3(.037,.049,.052),vec3(.073,.083,.089),cut.y);
	coat=mix(coat,vec3(.036,.062,.061),repair);
	coat*=.54+2.74*rolled.r+.92*blot;
	vec3 steel=vec3(.27,.29,.305)*(.547+2.11*rolled+.55*hair+.5*blot);
	vec3 metal_tone=mix(coat,steel,bare);
	vec3 brass_tone=mix(vec3(.109,.062,.024),vec3(.432,.274,.097),.34+.66*rub);
	vec3 rust_tone=mix(vec3(.051,.019,.012),pits*vec3(.283,.184,.158),smoothstep(.0,.4,flakes));
	rust_tone*=.51+2.88*dirt.r+blot*.59;
	vec3 tarnish=mix(vec3(.034,.067,.049),vec3(.048,.038,.012),blot);
	vec3 base=mix(metal_tone,brass_tone,brass);
	base=mix(base,mix(rust_tone,tarnish,brass),oxide);
	float wet=clamp(.127+.6*planet_weather.y+.42*planet_weather.x*shoulder+.21*bed,0.,1.);
	// Moisture retained against the flanges and inside the foot casting.
	// The upturned shoulders catch more sky than the painted shank.
	float sole=1.-smoothstep(.004,.081+.049*blot,metal.y);
	float lip=1.-smoothstep(.002,.023,abs(metal.y-.072));
	float trap=clamp(.49*sole+.16*lip+.29*hidden,0.,.77);
	ALBEDO=base*(1.-.55*trap-.12*wet+.095*shoulder);
	AO=ao_rough.r*(1.-trap);
	AO_LIGHT_AFFECT=.45;
	METALLIC=mix(clamp(.18+.75*bare+.42*brass,.13,.94),.057,oxide);
	SPECULAR=.434;
	// Evaluate the normal of each projection in its own tangent frame.
	// This avoids a bright vertical seam across the turned mouldings.
	vec2 a=stock.zy+cut, b=stock.xz+cut.yx, c=stock.xy+cut;
	float damage=.49+.48*oxide;
	vec2 ma=mix(texture(oxide_n,a*1.68).rg,texture(flaking_n,a).rg,damage);
	vec2 mb=mix(texture(oxide_n,b*1.68).rg,texture(flaking_n,b).rg,damage);
	vec2 mc=mix(texture(oxide_n,c*1.68).rg,texture(flaking_n,c).rg,damage);
	float depth=.83+.38*oxide+.17*weld;
	NORMAL=normalize(weight.x*relief_normal(VERTEX,NORMAL,a,ma,depth)
		+weight.y*relief_normal(VERTEX,NORMAL,b,mb,depth)
		+weight.z*relief_normal(VERTEX,NORMAL,c,mc,depth));
	float width=mix(.49-.21*bare-.06*brass+.138*blot-.068*repair,ao_rough.g*.84,oxide);
	ROUGHNESS=filtered_roughness(clamp(width-.18*wet,.213,.9),NORMAL);
}
