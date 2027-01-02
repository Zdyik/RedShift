shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"
#include "workshop_sheet.gdshaderinc"

uniform sampler2D ashlar : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ashlar_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grime : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D silt : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D freestone : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D worn_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 local;
varying vec3 axis;
varying flat float seed;
varying flat int kind;
varying float crease;

void vertex(){
	seed=INSTANCE_CUSTOM.z;
	local=VERTEX;
	axis=NORMAL;
	kind=int(UV2.x+.5);
	crease=UV2.y;
}

void fragment(){
	vec3 n=normalize(axis);
	vec2 uv=local_chart(local,n)*vec2(1.,-1.)+seed;
	float close=1.-smoothstep(13.,54.,-VERTEX.z);
	float pocket=max(0.,-crease);
	float upper=max(n.y,0.);
	float damp=smoothstep(.03,.84,planet_weather.y+.32*planet_weather.x);
	float run=texture(silt,uv*vec2(1.63,.24)).r;
	float grain=texture(grime,uv*1.11).g;
	float moss=texture(silt,uv*2.22).r;
	float shadow=clamp(.31*max(-n.y,0.)+.87*pocket+.36*run,.0,.77);
	vec3 chip=workshop_sheet(freestone,uv*vec2(.49,.73),vec2(seed*19.,seed*37.));
	vec3 base=texture(ashlar,uv*.66).rgb;
	// The figure is carved out of one block. Fuse the quarry grain across
	// deep undercuts so no horizontal bed joints run over the garment.
	if(local.y<2.89 && local.y>-.02 && local.z>-.21 && kind!=2) {
		base=vec3(.22+.42*grain);
		chip=mix(vec3(1.),chip,.57);
	}
	// Mineral runs go around a curl of drapery rather than restarting
	// where its normal changes axis. Pale lichen survives on projecting
	// arrises, black crust accumulates inside the flutes.
	vec2 atlas=vec2(local.x+.393*local.z,local.y-.18*local.z)+seed;
	float stain=texture(silt,atlas*vec2(2.37,.55)).g;
	float patch=texture(grime,atlas*4.419).g;
	float bloom=smoothstep(.341,.692,stain+.41*patch+.19*upper);
	float crust=smoothstep(.128,.603,.78*pocket+.58*stain+.44*grain);
	vec3 tone=vec3(.186,.181,.16);
	if(kind==2)tone*=1.18;
	if(kind==3)tone=vec3(.248,.25,.231);
	if(kind==4)tone*=.081;
	if(kind==5)tone*=.226;
	float wash=smoothstep(.21,.87,.33*run+.66*grain+.64*moss);
	float lichen=smoothstep(.37,.67,grain+.27*run+.269*moss+.15*upper);
	tone*=.54+.86*base+.62*grain+max(crease,0.);
	tone*=mix(vec3(1.),chip,.76*close);
	tone*=mix(vec3(1.),vec3(.347,.466,.257),lichen);
	tone*=mix(vec3(1.),vec3(.488,.537,.594),wash*damp);
	tone=mix(tone,tone*vec3(.48,.447,.416),crust*.81);
	tone+=vec3(.077,.071,.043)*bloom*(.31+1.27*patch)*close*(1.-shadow);
	tone*=1.+.194*smoothstep(.012,.138,crease);
	// Accumulated smoke underneath the cowl. Keep the carved hands
	// outside this recess even when viewed exactly along the portal.
	if(kind==3){
		float inside=smoothstep(2.18,2.41,local.y)*(1.-smoothstep(.052,.271,abs(local.x)));
		shadow=clamp(shadow+.53*inside*(1.-smoothstep(.378,.552,local.z)),0.,.89);
	}
	ALBEDO=tone*(1.-.65*shadow);
	vec2 slope=mix(texture(ashlar_n,uv*.71).rg,texture(worn_n,uv*1.63).rg,.75);
	NORMAL=relief_normal(VERTEX,NORMAL,uv,slope,.54*close);
	NORMAL=bump_dd(VERTEX,NORMAL,(chip.g*.0018+lichen*.0018+bloom*.0019-crust*.0008)*close,1.);
	AO=1.-shadow;
	AO_LIGHT_AFFECT=.52;
	ROUGHNESS=filtered_roughness(.836-.326*upper*damp-.153*wash-.119*bloom*damp,NORMAL);
}
