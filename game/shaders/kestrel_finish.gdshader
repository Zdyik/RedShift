shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Shared topcoat for the swept planes, shell and drive housings.
// 0 nacre, 1 smoked canopy, 2 titanium, 3 recessed trim, 4 graphite undertray.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
uniform int finish = 0;
uniform vec3 paint_color : source_color = vec3(.85);
uniform bool custom_paint = false;
uniform vec3 port_finish = vec3(0.); // metal fraction, roughness and surface treatment
uniform bool light_ink = false;
uniform vec3 lens_color : source_color = vec3(.4,.9,1.);
// 5 crew glass, 6 copper, 7 service lights, 8 collector, livery uses 0.
instance uniform float drive = 0.;
uniform bool livery = false;
uniform bool hull = false;
uniform bool foil = false;
uniform sampler2D insignia : source_color, filter_linear_mipmap, repeat_disable;
// Positions in metres in the stationary dock. One transform for every
// coating, including the rotating blades, set once when the ship spawns.
uniform mat4 world_to_bay = mat4(1.0);
uniform bool relay = false;
uniform bool bay_coat = false;
uniform vec4 orbital_body=vec4(0.);
uniform vec3 orbital_key=vec3(0.,1.,0.);
uniform int orbital_destination=-1;
varying vec3 object_axis;
varying vec3 local_pos;
varying vec3 bay_pos;

void vertex() {
	local_pos = VERTEX;
	object_axis = NORMAL;
	bay_pos = (world_to_bay * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float inlay(float d, float width) {
	float aa = max(fwidth(d), 0.001);
	return (1.0 - smoothstep(width - 0.5*aa, width + 0.5*aa, abs(d)))*min(1.,2.*width/aa);
}

// Analytic highlights from the gantries, ceiling panels and pad markings.
// Distances use the relay's own panel pitch. Broaden the source for brushed metal.
vec3 bay_light(vec3 p, vec3 r, float blur) {
	float tunnel = smoothstep(626.0, 678.0, p.z);
	float ht = mix(-76., -111., tunnel);
	vec3 top = p + r * ((ht - p.y) / max(r.y, .05));
	vec2 grid = abs(mod(top.xz - vec2(0., 215.), vec2(70., 40.)) - vec2(35., 20.));
	float width = 1.8 + blur * 7.;
	float panel = (1. - smoothstep(25. - width, 25. + width, grid.x)) *
			(1. - smoothstep(10. - width, 10. + width, grid.y));
	float lamp = 1. - smoothstep(1.0, 3.5 + blur * 3., abs(mod(top.z - 847., 12.) - 6.));
	float ceiling = smoothstep(0.1, .58, r.y) * (1. - smoothstep(135., 161., abs(top.x)));
	ceiling *= smoothstep(185., 250., top.z) * (1. - smoothstep(820., 885., top.z));
	float wall = mix(148., 60., tunnel);
	vec3 side = p + r * ((wall - sign(r.x) * p.x) / max(abs(r.x), .06));
	float span = smoothstep(.14, .62, abs(r.x)) * smoothstep(200., 242., side.z) * (1. - smoothstep(840., 885., side.z));
	float rail = exp(-abs(side.y + 159.) / (1.5 + 2.8 * blur)) + exp(-abs(side.y + 113.) / (1.8 + blur));
	float post = exp(-abs(mod(side.z - 195., 40.) - 20.) / (1.4 + blur)) * smoothstep(-191., -128., side.y);
	vec3 deck = p + r * ((p.y + 204.8) / max(-r.y, .06));
	float arc = exp(-abs(length(deck.xz - vec2(88., 410.)) - 27.5) / (1.45 + blur)) * smoothstep(.02,.41,-r.y);
	vec3 ice = vec3(.55, .83, 1.0);
	vec3 gold = vec3(1., .44, .135);
	vec3 light = vec3(.017,.028,.045) + vec3(.035,.070,.115) * smoothstep(-.2, .8, r.y);
	light += mix(vec3(.84,.91,1.) * panel, ice * lamp, tunnel) * ceiling * (1.36 - .78 * blur);
	light += ice * span * (rail + .38 * post) * (1.2 - .76 * blur);
	light += gold * (.91 * arc + span * exp(-abs(side.y + 195.) * .27));
	return light;
}

// Ray/sphere intersection in planet radii, keeping the discriminant
// well-conditioned at the limb. Use the orbit shader's cloud domain
// at lower bandwidth: the smoked laminate blurs the fine weather.
vec3 reflected_world(vec3 origin,vec3 ray,float smear) {
	vec3 eye=(origin-orbital_body.xyz)/max(1.,orbital_body.w);
	float along=-dot(eye,ray);
	float h=1.-dot(eye,eye)+along*along;
	float cone=.004+min(.04,fwidth(h))+.019*smear;
	vec3 space=vec3(.017,.028,.052);
	if(along<=0. || h< -cone)return space;
	vec3 hit=normalize(eye+ray*(along-sqrt(max(h,0.))));
	float day=smoothstep(-.12,.34,dot(hit,orbital_key));
	vec3 advected=hit*vec3(16.,23.,30.)+vec3(TIME*.002,1.6,4.3);
	advected.xz+=vec2(1.8,.66)*(fbm3(advected*.46,3)-.5);
	float cloud=smoothstep(.417,.711,fbm3(advected,4));
	vec3 weather=mix(vec3(.022,.112,.225),vec3(.69,.77,.86),cloud);
	vec3 limb=vec3(.12,.32,.61);
	// Keep the colour of the destination in a port-to-port flight.
	// Small-scale terrain and cloud shadows are below the glass blur.
	if(orbital_destination==0){
		float latitude=dot(hit,vec3(-.292,.909,.286));
		weather=mix(vec3(.033,.12,.214),vec3(.76,.82,.77),.6*cloud+.2+.19*sin(81.*latitude+cloud));
	}else if(orbital_destination==1){
		weather=mix(vec3(.012,.24,.22),vec3(.73,.87,.86),cloud);
		limb=vec3(.063,.526,.58);
	}else if(orbital_destination==2){
		weather=mix(vec3(.24,.087,.041),vec3(.85,.69,.43),cloud);
		limb=vec3(.74,.431,.114);
	}
	float air=exp2(-6.*sqrt(max(.0,h)));
	vec3 planet=weather*(.10+.98*day)+limb*air*(.42+day);
	return mix(space,planet,smoothstep(-cone,cone,h));
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float recess = 0.;
	float detail = 1.-smoothstep(.14,.51,length(fwidth(local_pos)));
	// The same grain scatters the engine specular and the analytic gallery
	// return. Use only part of the slope for the already blurred light sources.
	float patina=0.;
	float scatter=0.;
	float grain=0.;
	ANISOTROPY=0.;
	if(finish!=1 && finish!=5 && finish<7){
		vec2 plane=local_chart(local_pos,object_axis);
		vec2 chart=plane*(finish==2 ? vec2(.19,.87) : vec2(.149,.183));
		float response=1.-smoothstep(.022,.147,length(fwidth(chart)));
		patina=response*clamp((texture(metal_plate_02_d,chart).g-.067)*6.7,-.32,.33);
		scatter=response*clamp(texture(metal_plate_02_r,chart).r-.659,-.25,.3);
		// Roll marks are useful in the undertray, but the plate scan's
		// large welds must not print through the ceramic surfacer.
		float strength=finish==0 ? .26 : .58;
		if (!custom_paint && finish<=4) {
			float across=fwidth(plane.y);
			float brush=(1.-smoothstep(.004,.03,across))*response;
			grain=(vnoise2(plane*vec2(1.64,76.))-.5)*brush;
			if (finish==0) {
				patina*=.154;
				scatter=.31*scatter+.086*grain;
				strength=.042;
			} else {
				patina*=.34;
				scatter=.316*scatter+.119*grain;
				strength=finish==2 ? .173 : .106;
			}
		}
		NORMAL=relief_normal(VERTEX,n,chart,texture(metal_plate_02_n,chart).rg,response*strength);
		n=normalize(mix(n,NORMAL,.36));
	}
	vec3 r = normalize(mat3(INV_VIEW_MATRIX) * reflect(-VIEW, n));
	float rim = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.5);
	// Broad reflected skylight and a narrow horizon below the clearcoat.
	float sky = smoothstep(-0.18, 0.74, r.y);
	float horizon = exp(-abs(r.y - 0.09) * 24.0);
	float softbox = pow(max(0., dot(r, normalize(vec3(0.37,0.82,-0.45)))), 12.0);
	vec3 ambient = mix(vec3(0.038,0.044,0.064),vec3(0.31,0.43,0.61),sky);
	ambient += vec3(0.59,0.7,0.83) * horizon + vec3(0.94,0.89,0.76) * softbox;
	float dock_reflection = 0.;
	float coat = 0.;
	vec3 varnish = vec3(0.);
	if (relay && bay_pos.z < 910. && bay_pos.z > 200. && abs(bay_pos.x) < 160. && abs(bay_pos.y + 140.) < 80.) {
		float inside = 1. - smoothstep(824., 908., bay_pos.z);
		vec3 ray = mat3(world_to_bay) * r;
		// One ray for both layers, including the sharper coated panels.
		float blur=(finish==1 || finish==5) ? .053 : (finish==0 && bay_coat ? .238 : .62)+scatter*.78;
		vec3 reflected = bay_light(bay_pos,ray,blur);
		dock_reflection = inside;
		ambient = mix(ambient, reflected, inside);
		if (bay_coat && finish == 0) {
			coat = inside * smoothstep(205.,245.,bay_pos.z);
			varnish = reflected;
			vec3 deck = bay_pos + ray * ((bay_pos.y+204.8)/max(-ray.y,.05));
			float radial = length(deck.xz-vec2(88.,410.));
			float gap = min(abs(radial-16.),abs(radial-24.));
			vec2 strip = abs(deck.xz-vec2(88.,410.))-vec2(31.19,58.99);
			gap = min(gap,abs(max(strip.x,strip.y)));
			varnish += vec3(.92,.49,.16) * exp(-gap*.72)*smoothstep(.05,.48,-ray.y);
		}
	}
	if (finish == 0) {
		// Opaque enamel masks the conductive backing. Reduce varnish on the
		// underside and along service joints where residue accumulates.
		float lower=smoothstep(.08,.92,-object_axis.y);
		float residue=lower*(.64+scatter);
		float grazing=pow(1.-clamp(dot(n,VIEW),0.,1.),2.);
		if (custom_paint) {
			ALBEDO=paint_color*(1.-.12*rim)+vec3(.08,.14,.2)*rim;
			ALBEDO*=(1.+patina*.72)*(1.-.118*residue);
			ALBEDO*=mix(vec3(1.),mix(vec3(.93,.915,.89),vec3(.75,.88,1.0),grazing),coat);
			METALLIC=.018;
			ROUGHNESS=.38+.4*scatter+.094*residue;
			CLEARCOAT=(.234+.083*coat)*(1.-.48*residue);
			CLEARCOAT_ROUGHNESS=.264+.19*scatter;
			EMISSION=vec3(.009,.011,.014)+ambient*(.047+.154*rim);
			EMISSION+=varnish*coat*(.059+.172*grazing)*(1.-.62*scatter-.55*residue);
		} else {
			// A warm pearl base seen through a cooler, smooth dielectric.
			// A grazing surface shows more of the reflected hangar.
			float pearl=smoothstep(.013,.56,grazing);
			ALBEDO=mix(vec3(.675,.676,.647),vec3(.431,.546,.673),pearl);
			ALBEDO*=(1.+patina+.041*grain)*(1.-.125*residue);
			METALLIC=0.;
			ROUGHNESS=.327+.55*scatter+.105*residue;
			CLEARCOAT=(.57+.125*coat)*(1.-.61*residue);
			CLEARCOAT_ROUGHNESS=clamp(.154+.27*scatter+.11*residue,.106,.32);
			EMISSION=ambient*(.037+.143*rim)+varnish*coat*(.098+.241*grazing)*(1.-.58*scatter-.62*residue);
		}
	} else if (finish==3 && custom_paint) {
		vec3 surface=paint_color*(1.+.72*patina);
		float edge=pow(1.-clamp(dot(n,VIEW),0.,1.),2.);
		METALLIC=port_finish.x;
		ROUGHNESS=port_finish.y+.36*scatter;
		CLEARCOAT=.55*(1.-METALLIC);
		CLEARCOAT_ROUGHNESS=.21;
		if (port_finish.z>3.5) {
			// Long grain follows the river hull's planks. The varnish is satin.
			float plank=local_pos.y*3.8+local_pos.x*.62;
			float fibre=plank*9.+1.84*sin(plank*2.7+local_pos.z*.44)+.3*sin(local_pos.z);
			float wood_grain=.46*sin(fibre)+.21*cos(1.92*fibre+local_pos.z*.2);
			surface=paint_color*(1.05+.14*wood_grain*detail+.13*sin(floor(plank)*52.));
			ROUGHNESS=clamp(port_finish.y+wood_grain*.06,.4,.68);
			CLEARCOAT=.16;
			CLEARCOAT_ROUGHNESS=.56;
		} else if (port_finish.z>2.5) {
			// Thin nacre platelets exchange lilac and sea green at grazing angles.
			vec3 band=.5+.5*cos(vec3(2.2,4.,.18)+edge*8.+patina*.83);
			surface*=.64+.52*band;
			CLEARCOAT=.84;
		}
		ALBEDO=surface;
		EMISSION=(ambient*.28+varnish*(.078+.19*edge))*surface;
		EMISSION+=surface*(.03+.089*METALLIC);
		if (port_finish.z>.5 && port_finish.z<2.5) {
			float rib=cos(local_pos.y*24.)*detail;
			EMISSION=paint_color*((port_finish.z>1.5 ? .76 : 2.46)+.17*patina+.065*rib);
			ALBEDO*=.27;
		}
	} else if (finish == 2) {
		ALBEDO = vec3(.45,.421,.37)*(1.+.84*patina+.22*grain);
		METALLIC = .924;
		ROUGHNESS = .291+.57*scatter;
		ANISOTROPY=.48;
		ANISOTROPY_FLOW=vec2(1.,0.);
		EMISSION = ambient * vec3(1.,.94,.85) * (.263+.271*rim)*(1.-.62*scatter);
	} else if (finish==4) {
		ALBEDO=vec3(.028,.036,.049)*(1.+patina);
		METALLIC=.41;
		ROUGHNESS=.462+.57*scatter;
		EMISSION=ambient*(.028+.067*rim);
	} else {
		ALBEDO = vec3(.032,.046,.067)*(1.+patina+.093*grain);
		METALLIC = .38;
		ROUGHNESS = .398+.48*scatter;
		EMISSION = ambient * (.021+.057*rim);
	}
	if (finish==1 || finish==5) {
		// Shift a second plane of mullions behind the tint with view angle.
		// This is only the exterior glazing, the pilot keeps the clear layer.
		vec3 eye=normalize(transpose(mat3(MODEL_MATRIX))*mat3(INV_VIEW_MATRIX)*VIEW);
		float z=local_pos.z-eye.z*(finish==1 ? 1.32 : .53);
		float y=local_pos.y-eye.y*(finish==1 ? 1.32 : .53);
		float bay=(z+1.42)/3.79;
		float phase=hash11(floor(bay)+46.);
		float bars=smoothstep(.016,.056,min(fract(bay),1.-fract(bay)));
		bool crew=finish==5;
		float level=crew ? 6.3 : 6.17;
		float lamp=inlay(y-level,.044)*(1.-smoothstep(.18,.26,abs(fract(bay)-.5)))*bars;
		float spill=exp(-abs(y-level)*2.28)*(.18+.69*bars)*(.36+.64*phase);
		// A darker row of consoles closer to the observer breaks up the
		// backlight. Shift it independently to retain depth on the fly-by.
		float rack=local_pos.z-eye.z*.18;
		float row=fract(rack*.57);
		float console=1.-smoothstep(.26,.408,abs(row-.5));
		float desk=level-.38-.47*hash11(floor(rack*.57));
		float mask=1.-.89*console*(1.-smoothstep(desk-.062,desk+.148,local_pos.y));
		float diode=inlay(local_pos.y-desk-.024,.024)*inlay(row-.53,.115);
		float interior=(.023+spill+lamp*(.56+phase))*mask+.64*diode;
		ALBEDO=vec3(.007,.015,.023);
		METALLIC=.12;
		ROUGHNESS=.16;
		CLEARCOAT=.54;
		CLEARCOAT_ROUGHNESS=.12;
		// Smoked laminate with a thin interference layer. At the side
		// of the cabin the inner reflection is displaced by the glass.
		vec3 tint=mix(vec3(.47,.68,.82),vec3(.72,.82,1.),rim);
		EMISSION=ambient*tint*(.068+.54*rim);
		float packing=inlay(abs(fract(bay)-.5)-.449,.006);
		EMISSION*=1.-.35*packing;
		ROUGHNESS=.117+.12*packing;
		if (!crew && orbital_body.w>0. && dock_reflection<1.) {
			// Trace both interfaces of the pressure glass. The inner reflection
			// shifts independently of the console silhouettes behind the glass.
			vec2 glass_uv=vec2(local_pos.z*.16,atan(local_pos.x,(local_pos.y-5.1)*1.3)*1.48);
			float haze=clamp(texture(metal_plate_02_r,glass_uv).r-.59,0.,.23);
			vec3 pos=(INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
			vec3 bounced=reflected_world(pos,r,haze);
			vec3 facing=normalize(mat3(INV_VIEW_MATRIX)*n);
			float inner=smoothstep(.003,.08,abs(dot(facing,r)));
			vec3 wedge=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(.47,-.68,.35,0.)).xyz);
			vec3 ghost=reflect(-VIEW,normalize(n+.024*wedge));
			vec3 second=reflected_world(pos,mat3(INV_VIEW_MATRIX)*ghost,haze+.32);
			vec3 coating=mix(vec3(.56,.83,.91),vec3(.92,.78,.645),rim);
			vec3 reflection=mix(bounced,second,.153*inner)*coating*(.125+.63*rim)+vec3(.003,.008,.014);
			EMISSION=mix(reflection*(1.-.84*haze)*(1.-.35*packing),EMISSION,dock_reflection);
			ROUGHNESS+=.39*haze*(1.-dock_reflection);
		}
		EMISSION+=vec3(1.,.422,.101)*(crew ? 1.6 : .17)*interior*(1.-rim);
	} else if (finish==6) {
		ALBEDO=vec3(.55,.223,.096)*(1.+patina);
		METALLIC=.86;
		ROUGHNESS=.31+.44*scatter;
		EMISSION=ambient*vec3(.28,.12,.045);
	} else if (finish==7 || finish==8) {
		vec3 hue=finish==7 ? vec3(1.,.37,.06) : vec3(.121,.614,1.);
		if (finish==7 && custom_paint) hue=lens_color;
		ALBEDO=hue*.12;
		EMISSION=hue*(finish==7 ? 3.6 : .064+drive*3.67);
		ROUGHNESS=.23;
	}
	if (finish==0) {
		float z=local_pos.z;
		float y=local_pos.y;
		float x=abs(local_pos.x);
		float split=0.;
		float screw=0.;
		float seat_rim=0.;
		float seal=0.;
		float metal_lip=0.;
		float joint_dust=0.;
		if (livery) {
			vec2 logo=vec2(.5-sign(local_pos.x)*(z+11.18)/12.1,.5-(y-9.81)/1.55);
			float ink=smoothstep(.045,.60,texture(insignia,logo).a)*step(11.39,x);
			ALBEDO=mix(ALBEDO,light_ink ? vec3(.8,.84,.8) : vec3(.009,.017,.029),ink);
			EMISSION*=1.-.83*ink;
			ROUGHNESS+=.105*ink;
			float start=z+19.84-.74*clamp(y-8.36,0.,2.42);
			float end=z+3.31-.86*clamp(y-9.31,0.,.69);
			split=inlay(min(abs(start),abs(end)),.018);
			float row=abs(fract((z+.21)*.194)-.5)*5.15;
			float head=length(vec2(row,abs(y-9.81)-(custom_paint ? 1.67 : 1.495)));
			float run=step(-21.,z)*step(z,-1.);
			screw=inlay(head,.057)*run;
			if(!custom_paint) {
				// The removable name panel sits on a continuous sill. Its
				// scarf joints, countersinks and scuffed lip share a datum.
				float seam=min(abs(start),abs(end));
				float sill=y-7.966-.273*clamp(-z-22.94,0.,3.9)-.512*clamp(z+.91,0.,3.45);
				float side=smoothstep(.76,.96,abs(object_axis.x));
				seat_rim=inlay(head-.082,.019)*run;
				seal=inlay(sill,.097)*side;
				metal_lip=max(inlay(sill-.137,.022),inlay(seam-.045,.010))*side;
				joint_dust=max(1.-smoothstep(.018,.138,seam),1.-smoothstep(.067,.16,head))*side;
				// Removable end fairings use a slightly cooler batch of enamel.
				float endcap=smoothstep(.0,.043,max(-start,end))*side;
				ALBEDO*=mix(vec3(1.),vec3(.783,.843,.903),endcap);
				ROUGHNESS+=endcap*.042;
			}
		} else if (hull) {
			// Recesses change direction at the chine. Keep the bridge roof
			// and actuator plates free of a repeating grid.
			float chine=z+45.41+.98*clamp(y-2.41,0.,1.63);
			float bow=min(abs(chine),min(abs(z+53.1),abs(z+34.06-.58*y)));
			float engine=min(abs(z-38.6-.46*abs(y-5.45)),abs(z-46.53));
			float edge=x-3.82-.089*(z+28.);
			split=inlay(bow,.021)*step(y,7.);
			split=max(split,inlay(edge,.022)*step(8.44,y)*step(z,3.62)*step(4.17,x));
			split=max(split,inlay(engine,.024)*step(8.68,x));
			float seat=abs(fract((z+.6)*.137)-.5)*7.3;
			screw=inlay(length(vec2(seat,abs(y-5.45)-2.74)),.062)*step(z,-26.1);
			// Follow the tapered brow above the bridge, clear of the
			// glass. Two flush access covers straddle the central spine.
			if (!custom_paint) {
				float top=smoothstep(.49,.88,object_axis.y)*smoothstep(5.1,6.55,y);
				float rail=x-2.06-.167*(z+44.);
				float chine_joint=z+41.81-.47*max(0.,x-2.);
				float fore=(1.-smoothstep(-31.4,-30.1,z))*top;
				float line=min(abs(rail),abs(chine_joint));
				split=max(split,inlay(line,.017)*fore);
				float panel_x=x-3.91-.137*(z+39.);
				vec2 lid=abs(vec2(panel_x,z+39.06))-vec2(.774,1.21);
				float slot=max(max(lid.x,lid.y),dot(lid,vec2(.7071))+.16);
				float in_panel=(1.-smoothstep(-.022,.022,slot))*top;
				split=max(split,inlay(slot,.018)*top);
				metal_lip=inlay(slot+.061,.012)*top;
				vec2 lock=lid+vec2(.214,.234);
				screw=max(screw,inlay(length(lock),.043)*top);
				seat_rim=inlay(length(lock)-.064,.015)*top;
				joint_dust=max((1.-smoothstep(.0,.11,line))*fore,(1.-smoothstep(.015,.13,abs(slot)))*top);
				float insert=smoothstep(.0,.07,-rail)*fore;
				ALBEDO*=mix(vec3(1.),vec3(.725,.802,.865),insert);
				ALBEDO*=1.-.14*in_panel;
				ROUGHNESS+=.048*in_panel+.034*insert;
			}
		} else if (foil) {
			// Diagonal inspection joins follow the reach of the gimbal.
			float cutline = min(abs(z-7.2-.54*x-.4*y),abs(z-18.5+.32*x));
			split=max(inlay(cutline,.035),inlay(z+6.5-.63*x,.025));
			float rivet=abs(fract((z+.32)*.24)-.5)*4.167;
			screw=inlay(length(vec2(rivet,abs(x-1.45)-3.84)),.095)*step(2.,y);
		} else {
			// Nozzle barrels follow their original fore/aft mounts.
			float band=abs(z-43.66);
			float collar=inlay(band,.315);
			split=max(inlay(band-.49,.047),inlay(z-37.51,.053));
			ALBEDO=mix(ALBEDO,vec3(.065,.095,.13),collar);
			EMISSION*=1.-.68*collar;
		}
		float groove=detail*max(split,screw);
		float edge=min(1.,seat_rim+metal_lip)*detail;
		float gasket=detail*seal;
		// Only the edge of a service joint loses clearcoat. Break the
		// wear up along the seam, leaving the panel centre polished.
		float abrasion=detail*joint_dust*smoothstep(.4,.82,vnoise2(local_pos.zy*vec2(7.,16.))+.31*grain);
		float grime=detail*joint_dust*(.61+.31*grain);
		edge=max(edge,abrasion*.66);
		ALBEDO*=1.-.16*grime;
		ALBEDO=mix(ALBEDO,vec3(.018,.032,.051),gasket);
		ALBEDO=mix(ALBEDO,vec3(.388,.304,.199),edge);
		ALBEDO*=1.-.84*groove;
		METALLIC=mix(METALLIC,.835,edge);
		ROUGHNESS+=.16*groove+.084*grime+.069*abrasion+.111*gasket-.071*edge;
		CLEARCOAT*=1.-.85*max(max(groove,gasket),edge);
		EMISSION*=1.-.75*max(groove,gasket);
		recess=.014*groove+.007*gasket-.005*edge;
		NORMAL=bump_dd(VERTEX,NORMAL,-recess,1.);
	}
	ROUGHNESS=filtered_roughness(ROUGHNESS,NORMAL);
}
