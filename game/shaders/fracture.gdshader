shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;

#include "res://shaders/relay_glass_optics.gdshaderinc"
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
varying vec3 plate_axis;

vec3 turn(vec3 p, vec3 axis, float a) {
	float c = cos(a);
	return p*c + cross(axis,p)*sin(a) + axis*dot(axis,p)*(1.-c);
}
void vertex(){
	vec3 axis_z=vec3(0.,0.,1.);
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
		axis_z=pose[2].xyz;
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
		axis_z=normalize(mix(turn(axis_z,axis,a),vec3(0.,1.,0.),lie));
		NORMAL=normalize(mix(n,vec3(NORMAL.x,NORMAL.z,-NORMAL.y),lie));
		fade=1.-smoothstep(1.14+radius*.23,1.61,age);
		VERTEX=p*mix(1.,.1,1.-fade)+pivot+offset;
		separated=smoothstep(.0,.081,t);
		stress=(1.-smoothstep(.024,.099,t))*smoothstep(.0,.012,age);
	}
	plate_axis=mat3(MODELVIEW_MATRIX)*axis_z;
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
	vec3 axis=normalize(plate_axis);
	vec3 n=normalize(NORMAL);
	float bevel=step(.25,cut);
	float wall=step(.76,cut);
	float lip=bevel-wall;
	float seam_width=ballistic?.00184+min(.004,fwidth(edge)):.00048+fwidth(edge)*.54;
	float surface_line=(1.-smoothstep(.0001,seam_width,edge))*(1.-bevel);
	// Conchoidal ripples live on the exposed section only. Their radiance
	// comes from the reflected sky and signs, never a stroke along the edge.
	float phase=dot(sheet,vec2(238.,-353.))+edge*4.1;
	float resolve=1.-smoothstep(.62,3.1,fwidth(phase));
	float ripple=sin(phase+1.63*sin(phase*.53));
	n=normalize(n+bevel*resolve*ripple*(.042*axis+.022*cross(n,axis)));
	if(dot(n,VIEW)<0.)n=-n;
	NORMAL=n;
	float facing=clamp(dot(n,VIEW),0.,1.);
	float reflectance=sheet_fresnel(facing);
	vec3 inside=refract(-VIEW,n,AIR_TO_GLASS);
	float trapped=internal_return(inside,axis)*bevel;
	float path=(loose?.0058:.0072)*mix(1.,2.7,bevel);
	vec2 delta=glass_offset(VIEW,n,path);
	delta*=vec2(PROJECTION_MATRIX[0][0],-PROJECTION_MATRIX[1][1])*.5/max(.09,-VERTEX.z);
	vec2 sample_uv=clamp(SCREEN_UV+delta,vec2(.001),vec2(.999));
	vec3 behind=textureLod(scene_color,sample_uv,.02+.24*wall).rgb;
	vec3 direction=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,n));
	float field=clamp(log2(1.+length(fwidth(direction))*108.),.0,3.6);
	vec3 radiance=glass_light(direction,.07+(.45+field)*bevel);
	float width=max(length(dFdx(sheet)),length(dFdy(sheet)));
	float crack=ballistic ? fissure(sheet,width)*stress : 0.;
	float seam=clamp(.7*bevel+.27*surface_line+crack,.0,1.);
	float travel=path+.032*trapped+.017*wall*(1.-edge);
	vec3 absorption=cut_extinction(travel)*mix(vec3(1.),tint,.054+.32*seam);
	vec3 clear=behind*absorption;
	vec3 reflected=radiance*mix(vec3(1.),absorption,trapped);
	float fold=reflectance+(1.-reflectance)*(.61*trapped+.18*lip+.15*surface_line);
	// Where the ray is internally reflected, the bevel can switch from
	// near-black to a bright mirror over only a few degrees of rotation.
	vec3 glass=mix(clear,reflected,clamp(fold,.0,1.));
	glass+=radiance*(.4*lip+.18*surface_line+.12*wall*resolve*ripple);
	glass*=1.-contact*(.08+.19*seam);
	vec3 intact=behind*.8+radiance*reflectance;
	ALBEDO=vec3(.0008,.0016,.0015);
	SPECULAR=.20;
	ROUGHNESS=.034+.115*wall+.051*lip;
	METALLIC=.0;
	// The scattering front lasts only until each cell separates. Its
	// width follows the pixel footprint at ordinary firing distance.
	float scatter=(.62*stress+.39*crack)*max(seam,.67*surface_line);
	EMISSION=mix(intact,glass,separated)+tint*scatter;
	ALPHA=fade*clamp(.83+.15*seam+.17*reflectance,.0,.992);
	if(cut<-.5){
		ALBEDO=vec3(.0);
		EMISSION=vec3(.0);
		SPECULAR=.0;
		ALPHA=.31*smoothstep(.0,.20,edge)*fade;
	}
}
