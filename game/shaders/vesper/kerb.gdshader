shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/planet_shower.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/rain_contact.gdshaderinc"
#include "res://shaders/vesper/oxide_runoff.gdshaderinc"
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pore_visibility : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D powder : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D old_line : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 die;
varying float level;
varying float bed_edge;
varying vec2 street;

varying flat vec4 lot_uv;
void vertex(){
	die = COLOR.rgb;
	level = VERTEX.y;
	bed_edge = abs(VERTEX.z+.302);
	lot_uv = INSTANCE_CUSTOM;
	street=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 uv = UV*.67+lot_uv.xy+vec2(.0,COLOR.a);
	float px=.57*length(fwidth(UV));
	float detail=1.-smoothstep(.002,.014,px);
	float top=clamp((mat3(INV_VIEW_MATRIX)*NORMAL).y,.0,1.);
	vec3 stone = texture(aggregate,uv).rgb;
	float pore_ao = texture(pore_visibility,uv).r;
	float dust = texture(powder,uv).r;
	vec2 n = texture(surface,uv).xy*2.-1.;
	float damage = texture(old_line,UV*vec2(1.21,2.1)+lot_uv.zy).g;
	float edge = min(die.r,1.-die.r);
	float seam = 1.-smoothstep(.006,.034,edge);
	float knock = smoothstep(.14,.81,die.b+.31*abs(n.y));
	float painted = die.g*smoothstep(.05,.142,damage+.029*n.y-.041*seam);
	painted *= (1.-knock)*smoothstep(.041,.121,level+.012*n.x);
	// At hand distance resolve dark inclusions and bright fracture faces
	// left by exposed stone. The paint still spans the smallest pores.
	vec2 grain_uv=UV*1.72+lot_uv.zy;
	float flint=dot(texture(gravel,grain_uv).rgb,vec3(.31,.51,.18));
	vec2 chip_slope=texture(gravel_n,grain_uv).rg*2.-1.;
	float pits=smoothstep(.068,.207,flint);
	float grain=vnoise2(grain_uv*177.);
	float sand=vnoise2(grain_uv*392.);
	float scuff=smoothstep(.61,.89,grain+.38*pits+.16*seam);
	painted*=1.-detail*scuff*.69;
	float exposed_stone=detail*(1.-.76*painted);
	stone*=mix(1.,.48+.75*grain+.48*sand-.72*pits,exposed_stone);
	stone+=vec3(.127,.108,.071)*exposed_stone*smoothstep(.72,.91,sand);
	n+=chip_slope*(.27+.32*knock)*exposed_stone;
	// A sheltered seam darkens both cast faces. Salts gather just outside
	// the wicking front rather than on the wet part of the riser.
	float lip = 1.-smoothstep(.002,.025,bed_edge);
	float soil = 1.-smoothstep(.002,.026+.011*dust,level);
	float capillary=1.-smoothstep(.009,.071,level+.018*(dust-.53)+.008*n.x+.014*(grain-.5));
	float wet=capillary*sqrt(pore_wetness(.89));
	float salt = max(.0,wet-soil)*(1.-wet)*smoothstep(.11,.39,dust);
	vec3 chips = mix(stone*.77,vec3(.52,.268,.036)*(.62+2.43*stone),.89*painted);
	chips *= (.65+.32*dust+.16*lot_uv.z)*(1.-.37*seam-.24*wet);
	float shade = max(soil,max(seam,lip));
	ALBEDO = mix(chips,stone*.44,knock)*(1.-.42*shade)+vec3(.049,.037,.027)*salt;
	float lichen=capillary*smoothstep(.53,.84,.34*grain+.57*vnoise2(UV*21.+lot_uv.xy)+.37*seam);
	ALBEDO=mix(ALBEDO,vec3(.039,.048,.013)*(.34+grain),lichen*.84);
	ROUGHNESS = clamp(.14+.42*dust-.16*wet+.29*knock+.18*shade,.16,.87);
	vec2 grid=abs(mod(street+96.,192.)-96.);
	// Use the same chainage as the pavement on either side of the riser.
	// A separate mask in INSTANCE_CUSTOM identifies public squares.
	if(lot_uv.a<.5){
		float mottling=clamp(dust+.12*n.x+.21*seam,0.,1.);
		float aa=min(length(fwidth(street)),.04);
		vec4 pulse=vec4(0.);
		vec3 streak=curb_leach(min(grid.x,grid.y),max(grid.x,grid.y),level,aa,mottling,1.-pore_ao*.48,pulse);
		float fade=1.-smoothstep(11.,23.,length(VERTEX));
		deposit_oxide(streak*(1.-.45*pulse.z),mottling,.24+.41*wet,fade,ALBEDO,ROUGHNESS);
		wet_return(pulse*fade,ALBEDO,ROUGHNESS);
		n.y+=pulse.w*.19*fade;
	}
	// Paint bridges small pores. Retain the deeper scanned cavities
	// where the aggregate is exposed and the yellow coating has gone.
	AO = (1.-.53*shade)*mix(pore_ao,1.,.54*painted);
	AO_LIGHT_AFFECT = .21;
	vec3 tangent = normalize((VIEW_MATRIX*MODEL_MATRIX)[0].xyz);
	if(abs(dot(tangent,NORMAL))>.95)tangent=normalize((VIEW_MATRIX*MODEL_MATRIX)[2].xyz);
	vec3 bitangent = cross(tangent,NORMAL);
	// Pool in the shallow bed behind the crown. The wet boundary bends
	// the reflection around each trapped facet and recedes as it dries.
	float bed=.37*vnoise2(grain_uv*6.)+.24*vnoise2(grain_uv*17.)+.11*grain+.13*dust+.15*(1.-pore_ao);
	float storage=pore_wetness(clamp(bed+.17,.0,1.));
	float delta=bed-(.797-.361*storage);
	float fill=smoothstep(-.032,.052,delta)*storage*top*top*(1.-.73*knock)*(1.-.72*shade);
	float meniscus=exp2(-48.*abs(delta))*storage*top*detail;
	vec3 relief=n.x*tangent+n.y*bitangent;
	NORMAL=normalize(NORMAL+relief*mix(.48+.54*knock,.044,fill)+meniscus*chip_slope.x*bitangent*.21);
	ALBEDO*=1.-.29*fill;
	ROUGHNESS=mix(ROUGHNESS,.099,fill);
	// In the precast mesh V runs *down* over the eased arris. The
	// unfolded UV keeps each trickle on the same path around that turn.
	vec2 path=UV*vec2(1.,-1.)+lot_uv.xy;
	float porous=clamp(.23+.61*dust+.24*knock-.46*painted,.0,1.);
	float exposed=(1.-.68*shade)*(.71+.29*pore_ao);
	rain_contact(path,street,tangent,-bitangent,VIEW,mat3(INV_VIEW_MATRIX),px,TIME,exposed,porous,top,ALBEDO,NORMAL,ROUGHNESS,EMISSION);
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float fres=pow(1.-clamp(dot(VIEW,NORMAL),.0,1.),4.);
	EMISSION+=night_reflection(ray,vec3(street.x,level,street.y),ROUGHNESS)*(.043+.53*fres)*fill;
	EMISSION+=vec3(.025,.04,.052)*meniscus;
}
