shader_type spatial;
#include "res://shaders/emitter.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
uniform sampler2D patina : filter_linear_mipmap, repeat_enable;
uniform sampler2D brushing : hint_normal, filter_linear_mipmap, repeat_enable;

// Charging bays only. Rail passengers and optics use rail_stock.gdshader.
// The forge packs roughness, metal,
// emission / 12 and the surface family into one additional vertex channel.
varying vec3 paint;
varying vec3 finish;
varying vec3 local;
varying vec3 axis;
varying flat int family;
varying flat float carriage;

void vertex() {
	family = int(CUSTOM0.w * 32.0 + 0.5);
	paint = pow(family == 14 ? INSTANCE_CUSTOM.rgb : COLOR.rgb, vec3(2.2));
	finish = CUSTOM0.xyz;
	local = VERTEX;
	axis = NORMAL;
	carriage = INSTANCE_CUSTOM.a;
}

void fragment() {
	vec3 glow = paint * finish.b * 12.0;
	float coast = min(1.0, fwidth(local.x) + fwidth(local.y) + fwidth(local.z));
	float edge = min(UV2.x - abs(UV.x), UV2.y - abs(UV.y));
	float bevel = 1.0 - smoothstep(0.0, 0.018 + coast * 0.4, edge);
	vec3 spec = vec3(0.0);
	float fine = 1.0-smoothstep(.016,.127,coast);
	vec2 chart = local_chart(local,axis)*.66;
	float grain = texture(patina,chart).r-.66;
	float metal = finish.g;
	float rough = finish.r;
	bool glazing = family == 6;
	if (glazing || family == 14 || finish.g > 0.2) {
		float weight = (glazing ? .025 : .213)*fine;
		NORMAL = relief_normal(VERTEX,NORMAL,chart,texture(brushing,chart).xy,weight);
		rough += weight*grain;
		vec3 ray = mat3(INV_VIEW_MATRIX) * reflect(-VIEW, NORMAL);
		vec3 world = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		float fresnel = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.8);
		vec3 city = night_reflection(ray,world,rough);
		spec = city * (.147 + .48*fresnel + .061*bevel*fine) * (glazing ? 1.0 : metal);
	}
	if (finish.b>.001 && !glazing && family!=3) {
		glow = led_lens(glow,UV,UV2,coast*.52,dot(NORMAL,VIEW),carriage);
	}
	if (family == 2) {
		float blink = fract(TIME * 1.55 + carriage);
		glow *= .16+.84*smoothstep(.78,.825,blink)*(1.-smoothstep(.962,1.,blink));
	}
	ALBEDO = paint*(1.+fine*grain*.31);
	if(finish.b>.001 && !glazing && family!=3) ALBEDO *= .21;
	ROUGHNESS = filtered_roughness(rough,NORMAL);
	METALLIC = metal;
	CLEARCOAT = .41*metal;
	CLEARCOAT_ROUGHNESS = .14;
	EMISSION = glow + spec + ALBEDO * 0.045;
}
