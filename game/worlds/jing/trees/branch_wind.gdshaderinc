#include "res://shaders/local_air.gdshaderinc"

// The older meadow, fern and shoreline meshes are batched with trees.
// Give a reed and its plume the same bend at equal height, independent
// of how the leaf was cut from the atlas or which LOD drew the stem.
void meadow_wind(inout vec3 point, inout vec3 n, mat4 model,
		mat3 inverse_basis, float t, float region) {
	float rise=point.y*length(model[1].xyz);
	if(rise<=0.)return;
	vec3 base=model[3].xyz;
	vec3 flow=air_wind(base.xz,t-.16*rise,region);
	float flutter=sin(4.62*t+dot(point,vec3(-3.67,-1.4,2.97)));
	vec2 push=flow.xy*(.134+.069*flutter)+air_wake3(base,t).xz*.73;
	push*=smoothstep(0.,.38,rise);
	float drop=inversesqrt(1.+dot(push,push));
	vec3 tilt=inverse_basis*vec3(push.x,0.,push.y);
	point+=tilt*(rise*drop);
	point.y*=drop;
	n=normalize(n+tilt*.27);
}

// All wood and leaf surfaces evaluate the same deformation at a joint.
// Fine flutter is gated by the existing petiole weights. Margin is signed
// across a leaf and zero at the heel. All distances below are in metres.
void branch_wind(inout vec3 point, inout vec3 n, vec3 rest, mat4 model,
		mat3 inverse_basis, vec3 eye, float t, float region, float flex, float margin) {
	float dist=distance(eye,model[3].xyz);
	if(dist>380. || (rest.y<1.45 && flex<=0.)) return;
	float crown=smoothstep(1.45,10.,rest.y);
	float limb=smoothstep(.14,3.4,length(rest.xz))*smoothstep(1.45,3.7,rest.y);
	float seed=dot(model[0].xz,vec2(3.12,5.38));
	vec2 xz=(model*vec4(rest,1.)).xz;
	vec3 flow=air_wind(xz,t-.46*crown-.14*limb,region);
	float wave=sin(.86*t+seed-.32*rest.y);
	float load=crown*(.129+.058*wave);
	float lift=0.;
	if(dist<220.){
		float band=1.-smoothstep(82.,220.,dist);
		float phase=2.27*t+seed+dot(rest,vec3(-.71,.64,1.11));
		float recoil=sin(phase+flow.z*1.6);
		load+=limb*band*(.053+.049*recoil);
		if(flex>0.){
			float leaf=band*min(flex,1.35);
			float tremor=sin(6.73*t+dot(rest,vec3(4.63,3.77,-6.1))+seed);
			load+=leaf*(.036+.022*recoil+.023*tremor);
			lift=leaf*(.25+.75*flow.z)*(.016*tremor-.012*recoil);
			if(dist<80. && abs(margin)>.0001){
				float twist=margin*(.24+.76*flow.z)*tremor*(1.-smoothstep(29.,80.,dist));
				point+=n*(.012*twist);
				n=normalize(n-(inverse_basis*vec3(flow.x,.21,flow.y))*(.18*twist));
			}
		}
	}
	vec2 push=flow.xy*load;
	point+=inverse_basis*vec3(push.x,lift,push.y)*(1.-smoothstep(175.,380.,dist));
}

float jing_leaf_margin(float kind, vec2 uv, float edge) {
	if(abs(kind-5.105)<.12 || abs(kind-10.265)<.12) {
		vec2 chart=fract(uv*3.);
		return (chart.x*2.-1.)*(1.-smoothstep(.015,.82,chart.y));
	}
	if(kind>=9.95 && kind<14.05)return edge*2.-1.;
	return 0.;
}
