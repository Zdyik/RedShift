shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_back;
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/planet_weather.gdshaderinc"

uniform sampler2D patina : filter_linear_mipmap,repeat_enable;
uniform sampler2DArray frontage : source_color,filter_linear_mipmap,repeat_enable;
varying vec3 local;
varying flat float carriage;

void vertex(){
	local=VERTEX;
	carriage=INSTANCE_CUSTOM.a;
}

void fragment(){
	vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
	float px=min(.2,length(fwidth(local.xy)));
	vec2 st=local.xy+fract(carriage);
	float rub=texture(patina,st*vec2(.57,.16)).r;
	float grain=texture(patina,st*vec2(2.29,.77)).r;
	float edge=min(UV2.x-abs(UV.x),UV2.y-abs(UV.y));
	float frit=1.-smoothstep(.005,.018+px*.37,edge);
	float drip=(1.-smoothstep(.018,.124,UV.y+UV2.y))*grain*(.24+.76*planet_weather.y);
	float facing=clamp(dot(NORMAL,VIEW),.0,1.);
	float fresnel=pow(1.-facing,3.);
	// Reflections stay in street coordinates during a timetable or origin
	// change. The glass itself carries only its seals and water marks.
	vec2 uv=vec2((world.x+world.z)/48.+(ray.z+ray.x)*.646,
			.394-world.y/71.-ray.y*.662);
	vec2 grid=fract(uv)*vec2(4.,8.);
	vec3 bank=vec3(fract(grid),floor(grid.x)+4.*floor(grid.y));
	vec3 reflected=night_reflection(ray,world,.098);
	reflected+=textureLod(frontage,bank,clamp(.94+px*41.+drip,.5,6.)).rgb*.57;
	vec3 tint=mix(vec3(.012,.038,.052),vec3(.024,.049,.055),step(2.,carriage));
	vec3 pane=tint+reflected*(.49+.54*fresnel);
	pane*=.86+.17*rub+.059*grain;
	ALBEDO=mix(pane,vec3(.011,.013,.014),frit*.93);
	ALPHA=clamp(.26+.58*fresnel+.12*drip+.64*frit,.0,.994);
}
