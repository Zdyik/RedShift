// Roll-coated locker fronts and brushed stock on the two decks of the Kestrel.
// Coordinates in the fabricated part, so the brushing follows the ship in flight.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relief.gdshaderinc"
#define KESTREL_PASSAGE
#include "res://shaders/kestrel_cabin.gdshaderinc"

uniform vec3 paint : source_color;
uniform float gloss_roughness = .39;
uniform float metal_fraction = .0;
uniform int stock = 10;
uniform bool workshop = false;
uniform bool printed = false;
uniform sampler2D plates : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D metal_plate_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D metal_plate_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D metal_plate_r : repeat_enable, filter_linear_mipmap_anisotropic;

varying vec3 pos;
varying vec3 axis;

void vertex() {
	pos = VERTEX;
	axis = NORMAL;
}

// Solid angle of a luminous ceiling strip along the reflected cone.
// This supplies a narrow hot edge that the long box probe cannot resolve.
// Beam width increases with roughness and distance to the emitter.
float strip_highlight(vec3 pos_local, vec3 reflected, float rough, float plane_y) {
	float rise = max(0., plane_y - pos_local.y);
	float travel = rise/max(.04,reflected.y);
	float hit = abs(pos_local.x + reflected.x*travel);
	float width = .08 + travel*rough*rough*.69;
	float band = max(0.,hit-.20);
	return smoothstep(.05,.24,reflected.y)*(.19/(.19+width))*exp(-band*band/(width*width));
}

void fragment() {
	vec2 chart = local_chart(pos, axis);
	vec2 dx = dFdx(chart), dy = dFdy(chart);
	float footprint = max(length(dx), length(dy));
	float resolved = 1. - smoothstep(.008, .065, footprint);
	bool machined = stock == BRUSHED;
	bool enamel = stock == PEEL;
	vec2 pitch = machined ? vec2(.24,1.38) : vec2(.36,.40);
	vec2 uv = chart * pitch;
	float variation = textureGrad(metal_plate_r,uv,dx*pitch,dy*pitch).r - .55;
	vec2 tooth = textureGrad(metal_plate_n,uv,dx*pitch,dy*pitch).rg;
	float roll = resolved * (machined ? .34 : (enamel ? .064 : .17));
	NORMAL = relief_normal(VERTEX,NORMAL,chart,tooth,roll);

	if (machined && !workshop) {
		// Brush the extrusion along the fold. Resolve individual milling
		// marks only while they are wider than a sample footprint.
		vec2 lines = vec2(7.,348.);
		float near_gain = 1.-smoothstep(.0006,.004,footprint);
		float groove = vnoise2(chart*lines)-.5;
		variation += near_gain*.72*groove;
	}
	// Keep the high-frequency enamel peel and the mill grain separate from
	// the long waves in the sheet. Fade the fine slopes before they alias.
	Relief grain = relief_flat();
	if (relief_detail > .5 && footprint < .014) {
		float gain = relief_stuff_gain(stock) * (1.-smoothstep(.004,.014,footprint));
		relief_add(grain,relief_grain(stock,chart,false,relief_stuff_pitch(stock),dx,dy),gain);
		vec3 u, v;
		relief_frame(VERTEX,NORMAL,dx,dy,u,v);
		NORMAL = relief_tilt(NORMAL,u,v,grain.slope);
	}
	float height = workshop ? pos.y : pos.y-4.;
	float edge = 1.-COLOR.g;
	float seal = 1.-COLOR.r;
	float grain_scale = machined ? .42 : .26;
	float dirt = smoothstep(.05,.85,seal);
	float foot = 1.-smoothstep(.01,.38,abs(height));
	float brush = vnoise3(pos*vec3(1.9,7.4,1.9));
	float scuff = foot * (.28+.72*brush) * (workshop ? .34 : .15);
	float touch = (1.-smoothstep(.025,.17,abs(height-1.02))) * (1.-abs(axis.y));
	float polish = clamp(.48*edge+.29*touch,.0,1.);
	float r = gloss_roughness + variation*grain_scale*resolved + .085*dirt
		+ .24*scuff - .18*polish + grain.rough;
	vec3 base = paint * (.96 + .08*brush) * mix(.96,1.,COLOR.b);
	// Keep the scan's mill scale on unpainted stock. It must not show
	// through the lacquer or disturb the contrast of printed legends.
	if (!printed && !enamel && metal_fraction>.4) {
		float mill=textureGrad(metal_plate_d,uv,dx*pitch,dy*pitch).g-.03;
		base*=1.+resolved*(1.-.5*polish)*clamp(mill*3.7,-.085,.096);
	}
	base *= (1.-.39*dirt)*(1.-scuff);
	if (printed) {
		base = texture(plates,UV).rgb;
		r = gloss_roughness + .045*variation;
	} else if (!workshop && relief_detail > .5 && footprint < .014 && height < 2.15) {
		// The two mask channels share sRGB storage with the labels above.
		// A square root brings their values back near the painted weights.
		// Explicit gradients keep the repeated strip stable over UV seams.
		vec2 pitch_wear = 1./vec2(.44,.15);
		vec2 period = vec2(.978,.341);
		vec2 wear_uv = vec2(.011,.641) + fract(chart*pitch_wear)*period;
		vec2 trace = sqrt(textureGrad(plates,wear_uv,dx*pitch_wear*period,dy*pitch_wear*period).rg);
		float latch = 1.-smoothstep(.08,.24,abs(height-1.91));
		float rub = max(touch,latch)*smoothstep(.2,.65,metal_fraction);
		float contact = max(max(touch,foot),latch);
		float amount = contact*(1.-smoothstep(.003,.014,footprint));
		r += amount*(.29*trace.r+.18*trace.g-.083*rub);
		base *= 1.-amount*(.12*trace.g+.08*trace.r);
	}
	ALBEDO = mix(base,vec3(.34,.36,.37),.11*edge*edge);
	METALLIC = metal_fraction;
	ROUGHNESS = relief_rough(filtered_roughness(clamp(r,.12,.84),NORMAL),grain);
	AO = COLOR.r * grain.ao;
	AO_LIGHT_AFFECT = .68;
	// Sample the same irradiance as the neighbouring floor. Don't light
	// metal or the shadow at the back of a recess like a diffuse reflector.
	EMISSION = vec3(0.);
	if (relief_detail > 1.5) {
		EMISSION = cabin_bounce(pos,axis,ALBEDO) * AO * (1.-metal_fraction);
	}
	// Sky visibility is lower along the edges of a pressure frame. The
	// toe and rail occlude the backing sheet, not the handle itself.
	if (passage_light.w>.5 && !workshop) {
		vec2 bay = passage_bay(pos.z);
		float side = abs(pos.x);
		float inset = bay.y-abs(bay.x);
		float frame = 1.-smoothstep(.078,.32,abs(inset));
		float shell = smoothstep(1.09,1.153,side);
		float skirt = 1.-smoothstep(.01,.35,height);
		float shadow = (1.-smoothstep(.02,.126,abs(height-.97))) * smoothstep(1.11,1.182,side);
		float recess = (1.-smoothstep(.016,.132,abs(height-1.23))) * smoothstep(1.15,1.19,side);
		float shade = shell*(.56*frame+.41*skirt)+.40*shadow+.31*recess;
		float visibility = 1.-clamp(shade,0.,.82);
		AO *= visibility;
		ALBEDO *= mix(.48,1.,visibility);
		EMISSION *= visibility * passage_light.rgb;
		// Diffuse cove wash. Integrate the near and far ends of the
		// 1.32 m diffuser above this face instead of adding point lights.
		float dz = abs(bay.x);
		float fall = max(.085,2.76-height);
		float gap = max(.05,side-.935);
		float dist2 = gap*gap+fall*fall;
		vec2 ends = vec2(.66-dz,.66+dz);
		vec2 span = ends*inversesqrt(dist2+ends*ends);
		float solid = max(0.,.5*(span.x+span.y));
		vec3 toward = normalize(vec3(-sign(pos.x)*gap,fall,-clamp(bay.x,-.62,.62)));
		float exposure = max(0.,dot(axis,toward));
		float cove = solid*exposure/(dist2+.13)*smoothstep(1.18,1.51,height)
			*(1.-smoothstep(2.53,2.595,height))*smoothstep(.015,.16,inset);
		float lift = max(0.,axis.y)*.14*smoothstep(.12,.28,height);
		vec3 diffuse = vec3(.184,.293,.45)*(cove+lift);
		EMISSION += passage_light.rgb*AO*diffuse*ALBEDO*(1.-metal_fraction);
		if (metal_fraction>.4 && height<2.89) {
			vec3 reflected = transpose(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX))*reflect(-VIEW,NORMAL);
			float lamp = strip_highlight(pos,reflected,ROUGHNESS,7.08);
			float grazing = pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),3.);
			vec3 f0 = mix(ALBEDO,vec3(1.),grazing);
			EMISSION += passage_light.rgb*AO*f0*lamp*vec3(1.65,1.86,2.);
		}
	}
	CLEARCOAT = enamel ? (workshop ? .11 : .14) : 0.;
	CLEARCOAT_ROUGHNESS = clamp(.34 + .22*variation-.07*polish,.25,.52);
}
