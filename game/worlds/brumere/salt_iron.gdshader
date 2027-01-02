shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"
#include "condensation.gdshaderinc"

uniform sampler2D flaking : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D flaking_arm : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scraped : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D deposits : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D scratches : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 stock;
varying vec3 face;
varying flat float cut;
varying flat float finish;

void vertex(){
	cut=INSTANCE_CUSTOM.z;
	stock=VERTEX;
	face=NORMAL;
	finish=UV2.x;
	// Camber is shared by the bars, their sockets and the cast knees.
	// The seat is fixed at both ends. Painted corrosion stays attached.
	float u=clamp(stock.x/(102./36.),0.,1.);
	float bow=4.*u*(1.-u)*smoothstep(.16,.34,min(stock.x,102./36.-stock.x))*(1.-step(2.5,finish));
	VERTEX.y+=bow*(.024*cut-.022+.005*sin(stock.y*5.+cut*31.));
	VERTEX.z+=bow*(.024*(fract(cut*23.)-.5)+.004*sin(stock.y*6.+cut*19.));
}

// Blend three metre charts. A single projection smears pits into long
// striations where a rolled edge turns away from that axis.
vec3 rolled(sampler2D scan,vec3 p,vec3 weights,vec2 offset){
	return texture(scan,p.zy+offset).rgb*weights.x+
		texture(scan,p.xz+offset).rgb*weights.y+
		texture(scan,p.xy+offset).rgb*weights.z;
}

void fragment(){
	vec3 n=normalize(face);
	float weld=step(1.5,finish)-step(2.5,finish);
	float brass=step(.5,finish)-step(1.5,finish);
	vec3 weight=n*n;
	weight*=weight;
	weight/=max(.001,weight.x+weight.y+weight.z);
	vec2 seed=fract(cut*vec2(18.17,29.43));
	vec3 map=stock*2.14;
	vec3 iron=rolled(flaking,map,weight,seed);
	vec3 arm=rolled(flaking_arm,map,weight,seed);
	vec3 mill=rolled(scraped,stock*1.84,weight,seed.yx);
	float spray=rolled(deposits,stock*vec3(7.9,1.34,7.9),weight,seed.yx).r;
	float scuff=rolled(scratches,stock*2.3,weight,seed*.7).r;
	float pixel=max(length(dFdx(stock)),length(dFdy(stock)));
	float close=1.-smoothstep(.0015,.008,pixel);
	float above=max(0.,n.y);
	float foot=1.-smoothstep(.06,.45+spray*.38,stock.y);
	float at_post=1.-smoothstep(.09,.33,min(abs(stock.x),abs(stock.x-102./36.)));
	float at_tie=1.-smoothstep(.02,.064,min(abs(stock.y-.172),abs(stock.y-.739)));
	float crown=above*smoothstep(1.06,1.19,stock.y);
	// Salt gathers below fittings and orange scale spreads preferentially
	// at the edge of the oxide. Keep worn bronze on the palm-facing arc.
	float patchiness=rolled(deposits,stock*3.13,weight,seed).r;
	float chip=smoothstep(.38,.91,1.-iron.b/max(.04,iron.r))*(.83+.17*arm.r);
	float age=clamp(.07+.24*foot+.19*at_post+.12*at_tie+.23*spray+.18*cut-.25*crown,.0,1.);
	float rust=smoothstep(.46,.97,age*.405+chip*.48+.28*patchiness+.05*weld);
	rust*=1.-.87*brass;
	vec3 enamel=COLOR.rgb*(.63+2.8*mill+.17*scuff+.42*iron.g);
	float rubbed=clamp(crown*(.41+.33*spray)+.63*scuff+.07*weld,.0,.83);
	vec3 alloy=mix(vec3(.23,.206,.174),vec3(.32,.218,.136),brass);
	vec3 base=mix(enamel,alloy,rubbed);
	float verde=brass*smoothstep(.26,.79,spray+.46*chip+.33*age)*(1.-.78*crown);
	base=mix(base,vec3(.031,.093,.079),verde*.79);
	vec3 scale=mix(vec3(.039,.018,.011),vec3(.162,.055,.023),smoothstep(.062,.49,iron.r));
	base=mix(base,scale*(.59+.32*arm.r+.43*spray),rust);
	float salt=smoothstep(.39,.87,spray+.11*foot+.14*above)*.21;
	vec2 slope=vec2(.0);
	float bead=.0;
	if(weld>.5){
		// UV.x counts the passes around one continuous raised fillet.
		// Curl each edge of the puddle back inwards and filter it out
		// once the spacing becomes smaller than a screen pixel.
		float turn=UV.x+.58*UV.y*UV.y+.187*sin(1.08*UV.x+cut*7.)+.097*sin(UV.x*2.7);
		float fade=1.-smoothstep(.17,.53,fwidth(turn));
		float a=TAU*turn;
		bead=(.54+.46*cos(a))*fade;
		slope+=vec2(.173,.132*UV.y)*sin(a)*fade;
		base*=.73+.23*bead;
	}
	float wet=clamp(.085+.12*foot+.27*spray+.68*planet_weather.y+.26*planet_weather.x*above,.0,1.);
	ALBEDO=mix(base,vec3(.39,.376,.314),salt*(1.-wet))*(1.-.19*wet);
	AO=arm.r*(1.-.22*foot-.12*at_tie);
	METALLIC=clamp(.43+.36*brass+.34*rubbed+.28*weld-.67*rust-.56*verde-salt,.03,.92);
	float strength=.32+.48*rust+.34*close+.14*weld;
	vec3 normal_x=relief_normal(VERTEX,NORMAL,stock.zy,texture(flaking_n,map.zy+seed).rg+slope,strength);
	vec3 normal_y=relief_normal(VERTEX,NORMAL,stock.xz,texture(flaking_n,map.xz+seed).rg+slope,strength);
	vec3 normal_z=relief_normal(VERTEX,NORMAL,stock.xy,texture(flaking_n,map.xy+seed).rg+slope,strength);
	NORMAL=normalize(weight.x*normal_x+weight.y*normal_y+weight.z*normal_z);
	ROUGHNESS=filtered_roughness(.488+.29*rust+.16*verde+.081*(arm.g-.5)-.15*rubbed-.18*wet-.066*bead,NORMAL);
	SPECULAR=.41;
	if(finish>2.5){
		ALBEDO=COLOR.rgb*(.76+.29*mill+.39*spray+.15*chip);
		ROUGHNESS=.83-.19*wet;
		METALLIC=.0;
	}
}
