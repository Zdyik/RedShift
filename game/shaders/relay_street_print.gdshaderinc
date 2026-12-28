// Two 2 x 2 and two 2 x 3 print masters. The original 4 x 8 index is
// retained in the mesh so that route maps and safety signs stay intact.
#include "res://shaders/relay_provisions.gdshaderinc"
uniform sampler2D street_orbit : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D street_market : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D street_shops : source_color, filter_linear_mipmap_anisotropic, repeat_disable;

int street_tile(int cell_id){
	// In relay_district.gd enum order. -1 keeps the original text or diagram.
	const int poster[32]=int[32](
		 4,14,15,16,  // Ghost Noodle, Holo Arcade, Spin Clinic, Stack Hotel
		17, 5,18,19,  // Parts & Spares, Seed Bank, Wash 24, Velvet Orbit
		 8, 6, 7, 9,  // Fresh Fish, Terrace Grown, Cloth & Thread, Salvage
		-1,-1,-1,-1,
		-1,-1,-1,-1,
		 2, 0, 1,-1,  // Breathe Deeper, Outbound, Nova Cola
		-1,-1,-1, 3,  // Grav Racer
		-1,-1,-1,-1
	);
	return poster[clamp(cell_id,0,31)];
}

vec3 street_picture(int tile,vec2 p,vec2 dx,vec2 dy){
	if(tile>=8 && tile<14)return provisions_picture(tile-8,p,dx,dy);
	vec2 grid=vec2(2.,tile<8?2.:3.);
	int slot=tile<8?tile%4:tile-14;
	vec2 origin=vec2(float(slot%2),float(slot/2));
	vec2 chart=(origin+street_crop(p,dx,dy))/grid;
	vec2 gx=clamp(dx,-STREET_MAX_GRAD,STREET_MAX_GRAD)/grid;
	vec2 gy=clamp(dy,-STREET_MAX_GRAD,STREET_MAX_GRAD)/grid;
	if(tile<4)return textureGrad(street_orbit,chart,gx,gy).rgb;
	if(tile<8)return textureGrad(street_market,chart,gx,gy).rgb;
	return textureGrad(street_shops,chart,gx,gy).rgb;
}
