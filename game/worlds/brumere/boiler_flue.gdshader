shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/surface_response.gdshaderinc"

uniform sampler2D brick_scan : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_r : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D weather : source_color, repeat_enable, filter_linear_mipmap_anisotropic;

uniform sampler2D oxide : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D steel : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D pits : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 courses;
varying vec2 ends;
varying float bore;
varying flat float radius;
varying flat float service;

void vertex() {
	float height = length(MODEL_MATRIX[1].xyz);
	radius = length(MODEL_MATRIX[0].xyz);
	service = INSTANCE_CUSTOM.w;
	// Keep whole repeats around the shaft and the same course height as the hall.
	float turns = round(TAU * .89 * radius * .815);
	float rise = VERTEX.y * height;
	bore = 1. - smoothstep(.63,.755,length(VERTEX.xz));
	float path = rise;
	if (service > .5) {
		bool bend = service > 5.5;
		radius *= bend ? 1. : .5;
		turns = round(TAU * radius * 1.54);
		rise = bend ? UV.y*radius : rise + height*.5;
		height = bend ? 2.63*PI*.5*radius : height;
		path = rise*1.57;
	}
	courses = vec2(UV.x*turns,-path*.815) + INSTANCE_CUSTOM.zz;
	ends = vec2(rise,height-rise);
}

// Signed distance below the nearest strap. Long dark drainage on porous
// brick, with a narrow drier trace on the upper lip of each rust stain.
float nearer(float a, float b) {
	return abs(a)<abs(b) ? a : b;
}
float strap(float y, float h) {
	if (radius<2.) return nearer(.116*h-y, nearer(.49*h-y, .844*h-y));
	float upper = nearer(.772*h-y, .858*h-y);
	return nearer(nearer(.097*h-y, .31*h-y), nearer(.57*h-y, upper));
}

void fragment() {
	float grain = texture(weather,courses).r;
	float wash = texture(weather,courses*vec2(1.,.083)).r;
	float detail = 1.-smoothstep(.016,.14,length(fwidth(courses)));
	vec3 stain = texture(oxide,courses*vec2(1.,.22)).rgb;
	if (service<.5) {
		vec3 brick = texture(brick_scan,courses).rgb;
		float h = ends.x+ends.y;
		float d = strap(ends.x,h);
		// Weather arrives in patches. A broken tide line at a few seep
		// points avoids painting a matching white ring under every strap.
		vec2 patch_uv = vec2(UV.x*round(radius*1.7)+.73, courses.y*.145);
		float trace = texture(weather,patch_uv).r;
		float leak = smoothstep(.128,.324,trace+.17*stain.r);
		float run = 1.-smoothstep(.09, .29+(.37+leak)*(.81+wash*4.7),abs(d)*(d<0. ? 5.4 : 1.));
		float stain_depth = smoothstep(.071,.267, wash+.42*stain.r);
		float soot = 1.-smoothstep(.14,3.4+26.*wash+6.*stain.r,ends.y);
		float damp = 1.-smoothstep(.3, 2.5+10.*grain,ends.x);
		float carbon = clamp(.62*soot+.48*damp+.53*run*stain_depth*(.3+leak)+bore,0.,1.);
		float bloom = leak*smoothstep(.21,.52,stain.r+grain)*(1.-smoothstep(.025,.24,abs(run-.46)));
		vec3 fired = COLOR.rgb*mix(vec3(.94),brick*vec3(6.13,10.12,11.82),.86);
		vec3 clinker = mix(fired,vec3(.011,.013,.014),carbon);
		clinker *= clamp(.92+grain*2.32-wash*1.41-stain_depth*.36,.39,1.54);
		clinker += vec3(.031,.027,.021)*bloom + stain*vec3(.075,.041,.023)*run*leak;
		float contact = 1.-smoothstep(.073,.248,abs(d));
		ALBEDO = clinker*(1.-bore*.87)*(1.-.47*contact);
		NORMAL = relief_normal(VERTEX,NORMAL,courses,texture(brick_n,courses).rg,.97*detail);
		ROUGHNESS = filtered_roughness(clamp(.39+.45*texture(brick_r,courses).r+.08*soot-.18*damp-.19*run,.32,.98),NORMAL);
	} else {
		// Rolled copper: heat stain at the socket, pale mineral trails
		// under the bolts, streaks of green where the joint has been wet.
		float d = min(ends.x,ends.y);
		if (ends.x+ends.y>10.) {
			float joint = nearer(2.2-ends.x,nearer(8.9-ends.x,15.6-ends.x));
			d = min(d,abs(joint)*(joint>0. ? .73 : 1.7));
		}
		float seat = 1.-smoothstep(.06,.47*radius+.17,d);
		float weep = (1.-smoothstep(.15,.35+4.9*wash,d))*smoothstep(.10,.283,wash+.29*stain.r);
		float scale = smoothstep(.21,.59,stain.r+.52*grain);
		vec3 plate = texture(steel,courses).rgb;
		vec3 copper = COLOR.rgb*clamp(.81+plate*1.58+grain*.83,vec3(.47),vec3(1.55));
		copper = mix(copper,vec3(.033,.089,.071),.47*scale);
		copper = mix(copper,vec3(.132,.193,.151),weep*.41);
		ALBEDO = copper * (1.-seat*.39);
		METALLIC = clamp(.69-.36*scale-.42*weep,.1,.73);
		NORMAL = relief_normal(VERTEX,NORMAL,courses,texture(pits,courses).xy,.74*detail);
		ROUGHNESS = filtered_roughness(clamp(.245+.24*scale+.19*weep+.38*grain,.21,.83),NORMAL);
	}
}
