shader_type spatial;
render_mode ambient_light_disabled, cull_disabled, diffuse_burley, specular_schlick_ggx, depth_draw_always;
#define WATER_OWN_ENV
#include "res://worlds/jing/photo_sky_light.gdshaderinc"
#include "res://shaders/water_environment.gdshaderinc"
#include "res://worlds/jing/river_supports.gdshaderinc"
#include "res://worlds/jing/photo_water_body.gdshaderinc"
