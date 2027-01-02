// Shared by the asphalt fragment and the ballistic drop vertex. Larger
// values mean a lower surface. Keep the hollows fixed through origin
// shifts and weather changes. Only the free surface rises or falls.
float street_bed(vec2 address, float x, bool paving, float relief, float bed_grit, float bed_finish, out float cloudy){
	cloudy=vnoise2(address*.56)*.63+vnoise2(address*2.21)*.21+vnoise2(address*6.17)*.16;
	float low=.64*cloudy+.29*vnoise2(address*.15)+.16*bed_grit-.055*bed_finish;
	low+=relief*(paving?.43:.33);
	if(paving){
		// Drop towards the kerb and the secondary strip under the eaves.
		return low+.078*exp(-abs(x-8.08)*2.6)+.106*exp(-abs(x-11.39)*5.);
	}
	// The crown sheds water. A shallow margin, then a deeper channel
	// just outside the traffic lane, collects it before the grates.
	// Scoured toe of the kerb. The final shallow pocket stays filled
	// after the open channel drains. Keep the inlet noses clear.
	float toe=.0;
	if(x>7.79 && x<8.02){
		vec2 block=abs(mod(address+96.,192.)-96.);
		float z=max(block.x,block.y);
		float inlet=clamp(round((z-20.)/12.),.0,6.)*12.+20.;
		float width=.052+.071*cloudy+.023*vnoise2(address*16.);
		toe=(1.-smoothstep(.19*width,width,abs(x-7.977)))*smoothstep(1.02,1.24,abs(z-inlet));
		toe*=smoothstep(8.,8.27,z);
	}
	return low-.047*(1.-smoothstep(.0,4.8,x))+.063*smoothstep(5.9,7.58,x)
		+.139*exp(-abs(x-7.58)*3.7)+.172*toe;
}

float street_pool(float bed, float pixels){
	// The last water to drain remains trapped behind local lips. Do
	// not use pore saturation as a multiplier on the reflection here.
	float hollow=smoothstep(.54,.74,bed);
	float fill=planet_runoff.x+.82*hollow*max(.0,planet_runoff.w-planet_runoff.x);
	float waterline=.806-.408*sqrt(fill);
	float blend=.042+.195*pixels;
	return smoothstep(.0,.051,fill)*smoothstep(waterline-blend,waterline+blend,bed);
}
