shader_type sky;
#include "twilight_light.gdshaderinc"
void sky() {
	COLOR = surface_sky(EYEDIR, AT_CUBEMAP_PASS);
}
