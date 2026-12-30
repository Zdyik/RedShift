shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
uniform sampler2D metal_plate_02_d : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D metal_plate_02_r : repeat_enable, filter_linear_mipmap;
instance uniform bool occupied=false;
instance uniform vec4 fleet_paint : source_color = vec4(1.,1.,1.,0.);
// Axle spin, steering, body pitch and roll (radians).
instance uniform vec4 wheel_pose=vec4(0.);
instance uniform float fan_rate=0.;
instance uniform int design=0;
// Front left/right and rear left/right deflections in metres.
instance uniform vec4 tyre_load=vec4(0.);
varying vec3 loc;
varying vec3 body_axis;
varying vec3 pigment;
varying vec3 coat;
varying flat int part;
varying float tyre_contact;

mat2 spin(float a){
	return mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
}
void vertex(){
	// Keep the finish in material coordinates while the actual mesh turns.
	loc=VERTEX;
	body_axis=NORMAL;
	part=int(CUSTOM0.w*32.+.5);
	tyre_contact=0.;
	if(abs(UV2.x-96.)<.1){
		float station=loc.z<0.?-1.362:1.382;
		if(abs(UV2.y-97.)<.5){
			vec2 center=vec2(sign(loc.x)*1.025,station);
			mat2 turn=spin(sign(loc.x*loc.z)*TIME*fan_rate);
			VERTEX.xz=center+turn*(VERTEX.xz-center);
			NORMAL.xz=turn*NORMAL.xz;
		}else{
			vec2 pair=station<0.?tyre_load.xy:tyre_load.zw;
			float drop=loc.x<0.?pair.x:pair.y;
			if(UV2.y<96.5){
				vec2 center=vec2(-.48,station);
				mat2 turn=spin(-wheel_pose.x);
				vec2 p=turn*(VERTEX.yz-center);
				NORMAL.yz=turn*NORMAL.yz;
				// Evaluate load AFTER rotation. The material follows the wheel,
				// but the footprint stays directly under the spindle.
				if(part==10 && p.x<-.195 && drop>0.){
					float radius=length(p);
					float rim=design==9?.318:((design==5 || design==8)?.262:.299);
					float lateral=abs(loc.x)-.967;
					float bead=smoothstep(rim+.006,rim+.052,radius);
					float shoulder=bead*smoothstep(.048,.122,abs(lateral))*(1.-smoothstep(.385,.422,radius));
					float flank=sign(loc.x*lateral);
					float bend=smoothstep(.195,.364,-p.x);
					float bulge=drop*shoulder*.66;
					VERTEX.x+=flank*bulge*bend;
					float u=clamp((-p.x-.195)/.169,0.,1.);
					NORMAL.y+=flank*NORMAL.x*bulge*35.5*u*(1.-u);
					// Rounded transition into a flat contact patch, including
					// the individual utility lugs. Keep normals off the rim.
					float floor_y=-.421+drop;
					float gap=p.x-floor_y;
					float edge=max(.011-abs(gap),0.);
					p.x=max(p.x,floor_y)+edge*edge/.044;
					float press=(1.-smoothstep(-.011,.011,gap))*smoothstep(.392,.418,radius);
					NORMAL=normalize(mix(NORMAL,vec3(0.,-1.,0.),press*.98));
					tyre_contact=(1.-smoothstep(.0,.074,p.x-floor_y))*min(1.,drop*80.);
				}
				VERTEX.yz=center+p;
			}
			// Knuckle and brake caliper steer with the hub, but never spin.
			// Inner wheel takes the tighter arc (half-track / wheelbase).
			if(station<0. && wheel_pose.y!=0.){
				float side=sign(loc.x);
				float angle=wheel_pose.y/(1.+side*.3524*wheel_pose.y);
				mat2 steer=spin(-angle);
				vec2 pivot=vec2(side*.967,station);
				VERTEX.xz=pivot+steer*(VERTEX.xz-pivot);
				NORMAL.xz=steer*NORMAL.xz;
			}
			VERTEX.y+=dot(tyre_load,vec4(.25))-drop;
			// Undo the sprung body's YXZ attitude in reverse order.
			if(wheel_pose.z!=0. || wheel_pose.w!=0.){
				mat2 pitch=spin(-wheel_pose.z);
				mat2 roll=spin(-wheel_pose.w);
				VERTEX.yz=pitch*VERTEX.yz;
				NORMAL.yz=pitch*NORMAL.yz;
				VERTEX.xy=roll*VERTEX.xy;
				NORMAL.xy=roll*NORMAL.xy;
			}
		}
	}
	if(occupied)VERTEX.y+=.112*smoothstep(.22,.54,loc.y);
	pigment=(part==8 && fleet_paint.a>.5)?fleet_paint.rgb:pow(COLOR.rgb,vec3(2.2));
	coat=CUSTOM0.xyz;
}
float coach_line(float d,float width,float px){
	return (1.-smoothstep(width*.53,width+px*.43,abs(d)))*min(1.,width*2./px);
}
void fragment(){
	float px=max(.0001,length(fwidth(loc)));
	float resolve=1.-smoothstep(.017,.078,px);
	vec2 chart=local_chart(loc,body_axis)*.59;
	float grain=clamp((texture(metal_plate_02_d,chart).g-.067)*6.,-.42,.62);
	float tooth=texture(metal_plate_02_r,chart).r-.659;
	vec2 nm=texture(metal_plate_02_n,chart).rg;
	float seam=0.;
	float ridge=0.;
	float relief=0.;
	float dirt=0.;
	vec3 lacquer=pigment;
	bool enamel=part==8;
	float x=abs(loc.x);
	float z=loc.z;
	float y=loc.y;
	if(part>=8){
		float road=(1.-smoothstep(-.545,-.039,y))*resolve;
		dirt=road*clamp(.205+tooth*1.02-grain*.45,.015,.73);
		float slope=resolve*(enamel?.053:(part==9?.43:.186))+dirt*.36;
		lacquer*=1.+grain*slope;
		lacquer=mix(lacquer,vec3(.091,.076,.056),dirt*.29);
		relief=tooth*slope*.48;
		if(enamel){
			// Return the bonnet shut line up to the windscreen. Keep the
			// shoulder clean around the four nacelles and the optical barrels.
			float side=smoothstep(.806,.946,x)*(1.-smoothstep(.96,1.04,x));
			float waist=1.-smoothstep(.87,.966,abs(z));
			float door=min(abs(abs(z+.021)-(.848+.153*y)),abs(z-.079-.231*y));
			seam=coach_line(min(door,abs(y+.304)),.0049,px)*side*waist*smoothstep(-.32,-.29,y)*(1.-smoothstep(.042,.076,y));
			float nose=(1.-smoothstep(-1.41,-1.021,z))*smoothstep(.31,.74,body_axis.y);
			float fold=x-.522-(z+2.05)*.331;
			seam=max(seam,nose*coach_line(fold,.0052,px));
			ridge=nose*coach_line(fold+.029,.024,px);
			float tail=smoothstep(1.34,1.75,z)*smoothstep(.36,.9,body_axis.y);
			seam=max(seam,tail*coach_line(x-.639,.005,px));
			float waistline=coach_line(y+.161-.039*z,.018,px)*side*waist;
			ridge=max(ridge,waistline);
			// Two-tone factory finishes. The racing enamel and pinlines
			// run over the crowned bonnet, luggage deck and roof panel.
			if(design==6 || design==9){
				float offset=abs(x-(design==6?.116:.086));
				float band=coach_line(offset,design==6?.078:.053,px);
				float piping=coach_line(offset-(design==6?.104:.079),.006,px);
				float panel=smoothstep(-.193,-.071,y)*smoothstep(.11,.44,body_axis.y);
				vec3 track=design==6?vec3(.81,.764,.639):vec3(.012,.018,.034);
				lacquer=mix(lacquer,track,panel*max(band,piping));
			}else if(design==3 || design==1){
				float stripe=1.-smoothstep(.072,.076,abs(y+.121-.041*z));
				float mask=side*waist*stripe;
				float tile=step(.5,fract((z-y*.26)*6.8+step(-.12,y)*.5));
				lacquer=mix(lacquer,design==3?vec3(.757,.826,.866):vec3(.013,.017,.023),mask*tile);
			}
			lacquer*=1.+(.081*ridge-.124*(1.-smoothstep(-.19,-.148,y)))*resolve;
			// At macro distance resolve individual inclusions in the base coat.
			float grain_px=1.-smoothstep(.0009,.0038,px);
			float flake=fract(52.982*fract(dot(floor(chart*811.),vec2(.06711,.00583))));
			relief+=(flake-.5)*.054*grain_px;
			lacquer*=1.+(flake-.5)*.13*grain_px;
		}else if(part==10 && resolve>0.){
			// A continuous, unspun cylindrical chart also covers the separate
			// tread lugs and bead rings. Use integer pitches around the seam.
			vec2 hub=loc.yz-vec2(-.48,z<0.?-1.362:1.382);
			float radius=length(hub);
			float phase=atan(hub.y,hub.x)*.159154943;
			float width=abs(x-.967);
			bool utility=design==5 || design==8;
			float count=utility?32.:(design==9?68.:56.);
			float pitch=2.645/count;
			float tread=smoothstep(.388,.413,radius);
			float run=phase*count+(width-.106)*(utility?.66:.38)/pitch;
			float slot=(fract(run)-.5)*pitch;
			float block=coach_line(slot,utility?.006:.0039,px)*smoothstep(.012,.023,width);
			float sipe=coach_line(abs(slot)-pitch*.26,.00135,px)*smoothstep(.03,.067,width);
			float groove=coach_line(abs(width-.047)-.024,utility?.006:.0045,px);
			seam=max(max(block,.62*sipe),groove)*tread;
			float ribs=coach_line(abs(radius-.379)-.006,.0016,px);
			float ribs_fine=coach_line((fract(phase*192.+radius*13.)-.5)*.012,.00145,px);
			ridge=max(ribs,ribs_fine*.49*smoothstep(.358,.369,radius))*(1.-tread);
			float dust=clamp(.51+tooth*1.7-grain*.41,.0,1.);
			lacquer*=1.+resolve*(ridge*.32+dust*(.32+.42*tread));
			relief+=resolve*(.094*grain-.089*tread-.055*ridge);
			lacquer*=1.-.26*tyre_contact;
		}else if(part==12){
			vec2 hub=loc.yz-vec2(-.48,z<0.?-1.362:1.382);
			float r=length(hub);
			float drill=fract(atan(hub.x,hub.y+.00001)*3.81972+r*4.);
			seam=coach_line((drill-.5)*.046,.004,px)*coach_line(abs(r-.17)-.016,.005,px);
			lacquer*=.56;
			relief+=.081*sin(r*903.)*(1.-smoothstep(.002,.009,px));
		}else if(part==13){
			vec2 fibre=chart*420.;
			lacquer*=1.+.201*sin(fibre.x+fibre.y)*sin(fibre.x-fibre.y)*(1.-smoothstep(.001,.006,px));
		}
		seam*=resolve;
		NORMAL=bump_dd(VERTEX,NORMAL,-.0037*seam+.0015*ridge*resolve,1.);
		NORMAL=relief_normal(VERTEX,NORMAL,chart,nm,slope);
	}
	lacquer=mix(lacquer,vec3(.002,.003,.005),seam*.975);
	vec3 ray=normalize((INV_VIEW_MATRIX*vec4(reflect(-VIEW,NORMAL),0.)).xyz);
	float f=arch_fresnel(dot(NORMAL,VIEW));
	float rough=clamp(coat.x+relief+.28*dirt+.31*seam,.112,.93);
	vec3 env=skylight(ray,enamel?.68+rough*2.:.98+rough*4.);
	if(part==12)env*=.34;
	ALBEDO=lacquer;
	METALLIC=coat.y*(1.-.83*seam-.31*dirt);
	ROUGHNESS=filtered_roughness(rough,NORMAL);
	CLEARCOAT=(enamel?.864:.38*coat.y)*(1.-seam)*(1.-dirt);
	CLEARCOAT_ROUGHNESS=.121+relief*.28;
	SPECULAR=.436;
	vec3 sheen=enamel?mix(vec3(.102)+lacquer*.189,vec3(.837),f):vec3((.017+.236*f+.208*coat.y)*(.47+coat.y));
	EMISSION=(lacquer*(.074+coat.z*8.)+env*sheen*(1.-.944*seam)*(1.-.78*dirt))*(1.-.64*tyre_contact);
	AO=(1.-.64*seam)*(1.-.57*tyre_contact);
	if(occupied && (y>.525 || (x>.725 && abs(z)<1.46 && y<.165))){
		ALBEDO=vec3(.009,.012,.016);
		EMISSION=vec3(.007,.009,.012);
		ROUGHNESS=.87;
		SPECULAR=.13;
		METALLIC=.0;
		CLEARCOAT=.0;
	}
}
