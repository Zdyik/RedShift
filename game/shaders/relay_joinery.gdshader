// The promenade's stationary finishes. Kit.solid bakes dimensions into
// vertices, whereas architecture batches scale a unit cube for each piece.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relay_bar_wear.gdshaderinc"
#include "res://shaders/relay_mill.gdshaderinc"
#include "res://shaders/strip_return.gdshaderinc"
uniform sampler2D wood_table_001_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_table_001_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wood_table_001_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D wool_boucle_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D wool_boucle_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D wool_boucle_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D white_plaster_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D white_plaster_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D white_plaster_02_r : repeat_enable, filter_linear_mipmap;
uniform sampler2D marble_01_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D marble_01_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D marble_01_r : repeat_enable, filter_linear_mipmap;
uniform int finish = 0; // 0 timber, 1 textile, 2 mineral wall panels, 3 honed stone
uniform int grain_axis = 0; // longest dimension of the instance, or 1 X, 2 Y, 3 Z
uniform bool padded = false;
uniform vec3 tint : source_color = vec3(.34,.165,.085);
uniform float rough = .47;
// XYZ are relative to the start of the concourse, W is panel half-height.
uniform vec4 concourse_panel=vec4(0.);
varying vec3 point;
varying vec3 axis;
varying flat vec3 size_m;
varying flat vec2 cut;

void vertex(){
	size_m=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	point=VERTEX*size_m;
	axis=NORMAL/max(size_m,vec3(.0001));
	// Only the non-uniform MultiMesh pieces have a persistent batch ID.
	float index=abs(size_m.x-size_m.y)+abs(size_m.y-size_m.z)>.001 ? float(INSTANCE_ID) : 0.;
	cut=hash22(vec2(index+.72,3.16));
}

void fragment(){
	vec2 p=local_chart(point,axis);
	vec2 span=local_chart(size_m,axis);
	float px=max(.0001,length(fwidth(p)));
	vec3 base=tint;
	float r=rough;
	float h=0.;
	float cavity=0.;
	float relief=.6;
	vec2 xy=vec2(.5);
	vec2 chart=p;
	if(finish==0){
		// The scan runs along V. Follow the beam around its long edges,
		// including when the station rotates or the slats stand upright.
		vec3 a=abs(axis);
		int along=grain_axis;
		if(along==0) along=size_m.y>max(size_m.x,size_m.z) ? 2 : (size_m.x>size_m.z ? 1 : 3);
		if(along==1 && a.x<max(a.y,a.z)) p=p.yx;
		if(along==3 && a.x>max(a.y,a.z)) p=p.yx;
		// Change veneer at scarf joints on long beams and bar fronts.
		float board=floor((p.y+1.86)/3.72);
		float veneer=grain_axis==2 ? floor((p.x+.31)/.62) : 0.;
		float gap=abs(p.y-3.72*board);
		float seam=smoothstep(1.854-px,1.86,gap)*min(1.,.012/px);
		chart=p/vec2(.91,-2.09);
		vec2 uv=chart+fract(cut+board*vec2(.36,.65)+veneer*vec2(.428,.162));
		vec2 dx=dFdx(chart),dy=dFdy(chart);
		vec3 sample_c=textureGrad(wood_table_001_d,uv,dx,dy).rgb;
		xy=textureGrad(wood_table_001_n,uv,dx,dy).rg;
		float pores=textureGrad(wood_table_001_r,uv,dx,dy).r-.234;
		float grain=clamp(dot(sample_c,vec3(12.,31.,15.)),.21,2.2);
		// Face veneer, cut with the length of the beam. Keep the finer
		// pores from the existing normal scan beneath its polished coat.
		vec3 walnut=mill_cut(p.yx/vec2(2.14,1.08),hash22(vec2(board,veneer)+cut));
		float warm=mill_finish(walnut,.74*(1.-smoothstep(.022,.13,px)),base,r);
		base*=(.68+.32*grain)*(.88+.22*cut.x+.08*fract(board*.42));
		base*=1.-.47*seam;
		h=.00021*(grain-1.)+.00024*warm-.002*seam;
		r+=.86*pores+.091*seam;
		cavity=.41*seam;
		relief=1.25;
		if(grain_axis==2 && abs(axis.x)>.8){
			// Full-height matched leaves behind the three bottle rails.
			float end=abs(p.x-.62*veneer);
			float reveal=smoothstep(.302-px,.31,end)*min(1.,.019/px);
			float cleat=abs(point.y+.75-.62*clamp(round((point.y+.75)/.62),0.,2.));
			float recess=1.-smoothstep(.025,.176,cleat);
			base*=(.919+.16*hash11(veneer+1.))*(1.-.69*reveal-.38*recess);
			h-=.0034*reveal;
			cavity=max(cavity,.49*reveal+.32*recess);
		}
	}else if(finish==1){
		// 1024 x 1269 scan, about 32 loops across. Keep the loop pitch at
		// 5 mm and preserve the aspect ratio of the original weave.
		chart=p*vec2(6.25,-5.044)+cut;
		float nap=texture(wool_boucle_d,chart).g-.206;
		xy=texture(wool_boucle_n,chart).rg;
		base*=clamp(1.+1.46*nap,.64,1.61);
		r+=.48*(texture(wool_boucle_r,chart).r-.657);
		relief=.79;
		if(padded){
			// Upholstery piping follows the actual widths of both the
			// vertical backrest and horizontal cushion in the same batch.
			vec2 border=span*.5-abs(p);
			float edge=min(border.x,border.y);
			float seam=(1.-smoothstep(.0018,.004+px,abs(edge-.038)))*min(1.,.007/px);
			float lip=1.-smoothstep(.011,.087,edge);
			base*=1.-.21*lip-.46*seam;
			h=-.009*lip-.0024*seam;
			cavity=.42*seam;
		}else{
			// Eight stitched lengths of canvas span each 9.4 m market awning.
			float fold=abs(fract(point.z/1.175+.5)-.5)*1.175;
			float hem=(1.-smoothstep(.009,.021+px,fold))*min(1.,.041/px);
			base*=1.-.21*hem;
			h=.0037*hem;
		}
	}else if(finish==2){
		// Prefabricated acoustic panels have recessed reveals and a
		// trowelled surface. Keep pore scale independent of wall size.
		vec2 pitch=vec2(2.4,1.2);
		vec2 cell=p/pitch+.5;
		vec2 edge=(.5-abs(fract(cell)-.5))*pitch;
		float seam=(1.-smoothstep(.003,.012+px,min(edge.x,edge.y)))*min(1.,.022/px);
		float tone=hash12(floor(cell));
		chart=p*vec2(.648,-.648);
		float lime=texture(white_plaster_02_d,chart).g-.246;
		xy=texture(white_plaster_02_n,chart).rg-vec2(.008,.007);
		vec2 margin=edge-vec2(.052);
		float fastener=(1.-smoothstep(.008,.014+px,length(margin)))*min(1.,.018/px);
		float moulding=(1.-smoothstep(.009,.033+px,min(edge.x,edge.y)))*min(1.,.059/px);
		base*=(.927+.146*tone+1.84*lime)*(1.-.54*seam-.19*moulding-.55*fastener);
		h=-.006*seam-.0024*moulding-.003*fastener;
		r+=.86*(texture(white_plaster_02_r,chart).r-.907)+.11*seam;
		cavity=.48*seam;
		relief=.64;
	}else{
		// Matched counter slabs. Vary the scan cut between seams, keeping
		// the texture gradient continuous at the break between the pieces.
		float slab=floor((point.z+1.52)/3.04);
		chart=p*vec2(.328,-.328);
		vec2 sample_at=chart+hash22(vec2(slab,.498));
		vec2 dx=dFdx(chart),dy=dFdy(chart);
		vec3 stone=textureGrad(marble_01_d,sample_at,dx,dy).rgb;
		xy=textureGrad(marble_01_n,sample_at,dx,dy).rg+vec2(.01,.012);
		float seam=smoothstep(1.516-px,1.52,abs(point.z-3.04*slab))*min(1.,.013/px);
		float burnish=1.-smoothstep(.024,.21,abs(point.x-.756));
		base*=clamp(stone*vec3(2.26,2.96,5.15),vec3(.42),vec3(1.57))*(1.-.51*seam);
		r+=1.4*(textureGrad(marble_01_r,sample_at,dx,dy).r-.506)-.067*burnish+.23*seam;
		h-=.0019*seam;
		cavity=seam*.52;
		relief=.68;
		// Only Last Light's 1.7 m service slab. Elbows polish the front
		// lip at stool centres. Trays slide toward the guest across the
		// service bays. Veining stays visible through worn sealant.
		if(axis.y>.94 && abs(point.y-.04)<.002 && abs(point.x)<.86 && px<.04){
			float stool=mod(point.z+12.7,3.4)-1.7;
			float hand=mod(point.z+1.91,3.82)-1.91;
			float lane=1.-smoothstep(.25,.91,abs(stool));
			float service=1.-smoothstep(.15,.89,abs(hand));
			float edge=max(.85-point.x,0.);
			float handoil=(1.-smoothstep(.03,.244,edge))*(.44+.52*lane);
			float marbling=vnoise2(point.xz*vec2(6.7,15.5));
			float rub=handoil*(.41+.88*marbling);
			float slides=smoothstep(.17,.63,point.x)*(.29+.71*service);
			float scratch=slides*(rub_lines(p,px)+.69*rub_lines(p+vec2(-.078,.312),px));
			float glass=rubbed_ring(vec2(point.x-.672,stool-.143),.045,px);
			float shadow=1.-smoothstep(.002,.034,edge);
			base*=1.-.27*shadow+.12*rub+.39*glass+.67*scratch;
			r+=.079*(marbling-.5)-.066*rub+.142*glass+.24*scratch;
			h-=.00048*scratch+.0002*glass;
		}
	}
	float detail=1.-smoothstep(.014,.11,px);
	ALBEDO=base;
	METALLIC=0.;
	SPECULAR=finish==1 ? .245 : .435;
	AO=1.-cavity;
	AO_LIGHT_AFFECT=.54;
	NORMAL=bump_dd(VERTEX,NORMAL,h*detail,1.);
	NORMAL=relief_normal(VERTEX,NORMAL,chart,xy,detail*relief);
	ROUGHNESS=filtered_roughness(r,NORMAL);
	if(strip_count>0){
		mat3 frame=mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX);
		EMISSION=AO*strip_return(point,normalize((NORMAL*frame)/size_m),normalize((VIEW*frame)/size_m),base,0.,ROUGHNESS);
	}
	if(concourse_panel.w>0.){
		vec3 at=point+concourse_panel.xyz;
		vec3 normal=normalize(axis);
		float front=smoothstep(.05,.95,-normal.z);
		// Integrate the three nearest 14 m ceiling rectangles across
		// four nodes. The forward edge is often the only part in sight.
		float diffuse=0.;
		float centre=round((at.x+50.)/20.);
		for(int i=-1;i<=1;i++){
			float cell=centre+float(i);
			if(cell<0. || cell>5.)continue;
			for(int j=0;j<4;j++){
				vec3 to=vec3(-50.+cell*20.+(j<2?-4.:4.),23.5,14.+(j%2==0?-4.:4.))-at;
				float rr=dot(to,to);
				diffuse+=49.*max(0.,dot(normal,to))*to.y/(rr*(rr+49.));
			}
		}
		float base_gap=smoothstep(.22,1.44,at.y);
		float lip=smoothstep(.055,.29,concourse_panel.w-point.y);
		float exposure=(.54+.46*base_gap)*(.72+.28*lip);
		float spill=exp(-abs(64.-abs(at.x))*.129-abs(at.y-3.2)*.45);
		vec3 hall=vec3(.086,.107,.132)+vec3(.95,1.07,1.21)*min(diffuse*2.28,.48);
		hall+=vec3(.31,.154,.047)*spill;
		hall+=vec3(.044,.047,.051)*exp(-.55*at.y);
		EMISSION+=hall*base*AO*exposure*front;
	}
}
