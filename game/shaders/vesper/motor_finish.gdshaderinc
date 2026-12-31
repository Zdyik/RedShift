#include "res://shaders/vesper/reflected_frontage.gdshaderinc"
// Road fleet. Markings use one sheet of Rajdhani sorts shared by all models.
// The cell borders stay independent even as the paint recedes to a few pixels.
#ifndef MOTOR_GLASS
uniform sampler2D badge_atlas : filter_linear_mipmap_anisotropic, repeat_disable;

float motor_print(vec2 uv, float count, int message, float registration) {
	vec2 q=vec2(uv.x*count,1.-uv.y);
	vec2 dx=dFdx(q), dy=dFdy(q);
	float i=floor(q.x);
	float g=0.;
	if(message==0) {
		// The serial is stable across LOD swaps and rebases. Prefix and
		// both pairs of numerals are determined by the order's paint code.
		if(i==.0)g=31.;
		else if(i==1.)g=10.+floor(23.*hash11(registration+8.1));
		else if(i==2.)g=36.;
		else g=floor(10.*hash11(registration+i*1.957));
	} else if(message==1){
		g=i<1.?29.:(i<2.?10.:(i<3.?33.:18.));
	} else if(message==2) {
		g=i<1.?31.:(i<2.?14.:(i<3.?20.:(i<4.?29.:(i<5.?24.:27.))));
	} else {
		g=i<1.?12.:(i<2.?10.:(i<3.?27.:(i<4.?16.:24.)));
	}
	vec2 sheet=vec2(8.,5.);
	vec2 cell=vec2(mod(g,8.),floor(g/8.));
	vec2 local=vec2(fract(q.x),q.y);
	float pixel=max(.0001,max(length(dx),length(dy)));
	float keep=min(1.,.081/pixel);
	float guard=.012+pixel*keep;
	float ink=textureGrad(badge_atlas,(cell+clamp(local,guard,1.-guard))/sheet,dx*keep/sheet,dy*keep/sheet).a;
	float fade=1.-smoothstep(.11,.39,pixel);
	return ink*fade*step(.0,min(min(uv.x,uv.y),min(1.-uv.x,1.-uv.y)));
}

// Tread, moulded markings and machined rotor are sampled in the wheel's
// *rest* chart. Only the spindle rotates. Resolve the relief by distance.
vec3 motor_rubber(vec3 rest, vec3 axle, vec2 uv, float pixel, float rolling, int model_id) {
	float r=length(rest.yz);
	float a=atan(rest.z,rest.y)*.159154943;
	float smooth_tyre=smoothstep(.62,.92,abs(axle.x));
	float blocks=(model_id==3 || model_id==6) ? 38. : 64.;
	float phase=abs(fract(a*blocks+abs(uv.y)*5.4)-.5);
	float band=abs(fract(uv.y*24.+.5)-.5);
	float gap=1.-smoothstep(.034,.095,band);
	float tread=max(gap,1.-smoothstep(.018,.074,phase));
	float d=rolling-r;
	float shoulder=1.-smoothstep(.02,.043,d);
	float edge=1.-smoothstep(.0008,.004,abs(d-.037));
	float rib=cos(482.*d);
	float mark=step(.29,fract(a*12.))*step(.41,fract(a*140.))*smoothstep(.043,.05,d)*(1.-smoothstep(.058,.064,d));
	float fade=1.-smoothstep(.0014,.013,pixel);
	float sipes=tread*shoulder*(1.-smooth_tyre)*fade;
	float emboss=(.31*edge+.11*rib+.56*mark)*fade*smooth_tyre;
	float rubber=vnoise2(rest.yz*192.)-.5;
	return vec3(1.+emboss-.72*sipes+.41*fade*rubber,.0013*emboss-.0021*sipes,.16*sipes-.17*emboss+.18*rubber*fade);
}

vec3 motor_disc(vec2 p, float pixel) {
	float r=length(p);
	float a=atan(p.x,p.y)*.159154943;
	float ring=cos(949.*r)*(1.-smoothstep(.001,.004,pixel))+.43*cos(227.*r);
	vec2 row=vec2(fract(21.*a+r*.61)-.5,fract(r*49.)-.5);
	float bore=(1.-smoothstep(.071,.22,length(row)))*(1.-smoothstep(.002,.011,pixel))*smoothstep(.062,.092,r);
	return vec3(1.+.31*ring-.68*bore,-.0028*bore,.28*bore+.12*ring);
}

// Continuous light guides use physical lengths all the way around the
// corner. Resolve individual diodes only if their spacing covers pixels.
// The narrow lens return is separate from the brighter diffusing core.
vec3 motor_guide(vec3 flux,vec2 metre,vec2 half_size,float pixel,float facing,bool stop){
	vec2 dims=half_size.x>half_size.y?half_size:half_size.yx;
	vec2 pos=half_size.x>half_size.y?metre:metre.yx;
	float depth=max(.001,dims.y);
	float pitch=stop?.018:.014;
	float phase=abs(fract((pos.x+dims.x)/pitch+.5)-.5);
	float y=abs(pos.y)/depth;
	float resolve=1.-smoothstep(.18,.78,pixel/pitch);
	float band=1.-smoothstep(.35,1.14,pixel/depth);
	float bead=exp2(-28.*phase*phase-6.*y*y);
	float film=exp2(-3.46*y*y);
	float halo=exp2(-1.5*y*y);
	float guide=mix(.84,.17+.75*film+.35*halo,band);
	float bulbs=mix(.08,bead,resolve);
	float distance_to_edge=min(depth-abs(pos.y),dims.x-abs(pos.x));
	float lip=smoothstep(-.73*pixel,.23*depth+.34*pixel,distance_to_edge);
	float edge=mix(1.,.063+.937*lip,band);
	float fresnel=.64+.36*sqrt(facing);
	float i=(guide+.87*bulbs)*fresnel*edge;
	vec3 glass=mix(flux,vec3(max(flux.r,flux.b)),.163*bulbs);
	return glass*i+vec3(.113,.169,.218)*band*exp2(-98.*(y-.77)*(y-.77))*edge;
}
#endif

// Silhouettes of warm shop awnings and pools of orange street light in
// the lower doors. Project in the city's 192 m grid so rebasing cannot
// reset the reflection. The horizon rolls across curved bodywork.
vec3 motor_horizon(vec3 ray,vec3 world,vec3 local,vec3 n,float rough,float rim){
	vec2 p=mod(world.xz+96.,192.)-96.;
	bool north=abs(p.x)<abs(p.y);
	float cross_street=north?ray.x:ray.z;
	float along=north?ray.z:ray.x;
	float wall=north?p.x:p.y;
	float street=north?p.y:p.x;
	float t=(sign(cross_street)*14.-wall)/max(.043,abs(cross_street))*sign(cross_street);
	float range=clamp(t,1.1,38.);
	float z=street+along*range;
	float height=world.y+ray.y*range;
	float slot=abs(fract(z/8.)-.5)*8.;
	float facade=smoothstep(.02,.28,abs(cross_street))*(1.-smoothstep(.74,1.,rough));
	float glazing=.54+.46*smoothstep(.03,.27,slot);
	float windows=(1.-smoothstep(1.21,2.78,abs(height-2.62)))*glazing;
	float neon=exp2(-abs(height-3.87)*1.8)*glazing;
	float vertical=exp2(-slot*4.3)*(1.-smoothstep(1.06,6.,abs(height-2.31)));
	float lamps=.42+.58*sin(z*.785398+sign(cross_street)*2.);
	vec3 storefront=mix(vec3(.12,.175,.23),vec3(.33,.221,.146),.42+.28*lamps);
	// Intersect the fascia plane in world space. Fade at each tenancy edge
	// so narrow, moving highlights cannot jump directly between colours.
	float hit=(sign(cross_street)*12.33-wall)*sign(cross_street)/max(.043,abs(cross_street));
	if(hit>.0 && hit<39. && abs(cross_street)>.04 && facade>.001){
		float offset;
		float cross_hit=(north?world.x:world.z)-wall+sign(cross_street)*12.33;
		float u=(north?world.z:world.x)+along*hit;
		ivec2 index=frontage_index(north,cross_street,cross_hit,u,offset);
		if(index.y>=0){
			vec4 bay=texelFetch(sign_map,index,0);
			if(bay.z>.01 && bay.w>=0.){
				float height_delta=world.y+ray.y*hit-bay.y-.13-.125*bay.z;
				// Only the projected sign carries saturated light. Widen the
				// reflection on rough paint without washing out the door.
				float distance_y=max(.0,abs(height_delta)-.077*bay.z);
				float backlight=exp2(-distance_y/(.36+.86*rough));
				float coverage=(1.-smoothstep(.31,.54,abs(offset-bay.x)/bay.z))
					*(1.-smoothstep(29.,39.,hit))*(1.-smoothstep(.24,.73,rough));
				vec3 ink=texelFetch(sign_map,index+ivec2(0,1),0).rgb;
				coverage*=smoothstep(.0,3.,abs(street)-abs(wall));
				storefront=mix(storefront,shop_spill(ink)*(.63+.28*backlight),coverage*(.29+.68*backlight));
				neon=mix(neon,backlight,coverage);
			}
		}
	}
	float run=abs(fract((street+along*6.)/16.)-.5)*16.;
	float orange=exp2(-run*.64);
	float lower=1.-smoothstep(.23,1.12,local.y);
	float side=smoothstep(.21,.92,abs(n.x));
	float pool=smoothstep(-.63,-.31,ray.y)*(1.-smoothstep(-.28,.034,ray.y))+.35;
	// Broad cool skylight and a finer return off the illuminated fascia.
	// Both slide in reflection space as the panel and view rotate, so one
	// light describes the bonnet, shoulder and roof with different widths.
	float blur=.018+.1*rough;
	float tilt=.024*along+.037*sin((street+along*4.)*.392699);
	float opening=ray.y-.46-tilt;
	float gradient=exp2(-opening*opening/(.041+blur));
	float trim=exp2(-abs(opening-.11)/blur);
	float horizon=exp2(-abs(ray.y-.058-tilt)/(.024+blur));
	float broad=exp2(-abs(ray.y+.19-tilt)/(.061+blur));
	float width=1.-smoothstep(.26,.61,rough);
	vec3 skylight=vec3(.199,.362,.488)*(.29*gradient+.68*trim);
	vec3 rail=vec3(.609,.324,.152)*(.4*horizon+.096*broad);
	return storefront*(.19*windows+.58*neon+.36*vertical)*facade*(.31+.67*rim)
		+vec3(.211,.072,.025)*pool*lower*side*(.095+.69*orange)
		+(skylight+rail)*(.36+.44*rim)*width;
}

#ifndef MOTOR_GLASS
// Anti-aliased hexagonal grille with a dark cavity, and a satin twill weave.
float motor_grille(vec2 uv,float pixel) {
	vec2 pitch=vec2(1.73205,1.);
	vec2 q=uv/.021;
	vec2 a=mod(q,pitch)-pitch*.5;
	vec2 b=mod(q+pitch*.5,pitch)-pitch*.5;
	vec2 p=abs(dot(a,a)<dot(b,b)?a:b);
	float line=max(p.y,dot(p,vec2(.866025,.5)));
	float blur=min(.17,.017+pixel*19.);
	return mix(.21,smoothstep(.417-blur,.47+blur,line),1.-smoothstep(.003,.016,pixel));
}

float motor_twill(vec2 uv,float pixel) {
	vec2 cell=mat2(vec2(.81,.585),vec2(-.585,.81))*uv*287.;
	float course=step(2.,mod(floor(cell.x)+floor(cell.y),4.));
	float light=mix(.76,1.24,course)*(.54+.46*sin(fract(mix(cell.x,cell.y,course))*3.14159));
	return mix(.85,light,1.-smoothstep(.00042,.0023,pixel));
}
#endif
