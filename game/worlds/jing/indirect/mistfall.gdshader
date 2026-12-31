shader_type spatial;
render_mode ambient_light_disabled, blend_mix, cull_disabled, depth_draw_never, diffuse_burley, specular_schlick_ggx;
#define WATER_OWN_ENV
#include "res://worlds/jing/photo_sky_light.gdshaderinc"
#include "res://shaders/water_environment.gdshaderinc"
#include "res://worlds/jing/mistfall_body.gdshaderinc"
