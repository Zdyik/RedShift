shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Shared topcoat for the swept planes, shell and drive housings.
// 0 nacre, 1 smoked canopy, 2 titanium, 3 recessed trim, 4 graphite undertray.
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relay_mill.gdshaderinc"
#include "res://shaders/kestrel_sheet.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
uniform int finish = 0;
uniform bool hull = false;
uniform bool foil = false;
uniform bool drive_shell = false;
uniform sampler2D insignia : source_color, filter_linear_mipmap, repeat_disable;
// Positions in metres in the stationary dock. One transform for every
// coating, including the rotating blades, set once when the ship spawns.
uniform mat4 world_to_bay = mat4(1.0);
uniform bool relay = false;
uniform bool bay_coat = false;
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

void fragment() {
	vec3 n = normalize(NORMAL);
	float recess = 0.;
	float paint_relief = 0.;
	float detail = 1.-smoothstep(.14,.51,length(fwidth(local_pos)));
	// The same grain scatters the engine specular and the analytic gallery
	// return. Use only part of the slope for the already blurred light sources.
	float patina=0.;
	float scatter=0.;
	if(finish!=1){
		vec2 chart=local_chart(local_pos,object_axis)*(finish==2 ? vec2(.19,.87) : vec2(.149,.183));
		float response=1.-smoothstep(.022,.147,length(fwidth(chart)));
		patina=response*clamp((texture(metal_plate_02_d,chart).g-.067)*6.7,-.32,.33);
		scatter=response*clamp(texture(metal_plate_02_r,chart).r-.659,-.25,.3);
		NORMAL=relief_normal(VERTEX,n,chart,texture(metal_plate_02_n,chart).rg,response*(finish==0 ? .26 : .58));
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
	float coat = 0.;
	float dock_reflection = 0.;
	vec3 varnish = vec3(0.);
	if (relay && bay_pos.z < 910. && bay_pos.z > 200. && abs(bay_pos.x) < 160. && abs(bay_pos.y + 140.) < 80.) {
		float inside = 1. - smoothstep(824., 908., bay_pos.z);
		dock_reflection=inside;
		vec3 ray = mat3(world_to_bay) * r;
		// One ray for both layers, including the sharper coated panels.
		float blur=finish==1 ? .08 : (finish==0 && bay_coat ? .41 : .71)+scatter*.78;
		vec3 reflected = bay_light(bay_pos,ray,blur);
		ambient = mix(ambient, reflected, inside);
		if (bay_coat && finish == 0) {
			coat = inside * smoothstep(205.,245.,bay_pos.z);
			varnish = reflected;
			vec3 deck = bay_pos + ray * ((bay_pos.y+204.8)/max(-ray.y,.05));
			float radial = length(deck.xz-vec2(88.,410.));
			float gap = min(abs(radial-16.),abs(radial-24.));
			varnish += vec3(.92,.49,.16) * exp(-gap*.72)*smoothstep(.05,.48,-ray.y);
		}
	}
	if (finish == 0) {
		// Opaque enamel masks the conductive backing. Reduce varnish on the
		// underside and along service joints where residue accumulates.
		float lower=smoothstep(.08,.92,-object_axis.y);
		float residue=lower*(.64+scatter);
		ALBEDO=mix(vec3(.708,.709,.683),vec3(.618,.69,.779),rim);
		ALBEDO*=(1.+patina*.72)*(1.-.118*residue);
		METALLIC=.018;
		ROUGHNESS=.38+.4*scatter+.094*residue;
		CLEARCOAT=(.234+.083*coat)*(1.-.48*residue);
		CLEARCOAT_ROUGHNESS=.264+.19*scatter;
		EMISSION=vec3(.009,.011,.014)+ambient*(.047+.154*rim);
		float grazing = pow(1.-clamp(dot(n,VIEW),0.,1.),2.);
		ALBEDO *= mix(vec3(1.),mix(vec3(.93,.915,.89),vec3(.75,.88,1.0),grazing),coat);
		EMISSION += varnish*coat*(.059+.172*grazing)*(1.-.62*scatter-.55*residue);
	} else if (finish == 1) {
		ALBEDO = vec3(0.006,0.023,0.034);
		METALLIC = .035;
		ROUGHNESS = .138;
		CLEARCOAT = .56;
		CLEARCOAT_ROUGHNESS = .12;
		EMISSION = ambient * vec3(.56,.82,1.) * (.139 + .58*rim);
	} else if (finish == 2) {
		ALBEDO = vec3(.54,.508,.464)*(1.+.84*patina);
		METALLIC = .945;
		ROUGHNESS = .327+.45*scatter;
		EMISSION = ambient * vec3(1.,.94,.85) * (.286+.229*rim)*(1.-.62*scatter);
	} else if (finish==4) {
		ALBEDO=vec3(.028,.036,.049)*(1.+patina);
		METALLIC=.41;
		ROUGHNESS=.462+.57*scatter;
		EMISSION=ambient*(.082+.27*rim);
	} else {
		ALBEDO = vec3(.046,.06,.079)*(1.+patina);
		METALLIC = .16;
		ROUGHNESS = .493+.48*scatter;
		EMISSION = ambient * (.042+.16*rim);
	}
	if(finish!=1 && !drive_shell && detail>.01){
		// Blend along the rolled shoulder. Dominant-axis projection
		// alone leaves an abrupt stripe where the fuselage turns over.
		vec2 scale=finish==2 ? vec2(.22,.68) : vec2(.137,.205);
		vec3 a=abs(object_axis);
		vec3 w=a*a*a*a;
		w/=max(.001,w.x+w.y+w.z);
		vec3 sample_side=mill_cut(local_pos.zy*scale,vec2(.36,.22));
		vec3 sample_top=mill_cut(local_pos.zx*scale,vec2(.67,.51));
		vec3 sample_end=mill_cut(local_pos.xy*scale,vec2(.12,.86));
		vec3 rolled=sample_side*w.x+sample_top*w.y+sample_end*w.z;
		float tooth=mill_finish(rolled,.83*detail,ALBEDO,ROUGHNESS);
		paint_relief=.00038*tooth;
	}
	if(finish!=1){
		// The rolled vessel is plated in courses around its long axis.
		// Align their breaks with the existing transverse frame stations.
		bool hot=finish==2 || finish==4 || (drive_shell && finish==3);
		vec2 sheet;
		if(drive_shell) {
			float phase=atan(local_pos.y,local_pos.x)*.63661977;
			sheet=vec2(phase+.072,(local_pos.z-(hot?48.1:28.))/7.8);
		}else if(foil) {
			sheet=vec2((local_pos.z+.36*local_pos.x+4.7)/7.65,(local_pos.x-3.08)/6.27);
		}else if(hull){
			float head=smoothstep(-57.81,-32.,local_pos.z);
			float azimuth=atan(local_pos.x,(local_pos.y-mix(2.8,5.31,head))*1.34);
			float station=local_pos.z+.54*(local_pos.y-8.);
			sheet=vec2((station-3.4)/9.2,azimuth*mix(.29,1.04,head));
		}else{
			float azimuth=atan(local_pos.x,(local_pos.y-5.31)*1.23);
			sheet=vec2((local_pos.z-.412*local_pos.y-20.06)/5.9+.5,azimuth*1.59155);
		}
		vec4 cut=sheet_cut(sheet,hot);
		if(drive_shell && hot && finish!=2){
			float jacket=smoothstep(37.5,47.1,local_pos.z);
			ALBEDO=mix(ALBEDO,finish==3?vec3(.112,.134,.182):vec3(.213,.211,.214),jacket);
			METALLIC=mix(METALLIC,.78,jacket);
		}
		float response=finish==0?1.04:(hot?.82:.67);
		paint_relief+=sheet_finish(cut,hot,response,ALBEDO,ROUGHNESS);
		float recess_skin=cut.a*.46+clamp(-cut.g-.27,0.,.62);
		AO=1.-min(.72,recess_skin*.74);
		EMISSION*=1.-min(.74,recess_skin);
		if(finish==0){
			METALLIC+=.38*recess_skin;
			CLEARCOAT*=max(.05,1.-recess_skin);
		}
		if(drive_shell && hot){
			paint_relief+=temper_drive(sheet,cut,local_pos.z,ALBEDO,ROUGHNESS);
			EMISSION=EMISSION*.74+ALBEDO*(.106+.16*sky)*smoothstep(39.,47.,local_pos.z);
		}
	}
	if (hull) {
		float z = local_pos.z;
		float y = local_pos.y;
		float x = abs(local_pos.x);
		if (finish == 0) {
			// Flush service joints, a slender swept spine and a projected maker's mark.
			float station = z + 0.54*(y-8.0);
			float joints = min(abs(station+21.8), min(abs(station-3.4),abs(station-12.6)));
			joints=min(joints,min(abs(station-30.6),abs(station-39.7)));
			float edge = x - 3.85*smoothstep(-33.0, -3.0, z);
			float ridge = smoothstep(-29., -19., z)*(1.0-smoothstep(15., 23., z))*step(9.,y);
			float seam = max(inlay(joints, 0.042),inlay(edge,0.036)*ridge);
			float line = inlay(edge-0.19,0.054)*ridge;
			// The spine is assembled from left and right skin courses. The
			// curved shoulder has its own longitudinal lap and bolt pitch.
			float shoulder=y-10.43+.018*z;
			float side=smoothstep(4.2,7.4,x)*smoothstep(-23.,-16.,z)*(1.-smoothstep(36.,47.,z));
			float lap=inlay(shoulder,.034)*side;
			float flange=inlay(shoulder-.137,.074)*side;
			float fix=abs(fract((station+.21)/.81)-.5)*.81;
			float flush_pin=inlay(length(vec2(fix,shoulder-.137)),.042)*side;
			float lug=inlay(length(vec2(joints-.164,abs(fract(y/.725)-.5)*.725)),.061);
			lug*=smoothstep(.17,.78,abs(object_axis.x));
			float pin=max(lug,flush_pin)*(1.-smoothstep(.05,.18,fwidth(station)));
			seam=max(seam,max(lap,pin*.89));
			float skin=hash12(vec2(floor((station-3.4)/9.2),floor((y-10.43+.018*z)/3.26)));
			ALBEDO*=1.+(.102*skin-.082)*side-.123*flange;
			ROUGHNESS+=.046*flange+.067*pin;
			// Service hatch just aft of the lettering. Two rows of flush locks
			// and a small rescue release sit in the same local frame as the skin.
			vec2 access=vec2(z+1.42+.36*(y-8.45),y-8.45);
			vec2 perimeter=abs(access)-vec2(1.44,.87);
			float door=max(max(perimeter.x,perimeter.y),dot(perimeter,vec2(.7071))+.172);
			float panel=1.-smoothstep(-.055,.055,door);
			float gasket=inlay(door,.054);
			float lip=inlay(door+.122,.022);
			float lock=inlay(length(abs(access)-vec2(1.14,.612)),.077);
			float lever=inlay(access.x-.97,.188)*inlay(access.y,.072);
			// Recessed heat exchangers on the shoulders. Slats merge into a
			// single dark aperture when their pitch drops below one pixel.
			float u=z+.7*(y-8.66);
			float intake=min(abs(u-7.42),abs(u-34.52));
			float vent=inlay(intake,1.68)*inlay(y-8.66,.42);
			float slat=1.-smoothstep(.06,.31,fwidth(u));
			float blades=mix(.36,smoothstep(.30,.79,fract(u/.334)),slat);
			float trim_line=inlay(y-7.24+.025*z,.052)*smoothstep(-10.,-6.,z)*(1.-smoothstep(35.,38.,z));
			line=max(line,trim_line);
			// Lower nose carries a fine titanium belt and contrasting service tags.
			float sill=inlay(y-2.81+.014*z,.055)*smoothstep(-46.,-39.,z)*(1.-smoothstep(4.,11.,z));
			float index=abs(station-12.);
			float tag=max(inlay(index,.205),inlay(index-.445,.052))*inlay(y-8.31,1.36);
			line=max(line,sill);
			vec2 logo = vec2(0.5 - sign(local_pos.x)*(z+11.0)/12.4, 0.5-(y-9.14)/1.53);
			float ink = smoothstep(.045,.60,texture(insignia,logo).a)*step(6.,x);
			float joint=max(gasket,max(seam,lip*.47))*detail;
			float inset=clamp(max(vent,lock*detail),0.,1.);
			float service=max(tag,lever)*detail;
			float seam_dust=max(exp(-joints*3.6),.74*side*exp(-abs(shoulder)*3.6))*detail;
			float section=step(3.4,station)-step(12.6,station)+step(30.6,station)-step(39.7,station);
			ALBEDO*=vec3(1.)-vec3(.12,.091,.057)*section;
			ALBEDO*=(1.-.2*panel)*(1.-.81*joint)*(1.-.21*seam_dust);
			ALBEDO=mix(ALBEDO,vec3(.187,.14,.087),line);
			ALBEDO=mix(ALBEDO,vec3(.035,.046,.057)+vec3(.115,.138,.145)*blades,inset);
			ALBEDO=mix(ALBEDO,vec3(.58,.25,.063),service);
			ALBEDO = mix(ALBEDO,vec3(.028,.057,.078),ink);
			EMISSION *= (1.-ink)*(1.-.84*max(joint,inset))*(1.-.54*max(line,service));
			ROUGHNESS += .18*joint+.085*panel+.19*inset+.11*seam_dust+.043*section;
			METALLIC = mix(METALLIC,.86,max(line,inset));
			CLEARCOAT *= (1.-.96*max(inset,max(line,joint)))*(1.-.56*seam_dust);
			recess=.011*joint+.03*vent+.009*lock*detail-.004*flange;
		} else if (finish == 1) {
			// Pressure seals follow the same glass stations as the metal caps.
			float seam=min(min(abs(z+41.),abs(z+35.)),min(abs(z+29.),min(abs(z+21.2),abs(z+14.4))));
			float seal=inlay(seam,.149);
			float heater=inlay(abs(seam-.20),.014);
			vec2 glass=vec2(z*.16,atan(local_pos.x,(y-5.1)*1.3)*1.48);
			float haze=clamp(texture(metal_plate_02_r,glass).r-.59,0.,.23);
			float orbit=exp(-abs(r.y+.4)*12.)+.38*(1.-smoothstep(-.68,-.28,r.y));
			EMISSION+=vec3(.089,.195,.318)*orbit*(.35+.68*rim)*(1.-dock_reflection);
			EMISSION*=(1.-.64*seal)*(1.-.84*haze);
			ALBEDO+=vec3(.18,.158,.103)*heater;
			ROUGHNESS+=.21*seal+.52*haze;
			CLEARCOAT*=1.-.64*seal;
		} else if(finish>=3) {
			// Replaceable heat shields under the pressure vessel. Stagger the
			// two courses, retaining a narrow exposed titanium edge.
			vec2 lower=vec2(z-.39*y,y+.13*x);
			lower.x+=1.85*floor(lower.y/1.44);
			vec2 w=vec2(3.7,1.44);
			vec2 cell=lower/w;
			vec2 dist=(.5-abs(fract(cell)-.5))*w;
			float joint=min(dist.x,dist.y);
			float shade=hash12(floor(cell));
			float line=inlay(joint,.031)*detail;
			float rimline=inlay(joint-.088,.023)*detail;
			ALBEDO*=.74+.42*shade-.44*line+.26*rimline;
			ROUGHNESS+=.099*(shade-.5)+.132*line-.071*rimline;
			EMISSION*=1.-.66*line;
			recess=.012*line-.0028*rimline;
		}
	} else if (drive_shell && finish==1) {
		// Pressure cuff behind the last sliding sleeve.
		float phase=atan(local_pos.y,local_pos.x)*.63661977;
		vec4 hot_sheet=sheet_cut(vec2(phase+.072,(local_pos.z-48.1)/7.8),true);
		float pin=inlay(abs(fract(phase*5.)-.5),.053)*inlay(local_pos.z-51.94,.068);
		ALBEDO=vec3(.16,.176,.212);
		METALLIC=.76;
		ROUGHNESS=.37;
		CLEARCOAT=.08;
		float height=sheet_finish(hot_sheet,true,.95,ALBEDO,ROUGHNESS);
		height+=temper_drive(vec2(phase+.072,(local_pos.z-48.1)/7.8),hot_sheet,local_pos.z,ALBEDO,ROUGHNESS);
		EMISSION*=max(.06,.57+.47*hot_sheet.g-.52*pin);
		EMISSION+=ALBEDO*(.16+.13*sky);
		NORMAL=bump_dd(VERTEX,NORMAL,height-.012*pin,1.);
	} else if (!foil && finish==0) {
		// The halo's twenty shell segments curve around the drive axis.
		// Barrel collars farther aft use distance along the nozzle instead.
		float sleeve=smoothstep(28.58,29.11,local_pos.z);
		float band=abs(local_pos.z-43.66);
		float collar=inlay(band,.315)*sleeve;
		float ring=max(inlay(band-.49,.047),inlay(local_pos.z-37.51,.053))*sleeve;
		ALBEDO=mix(ALBEDO,vec3(.065,.095,.13),max(collar,ring));
		EMISSION*=1.-.68*collar;
		ROUGHNESS+=.099*ring;
		float arc=atan(local_pos.y-5.31,max(.001,abs(local_pos.x)*.805))*3.1831;
		float split=abs(fract(arc+.5)-.5)*3.28;
		float key=local_pos.z-.412*local_pos.y-20.06;
		float seal=inlay(split,.038)*(1.-sleeve)*detail;
		float pair=inlay(length(vec2(split-.218,abs(key)-1.36)),.066)*(1.-sleeve)*detail;
		float vent=inlay(key+.61,.21)*inlay(split-.52,.084)*(1.-sleeve)*detail;
		float gasket=max(seal,max(pair,vent));
		ALBEDO*=(1.-.76*gasket)*(1.-.086*step(.5,fract((arc+.5)*.5))*(1.-sleeve));
		ROUGHNESS+=.137*gasket;
		EMISSION*=1.-.76*gasket;
		recess=.018*ring*detail+.013*gasket;
	}
	if (foil && finish == 0) {
		float u = min(UV.y,1.0-UV.y);
		float joint = min(abs(local_pos.x-3.08),abs(local_pos.x-9.35));
		float edge = min(abs(u-0.285),abs(u-0.108));
		float cut = max(inlay(joint,.014),inlay(edge,.0017));
		ALBEDO *= 1.0 - 0.45*cut;
		ROUGHNESS += 0.12*cut;
		recess=.005*cut*detail;
	}

	if(finish!=1) NORMAL=bump_dd(VERTEX,NORMAL,paint_relief-recess,1.);
	ROUGHNESS=filtered_roughness(ROUGHNESS,NORMAL);
}
