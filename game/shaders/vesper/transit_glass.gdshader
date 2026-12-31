shader_type spatial;
render_mode cull_back, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
#include "res://shaders/vesper/rain_glass.gdshaderinc"
#define MOTOR_GLASS
#include "res://shaders/vesper/motor_finish.gdshaderinc"
varying vec3 p;
varying vec3 axis;
varying flat float moving;
varying flat float braking;
varying flat float indicator;
varying flat int pass_id;
varying flat vec3 patch_size;
void vertex() {
	p=VERTEX;
	axis=NORMAL;
	moving=step(.0001,abs(INSTANCE_CUSTOM.a));
	braking=1.-step(.0,INSTANCE_CUSTOM.a);
	indicator=step(3.5,INSTANCE_CUSTOM.r)*2.-step(1.5,INSTANCE_CUSTOM.r);
	pass_id=int(CUSTOM0.w*32.+.5);
	patch_size=COLOR.rgb;
}
void fragment() {
	if(pass_id==12 || pass_id==13){
		// A tyre contact is defined by axle spacing, not total body length.
		// A short depth guard lets the pass die away at kerbs and crest
		// transitions instead of floating across the gap between decks.
		float depth=textureLod(rain_depth,SCREEN_UV,0.).r;
		float view_z=-INV_PROJECTION_MATRIX[3].z/max(.00001,INV_PROJECTION_MATRIX[2].w*depth+INV_PROJECTION_MATRIX[3].w);
		float cavity=abs(view_z+VERTEX.z)*abs(dot(NORMAL,VIEW));
		float ground=(1.-smoothstep(.034,.125,cavity))*(1.-smoothstep(40.,58.,length(VERTEX)));
		vec2 uv=UV/max(vec2(.0001),UV2);
		vec3 spill=vec3(.0);
		float coverage=.0;
		if(pass_id==12){
			vec2 diff=abs(UV)-vec2(patch_size.r,UV2.y-.925);
			vec2 tyre=diff/vec2(patch_size.g*.62,patch_size.b);
			float side=abs(tyre.x)*abs(tyre.x);
			float contact=exp2(-side*side-tyre.y*tyre.y);
			float under=1.-smoothstep(.59,.998,max(abs(UV.x)/(patch_size.r+.43),abs(uv.y)));
			float toe=exp2(-dot(diff,diff)*11.);
			coverage=min(.96,.56*under+.34*toe+.67*contact);
		} else {
			// Light is modulated by the wet street itself. Read the opaque
			// substrate through the same depth guard as the glass, so road
			// markings and fine aggregate remain visible inside the pool.
			vec3 base=textureLod(rain_scene,SCREEN_UV,.0).rgb;
			vec2 point=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz;
			vec2 asphalt=mod(point,192.);
			float grit=vnoise2(asphalt*8.);
			float puddle=vnoise2(asphalt*1.5);
			float gloss=clamp(dot(base,vec3(.39,1.37,.26)),.0,.55);
			float rough=.45+grit*.52+puddle*.34+gloss;
			float x=abs(uv.x);
			float pulse=smoothstep(.34,.56,sin(TIME*9.42))*step(.06,uv.x*indicator);
			float z=.5-sign(p.z)*.5*uv.y;
			float edge=(1.-smoothstep(.61,1.,x))*smoothstep(.0,.19,z)*(1.-smoothstep(.39,.994,z));
			float aperture=x-.44+.051*(grit-.5);
			float near=exp2(-aperture*aperture*8.-(z-.36)*(z-.36)*18.);
			float diffuse=exp2(-2.1*x*x);
			float lobes=rough*edge*(.42*near+.58*diffuse);
			float flare=near*pulse*rough*edge;
			vec3 bounce=p.z<.0?vec3(.197,.288,.369)*(.015+.21*moving):vec3(.48,.021,.009)*(.014+.061*moving+.142*braking);
			coverage=edge;
			spill=base+(lobes*bounce+flare*vec3(.104,.033,.004));
		}
		// Intersect the road reflection with the nearby door or bumper.
		// The opaque pass supplies the actual car, signal state and wheel
		// phase. Reject missing samples and geometry in front of the car.
		vec3 ray=reflect(-VIEW,NORMAL);
		vec3 car=ray*(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX));
		bool side=pass_id==12;
		float crossing=side?-sign(p.x)*car.x:-sign(p.z)*car.z;
		float offset=side?abs(p.x)-patch_size.r-patch_size.g*.51:(p.z<.0?1.31:.5)-sign(p.z)*UV.y;
		if(ground>.1 && crossing>.11 && offset>.0 && -VERTEX.z<24.){
			float travel=offset/crossing;
			vec3 hit=p+car*travel;
			float across=side?abs(hit.z)/UV2.y:abs(hit.x);
			float limit=1.-smoothstep(.87,1.,across);
			limit*=smoothstep(.025,.17,hit.y)*(1.-smoothstep(.68,1.17,hit.y));
			limit*=1.-smoothstep(.71,.997,max(abs(uv.x),abs(uv.y)));
			limit*=1.-smoothstep(13.,24.,-VERTEX.z);
			if(limit>.005){
				vec2 street=mod((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xz,192.);
				float puddle=vnoise2(street*1.75);
				vec2 ripple=vec2(vnoise2(street*59.),vnoise2(street*26.))-.5;
				vec3 point=VERTEX+ray*travel;
				point.xy+=ripple*(.044+.045*travel)*(.87-.52*puddle);
				vec4 clip=PROJECTION_MATRIX*vec4(point,1.);
				vec2 q=.5+.5*clip.xy/max(.001,clip.w);
				float raw=textureLod(rain_depth,q,.0).r;
				float z=-INV_PROJECTION_MATRIX[3].z/max(.00001,INV_PROJECTION_MATRIX[2].w*raw+INV_PROJECTION_MATRIX[3].w);
				float keep=1.-smoothstep(.066,.346,abs(z+point.z));
				keep*=1.-smoothstep(.455,.499,max(abs(q.x-.5),abs(q.y-.5)));
				float wet=limit*keep*(.16+.26*puddle)*smoothstep(.11,.42,crossing);
				vec3 coat=min(textureLod(rain_scene,q,.0).rgb,vec3(2.4));
				float alpha=mix(coverage,1.,wet);
				spill=mix(spill*coverage,coat*vec3(.66,.69,.72),wet)/max(.001,alpha);
				coverage=alpha;
			}
		}
		ALBEDO=vec3(.0);
		EMISSION=spill;
		ROUGHNESS=1.;
		SPECULAR=.0;
		ALPHA=coverage*ground;
	} else {
		// Frit follows the actual window perimeter on every roof height.
		float rim=pow(1.-clamp(dot(VIEW,NORMAL),0.,1.),2.67);
		vec2 dots=vec2(p.x+p.z,p.y)*145.;
		float near=1.-smoothstep(.27,1.2,length(fwidth(dots)));
		float fringe=(1.-smoothstep(.18,.37,length(fract(dots)-.5)))*near;
		vec2 edges=min(UV2,1.-UV2);
		float seal=min(edges.x*1.45,edges.y);
		float edge=1.-smoothstep(.018,.034,seal);
		float border=max(edge,fringe*(1.-smoothstep(.033,.081,seal)));
		float pixel=length(fwidth(p))*.56;
		vec3 pane=NORMAL;
		vec3 transmission=vec3(.0);
		vec4 rain=vec4(.0);
		if(pixel<.009){
			bool side=abs(axis.x)>abs(axis.z);
			vec2 metres=vec2(side?p.z:p.x,p.y*(side?1.:1.54));
			metres.x+=.58*moving*p.y;
			rain=beaded_rain(metres,pixel,TIME*(1.+moving),1.-.62*moving,1.-.53*moving);
			if(rain.z>.001){
				vec3 t=side?(VIEW_MATRIX*MODEL_MATRIX)[2].xyz:(VIEW_MATRIX*MODEL_MATRIX)[0].xyz;
				vec3 tilt=wet_tilt(pane,t,(VIEW_MATRIX*MODEL_MATRIX)[1].xyz,rain.xy);
				tilt*=inversesqrt(max(.14,1.-dot(tilt,tilt)));
				transmission=cap_lens(pane,tilt,VIEW,SCREEN_UV,-VERTEX.z,PROJECTION_MATRIX,INV_PROJECTION_MATRIX,false);
				NORMAL=normalize(pane+rain.z*tilt);
			}
		}
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		vec3 glow=night_reflection(ray,world,.128);
		vec3 canopy=motor_horizon(ray,world,p,axis,.128,rim);
		ALBEDO=mix(vec3(.006,.019,.031),vec3(.009,.011,.015),border);
		float curve=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		vec3 through=transmission*vec3(.34,.49,.57)*(.71-.54*curve);
		vec3 clear=glow*vec3(.69,.83,.92)*(.206+.47*rim+.082*rain.w);
		clear+=canopy*(.37+.69*rim);
		vec3 lens=through+glow*(.112+.67*curve);
		EMISSION=mix(clear,lens,rain.z)*(1.-.91*border);
		ROUGHNESS=.125+border*.29-.038*rain.z;
		SPECULAR=.38-.071*rain.z;
		float film=.684+.101*smoothstep(.23,.8,abs(axis.x))+.09*smoothstep(.04,.71,p.z);
		float alpha=clamp(film+.39*rim,.0,.965);
		ALPHA=mix(alpha,1.,max(rain.z,border));
	}
}
