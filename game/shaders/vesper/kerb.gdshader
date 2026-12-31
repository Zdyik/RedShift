shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/rain_events.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/rain_contact.gdshaderinc"
#include "res://shaders/vesper/oxide_runoff.gdshaderinc"
uniform sampler2D aggregate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pore_visibility : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D surface : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D powder : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D old_line : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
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
	// A sheltered seam darkens both cast faces. Salts gather just outside
	// the wicking front rather than on the wet part of the riser.
	float lip = 1.-smoothstep(.002,.025,bed_edge);
	float soil = 1.-smoothstep(.002,.026+.011*dust,level);
	float wet = 1.-smoothstep(.009,.074,level+.018*(dust-.53)+.008*n.x);
	float salt = max(.0,wet-soil)*(1.-wet)*smoothstep(.11,.39,dust);
	vec3 chips = mix(stone*.77,vec3(.52,.268,.036)*(.62+2.43*stone),.89*painted);
	chips *= (.65+.32*dust+.16*lot_uv.z)*(1.-.37*seam-.24*wet);
	float shade = max(soil,max(seam,lip));
	ALBEDO = mix(chips,stone*.44,knock)*(1.-.42*shade)+vec3(.049,.037,.027)*salt;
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
	vec3 bitangent = cross(tangent,NORMAL);
	float top=clamp((mat3(INV_VIEW_MATRIX)*NORMAL).y,.0,1.);
	NORMAL = normalize(NORMAL+(n.x*tangent+n.y*bitangent)*(.48+.54*knock));
	float px=.57*length(fwidth(UV));
	// In the precast mesh V runs *down* over the eased arris. The
	// unfolded UV keeps each trickle on the same path around that turn.
	vec2 path=UV*vec2(1.,-1.)+lot_uv.xy;
	float porous=clamp(.23+.61*dust+.24*knock-.46*painted,.0,1.);
	float exposed=(1.-.68*shade)*(.71+.29*pore_ao);
	rain_contact(path,street,tangent,-bitangent,VIEW,mat3(INV_VIEW_MATRIX),px,TIME,exposed,porous,top,ALBEDO,NORMAL,ROUGHNESS,EMISSION);
}
