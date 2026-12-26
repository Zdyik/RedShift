shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_office.gdshaderinc"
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
	variant=hash12(vec2(float(INSTANCE_ID),dot(lamp.rgb,vec3(13.,37.,73.))));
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
		if(abs(point.x)<7.61)return vec2(-7.61,15.22);
		return vec2(point.x<0.?-half_w:7.61,half_w-7.61);
	}
	return vec2(-half_w,size.x);
}
void fragment(){
	vec3 ray=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	float f=arch_fresnel(dot(NORMAL,VIEW));
	float far_=smoothstep(31.,170.,length(VERTEX));
	vec3 reflection=skylight(ray,1.18+far_*2.52);
	vec3 c=pigment*pigment;
	float gloss=.476;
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
		lit=c*.11+reflection*.042;
	}else if(finish==6){
		bool side=abs(face.x)>.57;
		vec2 span=bay_span(face,pos,footprint);
		float wide=span.y/max(1.,round(span.y/3.34));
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
		vec3 bulb=mix(vec3(1.,.577,.275),vec3(.586,.778,1.),smoothstep(.41,.84,unit.y));
		if(residential>0)bulb*=mix(vec3(1.),lamp.rgb,.23)*.86;
		vec3 light=bulb*mix(.036,1.17,occupied)*(.38+.76*lamp.g);
		float detail=1.-smoothstep(.042,.202,weight);
		vec3 room=light*.172;
		if(detail>.0){
			// Reflection preserves both tangent components of the view ray.
			vec2 tangent=vec2(side?ray.z:ray.x,ray.y);
			vec3 into=vec3(tangent*(2.9/bay_size),abs(dot(ray,face)));
			room=mix(room,atelier(q,into,px,seed,light,detail),detail);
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
		float style=lamp.a-1.;
		vec2 margin=vec2(.062,.127);
		// At street distance the cut-out skin owns the opening. Continue
		// its proportions when the perforated mesh is culled.
		if(style==0.)margin=vec2(.162,.251);
		else if(style==1.)margin=vec2(.135,.252);
		else if(style==2.)margin=vec2(.228,.117);
		else if(style==4.)margin=vec2(.194,.221);
		else if(style==5.)margin=vec2(.147,.186);
		margin=mix(vec2(.062,.127),margin,far_);
		vec2 frame=smoothstep(margin-px*.6,margin+px*.6,edge);
		vec2 blur=smoothstep(vec2(.24),vec2(.71),px);
		frame=mix(frame,vec2(1.)-margin*2.,blur);
		float pane=frame.x*frame.y;
		vec3 shell=style<0.?pigment*.24:(style<1.5?vec3(.148,.056,.036):(style==2.?vec3(.335,.241,.153):(style==4.?vec3(.283,.263,.236):vec3(.039,.063,.079))));
		lit=mix(lit,vec3(.056,.052,.05)+sky,max(blur.x,blur.y));
		lit=mix(shell*.069,lit,pane);
		c=mix(shell,vec3(.005,.014,.022),pane);
		gloss=mix(.72,.11+.066*seed.y+.146*far_+.244*dust,pane);
		metal=mix(.044,.0,pane);
	}else if(finish==1){
		lit=pigment*.59;
	}else if(finish==31){
		lit=c*.19+reflection*(.061+.1*f);
		metal=.13;
	}
	SPECULAR=finish==6?.371:.26;
	float distance_fade=smoothstep(80.,382.,length(VERTEX));
	ALBEDO=c*(1.-.23*distance_fade);
	EMISSION=mix(lit,vec3(.078,.106,.149),.24*distance_fade);
	METALLIC=metal;
	ROUGHNESS=gloss;
}
