// Recover arc length on the ring so the ceramic, gutters and rain run
// continuously across the joints between neighbouring deck meshes.
shader_type spatial;
#include "res://shaders/common.gdshaderinc"
#include "res://shaders/relay_reflect.gdshaderinc"
#include "res://shaders/relay_quartz.gdshaderinc"
#include "res://shaders/relay_air.gdshaderinc"
#include "res://shaders/surface_response.gdshaderinc"
#include "res://shaders/relay_mill.gdshaderinc"
#include "res://shaders/relay_sweepings.gdshaderinc"
#include "res://shaders/relay_diode.gdshaderinc"
uniform sampler2D asphalt_01_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D asphalt_01_n : hint_normal, repeat_enable, filter_linear_mipmap;
uniform sampler2D asphalt_01_r : repeat_enable, filter_linear_mipmap;
uniform float axis_y = 3760.;
uniform vec3 energy : source_color = vec3(.10,.56,1.);
varying vec3 p;
varying vec3 nl;
void vertex(){ p=VERTEX; nl=NORMAL; }
float thin(float d, float w, float a){ return (1.-smoothstep(w,w+a,abs(d)))*min(1.,w*2./a+.08); }
#include "res://shaders/relay_pools.gdshaderinc"
void fragment(){
	float z=p.z-430.;
	float s=atan(p.x,axis_y-p.y)*3810.;
	vec2 px=max(vec2(fwidth(z),fwidth(s)),vec2(1e-3));
	vec2 deck=vec2(s,z);
	float pixel=max(px.x,px.y);
	float close=1.-smoothstep(.012,.052,pixel);
	float detail=1.-smoothstep(.032,.30,pixel);
	float az=abs(z);
	float road=1.-smoothstep(45.8,46.2,az);
	float plaza=smoothstep(87.,95.,az);
	vec2 up=normalize(vec2(-p.x,axis_y-p.y));
	float top=step(.5,dot(normalize(nl).xy,up));
	// Elongated hexagons.
	vec2 g=deck/vec2(2.7,1.7);
	vec2 a=mod(g,vec2(1.,1.732))-vec2(.5,.866);
	vec2 b=mod(g-vec2(.5,.866),vec2(1.,1.732))-vec2(.5,.866);
	vec2 h=dot(a,a)<dot(b,b)?a:b;
	vec2 id=g-h;
	vec2 ah=abs(h);
	float e=.5-max(ah.x,dot(ah,vec2(.5,.866)));
	float w=max(px.y/2.7,px.x/1.7);
	float tone=hash12(round(id*vec2(2.,1.1547)));
	float grit=(vnoise2(deck*12.7)-.5)*close;
	float wear=vnoise2(deck*vec2(.52,2.3));
	vec2 wet=street_water(deck,pixel)*top;
	// Reuse the aggregate scan for chips and fines. Gradients come from
	// the continuous chart, never from a jump between adjacent slabs.
	// The wet boundary is not a texture coordinate. Keep the grit fixed
	// when a sub-pixel pore blends into the distant water layer.
	vec2 scan_uv=deck*.395+vec2(.059*wear,.024*wear);
	Sweepings debris=sweepings(deck,fract(tone*vec2(7.47,24.86)),pixel);
	vec2 uv=scan_uv+fract(vec2(11.41,6.71)*tone);
	vec2 dx=dFdx(scan_uv),dy=dFdy(scan_uv);
	float variation=textureGrad(asphalt_01_d,uv,dx,dy).g-.0804;
	float micro_r=textureGrad(asphalt_01_r,uv,dx,dy).r-.7704;
	float aggregate=clamp(variation*24.+micro_r*16.,-1.,1.);
	float broken_edge=smoothstep(.12,.49,grit+.28*aggregate+.23*(wear-.5));
	float corner=1.-smoothstep(.0,.095,min(ah.x,abs(ah.x-dot(ah,vec2(.5,.866)))));
	// Erode selected lips a few centimetres around vulnerable corners.
	float cutback=(.009+.016*corner)*broken_edge*close;
	float damaged=e-cutback;
	float joint=(1.-smoothstep(.003,.007+w,damaged))*.013/(.013+w);
	float bevel=(1.-smoothstep(.006,.019+w,damaged))*detail;
	float edge=clamp(bevel-joint,0.,1.);
	float porous=clamp(.65*(1.-wear)+.35*tone+.29*grit-.135*aggregate,0.,1.);
	float fines=(1.-smoothstep(.006,.064+w,damaged))*smoothstep(.28,.79,porous-.24*aggregate)*detail;
	float chip=broken_edge*edge*close;
	float grout=clamp(joint*(1.+.49*grit)+.22*edge*porous,0.,1.);
	vec3 c=mix(vec3(.117,.116,.113),vec3(.062,.064,.071),road)*(.795+.41*tone);
	c*=(.79+.405*wear+.38*grit)*(1.-.72*grout+.16*edge);
	c=mix(c,c*vec3(1.09,.88,.72),grout*(.45+.3*tone));
	c=mix(c,vec3(.052,.038,.027),fines*.68);
	c+=vec3(.068,.057,.044)*chip;
	// Fracture lines run between two edges near a battered corner.
	// Local coordinates fold only once per paver, changing the side and
	// direction of the break without repeating the same crack on all six.
	vec2 block_side=h*mix(vec2(-1.),vec2(1.),step(vec2(.5),fract(tone*vec2(13.2,41.9))));
	float fracture=block_side.y+.65*block_side.x-.34-.172*tone;
	fracture+=.042*(wear-.5)+.011*grit+.006*debris.stone;
	float damaged_slab=step(.58,fract(tone*11.57))*(1.-plaza)*close;
	float split=(1.-smoothstep(.001,.004+w,abs(fracture)))*damaged_slab*.009/(.009+w);
	float lip=(1.-smoothstep(.004,.017+w,abs(fracture)))*damaged_slab;
	float wash=(1.-smoothstep(.008,.127,damaged))*smoothstep(.17,.67,wear+.25*grit);
	float debris_bed=clamp(.19+.69*wash+.37*lip+.26*fines,0.,1.)*detail*(1.-plaza);
	float husk=debris.leaf*min(1.,1.28*debris_bed)*(1.-joint);
	c*=1.+debris.stone*(.23+.73*debris_bed)*detail;
	c*=1.-vec3(.28,.35,.44)*wash*detail;
	c=mix(c,debris.colour,husk);
	c*=1.-.76*split-.17*lip;

	// The carts in RingCity leave pairs of narrow, broken tracks, 62 cm apart.
	float tracks=0.;
	if(detail>0. && az<80.){
		float lane=min(min(abs(z+74.5),abs(z+64.4)),min(abs(z-54.2),min(abs(z+10.),abs(z-10.2))));
		float drift=vnoise2(vec2(s*.21,az*.12))-.5;
		tracks=(1.-smoothstep(.025,.11+pixel,abs(lane-.31+.15*drift)))
				*smoothstep(.22,.78,wear+.33*grit)*detail;
		c*=1.-.31*tracks;
	}
	// Retained moisture in the grout, then a thin film, then actual pools.
	// The crowns of the porous tiles show through the shallower film.
	float water=wet.y*(1.-.82*porous*(1.-wet.y)*detail);
	float damp=max(wet.x,max(.91*bevel,.76*fines)*(1.-plaza));
	damp=max(damp,lip*.83);
	float tideline=4.*water*(1.-water)*detail;
	c*=1.-tideline*(.12+.22*porous);
	// Deposits settle where the film recedes. Break up the drying front
	// with the same pore map used by the mineral normal and roughness.
	float salts=tideline*smoothstep(.09,.69,porous-.32*aggregate+.28*grit)*close;
	float scrub=clamp(.5+.46*aggregate+.47*grit,0.,1.);
	c=mix(c,c*vec3(1.24,1.13,1.02)+vec3(.012,.008,.004),salts*.63);
	vec3 splash=vec3(0.);
	if(close*water>0.){
		splash=pool_waves(deck,pixel,water);
	}
	// Light lines: hover lanes with pulses that run the way the lane does, and a steady line at the kerb.
	float way=z>0.?1.:-1.;
	vec3 glow=vec3(0.);
	float run=fract(s/64.*way-TIME*.55);
	float guide_lip=0.;
	for(int k=0;k<3;k++){
		float at=k==0?13.:(k==1?46.:86.);
		float d=az-at;
		float pulse=k==2?.0:pow(run,6.)*(1.-smoothstep(.96,1.,run));
		vec3 tint=k==2?vec3(1.,.62,.30):energy;
		float base=k==2?.9:.45;
		float cover=thin(d,.07,px.x);
		if(cover>0. && px.x<.11){
			// A 1.6 m removable cassette follows the same datum as the drains.
			vec2 lens=relay_diffuser(vec2(mod(s,1.6)-.8,d),vec2(.8,.07),px.yx,clamp(dot(NORMAL,VIEW),0.,1.));
			float lip=thin(abs(d)-.077,.009,px.x);
			guide_lip=max(guide_lip,max(lip,cover*lens.y)*detail);
			cover*=lens.x;
		}
		glow+=mix(tint,vec3(1.),.3)*cover*(base+4.*pulse)+tint*exp(-abs(d)*1.5)*(.05+.45*pulse);
	}
	c=mix(c,vec3(.026,.035,.041),guide_lip*.91);
	// The kerb drains. A slot each side, bars across it, and the last rinse on its way back to the cistern.
	float drain=abs(az-47.6);
	float slot=thin(drain,.30,px.x);
	float lipd=thin(drain-.36,.06,px.x);
	float bars=mix(thin(mod(s+.04,.08)-.04,.018,px.y),.45,smoothstep(.009,.052,px.y));
	float frame=thin(mod(s+.80,1.60)-.80,.031,px.y);
	bars=max(bars,max(frame,thin(drain,.022,px.x)));
	float recess=slot*(1.-bars);
	float crust=(1.-smoothstep(.018,.24+pixel,abs(drain-.351)))*detail;
	crust*=smoothstep(.25,.79,porous+.43*grit-.19*aggregate);
	c=mix(c,vec3(.064,.038,.019),crust*.76);
	if(recess>0.){
		float flow=vnoise2(vec2(s*.8-TIME*2.6*way,az*9.))*vnoise2(vec2(s*3.1-TIME*4.1*way,az*17.));
		glow+=vec3(.30,.75,1.)*recess*(.011+.16*smoothstep(.30,.62,flow)*detail);
	}
	// Some joints on the walks carry a faint current.
	float live=step(.965,tone)*(1.-road)*(1.-plaza);
	glow+=energy*joint*live*(.25+.25*sin(TIME*1.7+tone*40.));
	// The shopfronts in the polish: long soft streaks in shop colours, strongest near the wall.
	float shop=floor(s/12.47);
	float hs=hash12(vec2(shop,way));
	vec3 tint=hs<.4?vec3(1.,.55,.30):(hs<.7?vec3(.30,.70,1.):vec3(1.,.22,.52));
	float bay=1.-smoothstep(.25,.5,abs(fract(s/12.47)-.5));
	float graze=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	// Distance to the nearest row of shops stays positive past the old rim.
	float row_distance=min(abs(100.-az),min(abs(z-180.),min(abs(z-240.),abs(z-302.))));
	float near=exp(-row_distance*.085);
	glow+=tint*bay*near*(.018+.34*graze)*mix(.27,1.1,water)*(.7+.3*vnoise2(vec2(s*.9,z*.12)))*(1.-.5*joint);
	// Worn loading stripes, interrupted at the tea-house access lane.
	// A narrowed footprint fades out the smaller flakes before aliasing.
	float paint=0.;
	float silt=0.;
	float slats=0.;
	float conduit=0.;
	if(detail>0. && abs(z+54.58)<9. && abs(s)<36.){
		vec2 q=deck-vec2(.035,-54.58);
		float radius=length(q);
		float length_mask=smoothstep(.53,.64,q.y)*(1.-smoothstep(6.89,7.03,q.y));
		float cut=abs(q.x);
		conduit=length_mask*(1.-smoothstep(.11,.142+pixel,cut));
		slats=conduit*mix(thin(mod(q.y+.055,.11)-.055,.021,px.x),.38,smoothstep(.023,.11,px.x));
		float soil=min(abs(radius-STRAINER_RADIUS),abs(cut-.14)+max(0.,abs(q.y-3.53)-3.49));
		silt=exp(-soil*(5.9+3.95*aggregate))*(.65+.22*wear+.32*grit)*detail;
		float chipped=smoothstep(.23,.67,wear+.48*grit+.14*(tone-.5)+.26*aggregate);
		float rim=thin(radius-.815,.032,pixel)*(1.-smoothstep(.13,.23,cut));
		float curb=thin(q.y+.14,.029,px.x);
		float path=(1.-smoothstep(.125,.145+px.x,abs(q.y-.106)));
		float hashmark=abs(fract((s+.68*q.y)*2.04)-.5);
		float stripe=1.-smoothstep(.20,.24+pixel*2.,hashmark);
		float broken=(1.-smoothstep(.81,.89,abs(fract((s+1.25)*.40)-.5)*2.));
		float lane=(curb+path*stripe*broken)*smoothstep(1.12,1.44,abs(s))*(1.-smoothstep(10.,15.,abs(s)));
		paint=max(rim,lane)*chipped*detail;
		c=mix(c,vec3(.39,.215,.061),paint*.83);
		c=mix(c,vec3(.043,.026,.014),silt);
		c*=1.-.72*exp(-soil*26.)*detail;
		c=mix(c,vec3(.005,.009,.012),conduit);
		c=mix(c,vec3(.128,.146,.144),slats);
	}
	// The walking line from the market lift crosses the cart lanes.
	// The bars yield to the inset lane lights and the drainage slots.
	float studs=0.;
	if(abs(s)<3.8 && z>-51. && z<-11.){
		float x=abs(s);
		float end=1.-smoothstep(2.52,2.56+px.y,x);
		float crosswalk=smoothstep(-45.65,-45.45,z)*(1.-smoothstep(-13.75,-13.56,z));
		float stripe=abs(mod(z+45.51,1.04)-.52);
		float bar=mix(thin(stripe,.251,px.x),.482,smoothstep(.13,.56,px.x));
		float scuff=smoothstep(.06,.78,wear+.37*grit+.24*(tone-.5));
		float white=crosswalk*end*bar*(.35+.58*scuff)*(1.-.45*joint-.33*tracks);
		c=mix(c,vec3(.31,.315,.303),white);
		float warning=thin(z+48.84,.304,px.x)*end;
		vec2 dots=(fract(deck*13.)-.5)*.077;
		studs=warning*(1.-smoothstep(.010,.015+pixel,length(dots)))*close;
		c=mix(c,vec3(.41,.231,.062),warning*(.44+.43*scuff));
		c+=vec3(.12,.084,.03)*studs;
		paint=max(white,warning);
	}
	float relief=grit*.0028-grout*.0052-bevel*.0044+paint*.0014;
	relief+=.0009*aggregate*close-.004*chip-.0016*fines-.0021*silt;
	relief+=.0018*husk-.0032*split-.0019*lip;
	// The worn field is smoother than the chipped ceramic at its edges.
	float dry_rough=.502+.206*porous+.055*grit-.105*tracks;
	// Rubber aggregate on the pedestrian apron. Stop at the steel
	// drains and the road. The existing water layer flattens relief.
	if(az>47.8 && az<89. && detail>0.){
		float apron=smoothstep(48.,48.8,az)*(1.-smoothstep(85.,88.,az))*detail*top;
		float exposed=(1.-paint)*(1.-conduit)*(1.-husk)*(1.-grout)*(1.-.76*water);
		vec3 granules=mill_cut(deck*.75,fract(tone*vec2(3.832,9.17)));
		relief+=.00098*mill_finish(granules,.57*apron*exposed,c,dry_rough);
	}
	// Only the outer plaza needs the multi-octave quartz shader. Leave
	// derivative room before the blend starts at 87 m.
	if(az>86.){
		Mineral marble=stone_face(deck,vec2(2.8,1.4),vec3(.071,.085,.104),.58);
		c=mix(c,marble.base,plaza);
		relief=mix(relief,marble.relief,plaza);
		dry_rough=mix(dry_rough,marble.polish,plaza);
	}
	c*=1.-.31*damp-.215*water;
	c=mix(c,mix(vec3(.005,.006,.008),vec3(.101,.114,.12),bars),slot);
	c=mix(c,vec3(.132,.146,.151),lipd*.86);
	c=mix(c,vec3(.069,.039,.019),crust*.72);
	float grate=max(max(slot,lipd),conduit);
	recess=max(recess,conduit-slats);
	float warp=vnoise2(deck*vec2(2.4,3.7)+vec2(TIME*.15,-TIME*.18))-.5;
	relief=mix(relief,warp*.0021,water)-.00074*salts;
	NORMAL=bump_dd(VERTEX,NORMAL,relief*detail+.0018*lipd-.006*recess+.004*studs-.0021*guide_lip,top);
	// Mineral paving is dielectric. Only the exposed steel, including
	// polished lips around the drains, should carry a metallic response.
	float steel=grate*(1.-recess);
	METALLIC=steel*(.63+.17*wear);
	// Damp aggregate keeps its roughness until a continuous film forms.
	// Keep the dry crowns distinct from the sharper puddles at their feet.
	float rough=mix(dry_rough,.416+.201*porous-.052*tracks,damp*(1.-plaza));
	rough+=(.182*grout-.097*edge+.136*fines+.09*chip)*(1.-plaza)+.128*paint+.12*silt;
	rough=mix(rough,.151+.061*porous+.042*warp+.071*(1.-detail),water);
	rough=mix(rough,.373+.144*porous-.145*lipd+.12*recess,grate)+.14*crust;
	SPECULAR=mix(.40,.328,water);
	AO=clamp(1.-(.47*grout+.25*fines)*(1.-plaza)-.54*recess-.42*silt-.2*crust,.18,1.);

	// Preserve the aggregate under shallow water but flatten its normals.
	// Keep scanned finish on the side streets as well. A matte joint,
	// burnished centre and tracked grit read separately at walking height.
	float response=(1.-.43*plaza)*(1.-grate)*detail*top;
	float grout_wear=(1.-water)*response*(.12*grout+.092*salts+.09*(scrub-.5));
	rough+=grout_wear;
	AO=clamp(AO-.21*fines*(1.-water)-.11*salts,.18,1.);
	AO_LIGHT_AFFECT=.43;
	ALBEDO=c*(1.+response*(1.-.45*water)*clamp(variation*9.15,-.36,.38));
	response*=(1.-water)*(1.-.33*paint);
	vec2 grain_xy=textureGrad(asphalt_01_n,uv,dx,dy).rg;
	float grit_mix=max(husk,.66*debris_bed);
	grain_xy=mix(grain_xy,debris.normal_xy,grit_mix);
	rough+=response*grit_mix*clamp((debris.roughness-.875)*6.,-.126,.126);
	NORMAL=relief_normal(VERTEX,NORMAL,scan_uv,grain_xy,response*(1.14-.49*damp));
	vec3 gradient=vec3(up.y*splash.x,-up.x*splash.x,splash.y);
	NORMAL=normalize(NORMAL-mat3(VIEW_MATRIX*MODEL_MATRIX)*gradient);
	// The middle 90% of this scan's roughness occupies just .761-.780.
	ROUGHNESS=filtered_roughness(clamp(rough+response*clamp(6.45*micro_r,-.092,.097),.134,.94),NORMAL);

	// Offscreen buildings reflected by the water come from the existing
	// district capture. Rotate into the local horizon as the deck curves.
	vec3 reflected=arch_ray(VIEW_MATRIX*MODEL_MATRIX,reflect(-VIEW,NORMAL));
	reflected.xy=vec2(dot(reflected.xy,vec2(up.y,-up.x)),dot(reflected.xy,up));
	float fres=arch_fresnel(dot(NORMAL,VIEW));
	float gloss=max(plaza*.43,.057*damp+.943*water)*(1.-.56*grout*(1.-water));
	gloss*=1.-.41*tideline*porous;
	float blur=clamp(1.12+4.5*ROUGHNESS+1.25*(1.-detail),1.8,4.7);
	glow+=skylight(reflected,blur)*(.029+.39*fres)*gloss*(1.-.83*grate)*AO;
	if(dot(splash,splash)>.000001) glow+=skylight(reflected,2.)*(.67*splash.z+.13*length(splash.xy));
	float thick=air_thick(length(VERTEX))*.8;
	EMISSION=mix(glow*top,air_tint(length(VERTEX)*.075,s),thick);
	ALBEDO*=1.-thick;
}
