shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/common.gdshaderinc"
#include "setts.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "ground_layers.gdshaderinc"
#include "contact_field.gdshaderinc"
uniform vec2 origin;
uniform sampler2D crown_mask : repeat_enable, filter_linear;
uniform vec2 street_origin;
uniform int street_slabs = 0;

// Signed plan distance to the masonry returns, including the two shorter
// paving slabs flanking each railway. A curb projects 6 mm beyond the slab.
float curb_gap(vec2 p, float rail) {
	vec2 block = round((p-street_origin)/80.);
	if(any(greaterThan(abs(block),vec2(2.)))) return 16.;
	int bit = int(block.x+2.)+5*int(block.y+2.);
	if((street_slabs & (1<<bit))==0) return 16.;
	vec2 q = abs(p-street_origin-block*80.);
	bool split = rail<40.;
	if(split) q.y=abs(q.y-22.);
	vec2 d = q-vec2(34.006,split ? 12.006 : 34.006);
	return length(max(d,vec2(0.)))+min(max(d.x,d.y),0.);
}
// Town materials never enter the wild ground pass.
uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 pos;
varying vec3 face;
varying vec3 chart;

void vertex(){
	pos = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	pos.xz += origin;
	face = NORMAL;
	// 1380 metres is an integer number of all six scan periods.
	// Reduce the origin at the vertex so the fragment UVs keep sub-mm
	// precision in faraway districts and interpolate across the wrap.
	chart = VERTEX;
	chart.xz += mod(MODEL_MATRIX[3].xz+origin,vec2(1380.));
}

void fragment(){
	vec2 p = pos.xz;
	float patchiness = fbm2(p*.086,3);
	float stain = fbm2(p*.72,3);
	vec3 eye = mat3(INV_VIEW_MATRIX)*VIEW;
	vec3 dx = dFdx(chart);
	vec3 dy = dFdy(chart);
	float distance_m = length(VERTEX);
	vec3 up = normalize(face);
	vec3 natural = vec3(0.);
	vec3 ground_n = NORMAL;
	float ground_ao = 1.;
	float ground_r = .86;
	if(UV.y<1.){
		vec3 joint = local_contacts(pos,dx,dy,distance_m);
		// Reuse the scanned footprint for both disturbed soil and light
		// transport. No second texture or material per 96 m tile.
		float bed = clamp(max(joint.b,.67*joint.r+.48*joint.g),0.,1.);
		GroundSample soil = countryside(pos,chart,dx,dy,up,eye,UV2,UV.x,distance_m,patchiness,stain,bed);
		natural = soil.colour;
		if(fine_contacts && distance_m>92.){
			// Soft contact survives the end of the directional cascade.
			float cover = textureLod(crown_mask,p/3072.+vec2(.5/1024.),0.).a;
			float shade = smoothstep(92.,222.,distance_m)*(1.-smoothstep(762.,1180.,distance_m));
			natural *= mix(vec3(1.),vec3(.31,.41,.48),cover*shade);
		}
		ground_ao = soil.ao;
		ground_r = soil.rough;
		// Separate occluded indirect light from a thin band of darkened
		// wet material. Leave highlights and direct light independent.
		float absorbed = clamp(.76*joint.r+.32*joint.g,0.,.84);
		ground_ao *= 1.-absorbed*(1.-.47*min(1.,soil.colour.g*3.));
		float wet_joint = joint.b*(.49+.49*stain);
		natural *= mix(vec3(1.),vec3(.77,.734,.69),wet_joint);
		ground_r = max(.15,ground_r-(.115+.056*patchiness)*wet_joint);
		AO_LIGHT_AFFECT = .11*joint.g;
		vec3 slope = soil.slope-up*dot(up,soil.slope);
		ground_n = normalize(mat3(VIEW_MATRIX)*(up+slope));
	}
	if(distance_m<60. && UV.y<1.){
		ground_r = filtered_roughness(ground_r,ground_n);
	}
	vec3 urban = vec3(0.);
	vec3 pavement_n = NORMAL;
	float pavement_ao = 1.;
	float gloss = .84;
	if(UV.y>.0){
		float far = smoothstep(18.,84.,-VERTEX.z);
		float gravel = texture(grit,p*.28).r;
		// Sink individual setts under the two wheel paths in each carriage lane.
		// Both sets of tracks continue through intersections.
		vec2 axis = abs(mod(p,80.)-40.);
		float lane = min(axis.x,axis.y);
		vec2 drift = .155*sin(p.yx*.23)+.19*(patchiness-.5);
		vec2 rims = abs(abs(axis-2.54+drift)-.765);
		float rut = 1.-smoothstep(.068,.265,min(rims.x,rims.y)+.09*(stain-.5));
		float edge_dirt = smoothstep(4.48,5.97,lane+.45*(stain-.5));
		vec2 block = p*vec2(3.17,5.92)+(stain-.5)*.124+(patchiness-.5)*.211;
		float row = floor(block.y);
		block.x += row*.5+.34*hash12(vec2(row,13.));
		vec2 id = floor(block);
		vec2 hand = hash22(id);
		vec2 core = fract(block)-.5;
		core += vec2(core.y,-core.x)*(hand.x-.5)*.083;
		vec2 inset = abs(core)-vec2(.433,.386);
		float d = .096-length(max(inset*vec2(1.,.55),vec2(0.)));
		d -= .041*hand.y+.078*max(.0,.32-gravel);
		float bevel = smoothstep(-.012,.048,d);
		float sink = .17*(hand.y-.5)+.24*(stain-.5)+.17*rut;
		float wet = smoothstep(.47,.672,patchiness+sink+.094*edge_dirt);
		vec3 stone = mix(vec3(.057,.061,.067),vec3(.172,.144,.114),hand.x);
		stone *= mix(.26,1.,bevel)*mix(.95,1.16,hand.y);
		stone = mix(stone,vec3(.117,.106,.097),far)*(.42+gravel*2.94)*(.38+stain*1.14);
		float gutter = 1.-smoothstep(.014,.055,abs(abs(lane-5.58)-.17));
		stone = mix(stone,vec3(.22,.145,.077)*(.35+stain),gutter*(1.-far));
		stone *= 1.-edge_dirt*(.19+.44*gravel+.11*stain)-.13*rut;
		float height = (.52*bevel+.43*gravel+.15*patchiness-sink)*(1.-.91*wet)*(1.-far);
		vec3 n = bump_dd(VERTEX,NORMAL,height,.019);
		vec2 grain = texture(detail,p*.47).rg*2.-1.;
		pavement_n = normalize(n+(VIEW_MATRIX*vec4(grain.x,0.,grain.y,0.)).xyz*(.24-.21*far)*(1.-.69*wet));
		gloss = mix(.62+.11*hand.y-.09*rut,.116+.084*gravel,wet);
		urban = stone*(1.-wet*.31);
		if (far<1.) {
			float close = 1.-smoothstep(4.,13.,-VERTEX.z);
			float mask = 1.-far;
			vec2 road = p+drift*.21;
			float hollow = vnoise2(p*.134+8.14);
			Paving scan = cobbles(road,eye,3.2,close,patchiness*.54+hollow*.46+.079*rut+.23*(stain-.53)-.064,stain);
			drift_leaves(scan,p,edge_dirt,1.-smoothstep(7.,23.,-VERTEX.z));
			vec3 tint = scan.colour*(.86-.26*edge_dirt-.13*rut+.15*patchiness);
			tint *= 1.-.48*gutter;
			urban = mix(urban,tint,mask);
			gloss = mix(gloss,scan.rough,mask);
			pavement_ao = mix(1.,scan.ao,mask);
			vec2 slope = scan.slope;
			if(parallax && close>.0) slope += disturbance(p,TIME)*scan.water*close;
			pavement_n = normalize(mix(pavement_n,normalize(mat3(VIEW_MATRIX)*vec3(slope.x,1.,slope.y)),mask));
			float gap = max(0.,curb_gap(p,UV.x));
			if(gap<.48){
				float lip = 1.-gap*inversesqrt(gap*gap+.135*.135);
				float mottling = vnoise2(p*11.7);
				float joint = 1.-smoothstep(.003,.034+.028*mottling,gap);
				float rain = (1.-smoothstep(.008,.106+.11*stain,gap))*(.27+.54*patchiness+.18*mottling);
				float near_edge = 1.-smoothstep(12.,25.,distance_m);
				pavement_ao *= 1.-(.42*lip+.24*joint)*near_edge;
				urban *= mix(vec3(1.),vec3(.77,.73,.67),rain*near_edge);
				gloss = mix(gloss,min(gloss,.24),rain*near_edge);
				AO_LIGHT_AFFECT = .09*joint*near_edge;
			}
		}
	}
	ALBEDO = mix(natural,urban,UV.y);
	NORMAL = normalize(mix(ground_n,pavement_n,UV.y));
	ROUGHNESS = mix(ground_r,gloss,UV.y);
	AO = mix(ground_ao,pavement_ao,UV.y);
}
