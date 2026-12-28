shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;

#include "res://shaders/relay_reflect.gdshaderinc"
uniform sampler2D scene_color : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 strike;
varying vec2 sheet;
varying float separated;
uniform float age = 0.0;
uniform bool ballistic = false;
uniform bool loose = false;
uniform mat4 chip_frames[4];
uniform vec4 seated;
varying float contact;
uniform vec3 tint : source_color = vec3(0.78,0.95,0.94);
varying float cut;
varying float edge;
varying float fade;
varying float stress;

vec3 turn(vec3 p, vec3 axis, float a) {
	float c = cos(a);
	return p*c + cross(axis,p)*sin(a) + axis*dot(axis,p)*(1.-c);
}
void vertex(){
	sheet=VERTEX.xy-strike;
	separated=1.;
	cut=UV.x;
	edge=UV.y;
	fade=1.;
	stress=0.;
	contact=0.;
	if(loose){
		// The parent stays aligned with the window's reflection capture.
		int piece=int(CUSTOM0.w+.5);
		mat4 pose=chip_frames[piece];
		contact=seated[piece];
		if(cut<-.5){
			VERTEX.xy*=contact;
			VERTEX.z=-sign(pose[2].y)*.0021;
		}
		VERTEX=(pose*vec4(VERTEX,1.)).xyz;
		NORMAL=mat3(pose)*NORMAL;
		fade=1.-smoothstep(1.48,1.88,age);
	}else if(ballistic){
		// One local coordinate system per window. Every facet of a chip
		// inherits the same centre, linear impulse and angular momentum.
		vec3 pivot=vec3(CUSTOM0.xy,0.);
		float t=max(0.,age-CUSTOM0.z);
		vec3 v=CUSTOM2.xyz;
		float radius=CUSTOM0.w;
		float h=pivot.y+1.706;
		float ground=(v.y+sqrt(v.y*v.y+19.62*h))*.101937;
		float hit=min(t,ground);
		float rebound=max(0.,t-ground);
		float arc=min(rebound,.48*(ground-v.y*.101937));
		vec3 offset=v*hit;
		offset.y-=4.905*hit*hit;
		offset.xz+=v.xz*arc*.41;
		offset.y+=arc*(.24*(9.81*ground-v.y)-4.905*arc);
		vec3 axis=CUSTOM1.xyz;
		float a=CUSTOM1.w*(hit+arc*.42);
		vec3 p=turn(VERTEX-pivot,axis,a);
		vec3 n=turn(NORMAL,axis,a);
		float lie=smoothstep(0.,.078,rebound);
		p=mix(p,vec3(VERTEX.x-pivot.x,VERTEX.z,pivot.y-VERTEX.y),lie);
		NORMAL=normalize(mix(n,vec3(NORMAL.x,NORMAL.z,-NORMAL.y),lie));
		fade=1.-smoothstep(1.14+radius*.23,1.61,age);
		VERTEX=p*mix(1.,.1,1.-fade)+pivot+offset;
		separated=smoothstep(.0,.081,t);
		stress=(1.-smoothstep(.024,.099,t))*smoothstep(.0,.012,age);
	}
}
// A travelling tensile front leaves hairline branches on the pane. Original
// sheet coordinates stay attached to the fragments as their normals turn.
float fissure(vec2 p,float width){
	float r=max(length(p),.0001);
	float angle=atan(p.y,p.x)*2.387324;
	float sector=floor(angle+.5);
	float seed=fract(sin(sector*513.043)*831.54);
	float q=angle-sector+(seed-.5)*.48+.064*sin(r*29.+sector)+.026*sin(r*100.+seed*10.);
	float fold=.19*smoothstep(.04,.47,r)*sin(sector+seed*3.);
	float line=min(abs(q),abs(q+fold)+.002);
	float travel=1.-smoothstep(age*20.,age*20.+.18,r);
	float limit=1.-smoothstep(.26+seed*.67,.52+seed*.81,r);
	return (1.-smoothstep(.0005,.00125+width*.91,line*r*.41888))*travel*limit;
}
void fragment(){
	vec3 n=normalize(NORMAL);
	if(dot(n,VIEW)<0.) n=-n;
	NORMAL=n;
	float ndv=clamp(dot(VIEW,n),0.,1.);
	float fresnel=.043+.957*pow(1.-ndv,5.);
	float bevel=smoothstep(.08,.95,cut);
	float glint=1.-smoothstep(.001,.002+fwidth(edge)*.78,edge);
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,n));
	vec3 radiance=skylight(reflected,.18+.75*bevel);
	// A thin parallel slab displaces the view behind it by millimetres.
	// Increase the optical path at grazing incidence and through the bevel.
	float path=.007/max(.25,ndv);
	vec2 shift=(n.xy+VIEW.xy*ndv)*path*PROJECTION_MATRIX[1][1]/max(.12,-VERTEX.z);
	vec2 sample_uv=clamp(SCREEN_UV+vec2(-shift.x,shift.y)*(1.+bevel*1.5),vec2(.001),vec2(.999));
	vec3 behind=textureLod(scene_color,sample_uv,.13+.69*bevel).rgb;
	float width=max(length(dFdx(sheet)),length(dFdy(sheet)));
	float crack=ballistic ? fissure(sheet,width)*stress : 0.;
	float seam=clamp(.86*bevel+.43*glint+crack,.0,1.);
	vec3 transmitted=behind*mix(vec3(.982,1.,.997),tint,.09+.71*seam);
	float reflectance=clamp(fresnel*1.8+.35*seam,0.,.94);
	ALBEDO=tint*(.007+.043*seam);
	SPECULAR=.245+.1*bevel;
	ROUGHNESS=.107+.074*bevel;
	METALLIC=.035;
	vec3 split=mix(transmitted,radiance*1.58,reflectance);
	vec3 intact=behind*.48+radiance*vec3(.126,.169,.202);
	vec3 rim=(.056+.48*stress+.56*crack)*seam*tint;
	if(loose){
		// Chipped edges transmit some of the floor colour at rest. The
		// bright line moves to faces catching the local environment.
		float flash=smoothstep(.24,.92,abs(reflected.y));
		float sparkle=(.022+.15*flash+.21*fresnel)*(1.-.52*contact);
		rim=seam*sparkle*tint;
		vec3 cut_glass=mix(transmitted*vec3(.64,.81,.85),radiance*.88,.16+.55*fresnel);
		split=mix(split,cut_glass,.67*seam)*(1.-contact*(.14+.28*seam));
		ALBEDO*=.58;
	}
	EMISSION=mix(intact,split,separated)+rim;
	ALPHA=fade*clamp(.82+fresnel+seam,.0,1.);
	if(cut<-.5){
		ALBEDO=vec3(.0);
		EMISSION=vec3(.0);
		SPECULAR=.0;
		ALPHA=.35*smoothstep(.0,.20,edge)*fade;
	}
}
