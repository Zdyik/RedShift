shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "street_weather.gdshaderinc"

uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_arm : repeat_enable, filter_linear_mipmap_anisotropic;
varying flat vec2 offset;
varying flat int stock;
varying vec3 point;
varying vec3 face;

void vertex(){
	point=VERTEX;
	face=NORMAL;
	offset=fract(INSTANCE_CUSTOM.z*vec2(31.83,71.5));
	stock=int(CUSTOM0.y*2.+.5);
}

void fragment(){
	float fine=1.-smoothstep(9.,25.,length(VERTEX));
	float up=max(0.,normalize(face).y);
	float wet=rain_on_wall(mat3(INV_VIEW_MATRIX)*NORMAL);
	float low=1.-smoothstep(.002,.035,point.y);
	float ao=1.;
	float rough;
	vec3 c=COLOR.rgb;
	if(stock==0){
		// One chart continues over the crown. Oxide in COLOR tracks each bolt.
		vec2 q=UV+offset;
		float tooth=texture(grit,q*2.).r;
		float stain=texture(deposits,q).r;
		float aggregate=texture(flaking,q*vec2(1.,2.)).g;
		float scab=smoothstep(.11,.39,aggregate+.08*stain);
		float moss=low*smoothstep(.1,.35,stain+.41*tooth);
		c*=vec3(.146,.14,.124)*clamp(.16+2.7*tooth+.32*stain+.68*scab,.24,1.73);
		c=mix(c,vec3(.043,.053,.021),moss*.62);
		c*=1.-.21*wet;
		rough=.77-.24*wet-.17*low+.11*scab;
		ao=.99-.36*low;
		NORMAL=relief_normal(VERTEX,NORMAL,q,texture(bump,q).rg,1.3*fine);
		NORMAL=bump_dd(VERTEX,NORMAL,tooth+.31*scab,.0019*fine);
		METALLIC=0.;
	}else{
		bool skirt=stock==1;
		vec2 q=(skirt ? UV : local_chart(point,normalize(face))*3.1)+offset;
		vec3 scale=texture(flaking,q).rgb;
		vec3 arm=texture(flaking_arm,q).rgb;
		float soot=texture(deposits,q*2.).r;
		float edge=skirt ? 1.-smoothstep(.001,.007,min(abs(point.y-.116),abs(point.y-.078))) : .34;
		float bare=(1.-smoothstep(.068,.21,scale.g-.073*edge-.029*soot))*fine;
		float pit=(1.-smoothstep(.029,.11,scale.g))*bare;
		float foot=1.-smoothstep(.054,.081,point.y);
		// Narrow mineral trails travel down the flare, not across the fasteners.
		float stain=texture(deposits,vec2(q.x*3.,q.y*.39)).r;
		float trail=skirt ? smoothstep(.31,.61,stain+.12*soot)*smoothstep(.085,.14,point.y) : 0.;
		c*=.44+.39*arm.r+.22*soot;
		c=mix(c,vec3(.087,.081,.076),.47*bare);
		c=mix(c,vec3(.113,.055,.027)*(.64+scale.r),pit);
		c=mix(c,vec3(.038,.089,.071),.62*trail*fine);
		rough=.47+.21*arm.g-.14*up-.15*wet+.13*pit;
		ao=.74+.25*arm.r-.38*foot;
		METALLIC=(.45+.27*bare)*(1.-.82*pit);
		NORMAL=relief_normal(VERTEX,NORMAL,q,texture(flaking_n,q).rg,(.54+.46*pit)*fine);
		NORMAL=bump_dd(VERTEX,NORMAL,soot-.77*bare,.00062*fine);
	}
	ALBEDO=c;
	AO=ao;
	AO_LIGHT_AFFECT=.44;
	ROUGHNESS=filtered_roughness(clamp(rough,.17,.91),NORMAL);
}
