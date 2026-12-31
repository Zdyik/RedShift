shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D mineral : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grit : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float boundary_m;
uniform vec2 origin_m;
uniform bool rubble;
varying vec3 bed_point;
varying vec3 stone_axis;
varying vec2 pigment;

float offshore(vec2 p){
	vec2 axis=sign(p+origin_m);
	vec2 d=axis*(p-(axis*boundary_m-origin_m));
	return max(d.x,d.y);
}

// Water scours a trough beyond the rock apron. The frequency vectors
// complete integer cycles in a 192 m block, including across a rebase.
float floor_y(vec2 p){
	float d=max(0.,offshore(p));
	vec2 q=p*(TAU/192.);
	float bank=1.-smoothstep(.3,6.5,d);
	float run=dot(q,vec2(13.,-21.));
	float undulation=.24*sin(run)+.12*cos(dot(q,vec2(53.,34.)));
	float ripple=dot(q,vec2(276.,104.))+3.7*sin(run*2.);
	float silt=textureLod(grit,p/32.,2.).r;
	return -8.54+1.53*bank-.15*smoothstep(7.,27.,d)+undulation
		+.012*cos(ripple)+.004*sin(2.*ripple+1.4)+.126*(silt-.5);
}

void vertex(){
	// Keep light passes and camera passes anchored to the same site.
	vec2 eye=MODEL_MATRIX[3].xz;
	vec3 pos;
	pigment=vec2(.5,1.);
	if(!rubble){
		vec2 edge=max(abs(VERTEX.xz)-9.,vec2(0.))/3.;
		vec2 p=floor(eye)+VERTEX.xz+sign(VERTEX.xz)*65.*edge*edge*edge;
		pos=vec3(p.x,floor_y(p),p.y);
		vec2 dx=vec2(.091,0.);
		stone_axis=normalize(vec3(floor_y(p-dx)-floor_y(p+dx),.182,floor_y(p-dx.yx)-floor_y(p+dx.yx)));
	}else{
		// Coarse armour and a second, finer gravel population. Site
		// identities stay fixed as the camera crosses each cell.
		bool pebble=INSTANCE_ID>=1024;
		float spacing=pebble?.25:.75;
		vec2 grid=floor(eye/spacing)+vec2(float(INSTANCE_ID%32),float((INSTANCE_ID/32)%32))-16.;
		vec2 site=mod(grid,192./spacing);
		vec3 seed=hash33(vec3(site,pebble?17.:41.));
		vec3 s=hash33(vec3(site,8.));
		vec2 p=spacing*(grid+.5+.89*(seed.xy-.5));
		float bank=1.-smoothstep(1.,6.5,offshore(p));
		float fade=1.-smoothstep(11.,15.,distance(eye,p)/spacing);
		float r=spacing*(.13+.61*seed.z*seed.z)*(.56+.8*bank)*fade;
		vec3 shape=r*vec3(1.,.42+.49*s.x,.46+.52*s.y);
		vec3 v=VERTEX;
		float a=s.z*TAU;
		mat2 turn=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		float cuts=dot(abs(v),vec3(1.,.69,.45));
		v*=1.+.11*sin(v.y*4.+a)+.13*cos(dot(v.xz,vec2(3.,2.))+seed.z*9.)-.13*cuts;
		v=v*shape;
		v.y+=.17*v.x-.11*v.z;
		v.xz=turn*v.xz;
		pos=vec3(p.x,floor_y(p)-r*.166-.009,p.y)+v;
		stone_axis=normalize(NORMAL/max(vec3(.0001),shape));
		stone_axis.xz=turn*stone_axis.xz;
		pigment=vec2(seed.y,smoothstep(-.16,.73,VERTEX.y));
	}
	bed_point=pos;
	VERTEX=pos-MODEL_MATRIX[3].xyz;
}

void fragment(){
	vec3 face=normalize(cross(dFdy(VERTEX),dFdx(VERTEX)));
	face=faceforward(face,-VIEW,face);
	vec3 n=normalize(mix(mat3(VIEW_MATRIX)*stone_axis,face,rubble?.25:.036));
	vec2 uv=bed_point.xz+bed_point.y*vec2(.39,-.74);
	float granules=texture(grit,uv*.625).r;
	vec3 scan=texture(mineral,uv*.5).rgb;
	float clumps=texture(grit,uv*.09375).r;
	float mottling=smoothstep(.29,.68,clumps+.53*(granules-.5));
	vec3 lichen=mix(vec3(.22,.19,.15),vec3(.11,.19,.14),mottling);
	vec3 basalt=mix(vec3(.064,.077,.079),vec3(.38,.28,.19),pigment.x);
	vec3 color=rubble?mix(basalt,lichen,.39*mottling):lichen;
	color*=vec3(.14)+scan*2.68+vec3(granules*.46);
	// The film of silt and encrustation are finer than the mesh.
	NORMAL=bump_dd(VERTEX,n,granules+scan.r,.009);
	ALBEDO=color*(.44+.56*pigment.y);
	ROUGHNESS=.74+.2*granules;
	SPECULAR=.15;
}
