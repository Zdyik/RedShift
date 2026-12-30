shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/relay_glass_optics.gdshaderinc"
uniform sampler2D street_scene : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 strike;
uniform float entry_side;
varying float outside;
uniform float reach=1.;
varying vec2 spot;
varying vec3 facet;

void vertex(){
	spot=VERTEX.xy;
	// Use one layer facing the observer on either side of the 61 mm sash.
	float front=sign(dot(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz,MODEL_MATRIX[2].xyz));
	outside=step(0.,entry_side*front);
	float d=length(spot);
	// Embed the split in the laminate. Its depth follows the two cones.
	float inlay=mix(.014*(1.-smoothstep(.013,.069,d)),.0036*(1.-smoothstep(.026,.088,d)),outside);
	VERTEX.z=(.0306-inlay)*front;
	facet=normalize(mat3(MODELVIEW_MATRIX)*vec3(NORMAL.xy,NORMAL.z*front));
}
void fragment(){
	vec2 p=spot+strike;
	if(abs(p.x)>.984 || abs(p.y)>1.307 || (p.x<-.821 && abs(p.y+.55)<.074))discard;
	float r=length(spot);
	float front=1.-smoothstep(reach*1.33,reach*1.33+.042,r);
	if(front<=.0)discard;
	float px=max(length(dFdx(spot)),length(dFdy(spot)));
	float glow=1.-smoothstep(.025,.19,abs(r-reach*1.33));
	vec3 n=normalize(facet);
	if(dot(n,VIEW)<0.)n=-n;
	vec3 ray=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,n));
	vec3 reflected=glass_light(ray,.16);
	vec3 frost=vec3(.82,.96,.93);
	// A narrow reflective bevel, a darker opposing face, and a sliver
	// of refracted background. Band-limit these separately at distance.
	float aa=clamp(px/.006*.59,.019,.66);
	float distant=smoothstep(.00068,.0047,px);
	float t=UV.y;
	float width=mix(.014+.043*t,.102*t,distant);
	float x=UV.x+.023*sin(692.*spot.x+310.*spot.y)+.014*sin(dot(spot,vec2(563.,-428.)));
	float rim=1.-smoothstep(max(0.,width-aa),width+aa,abs(x-.046));
	float shade=1.-smoothstep(.0,width*1.24+aa,abs(x+.103*t));
	float bevel=1.-smoothstep(.0,width*2.24+aa,abs(x+.021));
	vec2 offset=vec2(n.x,-n.y)*.0038*PROJECTION_MATRIX[1][1]/max(.12,-VERTEX.z);
	vec3 refracted=textureLod(street_scene,clamp(SCREEN_UV+offset,vec2(.001),vec2(.999)),.38).rgb;
	float angle=sheet_fresnel(abs(dot(n,VIEW)));
	float scatter=.5+.5*sin(spot.x*217.+spot.y*326.+t*39.);
	float energy=.024+.072*t+.105*scatter+.23*angle+.23*distant+.46*glow;
	vec3 flash=reflected*(.87+angle*1.55)+frost*energy;
	vec3 color=mix(refracted*.81,vec3(.003,.012,.022),shade*.94);
	color=mix(color,flash,rim);
	float alpha=max(max(.68*shade,.39*bevel),rim*(.49+.44*t))*min(1.,.0046/max(px,.0001));
	NORMAL=n;
	ROUGHNESS=.094;
	SPECULAR=.058;
	ALBEDO=vec3(.003);
	EMISSION=color;
	ALPHA=clamp(alpha*front*smoothstep(mix(.024,.013,outside),mix(.067,.036,outside),r),.0,1.);
}
