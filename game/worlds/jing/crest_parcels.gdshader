shader_type spatial;
render_mode blend_mix,cull_back,depth_draw_never,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
#include "river_displacement.gdshaderinc"
#include "spring_domain.gdshaderinc"
uniform bool cascade=false;
uniform sampler2D foam_film: repeat_enable,filter_linear_mipmap;
uniform sampler2D paths: repeat_disable,filter_linear;
varying vec3 coat;
varying vec3 label;
varying vec3 orientation;
varying vec2 section_state; // diameter, foam retained on collapse

// Trace a material parcel from the actual course. The moving ferry may
// already be facing another direction by the time it has collapsed.
vec3 stern(float age,vec3 seed,float side,vec2 centre,out vec2 face,out float density){
	// The CPU records a sample at the next physics tick after .175 s.
	// Use the stored timestamps to avoid a jump at every insertion.
	int i=0;
	for(int j=1;j<foam_count-1;j++){
		if(foam_path[j].z>=age)break;
		i=j;
	}
	vec4 a=foam_path[i];
	vec4 b=foam_path[min(i+1,max(foam_count-1,0))];
	// Complete the newest segment the same way as boat_shape. A fast
	// shoulder can already be visible before the next stored sample.
	float speed=length(vessel.zw);
	if(age<a.z && speed>.2){
		b=a;
		a=vec4(vessel.xy,.0,speed);
	}
	vec4 at=mix(a,b,clamp((age-a.z)/max(.0001,b.z-a.z),.0,1.));
	vec2 aft=normalize(b.xy-a.xy+vec2(.0001));
	face=side*vec2(aft.y,-aft.x);
	float span=age*at.w;
	bool seam=seed.y<.64;
	float key=release_phase(age,face);
	float packet=sin(1.74*key+.73*sin(2.91*key));
	float r=1.26+age*min(3.74,.327*at.w)-.19*packet;
	// Two stern shoulders converge into the trench; the outer rollers
	// surf the bow train, then lose speed and fall behind.
	if(seam){
		r=.99-.35*(span-3.61)-.113*packet;
		r=max(.0,r)+.17*sin(key+age*6.1);
	}else{
		r-=.061*sin(4.14*key-5.68*age+1.64*r);
		r-=.49*smoothstep(.46,.96,age)*seed.z;
	}
	vec2 p=at.xy+face*(r+(seed.z-.5)*(seam?1.65:.34));
	if(seam) face=normalize(mix(-face,-aft,smoothstep(4.4,7.7,span)));
	vec2 tilt,air,shift;
	vec2 offset=p-origin-centre;
	float h=river_displacement(p,offset,tilt,air,shift);
	density=smoothstep(2.,7.,at.w)*smoothstep(seam?3.37:1.31,seam?4.57:2.93,span);
	density*=1.-smoothstep(.8,1.33,age);
	density*=smoothstep(.0,.13,foam_path[max(0,foam_count-1)].z-age);
	density*=smoothstep(.075,.48,air.y+.16*air.x);
	return vec3(offset.x,h,offset.y);
}

// The 96-point characteristics include negative velocities in the lee
// of stones. Reuse them for both the surface film and the overturning cap.
vec3 riffle(float age,float row,out vec2 face,out float density){
	vec4 path=textureLod(paths,vec2((age*60.+.5)/96.,(row+.5)/768.),0.);
	vec2 p=path.xy;
	vec4 flow=section(p);
	vec4 air=entrainment(p);
	vec4 surge_wave=pressure_head(p);
	float h=spur_height(p,flow,air,TIME);
	vec2 pool_xz=chart_to_site(p);
	// Follow the local bend and scale of this individual stream.
	face=normalize(chart_to_site(p+path.zw*.012)-pool_xz+vec2(.000001));
	density=smoothstep(.015,.07,flow.w)*smoothstep(.13,.71,length(path.zw));
	density*=smoothstep(.03,.16,age)*(1.-smoothstep(1.,1.54,age));
	density*=1.-smoothstep(-.41,-.14,p.y);
	density*=smoothstep(.12,.54,air.x+air.y+.41*surge_wave.x+.35*surge_wave.y);
	return vec3(pool_xz.x,h,pool_xz.y);
}

void vertex(){
	float id=float(INSTANCE_ID);
	vec3 seed=hash33(vec3(id,18.38,5.17));
	float clock=TIME/1.6+seed.x;
	float age=fract(clock)*1.6;
	float row=mod(id+floor(clock)*133.,768.);
	vec3 turn=hash33(vec3(row,seed.y,floor(clock)));
	vec2 face;
	float density;
	vec3 root;
	if(cascade){
		root=riffle(age,row,face,density);
	}else{
		root=stern(age,seed,turn.y>.5?1.:-1.,MODEL_MATRIX[3].xz,face,density);
	}
	// Preserve the handedness of the indexed shell in the XZ plane.
	vec2 along=vec2(-face.y,face.x);
	vec3 pos=(MODELVIEW_MATRIX*vec4(root,1.)).xyz;
	density*=smoothstep(.23,.62,-pos.z)*(1.-smoothstep(9.,cascade?16.:25.,length(pos)));
	float kind=UV.x;
	vec3 bead=hash33(vec3(kind+3.59,id,turn.x));
	float cycle=age*(cascade?2.59:1.97)+turn.z;
	float stage=fract(cycle);
	float peak=sin(PI*stage);
	float boil=peak*peak;
	float height=smoothstep(.02,.61,density);
	float scale=(cascade?.039:.096)*(.51+.83*turn.x)*height;
	vec3 center=vec3(.0);
	vec3 size=vec3(.69,.22+.91*boil,1.49+.84*turn.y);
	float curtain=.0;
	float settled=.0;
	vec3 q=VERTEX;
	if(kind<2.5){
		// A curling, thick lip. Offset the top relative to the foot,
		// carry two smaller lobes forward and fold them back under.
		float lip=smoothstep(-.13,1.,q.y);
		if(kind>.5){
			size*=vec3(.38,.63,.31)+.19*bead.x;
			center=vec3(.04+.34*boil,.05+.48*boil,(kind-1.5)*1.64);
			center.x+=.34*(bead.y-.5);
		}
		q*=1.+.14*sin(5.6*q.z+seed.z*15.+6.28*cycle)+.16*(bead.x-.5)+.084*sin(dot(q,vec3(9.3,2.1,3.3))+seed.y*17.);
		// Successive portions of a lip break at different times. Pull
		// the collapsing front down into the trough before it disappears.
		float tear=sin(8.2*q.z+turn.x*15.+3.9*stage);
		center.y+=(cascade?.11:.32)*boil-.204+(.24*tear-.32*q.z*q.z)*boil;
		curtain=boil*(.91+.41*tear);
		center.x+=curtain*lip;
		center.y-=lip*lip*boil*smoothstep(.41,.81,stage)*1.27;
		center.y-=.42*boil*q.x;
		// Expel air into a wide, low raft as the upper lobe rolls over.
		settled=smoothstep(.53,.75,stage)*(1.-smoothstep(.75,1.,stage));
		size*=vec3(1.+.57*settled,1.-.44*settled,1.+.27*settled);
	}else{
		// The upward burst and the smaller falling satellites share
		// a birth event. Gravity has the same units as the river grid.
		float dt=(stage-.16*bead.z)*(cascade?.38:.51);
		float velocity=(cascade?1.14:2.11)*(.67+.66*bead.y);
		float y=dt*(velocity-4.905*dt);
		center=vec3(dt*(.52+.38*bead.x)/max(.003,scale),y/max(.003,scale),2.7*(bead.z-.5));
		size=vec3(.88,1.09+abs(velocity-9.81*dt)*.16,.87)*(.024+.045*bead.x);
		density*=smoothstep(.01,.066,dt)*smoothstep(-.002,.034,y)*(1.-smoothstep(.75,.98,stage));
	}
	vec3 local=(q*size+center)*scale;
	vec2 off=face*local.x+along*local.z;
	VERTEX=root+vec3(off.x,local.y,off.y)*smoothstep(.0,.12,density);
	// Shear the normal in the opposite direction to the overhang.
	vec3 grad=q/size;
	if(kind<2.5)grad.x+=.42*boil*grad.y/size.x;
	grad.y-=grad.x*curtain*(1.-smoothstep(.0,.65,abs(q.y-.43)))/size.y;
	vec3 n=normalize(grad);
	vec2 horizontal=n.x*face+n.z*along;
	NORMAL=vec3(horizontal.x,n.y,horizontal.y);
	// Material coordinates rotate with the foam. Use each side's
	// tangential axes to avoid stretching the film across the turn.
	orientation=n;
	label=q*size*.23+seed*17.+vec3(age*.17,age*.12,.0);
	section_state=vec2(2.*scale*size.y,settled);
	coat=vec3(density,local.y/max(.0001,scale),step(2.5,kind));
}

void fragment(){
	vec3 weights=orientation*orientation;
	weights*=weights;
	weights/=max(.001,weights.x+weights.y+weights.z);
	vec4 film=texture(foam_film,label.yz)*weights.x+
		texture(foam_film,label.xz)*weights.y+
		texture(foam_film,label.xy)*weights.z;
	vec3 patches=label*.036;
	float clump=dot(vec3(texture(foam_film,patches.yz).r,
		texture(foam_film,patches.xz).r,texture(foam_film,patches.xy).r),weights);
	float bead=coat.z;
	float edge=smoothstep(-.08,.86,coat.y);
	float facing=clamp(dot(NORMAL,VIEW),.0,1.);
	float body=1.-exp(-section_state.x*(cascade?36.:18.)*(.22+.78*facing));
	// Film diminishes down the back of the roller. Thin archways
	// remain between denser islands and burst into individual beads.
	float lace=.39*clump+.22*film.a+.23*film.b+.14*(1.-film.g)+.1*film.r;
	float cap=smoothstep(.41,.78,lace+.12*edge+.08*section_state.y);
	float base=smoothstep(-.05,.38,coat.y)*(.31+.69*smoothstep(.06,.59,facing));
	// Entrained pockets open first on the thin rim. Preserve the
	// occlusion of the centre while the rest breaks into a porous edge.
	float pores=smoothstep(.28,.58,lace+.08*body-.12*film.g);
	float opacity=coat.x*(.11+.26*body+.51*cap)*base*(.13+.87*pores);
	float glint=.0;
	if(bead>.5){
		glint=smoothstep(.38,.97,dot(reflect(-VIEW,NORMAL),VIEW_MATRIX[1].xyz));
		opacity=coat.x*(.29+.37*glint+.13*(1.-facing))*smoothstep(.09,.58,facing);
	}
	if(opacity<.02) discard;
	float air=mix(.13+.78*cap,.12+.54*glint,bead);
	NORMAL=normalize(NORMAL+vec3(film.r-.5,film.g-.5,film.a-.5)*(.61-.55*bead));
	float lit=.69+.31*dot(NORMAL,VIEW_MATRIX[1].xyz);
	ALBEDO=mix(vec3(.025,.103,.104),vec3(.68,.79,.77),air)*(.71+.29*edge)*lit;
	SPECULAR=.42-.21*air;
	ROUGHNESS=.075+.35*air;
	BACKLIGHT=vec3(.18,.31,.32)*(.56+.24*air)*(1.-.53*body);
	EMISSION=vec3(.54,.66,.64)*(air*air*.139+.77*glint*glint)*(.63+.37*edge);
	ALPHA=opacity;
}
