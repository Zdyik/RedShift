// 1 recessed releases, 2 passage walls and jambs, 3 ribs, 4 moving leaves.
// All dimensions in metres. No world-space noise on a moving spacecraft.
uniform int service_kit=0;

float k_line(float d,float half_width,float footprint){
	return (1.-smoothstep(half_width,half_width+footprint,abs(d)))
		*min(1.,2.*half_width/footprint);
}

void service_finish(inout Finish f,vec3 p,vec3 axis,vec2 uv,vec2 half_box,
		float footprint,inout vec2 chart,inout vec2 scan,inout float strength,inout float height,float duty){
	float px=max(.00008,footprint*.57);
	float resolve=1.-smoothstep(.0025,.016,px);
	// Derive a unique cut of the same stock for each installation. A
	// continuous projection crosses the front, shoulder and rolled return.
	vec2 sheet=service_kit==1?p.xy:local_chart(p,axis);
	vec2 shift=hash22(vec2(seed,seed*7.21)+.417);
	vec2 face=sheet+shift;
	vec2 stock=face*(service_kit==1?1.63:.67);
	vec2 fine=texture(metal_plate_02_n,stock).rg;
	float patina=clamp(texture(metal_plate_02_r,stock).r-.659,-.28,.27);
	float fleck=vnoise2(face*351.);
	float island=vnoise2(face*68.);
	float grain=vnoise2(face*vec2(73.,1580.));
	float chip=.41*island+.29*fleck+.18*grain+.12*(.5+patina);
	float exposed=0.;
	float polished=0.;
	float soil=0.;
	float cut=0.;
	float edge=min(half_box.x-abs(uv.x),half_box.y-abs(uv.y));
	float coating=1.-smoothstep(.36,.52,pay.y);
	if(service_kit==1){
		// Invert the 0.126 rad tilt to locate the original die coordinates.
		vec2 a=p.yz-vec2(.103,.029);
		vec2 grip=vec2(p.x,dot(a,vec2(.992072,-.125667)));
		vec2 key=grip+vec2(0.,.026);
		float radial=length(key);
		if(kind==14){
			float heel=smoothstep(.092,.178,-grip.y);
			float side=smoothstep(.018,.030,abs(grip.x));
			float contact=1.-smoothstep(.012,.034,length((grip+vec2(.005,.089))*vec2(1.,.6)));
			float turn=1.-smoothstep(.015,.029,radial);
			// The zinc substrate shows through first on the projecting
			// thumb stop, then under the key. Primer remains at the rim.
			exposed=max(.18+.77*side,.87*smoothstep(.168,.182,-grip.y));
			exposed*=.50+.56*heel+.30*turn;
			exposed=max(exposed,turn*(.47+.42*smoothstep(-.015,.013,key.x)));
			polished=.83*contact+.43*heel+.36*turn;
			soil=.49*(1.-smoothstep(.001,.006,abs(radial-.016)));
			float arc=length(key+vec2(.003,-.002))-.021;
			cut=k_line(arc,.00041,px)*smoothstep(.002,.009,key.x)*(.35+.65*fleck);
			// A raked key has made two unequal scores below the socket.
			cut+=k_line(key.y+.023+.48*key.x,.00039,px)*(1.-smoothstep(.009,.014,abs(key.x)));
			cut+=k_line(grip.x+.013+grip.y*.091,.00031,px)*(1.-smoothstep(.013,.025,abs(grip.y+.137)));
			chart=stock;
			scan=fine;
			strength=.145*resolve;
			f.albedo*=1.+(.072*fleck+.108*island-.09)*resolve;
		}else if(half_box.x>998.5 && half_box.x<999.5){
			// Steel lip, rubber seat and folded return use a continuous
			// chart around the perimeter, including the tight corners.
			float edge_roll=smoothstep(.011,.018,p.z);
			float stud=length(abs(p.xy)-vec2(.064,.153));
			soil=.56*(1.-smoothstep(.007,.016,stud))+.41*(1.-edge_roll);
			soil+=.29*(1.-smoothstep(.001,.011,abs(abs(p.x)-.053)));
			polished=.58*edge_roll+.19*island;
			if(pay.y>.6){
				float mill=vnoise2(vec2(uv.x*48.,uv.y*2040.));
				float axial=1.-smoothstep(.0004,.0016,px);
				f.albedo=pow(paint_,vec3(2.2))*(.89+.26*island+.23*(mill-.5)*axial);
				f.rough=.44+patina*.26+.13*(mill-.5)*axial;
				f.metal=.84;
				chart=stock;
				scan=fine;
				strength=.23*resolve;
				height+=.000045*(mill-.5)*axial;
				f.glow+=vec3(.022,.027,.034)*edge_roll;
			}
		}else if(p.z>.039 && p.y<-.009 && pay.y<.05){
			// The tops of the five rubber bars go satin. Dust stays below.
			polished=.63*smoothstep(.016,.019,dot(a,vec2(.125667,.992072)));
			soil=.28*(1.-polished);
		}else if(pay.y>.57){
			polished=.38+.23*grain;
			soil=.54*(1.-smoothstep(.006,.012,radial));
			f.rough=max(.32,f.rough);
		}
		// Per-handle operating history. All instances use the same casting.
		exposed*=mix(.12,1.17,duty);
		polished*=mix(.15,1.05,duty);
		soil*=mix(.26,1.,duty);
		cut*=smoothstep(.07,.93,duty);
	}else{
		// Repeated roller impacts stay at cart height across successive
		// jambs. The interrupted scuff follows the direction of travel.
		float y=p.y-(service_kit==2?4.:(service_kit==4?-1.18:0.));
		float strip=1.-smoothstep(.006,.028,abs(y-.448+.003*sin(p.z*8.)));
		float kick=1.-smoothstep(.05,.41,abs(y-.39));
		float ridge=1.-smoothstep(.0002,.007+px,max(0.,edge));
		if(half_box.x>500.)ridge=0.;
		float drag=vnoise2(vec2(sheet.x*10.,y*291.)+shift*517.);
		float toe=kick*smoothstep(.23,.77,.66*drag+.34*island);
		exposed=clamp(.59*ridge+.67*toe+.37*strip,.0,1.);
		soil=.36*toe+.27*exp(-6.*max(y,0.))+.22*(1.-ridge)*patina;
		// Vary the stock grain between ribs. The old finish used the
		// exact same island on both sides of the passage.
		if(pay.y>.54){
			chart=stock;
			scan=fine;
			strength=.35*resolve;
			f.albedo=mix(f.albedo,pow(paint_,vec3(2.2))*(.89+.23*island),.53);
			f.rough=mix(f.rough,.41+.36*patina,.55);
			polished=toe*.76+.43*ridge+.33*strip;
			// A lubricant run is confined to the narrow sliding shoes beside
			// the leaf. Stop at the fasteners instead of painting the wall.
			if(service_kit==2 && half_box.x<.098 && half_box.y>.315 && half_box.y<.35){
				float track=1.-smoothstep(.002,.016,abs(abs(uv.x)-.061));
				float run=smoothstep(.00,.24,.28-abs(uv.y))*(.17+.73*drag);
				f.albedo*=1.-vec3(.44,.58,.68)*track*run;
				polished+=track*run;
			}
			if(y>.92 && y<1.08 && half_box.x>999.5 && half_box.y>.64 && service_kit==2){
				// Rails polish on top. The untouched undersides and sheltered
				// collars retain darker oxide and broad reflections.
				float reach=1.-smoothstep(.34,.69,abs(uv.y));
				float top=smoothstep(-.53,.51,axis.y);
				polished=reach*top*(.74+.34*island);
				soil=.68*(1.-reach)+.39*(1.-top);
				f.albedo=mix(vec3(.21,.072,.026),vec3(.772,.42,.173),.16+.77*polished);
				f.rough=.52+.23*patina;
			}
		}
		cut=(k_line(y-.431+.027*sheet.x,.00096,px)+k_line(y-.461-.031*sheet.x,.0013,px))
			*smoothstep(.3,.71,island);
	}
	// Three stages of abrasion. A chipped recess is duller than the
	// bright burnished crown and has an irregular dark primer margin.
	float failure=chip+.44*exposed;
	float scuff=smoothstep(.705,.782,failure)*smoothstep(.16,.49,exposed);
	float bare=smoothstep(.789,.849,failure)*smoothstep(.22,.45,exposed);
	float paint_loss=clamp(max(bare,cut*.82),0.,1.)*resolve*coating;
	float primer=scuff*resolve*coating;
	float burnish=clamp(polished,0.,1.)*resolve;
	float dirt=clamp(soil,0.,.91)*resolve;
	f.albedo=mix(f.albedo,vec3(.099,.071,.046),primer*.93);
	f.albedo=mix(f.albedo,vec3(.49,.452,.397)*(.79+.32*fleck),paint_loss);
	f.albedo*=vec3(1.)-vec3(.44,.53,.62)*dirt;
	f.metal=mix(f.metal,.87,paint_loss);
	f.rough=mix(f.rough,.417,paint_loss)+.185*primer+.237*dirt-.216*burnish;
	f.rough=clamp(f.rough,.205,.88);
	f.ao*=1.-.43*dirt;
	height-=(.00022*primer+.00039*paint_loss+.00024*cut*resolve);
}
