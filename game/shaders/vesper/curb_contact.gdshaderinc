// x and z are distances to the nearest and second nearest centreline,
// respectively. These coordinates survive street turns and origin shifts.
// Distance outside a rounded rectangular sole, in metres.
float sole_clearance(vec2 d, vec2 half_size, float radius) {
	vec2 q = d-half_size+radius;
	return max(length(max(q,vec2(0.)))-radius,0.);
}

// Cosine-weighted solid angle of a vertical lip of height h, locally
// approximated as an infinite wall. A separate, wider lobe accounts for
// the finite upright set back from the base. Keep the two from stacking.
float lip_blocked(float d,float h) {
	return .5*(1.-d*inversesqrt(d*d+h*h));
}

float curb_contact(float x,float z,float aa,float near_weight,float pitting,float wear,
		bool plaza,bool paving,inout vec3 colour,inout float roughness,inout vec3 radiance) {
	float grain = clamp(.55*wear+.63*pitting,.0,1.);
	float d = 1.;
	float obstruction = 0.;
	float rust = 0.;
	float bed_width = .04;
	float reach = near_weight*(1.-smoothstep(.018,.09,aa));
	if(paving){
		// The recessed bedding under the inner edge of each kerbstone.
		float bed = abs(x-8.3);
		d = bed;
		obstruction = lip_blocked(d,.017);
		bed_width = .017;
		if(!plaza && x>8.31) {
			// street_stock._foot has a 534 mm base under the lighting
			// standard and a 284 mm one under each of three guard posts.
			float lamps = min(abs(z-20.),min(abs(z-44.),abs(z-72.)));
			float uprights = min(abs(z-24.),abs(abs(z-24.)-3.1));
			float pole = abs(z-9.);
			float lateral = abs(x-9.);
			float large = sole_clearance(vec2(lateral,lamps),vec2(.267),.018);
			float guard = sole_clearance(vec2(lateral,uprights),vec2(.142),.014);
			float traffic = sole_clearance(vec2(lateral,pole),vec2(.11),.008);
			float narrow = min(guard,traffic);
			float gap = min(large,narrow);
			// Use the stronger angular extent without a discontinuous
			// radius change halfway between two different-sized bases.
			float scale = min(large/.285,narrow/.156);
			float broad = .39/(1.+scale*scale);
			obstruction = max(obstruction,broad + (1.-broad)*lip_blocked(gap,.052));
			if(gap<bed){
				d = gap;
				rust = .31;
				bed_width = .069;
			}
			// A low horizontal rail only masks a small strip of skylight.
			float rail = (1.-smoothstep(3.08,3.29,abs(z-24.)))*.126/(1.+lateral*lateral*25.);
			obstruction = max(rail,obstruction);
			reach *= 1.-smoothstep(.78,1.1,lateral);
		}
	} else if(z>8.){
		// The 120 mm riser hides a strip of sky. Include the little road
		// stud and the grout around the 2.07 m casting, not the crosswalks.
		float riser = max(0.,8.-x);
		d = riser;
		obstruction = lip_blocked(riser,.12)*smoothstep(8.,8.14,z);
		if(z>18.6 && z<93.4){
			float offset = abs(mod(z-14.,12.)-6.);
			float grate = sole_clearance(vec2(abs(x-7.827),offset),vec2(.154,1.035),.008);
			float button = sole_clearance(vec2(abs(x-7.001),offset),vec2(.05,.069),.01);
			d = min(d,min(grate,button));
			obstruction = max(obstruction,lip_blocked(grate,.018));
			obstruction = max(obstruction,lip_blocked(button,.026));
			rust = .47*(1.-smoothstep(.012,.085,grate));
		}
	}
	// The tight seam holds coarse sediment, then a patchy, wet hem.
	// The wet band still catches neon. Only the blocked part of the
	// reflected storefront and sky should disappear.
	float silt = (1.-smoothstep(.003,bed_width*(.46+.87*grain)+aa,d))*reach;
	float wick = (1.-smoothstep(.0,bed_width+aa,abs(d-bed_width)))*reach;
	float cover = obstruction*reach;
	colour *= (1.-.36*cover)*(1.-.47*silt);
	colour += vec3(.047,.019,.007)*rust*silt*grain;
	roughness = clamp(roughness+.31*silt-.094*wick*grain,.079,.93);
	radiance *= 1.-.91*cover;
	return 1.-cover;
}
