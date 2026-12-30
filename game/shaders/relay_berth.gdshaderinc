// Long berth, in metres from the centre of the raised plate.
// The ramp opens along +Z. The four sockets are on the actual jaw axes.
uniform bool long_berth = false;
uniform vec3 jaw_state = vec3(15.6,15.6,0.);
uniform float approach_time = -1.;

// Rounded stencil, cut through the broad paper bridges on the die.
float berth_number(vec2 p, float px){
	vec2 a=abs(p+vec2(1.68,0.));
	vec2 b=vec2(p.x-1.68,abs(p.y));
	float zero=abs(length(max(a-vec2(.34,1.58),vec2(0.)))-.71);
	float three=abs(length(max(vec2(b.x-.31,abs(b.y-1.15)-.40),vec2(0.)))-.74);
	three=max(three,.31-b.x);
	three=min(three,max(min(b.y,abs(b.y-2.29)),max(-1.04-b.x,b.x-.36)));
	float bridge=max(abs(p.y)-.885,.705-abs(p.y));
	return cover(min(three,zero),.319,px)*smoothstep(-px,px,bridge);
}

// Linear, cosine-weighted occlusion from the actual receiver geometry.
// Atlas baked by art/berth_ao.gd. The flat deck and the shoes move in
// different spaces; only the shoes follow the hull through final descent.
uniform sampler2D berth_ao : hint_default_black, repeat_disable, filter_linear_mipmap;
uniform vec3 berth_pose = vec3(0.,9.,0.); // hull XZ offset and gear clearance in metres

float footprint(vec2 st, vec2 corner, vec2 size, float lod) {
	if(any(greaterThan(abs(st-.5),vec2(.5)))) return 0.;
	// Keep filtered samples inside the tile at every view angle.
	vec2 margin=vec2(exp2(lod));
	vec2 uv=corner+clamp(st*size,margin,size-margin);
	return textureLod(berth_ao,uv/vec2(1024.,2048.),lod).r;
}

float rig_shadow(vec2 p,float px){
	float z=abs(p.y-(p.y<0. ? -20. : 12.));
	float x=abs(p.x);
	float shade=0.;
	float lod=clamp(log2(px*46.),0.,3.);
	if(p.y>30. && p.y<50. && x<20. && p.x>4.){
		shade=footprint((p-vec2(4.,30.))/vec2(16.,20.),vec2(0.),vec2(1024.,960.),lod);
	}else if(p.y>13. && p.y<24. && p.x>5. && p.x<17.){
		shade=footprint((p-vec2(5.,13.))/vec2(12.,11.),vec2(0.,960.),vec2(1024.,576.),lod);
	}else if(p.y>9.4 && p.y<14.2 && x>2.4 && x<5.6){
		// Each wheel stop has a loose asymmetric pull strap.
		vec2 st=(p-vec2(sign(p.x)*4.,11.8))/vec2(3.2,4.8)+.5;
		shade=footprint(st,vec2(step(0.,p.x)*256.,1792.),vec2(256.),lod);
	}
	if(z<3.5 && x<22.5){
		float head=p.y<0. ? jaw_state.y : jaw_state.x;
		// Each ram is a horizontal cylinder at 335 mm, radius 124 mm.
		// Its projected solid angle falls off across the axis and the ends.
		float end=max(head+.91-x,x-18.05);
		float rod=.124*.335;
		float separation=.335*.335+max(end,0.)*max(end,0.);
		float r0=rod/(separation+(z-.38)*(z-.38));
		float r1=rod/(separation+(z+.38)*(z+.38));
		float rails=(r0+r1)*(1.-smoothstep(-.31,.61,end))*(1.-smoothstep(1.6,3.,z));
		float jaw=footprint(vec2(x-head-.63,z)/4.+.5,vec2(512.,1536.),vec2(256.),lod);
		float base=footprint(vec2(x-19.,z)/7.+.5,vec2(768.,1536.),vec2(256.),lod);
		shade=max(shade,max(jaw,max(base,rails)));
	}
	return min(.98,shade*1.38);
}

float ship_shadow(vec2 p,float px){
	float lift=berth_pose.y;
	if(lift>=9.) return 0.;
	p-=berth_pose.xz;
	float reach=smoothstep(-43.,-24.,p.y)*(1.-smoothstep(17.,36.,p.y));
	float beam=mix(3.6,9.3,smoothstep(-40.,1.,p.y));
	float belly=reach*(1.-smoothstep(.31*beam,beam+6.+lift,abs(p.x)));
	float canopy=.46*belly*(1.-smoothstep(0.,9.,lift));
	if(lift<1.6){
		bool front=p.y<0.;
		vec2 joint=vec2(abs(p.x),p.y)-(front ? vec2(2.6,-20.) : vec2(4.6,12.));
		if(all(lessThan(abs(joint),vec2(2.5)))){
			// Widen the penumbra with physical clearance, keeping contact at
			// full strength as the legs compress inside the grounded shoes.
			float lod=clamp(log2(max(px,lift*.8)*51.2),0.,4.);
			float foot=footprint(joint/5.+.5,vec2(front?0.:256.,1536.),vec2(256.),lod);
			float weight=(1.-smoothstep(.0,1.6,lift))/(1.+lift*1.6);
			canopy+=min(1.,1.36*foot)*weight*(1.-canopy);
		}
	}
	return canopy;
}

void berth_finish(vec2 p,float px,float near_weight,float mid_weight,float wear,float streak,
		inout vec3 c,inout float r,inout float m,inout float painted,
		inout float track,inout float slots,inout float lip,out vec3 glow){
	vec2 a=abs(p);
	glow=vec3(0.);
	float cream=0.;
	float amber=0.;
	float z=min(abs(p.y-12.),abs(p.y+20.));
	// Fine heat tint and radial scouring around the blast screens. Keep
	// the centre of the plate dark below the parked hull.
	if(a.x<8. && p.y> -14. && p.y<8.){
		vec2 d=vec2(a.x-3.,min(abs(p.y+9.),abs(p.y-3.)));
		float radial=length(d);
		float plume=(1.-smoothstep(1.,4.35,radial))*(.63+.34*streak);
		float oxide=smoothstep(.87,1.55,radial)*(1.-smoothstep(1.54,2.38,radial));
		float scoured=plume*(.6+.4*vnoise2(d*vec2(1.5,2.)));
		c=mix(c,vec3(.032,.033,.043),scoured);
		c=mix(c,vec3(.157,.081,.037),oxide*.46*streak);
		r=mix(r,.675,scoured);
		m=mix(m,.53,scoured);
	}
	// Exposed guide slots in the armoured wear strip under each moving
	// clamp. The lock indication travels with the leading edge of the jaw.
	if(z<2.52 && a.x<22.){
		float stop_x=p.y<0. ? 3.411 : 5.361;
		float span=max(stop_x-a.x,a.x-20.75);
		float steel=1.-smoothstep(0.,px+.016,max(span,z-1.245));
		float rail=cover(z-.38,.167,px)*steel;
		float strip=cover(z-1.074,.08,px)*steel;
		float slot=cover(mod(a.x+.35,1.5)-.75,.027,px)*steel;
		float lens=strip*cover(mod(a.x+.35,1.5)-.75,.412,px);
		float lock=smoothstep(.94,1.,jaw_state.z);
		float head=p.y<0. ? jaw_state.y : jaw_state.x;
		c=mix(c,vec3(.105,.135,.158),steel*.78);
		m=mix(m,.82,steel);
		r=mix(r,.405-.085*streak,steel);
		track+=strip+rail;
		lip+=cover(z-.786,.047,px)*steel*mid_weight;
		slots+=(slot+rail*.71)*near_weight;
		amber+=cover(z-1.64,.213,px)*cover(mod(a.x+z*.66,1.12)-.56,.259,px)*(1.-smoothstep(0.,px,span));
		glow+=mix(vec3(1.46,.452,.061),vec3(.146,1.29,1.61),lock)*lens*(.44+1.64*exp(-abs(a.x-head)*1.4));
	}
	// Longitudinal trench. The outer flange carries a reflective band.
	// Break at the axle lanes, and around the circular optical markers.
	if(a.x>24.8){
		float x=a.x-27.61;
		float zone=smoothstep(11.9,15.,a.y)*(1.-smoothstep(53.8,54.2,a.y));
		float drain=cover(x,.665,px)*zone;
		float rim=cover(abs(x)-.684,.064,px)*zone;
		float step_z=abs(mod(p.y+1.,2.)-1.);
		float grille=cover(x,.566,px)*cover(mod(p.y,.17)-.085,.046,px);
		float glass=cover(x,.181,px)*cover(mod(p.y+3.,6.)-3.,.84,px)*zone;
		float guide=cover(x+1.12,.14,px)*zone;
		float lip_line=cover(x+1.488,.046,px)*zone;
		track+=drain;
		slots+=grille*zone*near_weight*(1.-glass);
		lip+=(rim+drain*cover(step_z,.037,px))*mid_weight;
		cream+=guide;
		amber+=lip_line+cover(x-1.47,.42,px)*cover(mod(p.y+x*.87,1.75)-.875,.397,px)*zone;
		float chase=approach_time<0. ? 0. : pow(.5+.5*cos(.23*p.y+approach_time*5.3),4.);
		glow+=mix(vec3(.32,1.13,1.78),vec3(1.22,.54,.14),step(0.,approach_time))*glass*(1.02+2.65*chase);
	}
	// Stencilled approach shoulders and service hatches. Leave the
	// shuttle circle, the freight staging area and the ramp throat open.
	if(a.y>27.){
		float brace=max(a.x-25.93,a.y-55.04);
		float corner=max(brace,(a.x+a.y-77.4)*.7071);
		float ramp_gap=smoothstep(3.5,4.,a.x);
		float span=smoothstep(28.,35.,a.y);
		cream+=cover(corner,.224,px)*span*ramp_gap;
		amber+=cover(corner+.534,.075,px)*span*ramp_gap;
		float bars=cover(a.x-23.98,.628,px)*cover(mod(a.y+.7,3.2)-1.6,.133,px);
		cream+=bars*smoothstep(30.,34.,a.y)*(1.-smoothstep(47.,51.,a.y));
		if(abs(a.y-40.1)<4. && abs(a.x-19.88)<4.){
			vec2 stencil=vec2(p.x-sign(p.x)*19.88,p.y-sign(p.y)*40.1);
			cream+=berth_number(stencil*sign(p.y),px);
			amber+=cover(abs(stencil.y)-3.38,.161,px)*cover(stencil.x,3.,px);
		}
		// The walk-off is lit only after the jaws register locked.
		if(p.y>34. && a.x<5.){
			float along=smoothstep(34.,37.,p.y)*(1.-smoothstep(54.,55.,p.y));
			float lane=cover(a.x-1.93,.196,px)*along;
			float sill=cover(a.x-2.37,.107,px)*along;
			float gap=abs(mod(p.y-1.,2.)-1.);
			float lens=sill*cover(gap,.379,px);
			float safe=smoothstep(.96,1.,jaw_state.z);
			track+=sill+lane*.58;
			cream+=lane*cover(gap,.773,px);
			amber+=cover(a.x-2.72,.062,px)*along;
			glow+=mix(vec3(1.15,.348,.051),vec3(.366,1.43,1.68),safe)*
				(0.58*lens+.041*exp(-abs(a.x-2.37)*3.1)*along);
		}
		if(p.y>31. && p.y<49. && p.x>5. && p.x<18.){
			vec2 pit=abs(p-vec2(10.4,35.1));
			float line=max(pit.x-1.151,pit.y-2.06);
			amber+=cover(line,.059,px);
			track+=cover(max(pit.x-1.04,pit.y-1.95),.17,px)*.6;
		}
	}
	amber=clamp(amber*wear,0.,1.);
	cream=clamp(cream*wear,0.,1.);
	float ink=max(amber,cream);
	c=mix(c,vec3(.651,.294,.042),amber);
	c=mix(c,vec3(.56,.563,.51),cream);
	r=mix(r,.541+.101*streak,ink);
	m=mix(m,.046,ink);
	painted=max(painted,ink);
}
