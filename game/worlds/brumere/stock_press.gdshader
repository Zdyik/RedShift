shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/patina.gdshaderinc"

uniform sampler2D tiles : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D botany : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D trade : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D binding : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D folio : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D postage : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D dispatch : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D news : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D fibre : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 lamps[8];
uniform vec3 lamp_c[8];
uniform int lamp_n = 0;
instance uniform float print_lot : instance_index(3) = 0.;
varying vec3 local;
varying vec3 facing;
varying flat int kind;
varying flat vec2 origin;
varying flat vec2 span;
varying flat int design;

void vertex(){
	local = VERTEX;
	facing = NORMAL;
	kind = int(UV2.x+.5);
	float tile = UV2.y;
	// The same shop always keeps its edition when its district streams back in.
	if(kind==0 || kind==2) tile = mod(tile+print_lot,16.);
	if(kind==1 && tile<8.) tile = mod(tile+print_lot,8.);
	if(kind==3 && tile>=2.) tile = 2.+mod(tile+print_lot,2.);
	if(kind==4) tile = mod(tile+print_lot,10.);
	if(kind==5) tile = mod(tile+print_lot,4.);
	// Preserve the shop's trade mark and vary only the two end tiles.
	if(kind==6 && tile>=6.) tile = 6.+mod(tile-6.+print_lot,3.);
	design = int(tile+.5);
	vec2 grid = kind<2 ? vec2(4.) : (kind==2 ? vec2(8.,2.) : vec2(2.));
	if(kind==4 && design>=4){
		tile -= 4.;
		grid = vec2(2.,3.);
	}
	span = 1./grid;
	origin = vec2(mod(tile,grid.x),floor(tile/grid.x))*span;
}

void fragment(){
	// Limit the mip footprint within each cut, including at glancing angles.
	vec2 pad = min(vec2(.39),fwidth(UV)*.84+vec2(.011));
	vec2 st = origin + clamp(UV,pad,1.-pad)*span;
	vec2 dx = clamp(dFdx(UV),vec2(-.24),vec2(.24))*span;
	vec2 dy = clamp(dFdy(UV),vec2(-.24),vec2(.24))*span;
	float footprint = max(length(dFdx(UV)),length(dFdy(UV)));
	vec3 c;
	if(kind==0) c=textureGrad(botany,st,dx,dy).rgb;
	else if(kind==1) c=textureGrad(trade,st,dx,dy).rgb;
	else if(kind==2) c=textureGrad(binding,st,dx,dy).rgb;
	else if(kind==3) c=textureGrad(folio,st,dx,dy).rgb;
	else if(kind==4 && design>=4) c=textureGrad(dispatch,st,dx,dy).rgb;
	else if(kind==4) c=textureGrad(postage,st,dx,dy).rgb;
	else if(kind==6){
		// Face paired impressions towards the pull. The teapot's
		// spout points left on the original transfer.
		bool mirror = design<6 && (design==2 ? local.x<0. : local.x>0.);
		c = patina_face(tiles,float(design),mirror ? vec2(1.-UV.x,UV.y) : UV,footprint);
	}
	else c=textureGrad(news,st,dx,dy).rgb;
	bool leather = kind==2 || (kind==3 && design>=2);
	float gold = leather ? smoothstep(.12,.52,c.r)*smoothstep(.03,.18,c.r-c.b) : 0.;
	vec2 grain = UV*(kind==2 ? vec2(.12,.48) : vec2(.43,.38));
	vec2 fibres = texture(fibre,grain).rg;
	float enamel = 0.;
	if(kind==6){
		// Shallow crowned glaze over a fired clay body. Fall off towards
		// the brass lip, keeping the decorated centre glossy.
		vec2 q = UV*2.-1.;
		float rim = smoothstep(.82,1.,max(abs(q.x),abs(q.y)));
		fibres = .5+q*vec2(1.,-1.)*(.015+.061*rim);
		c *= .91-.23*rim;
		enamel = .248+.095*rim+.052*(1.-c.g);
	}
	// Foil on leather catches the lamp on the crown. On wrapped labels
	// the variation in ink and the indentation follow the bottle curvature.
	float ink = 1.-smoothstep(.044,.41,dot(c,vec3(.2126,.7152,.0722)));
	float height = kind==6 ? 0. : (leather ? .000134*gold : -.000049*ink);
	vec3 n = bump_dd(VERTEX,NORMAL,height,1.);
	NORMAL = relief_normal(VERTEX,n,grain,fibres,kind==6 ? 1. : (leather ? .30 : .18));
	if(!leather && kind!=6){
		float fibres_showing = smoothstep(.09,.21,length(fibres-.5))*ink;
		c = mix(c,vec3(.492,.326,.168),.074*fibres_showing);
	}
	ALBEDO = c;
	ROUGHNESS = kind==6 ? filtered_roughness(enamel,NORMAL) : clamp((leather?.52:.74)+(fibres.x-.5)*.25-.17*gold,.29,.91);
	METALLIC = .64*gold;
	if(kind!=5 || UV2.y>.5){
		vec3 light_sum = vec3(0.);
		for(int i=0;i<lamp_n;i++){
			vec3 delta = lamps[i].xyz-local;
			float d = length(delta);
			float fall = max(0.,1.-d/lamps[i].w);
			float cosine = max(0.,dot(normalize(facing),delta/max(.01,d)));
			light_sum += lamp_c[i]*fall*fall*(.08+.92*cosine)/(1.+d*d*.1);
		}
		EMISSION = c*light_sum*.58*(1.-.41*gold);
	}
}
