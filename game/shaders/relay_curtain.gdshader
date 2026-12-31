shader_type spatial;
#include "res://shaders/finish_detail.gdshaderinc"
#include "res://shaders/horizon_surface.gdshaderinc"
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_office.gdshaderinc"
#include "res://shaders/relay_envelope.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/relay_skyline.gdshaderinc"
uniform sampler2D office_bays : source_color, filter_linear_mipmap, repeat_disable;
uniform int residential=0;
varying vec3 pos;
varying vec3 face;
varying vec3 pigment;
varying flat vec4 lamp;
varying flat float variant;
varying flat int finish;
varying flat vec2 footprint;
void vertex(){
	vec2 scale_xz=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
	pos=VERTEX*vec3(scale_xz.x,1.,scale_xz.y);
	footprint=vec2(15.2,11.4)*scale_xz;
	face=NORMAL;
	pigment=COLOR.rgb;
	finish=int(CUSTOM0.w*32.+.5);
	lamp=INSTANCE_CUSTOM;
	// The station moves. Never choose tenants from floating world positions.
	int schedule=int(lamp.a+.5)>>8;
	variant=hash12(vec2(float(schedule&63),float(schedule>>6)));
}

// Match the three spans on each side of the bridge and the two wings
// flanking the street entrance in relay_metropolis._skin.
vec2 bay_span(vec3 n, vec3 point, vec2 size){
	if(abs(n.x)>.5){
		if(point.z> -5.36)return vec2(-5.36,5.36);
		if(point.z> -8.48)return vec2(-8.48,3.12);
		return vec2(-size.y,size.y-8.48);
	}
	float half_w=size.x*.5;
	if(n.z>.5 && half_w>8.7){
		if(abs(point.x)<7.63)return vec2(-7.63,15.26);
		return vec2(point.x<0.?-half_w:7.63,half_w-7.63);
	}
	return vec2(-half_w,size.x);
}

// The office elevation contains six rows of six paired windows. Keep
// adjacent glass in the same room. The atlas is inside the outer glazing:
// a shallow displacement behind the seal responds to the viewing angle.
vec3 workroom(vec2 q,vec2 tilt,vec2 seed,float occupied,float pixels,bool vent,float lane){
	float row=floor(seed.x*6.);
	// Neighbouring bays share a lighting circuit, but see different
	// halves of the same workshop rather than a duplicate workstation.
	float col=(vent?2.:4.*step(.5,seed.y))+lane;
	vec2 cell=vec2(col,row);
	vec2 offset=vec2(q.x,1.-q.y)+clamp(tilt,vec2(-.14),vec2(.14))*vec2(1.,-1.);
	float mip=clamp(log2(max(.0048,pixels)*198.),.0,4.1);
	float inset=.022+.64*exp2(mip)/209.;
	offset=clamp(offset,vec2(inset),vec2(1.-inset));
	vec3 photo=textureLod(office_bays,(cell+offset)/6.,mip).rgb;
	return photo*(.44+2.08*occupied);
}

// Plan distance in metres, including the corners of each machine pad.
float roof_distance(vec2 offset,vec2 radii){
	return length(max(abs(offset)-radii,vec2(0.)));
}

void fragment(){
	vec3 ray=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float f=arch_fresnel(dot(NORMAL,VIEW));
	float far_=smoothstep(31.,170.,length(VERTEX));
	vec3 reflection=skylight(ray,1.18+far_*2.52);
	vec3 c=pigment*pigment;
	float gloss=.476;
	float spec=finish==6?.371:.26;
	float metal=.26;
	vec3 lit=c*.1+reflection*.14*pigment;
	if(abs(face.y)>.9){
		// The horizontal faces of the top storey are a roof, never a room.
		vec2 uv=pos.xz+vec2(footprint.x*.5,footprint.y);
		vec2 margin=min(uv,footprint-uv);
		vec2 pitch=footprint/max(vec2(1.),round(footprint/vec2(3.1,5.3)));
		vec2 joint=abs(fract(uv/pitch+.5)-.5)*pitch;
		float px=max(.005,length(fwidth(uv)));
		float seam=(1.-smoothstep(.012,.024+px,min(joint.x,joint.y)))*.054/(.054+px);
		float border=smoothstep(.23,.29+px,min(margin.x,margin.y));
		float grime=vnoise2(uv*.27+variant*11.);
		c=mix(vec3(.213,.211,.19),vec3(.08,.091,.101)*(.62+.67*grime),border);
		c*=1.-.58*seam;
		metal=.02;
		gloss=.713;
		if(face.y>.9 && (int(lamp.a+.5)&64)!=0){
			// The roof keeps a metre chart even on a scaled storey. Seal
			// laps run across a weathered membrane and turn up at the curb.
			vec2 m=vec2(pos.x,-pos.z);
			vec2 dx=dFdx(m),dy=dFdy(m);
			vec4 grit=precast_sheet(m*.82,dx*.82,dy*.82,.41+variant);
			vec4 stock=folded_sheet(m,dx,dy,.57);
			float rim=min(margin.x,margin.y);
			float apron=1.-smoothstep(.57,1.13+px,rim);
			float grime_line=1.-smoothstep(.021,.158+px,abs(rim-.61));
			// Lay waterproofing in rolls. The overlaps and drainage edge
			// retain more dust than the exposed middle of each strip.
			vec2 rolls=m/vec2(1.56,8.72);
			float course=floor(rolls.x);
			rolls.y+=hash11(course+variant);
			float strip=hash12(floor(rolls)+variant);
			float oxide=vnoise2(m*vec2(.54,.081)+variant);
			float rubber=.46*strip+.28*oxide+.26*grime;
			float lap=(1.-smoothstep(.016,.037+px,abs(fract(rolls.x+.5)-.5)*1.56))*.105/(.105+px);
			vec3 tar=mix(vec3(.062,.073,.083),vec3(.134,.141,.143),rubber);
			c=mix(c,tar*grit.rgb,.87*border);
			c*=1.-.49*seam-.32*lap;
			c=mix(c,vec3(.226,.22,.189)*stock.rgb,apron*.74);
			c*=1.-.48*grime_line;
			// Front ladder, equipment room and recovery units use the
			// same offsets as the collision and setback assemblies.
			vec2 faceplate=vec2(abs(m.x)-2.7,m.y-7.752);
			float gap=roof_distance(faceplate,vec2(1.416,.855));
			float walk=abs(m.x+6.52);
			if(footprint.x>29.95){
				float anchor=abs(footprint.x-80.)<.1?52.:footprint.y*.638;
				vec2 local=vec2(abs(m.x),m.y-anchor);
				float block=roof_distance(local,vec2(11.,6.));
				float pad=roof_distance(local-vec2(12.27,0.),vec2(1.29,2.47));
				gap=min(gap,min(block,pad));
				walk=min(walk,min(abs(block-1.59),abs(pad-1.)));
			}
			float flags=(1.-smoothstep(.488,.548+px,walk))*border;
			flags*=smoothstep(.17,.46+px,gap);
			vec2 cut=abs(fract(m/.54+.5)-.5)*.54;
			float grout=(1.-smoothstep(.008,.021+px,min(cut.x,cut.y)))*.049/(.049+px);
			c=mix(c,vec3(.245,.223,.181)*grit.rgb*(1.-.77*grout),flags*.79);
			float contact=1.-smoothstep(.02,.56+px,gap);
			float flashing=1.-smoothstep(.04,.24+px,gap);
			c=mix(c,vec3(.164,.179,.172)*stock.rgb,flashing);
			c*=1.-.66*contact-.19*exp(-gap*1.27);
			AO=1.-.74*contact;
			AO_LIGHT_AFFECT=.39;
			metal=.38*max(apron,flashing);
			gloss=.69+.13*rubber-.24*max(apron,flashing);
		}
		lit=c*.11+reflection*.042;
	}else if(finish==6){
		bool side=abs(face.x)>.57;
		vec2 span=bay_span(face,pos,footprint);
		bool wing=face.z>.5 && footprint.x>17.4 && abs(pos.x)>=7.63;
		float count=wing?2.*max(1.,round(span.y/6.54)):max(1.,round(span.y/3.34));
		float wide=span.y/count;
		int meta=int(lamp.a+.5);
		float style=float(meta&7)-1.;
		float level=float((meta>>3)&3);
		float storey=float((meta>>8)&63);
		float storeys=float((meta>>14)&63);
		float address=float(meta>>20);
		bool ground=(meta&32)!=0;
		bool top=(meta&64)!=0;
		bool vent=(meta&128)!=0 && (residential==1 || wing || face.z<.5);
		bool transfer=transfer_storey(storey,storeys,address);
		float s=side?pos.z:pos.x;
		vec2 bay_size=vec2(wide,3.8);
		vec2 px=max(vec2(.0001),fwidth(vec2(s,pos.y))/bay_size);
		float weight=max(px.x,px.y);
		vec2 p=vec2(s-span.x,pos.y)/bay_size;
		vec2 q=fract(p);
		vec2 seed=hash22(vec2(floor(p.x)+span.x,variant*35.+face.x*7.+face.z*9.));
		// Adjacent windows share a flat, but each sash can be shaded
		// independently. Keep the grouping anchored in local room space.
		vec2 unit=hash22(vec2(floor((p.x+step(.5,variant))*.5)+span.x,variant*87.+face.x*7.+face.z*9.));
		float occupied=smoothstep(.37,.67,.36*seed.x+.64*unit.x);
		float circuit=hash11(address*2.31+style*7.);
		vec3 bulb=mix(vec3(1.,.73,.49),vec3(.59,.77,1.),.58*circuit+.42*unit.y);
		if(vent){
			bulb=vec3(.48,.67,.82);
			occupied=.136+.21*unit.x;
		}else if(ground){
			bulb=mix(bulb,vec3(1.,.728,.452),.77);
			occupied=.43+.54*occupied;
		}else if(transfer){
			occupied*=.64;
		}
		if(residential>0)bulb*=mix(vec3(1.),lamp.rgb,.23)*.86;
		vec3 light=bulb*mix(.036,1.17,occupied)*(.38+.76*lamp.g);
		float detail=1.-smoothstep(.042,.202,weight);
		vec2 wall_dx=dFdx(vec2(s,pos.y)),wall_dy=dFdy(vec2(s,pos.y));
		vec3 room=light*.172;
		if(detail>.0){
			// Reflection preserves both tangent components of the view ray.
			vec2 tangent=vec2(side?ray.z:ray.x,ray.y);
			vec3 into=vec3(tangent*(2.9/bay_size),abs(dot(ray,face)));
			room=mix(room,atelier(q,into,px,seed,light,detail),detail);
			vec2 tilt=tangent*.061/(.24+abs(dot(ray,face)));
			float lane=mod(floor(p.x)+step(.5,variant),2.);
			vec3 photo=workroom(q,tilt,unit,occupied,weight,vent,lane);
			float share=vent?.96:(.55+.39*seed.y);
			room=mix(room,photo*mix(vec3(1.),bulb*1.15,.46),share*detail);
			if(!ground && !vent && !transfer){
				// The occupants shade a pair of lights together, not a
				// random succession of bright isolated panes. Keep the hem
				// in the room, behind the unbroken reflection in the glass.
				float drop=.59*smoothstep(.38,.79,unit.y)*(.91+.09*seed.y);
				float from_hem=q.y-1.+drop;
				float cloth=smoothstep(-px.y,px.y,from_hem);
				float rail=1.-smoothstep(.006,.011+px.y,abs(from_hem));
				vec3 fabric=vec3(.061,.064,.058)+bulb*(.022+.073*occupied);
				room=mix(room,fabric,cloth*detail*.82);
				room*=1.-.69*rail*detail*smoothstep(.02,.15,drop);
			}
		}
		vec2 edge=min(q,1.-q);
		float reveal=smoothstep(.0,.128,min(edge.x,edge.y));
		// Offset the reflection on the inner lite. The pane bows very
		// slightly around the seals and lower corners catch windblown dirt.
		float dust=0.;
		if(weight<.043 && far_<.86){
			vec2 bow=(q-.5)*(.019+.023*seed.y)+.012*(seed-.5);
			vec3 inner=ray+(side?vec3(0.,bow.y,bow.x):vec3(bow,0.));
			float fade=(1.-smoothstep(.018,.043,weight))*(1.-smoothstep(.47,.86,far_));
			reflection=mix(reflection,skylight(normalize(inner),.74+seed.x),fade*.49);
			dust=(1.-smoothstep(.04,.23,min(edge.x,q.y)))*vnoise2(q*vec2(31.,4.)+seed)*fade;
		}
		vec3 sky=reflection*vec3(.243,.331,.395)*(.41+f*.89);
		vec3 sheen=sky*(.65+.37*unit.y+.18*seed.y)+vec3(.003,.007,.012)+vec3(.038,.032,.027)*dust;
		lit=(room*(1.-f*.61)+sheen)*(.43+.57*reveal);
		// The solid strips remain readable as the separate cornices recede.
		vec2 margin=vec2(.062,.127);
		// At street distance the cut-out skin owns the opening. Continue
		// its proportions when the perforated mesh is culled.
		if(style==0.)margin=vec2(.162,.251);
		else if(style==1.)margin=vec2(.135,.252);
		else if(style==2.)margin=vec2(.228,.117);
		else if(style==4.)margin=vec2(.194,.221);
		else if(style==5.)margin=vec2(.105,.186);
		bool outer=(wing || face.z<.5) && style>=0.;
		if(outer && ground)margin=vec2((style==3.?.102:.288)/wide,.089);
		if(vent)margin=vec2(.18/wide,.327);
		if(transfer)margin.y=.226;
		float merge=outer?smoothstep(16.,71.,length(VERTEX)):far_;
		margin=mix(vec2(.062,.127),margin,merge);
		vec2 frame=window_coverage(p,margin,px);
		vec2 blur=smoothstep(vec2(.18),vec2(.57),px);
		float pane=frame.x*frame.y;
		vec3 shell=style<0.?pigment*.24:(style<1.5?vec3(.148,.056,.036):(style==2.?vec3(.335,.241,.153):(style==4.?vec3(.283,.263,.236):vec3(.039,.063,.079))));
		if(style>=0. && pane<.999){
			vec2 at=vec2(s,pos.y);
			vec2 dx=wall_dx, dy=wall_dy;
			if(ground || style==2. || style==4.){
				vec4 stone_panel=precast_sheet(at,dx,dy,.64);
				shell=(ground?vec3(.334,.304,.246):shell)*stone_panel.rgb;
			}else if(style==3. || style==5.){
				shell*=folded_sheet(at,dx,dy,.36).rgb;
			}
			if(vent && edge.y<.33){
				vec2 rate=vec2(1.,-3.);
				vec2 v=vec2(q.x,1.-fract(q.y*3.));
				vec4 intake=register_sheet(v,dx/bay_size*rate,dy/bay_size*rate,step(.5,q.y));
				shell=mix(shell,intake.rgb*.36,.88);
			}
			// A narrow shadow below the slab edge survives loss of the
			// actual folded returns and projecting mullions in the distance.
			shell*=.74+.26*smoothstep(.028,.19,min(edge.x,edge.y));
			shell*=1.-(top?.0:.17)*step(2.5,level);
		}
		lit=mix(lit,vec3(.056,.052,.05)+sky,max(blur.x,blur.y));
		lit=mix(shell*.069,lit,pane);
		c=mix(shell,vec3(.005,.014,.022),pane);
		gloss=mix(.72,.11+.066*seed.y+.146*far_+.244*dust,pane);
		metal=mix(.044,.0,pane);
		// Before geometry is replaced, converge to the same wall as the
		// aggregate mesh. Derivatives must come from the unwrapped chart.
		float transition=max(smoothstep(154.,371.,length(VERTEX)),smoothstep(.147,.38,weight));
		if(transition>0. && (meta>>8)>0){
			vec2 sheet=vec2(side?footprint.y:footprint.x,3.8*storeys);
			vec2 point=vec2(s+(side?footprint.y:footprint.x*.5),pos.y+storey*3.8);
			vec3 base_proxy,light_proxy;
			float gloss_proxy,spec_proxy;
			skyline_wall(point,sheet,abs(wall_dx)+abs(wall_dy),style,float(meta>>20),
					face.x+2.*face.z,base_proxy,light_proxy,gloss_proxy,spec_proxy);
			c=mix(c,base_proxy,transition);
			lit=mix(lit,light_proxy,transition);
			gloss=mix(gloss,gloss_proxy,transition);
			spec=mix(spec,spec_proxy,transition);
			metal=mix(metal,.004,transition);
		}
	}else if(finish==1){
		lit=pigment*.59;
	}else if(finish==31){
		lit=c*.19+reflection*(.061+.1*f);
		metal=.13;
	}
	float trans=terrace_transmission(length(VERTEX));
	ALBEDO=c*trans;
	EMISSION=lit*trans+terrace_scatter(trans);
	SPECULAR=spec*trans;
	METALLIC=metal;
	horizon_surface(VERTEX,pos,metal>.3?3.:.0,NORMAL,gloss);
	ROUGHNESS=gloss;
}
