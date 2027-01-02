// A high convective layer over Jinglan. Positions are continuous atlas
// metres so the cloud base moves against distant ridges when flying.
// RGB is integrated in-scattering, alpha is coverage (premultiplied).
#include "res://worlds/jing/cloud_field.gdshaderinc"
uniform float sky_epoch = 0.;
float arc_distance(float rise,float dy){
	// Ray height above the base is d*y + d*d / 134000.
	return max(0.,2.*rise/(sqrt(dy*dy+rise*(4./134000.))+dy));
}
vec4 sky_column(vec3 d,vec3 sun_dir,int watch,int steps,bool fast,bool baked){
	if(d.y<.007)return vec4(0.);
	float solar=clamp(dot(d,sun_dir),0.,1.);
	float cover=baked?baked_cover:smoothstep(.22,.99,planet_weather.z);
	float t=baked?sky_epoch:air_seconds(0.);
	vec3 eye=jing_cloud_eye.xyz;
	float base=1280.-min(1150.,eye.y);
	float first=arc_distance(base,d.y);
	float last=arc_distance(base+1410.,d.y);
	float stride=(last-first)/float(steps);
	vec2 origin=cloud_origin(eye.xz,t);
	float frontal=pow(solar,9.);
	float silver=pow(solar,59.);
	vec3 ambient=vec3(.11,.183,.314);
	vec3 beam=vec3(3.03,2.95,2.84);
	if(watch==1){
		ambient=vec3(.151,.109,.151);
		beam=vec3(2.72,1.011,.321);
	}else if(watch==2){
		ambient=vec3(.004,.008,.018);
		beam=vec3(.076,.126,.238);
	}else if(watch==3){
		ambient=vec3(.182,.19,.255);
		beam=vec3(1.94,1.09,.824);
	}
	beam*=1.-.78*cover;
	// Low cloud walls grow farther away and soften in the air column.
	float clear_air=smoothstep(.04,.30,d.y)*(.62+.38*smoothstep(.26,.64,d.y));
	float transmission=1.;
	vec3 light=vec3(0.);
	for(int i=0;i<36;i++){
		if(i>=steps || transmission<.008)break;
		float dist=first+stride*(float(i)+.5);
		float h=(dist*(d.y+dist/134000.)-base)/1410.;
		vec3 p=vec3(origin.x,0.,origin.y)+vec3(d.x*dist,h*1410.,d.z*dist);
		float shape=cloud_body(p,h,cover,t);
		// At the horizon each step spans hundreds of metres. Integrate
		// the low harmonics over that footprint instead of slicing
		// individual wisps into parallel layers.
		if(!fast && stride>171.){
			vec3 delta=d*stride*.303;
			float mix_filter=.32*smoothstep(171.,311.,stride);
			float near_density=cloud_body(p-delta,h-delta.y/1410.,cover,t);
			float far_density=cloud_body(p+delta,h+delta.y/1410.,cover,t);
			shape+=mix_filter*(near_density+far_density-2.*shape);
		}
		if(shape<-.058)continue;
		if(!fast && stride<248.){
			vec2 scud=cloud_sample(p*.00142-vec3(.0,t*.0016,.0));
			shape+=(1.-smoothstep(118.,248.,stride))*(.077*(scud.r-.5)+.066*(scud.g-.5));
		}
		float bound=smoothstep(.094,.166,h)*(1.-smoothstep(.80,.986,h));
		float rho=smoothstep(-.028,.195,shape)*bound;
		if(rho<.001)continue;
		float depth=rho*stride*(.0064+.002*cover);
		float optical=.64*rho;
		float lit=cloud_body(p+sun_dir*138.,h+sun_dir.y*.098,cover,t);
		optical+=1.58*smoothstep(-.031,.16,lit);
		if(!fast){
			optical+=2.17*smoothstep(-.027,.139,cloud_body(p+sun_dir*368.,h+sun_dir.y*.261,cover,t));
			optical+=1.26*smoothstep(-.012,.15,cloud_body(p+sun_dir*781.,h+sun_dir.y*.554,cover,t));
		}
		// Blue fill at the base, warm bounce into hollows. Forward
		// scattering picks out the narrow, optically thin silver lining.
		float sunlit=exp(-.62*optical);
		float powder=1.-exp(-2.8*rho);
		float direct=(.33+.46*powder+.24*frontal)*sunlit;
		direct+=.079*exp(-.21*optical)+(.14*frontal+silver*.92)*(1.-rho*.74)*sunlit;
		vec3 source=ambient*(.61+1.01*h+.19*powder)+beam*direct;
		float absorbed=1.-exp(-depth);
		light+=transmission*absorbed*source;
		transmission*=1.-absorbed;
	}
	float opacity=1.-transmission;
	light+=vec3(.14,.218,.347)*planet_weather.w*opacity;
	return vec4(light,opacity)*clear_air;
}
vec3 sky_merge(vec3 back,vec4 cloud,float facing,int watch){
	// Keep the forward-scattered halo when the solar disk is buried,
	// without projecting a second disk through the shadowed base.
	float gap=1.-cloud.a;
	float halo=pow(facing,17.)*.14*cloud.a;
	vec3 c=back*gap+cloud.rgb;
	c+=halo*(watch==0?vec3(.91,.85,.72):watch==2?vec3(.044,.084,.17):vec3(1.33,.616,.34));
	return c;
}
#include "res://worlds/jing/far_convection.gdshaderinc"
