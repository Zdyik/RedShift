// Shared metric fillet on kerbs, wall plinths and the small stone shoes
// under pilasters. Heights remain relative to the pavement of this block.
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "workshop_sheet.gdshaderinc"
uniform sampler2D freestone : source_color, repeat_disable, filter_linear_mipmap_anisotropic;

uniform sampler2D ashlar : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ashlar_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ashlar_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D worn_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D silt : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 local_n;
varying vec3 view_n;
varying flat vec3 span;
varying flat float shift;
varying flat float dressing;

void vertex(){
	span = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	shift = INSTANCE_CUSTOM.z;
	dressing = 0.;
	if (INSTANCE_CUSTOM.y>2.5) {
		// The oriel has actual bevels, sockets and cut beds. Preserve its
		// metric profile and vary only the exposed depth per opening.
		dressing = min(1.34,UV2.x);
		VERTEX.z *= .925+.15*shift;
		if (abs(UV2.y)>.01) {
			float knock = smoothstep(.68,1.,hash13(vec3(VERTEX.x,sign(UV2.y),shift)*31.));
			VERTEX.z -= knock*abs(UV2.y)*.023;
			VERTEX.y -= knock*UV2.y*.014;
		}
		local = VERTEX*span;
	} else {
		vec3 corner = sign(VERTEX);
		float radius = mix(.006,.014,hash13(corner+shift*34.));
		local = corner*(span*.5-(1.-abs(NORMAL))*radius);
		VERTEX = local/span;
	}
	local_n = NORMAL;
	view_n = mat3(MODELVIEW_MATRIX)*(NORMAL/span);
}

void fragment(){
	vec3 n = normalize(local_n);
	vec2 p = local_chart(local,n);
	bool kerb = COLOR.a<.1;
	float height = max(0.,local.y+COLOR.a-(kerb ? 0. : .12));
	float detail = 1.-smoothstep(13.,47.,-VERTEX.z);
	vec2 uv = p*vec2(.59,.72)+shift*3.72;
	vec3 grain = texture(ashlar,uv).rgb;
	float pores = texture(ashlar_r,uv).r;
	float chalk = texture(grime,p*.83+shift).g;
	float speck = texture(silt,p*1.31+shift).r;
	vec2 slope = texture(ashlar_n,uv).rg;
	// Each kerbstone has a fine butt joint that wraps over the rounded lip.
	// Tall jambs use horizontal beds, including their short returns.
	bool jamb = !kerb && span.y>1.3 && max(span.x,span.z)<.85;
	float axis = jamb ? local.y : (kerb ? (span.x>span.z ? local.x : local.z) : p.x);
	float course = (axis+shift*.59)/(jamb ? .618 : (kerb ? 1.061 : 1.39));
	float lengthwise = jamb ? span.y : max(span.x,span.z);
	float edge = abs(fract(course+.5)-.5);
	float px = max(.001,fwidth(course)*.45);
	float joint = (1.-smoothstep(.001,.005+px,edge))*detail*step(1.,lengthwise);
	if (dressing>0.) joint=0.;
	if(kerb){
		// The top tread is worn and oiled. The rougher vertical face
		// retains its chisel marks. Do not run brick courses over the lip.
		float tread = smoothstep(.35,.88,abs(n.y));
		vec2 lot = hash22(vec2(floor(course+.5),shift));
		// Derivatives remain continuous where the next block starts.
		vec2 chart = p*.94;
		vec2 dx = dFdx(chart);
		vec2 dy = dFdy(chart);
		chart += lot;
		vec3 flecks = textureGrad(grime,chart,dx,dy).rgb;
		vec2 flint = textureGrad(worn_n,chart,dx,dy).rg;
		grain = mix(grain,vec3(.17,.161,.144)+flecks*.97,.55+.45*tread);
		grain *= .77+.42*lot.x;
		slope = mix(slope,flint,.48+.52*tread);
		pores = mix(pores,.46+lot.y*.23,.82*tread);
	}
	float lit = smoothstep(.01,.12,1.-max(abs(n.y),max(abs(n.x),abs(n.z))));
	float dry = clamp(.59+.71*pores+.22*chalk,0.,1.);
	vec3 stone = COLOR.rgb*clamp(.45+grain*1.12+.37*chalk,vec3(.47),vec3(1.31));
	// Split rock beneath a sawn top. Sandstone beds are strongest on
	// the exposed risers and the pilaster shoes, smoother on the tread.
	vec3 bed=workshop_sheet(freestone,p*vec2(.63,-.79),vec2(shift*59.,shift*17.));
	float relief=detail*(kerb ? .60-.35*abs(n.y) : .89);
	stone*=mix(vec3(1.),bed,relief);
	dry=clamp(dry+.129*(bed.g-1.)*relief,.39,.96);
	// Two nearby planes identify an actual arris, even where the projection
	// changes axis. Sand breaks out first at the head of a mortar joint.
	vec3 inset=max(span*.5-abs(local),vec3(0.));
	float to_edge=min(max(inset.x,inset.y),max(min(inset.x,inset.y),inset.z));
	float exposed=(1.-smoothstep(.004,.023+.046*chalk,to_edge))*detail;
	float shelter=0.;
	if (dressing>0.) {
		// Runoff and recesses follow the actual moulding, not the unit
		// bounding box. Broad chisel cuts pick up a narrow worn highlight.
		shelter=1.-smoothstep(.02,.23,local.z);
		exposed=detail*lit;
		stone*=dressing*(1.-.29*shelter-.19*max(0.,-n.y));
	}
	float chip=exposed*smoothstep(.20,.47,1.27*chalk+speck*.35+.16*joint);
	float cut=chip*(.47+.53*pores);
	stone *= 1.-.41*joint+.087*lit+.26*cut-.12*exposed*speck;
	dry=clamp(dry+.09*cut,.39,.97);
	// Wicking changes the diffuse colour over a wider band than the
	// surface liquid. Deposits collect at the irregular drying front.
	float tide = (kerb ? .066 : .134)*(.51+.63*chalk+.46*speck+.73*vnoise2(p*2.54));
	float saturated = 1.-smoothstep(.002,tide,height);
	float rim = 1.-smoothstep(.0,.021,abs(height-.78*tide));
	float wet = saturated*smoothstep(.21,.72,.39*speck+.51*chalk+.33*saturated);
	stone *= mix(vec3(1.),vec3(.51,.55,.57),saturated);
	stone += vec3(.023,.02,.014)*rim*speck*detail;
	float recess = 1.-smoothstep(.0,kerb ? .044 : .071,height);
	vec3 vn = normalize(view_n);
	NORMAL = relief_normal(VERTEX,vn,uv,slope,detail*.68*(1.-.68*wet));
	NORMAL = bump_dd(VERTEX,NORMAL,bed.g*.0022*relief*(1.-.73*wet)-.004*cut-.003*joint,1.);
	ALBEDO = stone;
	ROUGHNESS = filtered_roughness(mix(dry,.26,wet),NORMAL);
	AO = (1.-.33*joint)*(1.-.29*recess)*(1.-.32*shelter);
	AO_LIGHT_AFFECT = .16;
}
