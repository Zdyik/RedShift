shader_type spatial;
render_mode ambient_light_disabled, diffuse_burley, specular_schlick_ggx, cull_disabled, depth_draw_always;
#define WATER_OWN_ENV
#include "res://worlds/brumere/twilight_light.gdshaderinc"
#include "res://shaders/water_environment.gdshaderinc"
#include "res://worlds/brumere/estuary_body.gdshaderinc"
