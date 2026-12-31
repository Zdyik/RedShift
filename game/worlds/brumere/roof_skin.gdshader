// Local metre charts. The flue never changes its brick bond on an origin shift.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"

uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D plate : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D oxide_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec2 metres;
varying float to_cap;
varying flat float lot;
varying flat float sheet;
varying flat float tank;

void vertex(){
	vec3 span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	lot=INSTANCE_CUSTOM.z;
	// Rolled sheet and rectangular hearth stacks share one box stream.
	sheet=float(INSTANCE_CUSTOM.y>.5 && span.z<.1);
	tank=float(INSTANCE_CUSTOM.y<.5 && span.x>9.);
	// The instance bounds enclose the eave. Set back just the ridge end
	// to meet the folded hips, preserving full-size sheets at the bottom.
	if(sheet>.5 && VERTEX.y>0.) VERTEX.x*=COLOR.a;
	vec3 p=VERTEX*span;
	metres=local_chart(p,NORMAL);
	to_cap=.5*span.y-p.y;
	if(tank>.5){
		metres=vec2(UV.x*43.9823,p.y+5.75);
	}else if(INSTANCE_CUSTOM.y<.5){
		// Seven full repeats around the circumference, including the return
		// inside the mouth. UVs never wrap within a polygon.
		metres=vec2(UV.x*8.75,p.y);
		to_cap=28.*span.y-p.y;
	}
}

void fragment(){
	vec2 q=metres+lot*4.61;
	vec2 px=max(fwidth(metres),vec2(.0001));
	float visible=1.-smoothstep(.035,.183,max(px.x,px.y));
	float dust=texture(grime,q*.48).r;
	float runoff=texture(deposits,q*vec2(.54,.054)).r;
	float stain=smoothstep(.09,.56,runoff+dust*.64);
	float rough;
	if(tank>.5){
		// Riveted boiler plates. The lap joint changes side on every
		// course. Iron oxide washes down from the hoops and the rivet rows.
		float course=metres.y<2.4 ? 0. : (metres.y<5.75 ? 1. : (metres.y<9.1 ? 2. : 3.));
		float bay=metres.x*(24./43.9823)+course*.5;
		float edge=abs(fract(bay+.5)-.5)*1.8326;
		float seam=(1.-smoothstep(.004,.031+px.x,edge))*visible;
		vec2 to_rivet=vec2(edge-.103,fract(metres.y/.246+.5)*.246-.123);
		float rivet=(1.-smoothstep(.026,.049+px.y,length(to_rivet)))*visible;
		float top=course==0. ? 2.4 : (course==1. ? 5.75 : (course==2. ? 9.1 : 11.5));
		float wet=1.-smoothstep(.23,.5+1.23*stain,top-metres.y);
		float patch=hash12(vec2(mod(floor(bay),24.),course+lot));
		vec2 uv=q*vec2(.32,.26);
		vec3 plate_tint=texture(plate,uv).rgb;
		vec3 coat=COLOR.rgb*(.65+patch*.4+dust+plate_tint*.83);
		coat=mix(coat,vec3(.038,.071,.063),(.4*stain+.42*wet));
		ALBEDO=coat*(1.-.48*seam-.17*wet)+rivet*vec3(.051,.031,.009);
		METALLIC=.54-.27*stain;
		rough=.447-.12*wet+.18*runoff;
		NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(oxide_n,uv).rg,.42*visible);
		NORMAL=bump_dd(VERTEX,NORMAL,.018*rivet-.009*seam,visible);
	}else if(sheet>.5){
		// Cross-welts fall across the pitch. Rain collects above the fold
		// and scours a darker channel immediately below it.
		vec2 pitch=vec2(.791,2.14);
		vec2 bay=metres/pitch;
		float band=floor(bay.x+.5);
		bay.y+=.5*mod(band,2.);
		vec2 d=abs(fract(bay+vec2(0.,.5))-.5)*pitch;
		vec2 fold=1.-smoothstep(vec2(.004),vec2(.038,.017)+px*.5,d);
		float lap=max(fold.x,fold.y);
		vec2 uv=q*vec2(.39,.27);
		vec3 bloom=texture(plate,uv).rgb;
		float dent=texture(grime,q*vec2(.87,.27)).g;
		float patch=hash12(vec2(band,floor(bay.y))+lot);
		float sheen=smoothstep(.13,.44,dust+.19*stain+.28*dent);
		float oxides=texture(deposits,q*vec2(.42,.29)+.73).r;
		float scale=texture(grime,q*vec2(2.14,1.17)).g;
		vec3 lead=COLOR.rgb*(.72+dust+.34*stain+.62*patch*visible);
		lead*=.78+bloom*1.06+scale*.72;
		lead=mix(lead,vec3(.063,.085,.074),stain*.47);
		lead=mix(lead,vec3(.118,.103,.071),.58*smoothstep(.37,.91,oxides+scale));
		ALBEDO=lead*(1.-.38*lap*visible);
		METALLIC=.42-.19*stain;
		rough=.43-sheen*.28+.083*lap+.14*oxides;
		NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(oxide_n,uv).rg,.47*visible);
		NORMAL=bump_dd(VERTEX,NORMAL,.012*fold.x+.005*fold.y+.005*dent+.0023*scale,visible);
		// A broken, grazing reflection of the cloud ceiling on wet metal.
		vec3 reflected=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		float sky=smoothstep(-.27,.74,reflected.y);
		float glint=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		EMISSION=vec3(.113,.136,.143)*sky*(.072+.52*glint)*sheen*(1.-.81*oxides);
	}else{
		vec2 uv=metres*vec2(.8,-.8)+lot;
		vec3 course=texture(brick,uv).rgb;
		float fired=texture(brick_r,uv).r;
		float soot=1.-smoothstep(.16,.81+2.36*stain,to_cap);
		float drips=(1.-smoothstep(.14,5.1,to_cap))*stain;
		vec3 wall=mix(COLOR.rgb*(.64+1.22*dust),course*(.6+1.17*COLOR.rgb),.63);
		wall*=.89+.34*runoff-.22*drips;
		ALBEDO=mix(wall,wall*.29+vec3(.006,.007,.008),soot)*COLOR.a;
		rough=.52+.33*fired-.17*drips;
		NORMAL=relief_normal(VERTEX,NORMAL,uv,texture(brick_n,uv).rg,1.31*visible);
	}
	ROUGHNESS=filtered_roughness(rough,NORMAL);
}
