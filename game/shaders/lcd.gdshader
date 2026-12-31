// Kestrel instrument cover. Only the live viewport emits. The coated
// glass above it receives light, reflections, edge occlusion and fog.
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear, repeat_disable;
uniform float energy = 1.6;
uniform vec2 px = vec2(512.0, 320.0);
varying flat vec2 face_m;
varying flat vec3 right_vs;
varying flat vec3 down_vs;

void vertex() {
	// All five displays are QuadMeshes with metric dimensions.
	face_m = max(2.*abs(VERTEX.xy),vec2(.001));
	right_vs = normalize(MODELVIEW_MATRIX[0].xyz);
	down_vs = -normalize(MODELVIEW_MATRIX[1].xyz);
}

// Live viewports have no mip chain. Integrate the projected footprint
// along both axes, keeping a single bilinear tap when seen up close.
vec3 display_value(vec2 uv) {
	vec2 dx = dFdx(uv), dy = dFdy(uv);
	vec2 reach = vec2(length(dx*px),length(dy*px));
	if(max(reach.x,reach.y)<=.88) return textureLod(tex,uv,0.).rgb;
	vec2 w = .229*smoothstep(vec2(.88),vec2(1.95),reach);
	dx *= w.x;
	dy *= w.y;
	return .25*(textureLod(tex,uv+dx+dy,0.).rgb + textureLod(tex,uv-dx+dy,0.).rgb
	         + textureLod(tex,uv+dx-dy,0.).rgb + textureLod(tex,uv-dx-dy,0.).rgb);
}

void fragment() {
	float nv = clamp(dot(NORMAL,VIEW),0.,1.);
	// The active layer is 1.1 mm beneath the cover. Refract the sight
	// line into glass; dust and the housing stay on the outside surface.
	vec2 ray = vec2(dot(VIEW,right_vs),dot(VIEW,down_vs));
	vec2 st = UV-.0011*ray*inversesqrt(1.49*1.49-1.+nv*nv)/face_m;
	vec2 texel = st*px;
	vec2 resolved = 1.-smoothstep(vec2(.13),vec2(.47),fwidth(texel));
	// Subpixel stripes converge to neutral transmission before Nyquist.
	vec3 rgb = 1.+.24*resolved.x*cos(TAU*(vec3(texel.x)-vec3(.166667,.5,.833333)));
	float row = 1.-.103*resolved.y*cos(TAU*texel.y);
	vec2 margin = min(UV,1.-UV)*face_m;
	float edge = min(margin.x,margin.y);
	float gasket = 1.-smoothstep(.0004,.0032,edge);
	float rim = 1.-smoothstep(.001,.012,edge);
	vec2 p = (UV-.5)*face_m;
	float film = vnoise2(p*vec2(19.,42.));
	float drag = vnoise2(vec2(17.*p.x,185.*(p.y+.18*p.x*p.x)));
	float soil = rim*(.23+.54*drag)+.14*film;
	float glance = pow(1.-nv,4.);
	float through = (.90-.21*glance-.07*soil)*(1.-.89*gasket-.085*rim);
	// Bonded edge-light guide. The broad falloff and residual hot spots
	// modulate the live signal, leaving black pixels black on a dark screen.
	float pitch=face_m.x/max(1.,round(face_m.x/.036));
	float light_bar=cos(TAU*p.x/pitch)*(1.-smoothstep(.17,.47,fwidth(p.x)/pitch));
	float spread=exp2(-max(margin.y,0.)*88.);
	float guide=1.055-.106*dot(UV-.5,UV-.5)+spread*(.082+.109*light_bar);
	EMISSION = display_value(st)*rgb*row*(energy*through*guide);
	ALBEDO = vec3(.006,.009,.012)+vec3(.016,.014,.011)*soil;
	ROUGHNESS = .232+.118*soil+.042*drag;
	SPECULAR = .16+.083*rim;
	AO = 1.-.48*rim;
	// A soft roll at the recessed sealing lip catches nearby cabin lights.
	float relief = -.00036*gasket+.000023*film+.000006*drag;
	NORMAL = bump_dd(VERTEX,NORMAL,relief,.74);
}
