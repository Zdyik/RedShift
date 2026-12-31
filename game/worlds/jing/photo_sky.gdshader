shader_type sky;
#include "photo_sky_light.gdshaderinc"
void sky() {
	COLOR = surface_sky(EYEDIR, AT_CUBEMAP_PASS);
}
