// The skyline assemblies use relay_forge's packed per-face finish. All six
// share a material and a single cached mesh per district.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"

uniform sampler2D metal_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_r : filter_linear_mipmap, repeat_enable;
varying flat vec3 finish;
varying flat vec3 pigment;
varying flat int surface;
varying vec3 local;

void vertex() {
	finish = CUSTOM0.xyz;
	surface = int(round(CUSTOM0.w*32.));
	pigment = pow(COLOR.rgb,vec3(2.2));
	local = VERTEX;
}

void fragment() {
	float px = max(.001,length(fwidth(local)));
	float fine = 1.-smoothstep(.08,.57,px);
	vec2 edges = UV2-abs(UV);
	float rim = (1.-smoothstep(.01,.095,min(edges.x,edges.y)))*fine;
	float seam = abs(fract(local.y*.71)-.5);
	float fluting = 1.-smoothstep(.01,.048,seam);
	float groove = fluting*(1.-smoothstep(.09,.46,px));
	vec3 trim = pigment*(.87+.21*rim-.39*groove);
	vec3 glow = pigment*(finish.z*12.);
	float rough = finish.x-.12*rim+.17*groove;
	if(surface == 6){
		// Segment the rotating restaurant, the hanging lens and the
		// greenhouse into individually backed, braced glass panels.
		vec2 g = UV/vec2(2.4,3.0);
		vec2 aa = max(vec2(.015),fwidth(g)*.52);
		vec2 width = vec2(.065,.048);
		vec2 pane = smoothstep(width-aa,width+aa,.5-abs(fract(g)-.5));
		vec2 tenant = hash22(floor(g));
		float mullion = mix(.71,pane.x*pane.y,fine);
		float desk = 1.-smoothstep(.06,.24,abs(fract(g.y)-.13));
		float blind = smoothstep(.43,.78,tenant.y)*step(.55,fract(g.y));
		vec3 warmth = mix(vec3(1.,.5,.2),vec3(.48,.87,1.),tenant.y);
		vec3 room = pigment*(.31+tenant.x*.97)+warmth*(.077+.38*desk)*tenant.x;
		glow = mix(glow*.8,room*(1.-.72*blind),fine)*mullion;
		rough = mix(.41,.119,mullion);
		trim *= .65+.3*mullion;
	}else if(finish.z < .07 && fine > .001){
		vec2 chart = UV*vec2(.23,-.23);
		vec2 grain = texture(metal_n,chart).rg;
		float stain = texture(metal_r,chart).r-.51;
		NORMAL = relief_normal(VERTEX,NORMAL,chart,grain,1.76*fine);
		rough += .51*stain*fine;
		trim *= 1.+stain*.67*fine;
		if(surface == 4){
			vec2 grid = abs(fract(UV/vec2(2.93,1.81))-.5);
			float seam2 = smoothstep(.438,.485,max(grid.x,grid.y));
			float drip = vnoise2(UV*vec2(.86,.084));
			trim *= 1.-(.53*seam2+.42*drip)*fine;
		}
	}
	vec3 r = (INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz;
	float grazing = pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	// A soft reflection of the long horizon slots, anchored in world
	// direction so streaks roll around the curved surfaces as we move.
	float cloud = smoothstep(-.64,.45,r.y);
	float strip = 1.-smoothstep(.026,.17,abs(r.y-.19));
	vec3 fill = vec3(.093,.18,.31)*(cloud*.43+strip)*(.35+finish.y+grazing);
	glow += fill*(1.-rough)+trim*vec3(.16,.24,.32)*(.36+grazing);
	ALBEDO = trim;
	METALLIC = finish.y;
	ROUGHNESS = filtered_roughness(clamp(rough,.13,1.),NORMAL);
	EMISSION = glow;
}
