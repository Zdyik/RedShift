shader_type sky;
render_mode use_half_res_pass;
#include "photo_sky_light.gdshaderinc"
void sky(){
	if (AT_HALF_RES_PASS) {
		vec4 bank=sky_column(EYEDIR,sunward,hour,AT_CUBEMAP_PASS?10:32,AT_CUBEMAP_PASS,AT_CUBEMAP_PASS);
		COLOR=bank.rgb;
		ALPHA=bank.a;
	}else{
		vec3 clear_sky=surface_sky(EYEDIR,AT_CUBEMAP_PASS);
		float sun=clamp(dot(EYEDIR,sunward),0.,1.);
		COLOR=sky_merge(clear_sky,HALF_RES_COLOR,sun,hour);
	}
}
