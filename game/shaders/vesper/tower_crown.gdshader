// The skyline assemblies use relay_forge's packed per-face finish. All six
// share a material and a single cached mesh per district.
shader_type spatial;
#include "res://shaders/window_coverage.gdshaderinc"
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/horizon_surface.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"

uniform sampler2D metal_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D metal_r : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray suites : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D skyline : source_color, filter_linear_mipmap, repeat_enable;
varying flat vec3 finish;
varying flat vec3 pigment;
varying flat int surface;
varying flat float building;
varying vec3 local;

void vertex() {
	finish = CUSTOM0.xyz;
	surface = int(round(CUSTOM0.w*32.));
	pigment = pow(COLOR.rgb,vec3(2.2));
	// Cell rebasing moves the model by a multiple of 192 metres.
	building = hash13(round(mod(MODEL_MATRIX[3].xyz, vec3(192.,1024.,192.))*4.));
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
	// Metal ribs receive the sky. Glazed decks have a separate inner layer.
	vec3 glow=vec3(.0);
	float rough = finish.x-.12*rim+.17*groove;
	if(surface==1){
		// The lens is a real sphere here. Keep a steady ruby fringe
		// around the emitter while its inner reflector pulses.
		float axis=clamp(dot(NORMAL,VIEW),.0,1.);
		float phase=fract(TIME*.63+building);
		float pulse=1.-smoothstep(.034,.158,abs(phase-.42));
		glow=pigment*(finish.z*12.)*(1.35+4.8*axis*axis)*(1.+1.28*pulse);
		trim*=.13;
	}else if(surface == 6){
		// Segment the rotating restaurant, the hanging lens and the
		// greenhouse into individually backed, braced glass panels.
		// The cylindrical decks run bottom-up. The domes are parameterised
		// from the pole down. Use the same orientation inside both.
		bool dome=UV2.y>900.;
		vec2 g=UV/vec2(2.44,dome?3.18:-3.);
		vec2 aa = max(vec2(.015),fwidth(g)*.52);
		vec2 width = vec2(.065,.048);
		vec2 pane = window_coverage(g,width,aa/.52);
		float definition=1.-smoothstep(.116,.445,max(aa.x,aa.y));
		float mullion=pane.x*pane.y;
		vec2 suite=g*vec2(.2,1.);
		// Repeated observation decks share the drawing, not the fit-out.
		float storey=round((local.y-UV.y)*.25);
		vec2 tenant=hash22(floor(suite)+vec2(78.*building,dome?.0:storey));
		float facing=clamp(dot(VIEW,NORMAL),.0,1.);
		vec3 local_eye=normalize(((INV_VIEW_MATRIX*vec4(VIEW,0.))*MODEL_MATRIX).xyz);
		vec2 lateral=local.xz/max(.01,length(local.xz));
		vec2 ray=vec2(dot(local_eye.xz,vec2(-lateral.y,lateral.x))*(dome?1.:-1.),-local_eye.y);
		vec2 q=fract(suite)-ray*vec2(.069,.18)/max(.4,facing);
		vec2 uv=clamp(q*.81+.095,vec2(.015),vec2(.985));
		vec3 photo=textureGrad(suites,vec3(uv,4.+floor(tenant.y*4.)),dFdx(suite),dFdy(suite)).rgb;
		photo=mix(vec3(dot(photo,vec3(.213,.715,.072))),photo,.24);
		float laboratory=smoothstep(.75,.91,.72*building+.28*tenant.y);
		vec3 warmth=mix(vec3(1.71,.816,.342),vec3(.64,1.13,1.39),laboratory);
		float pool=1.-smoothstep(.03,.64,abs(q.x-.22-.56*tenant.y)*.77+abs(q.y-.27));
		float occupancy=.048+.952*smoothstep(.19,.58,tenant.x);
		vec3 room=(photo*(1.32+2.43*pool)+.004+.125*pool)*warmth*occupancy;
		room*=.21+.82*facing;
		// Short curtains sit just behind the gasket, in front of the
		// distant wall. Their line moves more slowly than the furniture.
		float blind=1.-smoothstep(.25-aa.y,.31+aa.y,fract(suite.y)+.24*(q.y-fract(suite.y)));
		room*=1.-.8*blind*smoothstep(.6,.82,tenant.y);
		glow=mix(.105*warmth,room,definition)*mullion;
		rough = mix(.41,.119,mullion);
		trim = mix(vec3(.016,.022,.028),pigment,.072)*(.62+.3*mullion);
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
	// Broken reflections of the skyline across the curved metal. Blend
	// two projections to avoid the wrap seam at the back of a cylinder.
	float coarse = smoothstep(.13,.74,px);
	if(surface==1)glow*=1.-.19*coarse;
	rough = max(rough,.13+.22*coarse);
	float cloud = smoothstep(-.64,.45,r.y);
	vec2 screen=vec2(.0,-r.y*.61);
	vec3 city_x=texture(skyline,screen+vec2(r.x*.8,.23)).rgb;
	vec3 city_z=texture(skyline,screen+vec2(r.z*.8,.37)).rgb;
	vec3 streets=mix(city_x,city_z,smoothstep(.34,.88,abs(r.x)));
	float horizon=1.-smoothstep(.014,.34,abs(r.y+.113));
	vec3 fill=vec3(.029,.047,.065)*cloud+streets*horizon*.78;
	if(surface==6){
		// Curved glazing compresses the brightest shop and media colours
		// into a narrow reflection against a dark low-E film.
		float return_light=dot(streets,vec3(.213,.715,.072))*horizon;
		fill+=vec3(.84,.07,.21)*return_light*smoothstep(.3,.83,building);
	}
	glow+=fill*(.32+finish.y+grazing)*(1.-rough)+trim*vec3(.14,.17,.21)*(.35+grazing);
	RADIANCE=vec4(.006,.009,.014,surface==6?.69:.0);
	ALBEDO = trim;
	METALLIC = finish.y;
	horizon_surface(VERTEX,(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz,3.,NORMAL,rough);
	ROUGHNESS = filtered_roughness(clamp(rough,.13,1.),NORMAL);
	EMISSION = glow;
}
