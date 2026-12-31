shader_type spatial;
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relay_lane_filter.gdshaderinc"
uniform sampler2D tar : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grains : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D binder : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float facet_width=93.46;
varying vec3 street;
varying flat vec3 surface;
varying flat vec3 stock;
void vertex(){
	street=VERTEX;
	surface=NORMAL;
	stock=CUSTOM0.xyz;
}
// Exactly the two angled wings and stem used on the low decks. Compute
// the footprint after rotation so oblique tips keep their correct width.
float arrow(vec2 p,vec2 dx,vec2 dy){
	vec2 pixel=abs(dx)+abs(dy);
	float ink=lane_band(p.x,.75,pixel.x)*lane_band(p.y,.0545,pixel.y);
	for(int i=-1;i<=1;i+=2){
		float s=float(i);
		mat2 local=mat2(vec2(cos(.647),s*sin(.647)),vec2(-s*sin(.647),cos(.647)));
		vec2 wing=local*(p-vec2(.53,s*.25));
		vec2 footprint=abs(local*dx)+abs(local*dy);
		ink=max(ink,lane_band(wing.x,.382,footprint.x)*lane_band(wing.y,.0625,footprint.y));
	}
	return ink;
}
void fragment(){
	vec2 p=street.xz;
	vec2 dx=dFdx(p),dy=dFdy(p);
	vec2 pixel=max(abs(dx)+abs(dy),vec2(.0001));
	float footprint=max(pixel.x,pixel.y);
	float fine=1.-smoothstep(.025,.13,footprint);
	vec3 pigment=pow(COLOR.rgb,vec3(2.2));
	// Raised parking brackets and the inset amber guidance lights are
	// actual solids. Limit the intensity of an unresolved narrow metal lip.
	vec2 cover=clamp(UV2*2./max(fwidth(UV),vec2(.0001)),vec2(.0),vec2(1.));
	float coverage=cover.x*cover.y;
	float rough=stock.x;
	float metal=smoothstep(.36,.59,stock.y)*.956;
	vec3 light=pigment*(stock.z*12.);
	if(abs(p.y)<14.){
		float z=abs(p.y);
		vec2 uv=p*.356;
		float grain=texture(tar,uv).g-.0804;
		float damp=texture(binder,uv).r-.7704;
		vec2 grit=texture(grains,uv).rg;
		float chips=clamp(grain*9.+damp*4.,-1.,1.);
		float tread=(1.-smoothstep(.08,.32+pixel.y,abs(abs(z-11.05)-.91+.13*grain)))*fine;
		pigment*=clamp(1.+.37*chips-.19*tread,.59,1.54);
		float period=facet_width/16.;
		float solid=lane_band(z-9.57,.039,pixel.y);
		float dashed=lane_band(z-12.52,.049,pixel.y)*lane_repeat(p.x-.5*period,2.46,period,pixel.x);
		float chalk=max(solid,dashed);
		vec2 dir=vec2(-sign(p.y),1.);
		vec2 place=vec2(p.x-clamp(round(p.x/30.),-1.,1.)*30.,z-11.05);
		float turn=arrow(place*dir,dx*dir,dy*dir);
		float wear=clamp(.87+.24*chips*fine,.45,1.)*step(.9,surface.y);
		vec3 paint=mix(vec3(.445,.459,.42),vec3(.827,.746,.586),turn);
		float ink=max(chalk,turn)*wear;
		pigment=mix(pigment,paint,ink);
		rough=clamp(.605+.43*damp-.085*tread-.137*ink,.39,.89);
		NORMAL=relief_normal(VERTEX,NORMAL,uv,grit,.72*fine*(1.-ink*.58));
	}else{
		pigment=mix(vec3(.104,.089,.076),pigment,.15+.85*coverage);
		light*=.24+.76*coverage;
		rough=mix(.68,rough,coverage);
		metal*=coverage;
	}
	ALBEDO=pigment;
	EMISSION=light;
	METALLIC=metal;
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	SPECULAR=.36;
}
