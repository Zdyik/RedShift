shader_type spatial;
render_mode cull_back, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/vesper/transit_coat.gdshaderinc"
#include "res://shaders/vesper/rain_skin.gdshaderinc"
#include "res://shaders/vesper/rain_glass.gdshaderinc"
#define MOTOR_GLASS
#include "res://shaders/vesper/motor_finish.gdshaderinc"
#include "res://shaders/vesper/traffic_crush.gdshaderinc"
varying vec3 p;
varying vec3 axis;
varying flat float moving;
varying flat float braking;
varying flat float indicator;
varying flat float privacy;
varying flat int pass_id;
varying flat vec3 patch_size;
void vertex() {
	p=VERTEX;
	axis=NORMAL;
	moving=step(.0001,abs(INSTANCE_CUSTOM.a));
	braking=1.-step(.0,INSTANCE_CUSTOM.a);
	float signal_code=mod(INSTANCE_CUSTOM.r,6.);
	indicator=step(3.5,signal_code)*2.-step(1.5,signal_code);
	privacy=hash11(floor(INSTANCE_CUSTOM.r/6.)+17.);
	pass_id=int(CUSTOM0.w*32.+.5);
	float scar=floor(.5*INSTANCE_CUSTOM.b+.25);
	if(scar!=0. && pass_id!=12 && pass_id!=13){
		vec3 bent=VERTEX;
		fold_panel(bent,damage_patch(scar));
		VERTEX=bent;
		if(braking>.5)indicator=sign(p.x);
	}
	patch_size=COLOR.rgb;
}
void fragment() {
	RADIANCE=vec4(.008,.011,.013,.994);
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
		vec3 ray=reflect(-VIEW,NORMAL);
		vec3 car=ray*(mat3(VIEW_MATRIX)*mat3(MODEL_MATRIX));
		if(pass_id==12){
			vec2 diff=abs(UV)-vec2(patch_size.r,UV2.y-.925);
			vec2 tyre=diff/vec2(patch_size.g*.62,patch_size.b);
			float side=abs(tyre.x)*abs(tyre.x);
			float contact=exp2(-side*side-tyre.y*tyre.y);
			float under=1.-smoothstep(.59,.998,max(abs(UV.x)/(patch_size.r+.43),abs(uv.y)));
			float toe=exp2(-dot(diff,diff)*11.);
			coverage=min(.985,.83*under+.37*toe+.77*contact);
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
			float x=abs(UV.x)/(p.z<.0?1.6:1.35);
			float pulse=smoothstep(.34,.56,sin(TIME*9.42))*step(.06,uv.x*indicator);
			float z=.5-sign(p.z)*.5*uv.y;
			float edge=(1.-smoothstep(.61,1.,x))*smoothstep(.0,.19,z)*(1.-smoothstep(.39,.994,z));
			float aperture=x-.44+.051*(grit-.5);
			float near=exp2(-aperture*aperture*8.-(z-.36)*(z-.36)*18.);
			float diffuse=exp2(-2.1*x*x);
			float lobes=rough*edge*(.42*near+.58*diffuse);
			float flare=near*pulse*rough*edge;
			vec3 beam=mix(vec3(.79,.907,1.),vec3(1.,.805,.599),patch_size.b);
			vec3 bounce=p.z<.0?beam*(.005+.073*moving):vec3(.48,.021,.009)*(.014+.061*moving+.142*braking);
			// Intersect the reflected view ray with the lamp plane. Rough
			// wet asphalt stretches each source along the viewing direction.
			float run=max(.001,length(car.xz));
			vec2 aim=car.xz/run;
			float offset=UV.y+(p.z<.0?1.365:-.55);
			float grain=.62*vnoise2(asphalt*vec2(65.,42.))+.38*vnoise2(asphalt.yx*vec2(89.,107.)+2.3)-.5;
			float sheen=smoothstep(.19,.86,puddle+.35*grain);
			float fade=(1.-smoothstep(.66,.994,abs(uv.x)))*(1.-smoothstep(.66,.997,abs(uv.y)));
			vec3 lamps=vec3(.0);
			for(int j=0;j<2;j++){
				float side=float(j)*2.-1.;
				vec2 toward=vec2(side*patch_size.r-p.x,offset);
				float dist=dot(aim,toward);
				float miss=dot(vec2(-aim.y,aim.x),toward)+.21*grain+.086*(grit-.5);
				float height=dist*car.y/run-2.*patch_size.g+.32*grain;
				float width=.107+.049*abs(dist)-.054*sheen;
				float streak=exp2(-miss*miss/(width*width)-height*height*4.8);
				float turn=step(.51,side*indicator)*smoothstep(.34,.56,sin(TIME*9.42));
				vec3 source=p.z<.0?beam:vec3(.777,.031,.006)*(.34+braking);
				lamps+=mix(source,vec3(1.,.264,.01),turn*.88)*streak*smoothstep(.01,.44,dist);
			}
			lamps*=moving*planet_weather.y*(.15+.73*sheen)*(.89+1.58*grain)*fade;
			coverage=max(edge,fade*.86);
			spill=base+lamps+(lobes*bounce+flare*vec3(.104,.033,.004))*(.51+.49*planet_weather.y);
		}
		// Intersect the road reflection with the nearby door or bumper.
		// The opaque pass supplies the actual car, signal state and wheel
		// phase. Reject missing samples and geometry in front of the car.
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
				float wet=limit*keep*(.16+.26*puddle)*smoothstep(.11,.42,crossing)*planet_weather.y;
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
	} else if(pass_id==24) {
		float edge=1.-smoothstep(.0,.09,min(min(UV2.x,1.-UV2.x),min(UV2.y,1.-UV2.y)));
		float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
		ALBEDO=vec3(.012,.018,.024);
		SPECULAR=.46;
		ROUGHNESS=.115+.12*edge;
		vec3 ray=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL);
		vec3 world=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
		vec3 light=motor_env(ray,world,MODEL_MATRIX[3].y,.128,length(fwidth(p))*.56);
		EMISSION=light*(.34+.52*rim)+vec3(.022,.026,.031)*edge;
		ALPHA=.077+.19*rim+.22*edge;
		if(patch_size.g<.5){
			vec2 pupil=UV2*2.-1.;
			float radius=length(pupil);
			float ribs=cos(UV.x*582.+sin(UV.y*106.)*.46);
			float cut=1.-smoothstep(.002,.008,length(fwidth(UV)));
			float bowl=smoothstep(.26,.52,radius)*(1.-smoothstep(.74,.97,radius));
			float diffusion=(.37+.63*bowl)*(.77+.23*cut*ribs);
			EMISSION+=vec3(3.1,2.16,1.36)*diffusion*(.055+.945*moving)*(1.-.87*rim);
			ALPHA+=bowl*.106;
		}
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
		float dew=.0;
		if(pixel<.009){
			bool side=abs(axis.x)>abs(axis.z);
			vec2 metres=vec2(side?p.z:p.x,p.y*(side?1.:1.54));
			metres.x+=.39*moving*p.y*float(side);
			rain=beaded_rain(metres,pixel,TIME*(1.+moving),1.-.62*moving,1.-.53*moving);
			// Front panes retain drops outside the sweep of the wipers.
			float blade=1.-smoothstep(.79,.935,length((UV2-vec2(.5,.09))*vec2(1.83,1.)));
			float clear_path=(axis.z<-.32 && !side)?.68*blade*moving:.0;
			rain.zw*=1.-clear_path;
			dew=motor_dew(metres,pixel,rain,TIME*(1.+moving))*(1.-clear_path);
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
		vec3 glow=motor_env(ray,world,MODEL_MATRIX[3].y,.118,pixel);
		vec3 canopy=motor_horizon(ray,world,p,axis,.128,rim);
		ALBEDO=mix(vec3(.003,.005,.006),vec3(.004,.004,.005),border);
		float curve=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
		vec3 through=transmission*vec3(.31,.39,.42)*(.44-.34*curve);
		vec3 clear=glow*vec3(.86,.94,.98)*(.052+.31*rim+.082*rain.w);
		clear+=canopy*(.062+.14*rim);
		vec3 lens=through+glow*(.177+.42*curve);
		EMISSION=(mix(clear,lens,rain.z)+vec3(.167,.184,.195)*dew)*(1.-.83*border);
		ROUGHNESS=.125+border*.29-.038*rain.z;
		SPECULAR=.22-.071*rain.z;
		// Tinted rear glass, a clearer front pane and a graduated sun
		// strip under the roof. UV2 is shared by all sizes of glazing.
		float rear=smoothstep(-.13,.38,p.z);
		float flank=smoothstep(.23,.8,abs(axis.x));
		float shade=smoothstep(.77,.977,max(UV2.x*flank,UV2.y*(1.-flank)));
		float film=.80+.086*flank+rear*(.053+.041*privacy)+.115*shade;
		EMISSION*=mix(vec3(.93,.99,1.),vec3(.83,.943,.906),privacy*rear);
		float alpha=clamp(film+.39*rim,.0,.965);
		ALPHA=mix(alpha,1.,max(rain.z,border));
	}
}
